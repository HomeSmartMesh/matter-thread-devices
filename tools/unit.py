# SPDX-License-Identifier: MIT
"""Gives a dongle or board its own identity and puts it into the image. Started by nrf/unit.sh and esp/unit.sh, how it works is in doc/codes.md."""
import argparse
import csv
import datetime
import json
import os
import re
import secrets
import subprocess
import sys
import tempfile
from base64 import b64encode
from pathlib import Path

import qrcode
from intelhex import IntelHex

VENDOR = 0xFFF1  # test vendor of the Matter SDK
VENDOR_NAME = "HomeSmartMesh"

LIST_HEAD = """# Matter devices and their pairing codes

Private. Do not copy the codes into a repository. The tool of matter-thread-devices adds a row for each dongle and board. Add bought devices by hand.

| Device | Where it is | Product | Manual code | QR text | Since | Chip |
| --- | --- | --- | --- | --- | --- | --- |
"""


def store():
    """The private folder with the list and one folder for each unit."""
    if os.environ.get("MATTER_DEVICES"):
        return Path(os.environ["MATTER_DEVICES"])
    drives = [Path.home() / "My Drive/Projects", *Path("/mnt/c/Users").glob("*/My Drive/Projects")]
    for drive in drives:
        if drive.is_dir():
            return drive / "home-automation/matter/devices"
    sys.exit("No Google Drive projects folder found. Set MATTER_DEVICES to a private folder.")


def random_passcode():
    """Follows the Matter rules: 1 to 99999998, without the simple ones."""
    simple = {int(str(digit) * 8) for digit in range(10)} | {12345678, 87654321}
    while (code := 1 + secrets.randbelow(99999998)) in simple:
        pass
    return code


def random_discriminator(used):
    """A manual code carries only the upper 4 of the 12 bits, so these differ between our own units while possible."""
    taken = {value >> 8 for value in used}
    free = [value for value in range(16) if value not in taken] or list(range(16))
    return secrets.choice(free) << 8 | secrets.randbelow(256)


def label(serial, name, manual, qr_text):
    """An SVG to print: QR code, manual code and serial number, 50 x 25 mm."""
    code = qrcode.QRCode(border=0)
    code.add_data(qr_text)
    code.make()
    rows = code.get_matrix()
    size = 19 / len(rows)
    dots = "".join(f"M{x} {y}h1v1h-1z" for y, row in enumerate(rows) for x, dot in enumerate(row) if dot)
    lines = [(name, 7, 3.2, "bold"), (serial, 11.5, 3, "normal"), (manual, 18, 3.2, "bold")]
    texts = "".join(f'<text x="26" y="{y}" font-size="{height}" font-weight="{weight}">{text}</text>'
                    for text, y, height, weight in lines)
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="50mm" height="25mm" viewBox="0 0 50 25" font-family="Arial, sans-serif">'
            f'<rect width="50" height="25" fill="#fff"/><path transform="translate(3 3) scale({size:.5f})" d="{dots}"/>{texts}</svg>\n')


class Nordic:
    """The nRF52840 dongle. Runs in the Python of the Nordic SDK."""
    build = "nrf"
    suffix = ""
    application = 0x1000
    factory_data = 0xD7000
    factory_data_size = 0x1000  # the settings follow, see nrf/common/dongle.overlay

    def __init__(self, build, device, matter):
        self.image = build / device / "zephyr/zephyr.hex"
        self.matter = matter
        if self.image.exists():
            config = dict(re.findall(r'^CONFIG_(\w+)="?(.*?)"?$', (self.image.parent / ".config").read_text(), re.M))
            self.product = int(config["CHIP_DEVICE_PRODUCT_ID"], 0)
            self.name = config["CHIP_DEVICE_PRODUCT_NAME"]

    def make_identity(self, unit, home):
        """Writes factory_data.hex and returns the manual code and the QR text."""
        output = home / "factory_data"
        tools = self.matter / "scripts/tools/nrfconnect"
        dac, pai = certificates(self.matter, self.product)
        subprocess.run([
            sys.executable, tools / "generate_nrfconnect_chip_factory_data.py",
            "--schema", tools / "nrfconnect_factory_data.schema", "--output", output,
            "--sn", unit["serial"], "--date", unit["made"], "--vendor_id", str(VENDOR), "--product_id", str(self.product),
            "--vendor_name", VENDOR_NAME, "--product_name", self.name,
            "--hw_ver", "1", "--hw_ver_str", "nRF52840 dongle", "--generate_rd_uid",
            "--dac_cert", f"{dac}-Cert.der", "--dac_key", f"{dac}-Key.der", "--pai_cert", f"{pai}-Cert.der",
            "--spake2_it", "1000", "--spake2_salt", b64encode(secrets.token_bytes(32)).decode(),
            "--discriminator", str(unit["discriminator"]), "--passcode", str(unit["passcode"]),
            "--generate_onboarding", "--offset", hex(self.factory_data), "--size", hex(self.factory_data_size)], check=True)
        codes = output.with_suffix(".txt").read_text()
        for extra in (".txt", ".png", ".bin", ".cbor", ".json"):
            output.with_suffix(extra).unlink(missing_ok=True)
        return re.search(r"Manualcode : (\d{11})", codes)[1], re.search(r"QRCode : (MT:\S+)", codes)[1]

    def make_image(self, home):
        image = IntelHex(str(self.image))
        if image.minaddr() != self.application or image.maxaddr() >= self.factory_data:
            sys.exit(f"The firmware is at {image.minaddr():#x} to {image.maxaddr():#x}, which does not fit the dongle.")
        data = IntelHex(str(home / "factory_data.hex"))
        if data.minaddr() != self.factory_data or data.maxaddr() >= self.factory_data + self.factory_data_size:
            sys.exit("The factory data is at the wrong place.")
        data.start_addr = None
        image.merge(data, overlap="error")
        return image


class Espressif:
    """The ESP32-C6 mini board. Runs with Espressif's esp-matter-mfg-tool."""
    build = "esp"
    suffix = "-c6"
    pairing = range(0x10000, 0x1C000)  # see esp/common/partitions.csv
    factory_data = 0x3E0000
    factory_data_size = 0x6000

    def __init__(self, build, device, matter):
        self.folder = build / "build"
        self.image = self.folder / "flasher_args.json"
        self.matter = matter
        self.name = f"C6 {device.capitalize()}"
        config = Path(__file__).parents[1] / "esp/apps" / device / "sdkconfig.defaults"
        if config.exists():
            self.product = int(re.search(r"^CONFIG_DEVICE_PRODUCT_ID=(\w+)", config.read_text(), re.M)[1], 0)

    def make_identity(self, unit, home):
        """Writes factory_data.bin and returns the manual code and the QR text."""
        dac, pai = certificates(self.matter, self.product)
        source = (self.matter / "src/credentials/examples/DeviceAttestationCredsExample.cpp").read_text()
        declaration = re.search(r"kCdForAllExamples\[\] = \{(.*?)\}", source, re.S)[1]
        with tempfile.TemporaryDirectory() as folder:
            work = Path(folder)
            (work / "cd.der").write_bytes(bytes(int(byte, 16) for byte in re.findall(r"0x([0-9a-f]{2})", declaration)))
            subprocess.run([
                Path(sys.executable).parent / "esp-matter-mfg-tool", "--outdir", work / "out",
                "--serial-num", unit["serial"], "--mfg-date", unit["made"], "-v", hex(VENDOR), "-p", hex(self.product),
                "--vendor-name", VENDOR_NAME, "--product-name", self.name,
                "--hw-ver", "1", "--hw-ver-str", "ESP32-C6 mini board", "--enable-rotating-device-id",
                "--dac-cert", f"{dac}-Cert.pem", "--dac-key", f"{dac}-Key.pem",
                "--pai", "-c", f"{pai}-Cert.pem", "-k", f"{pai}-Key.pem", "-cd", work / "cd.der",
                "--iteration-count", "1000", "--discriminator", str(unit["discriminator"]), "--passcode", str(unit["passcode"]),
                "--no-secure-cert-bin", "--target", "esp32c6", "--size", hex(self.factory_data_size)], check=True)
            partition, = work.glob("out/*/*/*-partition.bin")
            codes, = work.glob("out/*/*/*-onb_codes.csv")
            (home / "factory_data.bin").write_bytes(partition.read_bytes())
            with codes.open() as file:
                row, = csv.DictReader(file)
        return re.sub(r"\D", "", row["manualcode"]), row["qrcode"]

    def make_image(self, home):
        image = IntelHex()
        files = {int(place, 0): self.folder / name for place, name in json.loads(self.image.read_text())["flash_files"].items()}
        files[self.factory_data] = home / "factory_data.bin"
        for place, file in files.items():
            data = file.read_bytes()
            if place < self.pairing.stop and place + len(data) > self.pairing.start:
                sys.exit(f"{file} would overwrite the pairing of the board.")
            part = IntelHex()
            part.frombytes(data, place)
            image.merge(part, overlap="error")
        return image


def certificates(matter, product):
    """The public test certificates of the Matter SDK for a product number: device and its issuer, without the ending."""
    folder = matter / "credentials/development/attestation"
    return (folder / f"Matter-Development-DAC-{VENDOR:04X}-{product:04X}",
            folder / f"Matter-Development-PAI-{VENDOR:04X}-noPID")


def new_unit(folder, device, chip):
    units = [json.loads(path.read_text()) for path in folder.glob("*/unit.json")]
    names = {unit["serial"] for unit in units}
    while (serial := f"{device}{chip.suffix}-{secrets.token_hex(2)}") in names:
        pass
    unit = {"serial": serial, "device": device, "chip": chip.build, "passcode": random_passcode(),
            "discriminator": random_discriminator([unit["discriminator"] for unit in units]),
            "made": datetime.date.today().isoformat()}
    home = folder / serial
    home.mkdir(parents=True)
    manual, unit["qr_text"] = chip.make_identity(unit, home)
    unit["manual_code"] = f"{manual[:4]}-{manual[4:7]}-{manual[7:]}"
    (home / "unit.json").write_text(json.dumps(unit, indent=2) + "\n")
    (home / "label.svg").write_text(label(serial, chip.name, unit["manual_code"], unit["qr_text"]))
    devices = folder / "README.md"
    if not devices.exists():
        devices.write_text(LIST_HEAD)
    with devices.open("a") as file:
        file.write(f"| [{serial}]({serial}/label.svg) | | {chip.name} | {unit['manual_code']} | `{unit['qr_text']}` | {unit['made']} | |\n")
    return unit


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("chip", choices=("nrf", "esp"))
    parser.add_argument("command", choices=("new", "update"))
    parser.add_argument("name", help="the device for new, such as light. The serial number for update, such as light-3f7a")
    parser.add_argument("--builds", type=Path, required=True)
    parser.add_argument("--matter", type=Path, required=True)
    args = parser.parse_args()
    kind = {"nrf": Nordic, "esp": Espressif}[args.chip]
    folder = store()
    unit = None
    device = args.name
    if args.command == "update":
        path = folder / args.name / "unit.json"
        if not path.exists():
            sys.exit(f"{args.name} is not in {folder}")
        unit = json.loads(path.read_text())
        device = unit["device"]
        # Units from before the ESP32-C6 have no chip in their file
        if unit.get("chip", "nrf") != args.chip:
            sys.exit(f"{args.name} is for the other kind of board. Use {unit.get('chip', 'nrf')}/unit.sh")
    chip = kind(args.builds / f"{args.chip}-{device}", device, args.matter)
    if not chip.image.exists():
        sys.exit(f"Build it first: {args.chip}/build.sh {device}")
    unit = unit or new_unit(folder, device, chip)
    home = folder / unit["serial"]
    # Firmware and identity in one file. The identity is never changed here.
    chip.make_image(home).write_hex_file(str(home / "image.hex"))
    print(f"\n{unit['serial']} is ready to flash. Image, code and label are in {home}")


if __name__ == "__main__":
    main()
