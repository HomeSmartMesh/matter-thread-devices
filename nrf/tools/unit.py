# SPDX-License-Identifier: MIT
"""Gives a dongle its own identity and puts it into the image. Started by unit.sh, how it works is in doc/codes.md."""
import argparse
import datetime
import json
import os
import re
import secrets
import subprocess
import sys
from base64 import b64encode
from pathlib import Path

import qrcode
from intelhex import IntelHex

APPLICATION = 0x1000
FACTORY_DATA = 0xD7000
FACTORY_DATA_SIZE = 0x1000
SETTINGS = 0xD8000  # the image has to end here, see common/dongle.overlay
VENDOR = 0xFFF1  # test vendor of the Matter SDK

LIST_HEAD = """# Matter devices and their pairing codes

Private. Do not copy the codes into a repository. The tool of matter-thread-devices adds a row for each dongle. Add bought devices by hand.

| Device | Where it is | Product | Manual code | QR text | Since | Chip |
| --- | --- | --- | --- | --- | --- | --- |
"""


def store():
    """The private folder with the list and one folder for each dongle."""
    if os.environ.get("MATTER_DEVICES"):
        return Path(os.environ["MATTER_DEVICES"])
    drives = [Path.home() / "My Drive/Projects", *Path("/mnt/c/Users").glob("*/My Drive/Projects")]
    for drive in drives:
        if drive.is_dir():
            return drive / "home-automation/matter/devices"
    sys.exit("No Google Drive projects folder found. Set MATTER_DEVICES to a private folder.")


def build_config(build, device):
    """The names and numbers that the firmware was built with."""
    text = (build / device / "zephyr/.config").read_text()
    return dict(re.findall(r'^CONFIG_(\w+)="?(.*?)"?$', text, re.M))


def random_passcode():
    """Follows the Matter rules: 1 to 99999998, without the simple ones."""
    simple = {int(str(digit) * 8) for digit in range(10)} | {12345678, 87654321}
    while (code := 1 + secrets.randbelow(99999998)) in simple:
        pass
    return code


def random_discriminator(used):
    """A manual code carries only the upper 4 of the 12 bits, so these differ between our own dongles while possible."""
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


def new_unit(folder, device, config, matter):
    units = [json.loads(path.read_text()) for path in folder.glob("*/unit.json")]
    names = {unit["serial"] for unit in units}
    while (serial := f"{device}-{secrets.token_hex(2)}") in names:
        pass
    unit = {"serial": serial, "device": device, "passcode": random_passcode(),
            "discriminator": random_discriminator([unit["discriminator"] for unit in units]),
            "made": datetime.date.today().isoformat()}
    product = int(config["CHIP_DEVICE_PRODUCT_ID"], 0)
    certificates = matter / "credentials/development/attestation"
    dac = certificates / f"Matter-Development-DAC-{VENDOR:04X}-{product:04X}"
    home = folder / serial
    home.mkdir(parents=True)
    output = home / "factory_data"
    tools = matter / "scripts/tools/nrfconnect"
    subprocess.run([
        sys.executable, tools / "generate_nrfconnect_chip_factory_data.py",
        "--schema", tools / "nrfconnect_factory_data.schema", "--output", output,
        "--sn", serial, "--date", unit["made"], "--vendor_id", str(VENDOR), "--product_id", str(product),
        "--vendor_name", config["CHIP_DEVICE_VENDOR_NAME"], "--product_name", config["CHIP_DEVICE_PRODUCT_NAME"],
        "--hw_ver", "1", "--hw_ver_str", "nRF52840 dongle", "--generate_rd_uid",
        "--dac_cert", f"{dac}-Cert.der", "--dac_key", f"{dac}-Key.der",
        "--pai_cert", certificates / f"Matter-Development-PAI-{VENDOR:04X}-noPID-Cert.der",
        "--spake2_it", "1000", "--spake2_salt", b64encode(secrets.token_bytes(32)).decode(),
        "--discriminator", str(unit["discriminator"]), "--passcode", str(unit["passcode"]),
        "--generate_onboarding", "--offset", hex(FACTORY_DATA), "--size", hex(FACTORY_DATA_SIZE)], check=True)
    codes = output.with_suffix(".txt").read_text()
    manual = re.search(r"Manualcode : (\d{11})", codes)[1]
    unit["manual_code"] = f"{manual[:4]}-{manual[4:7]}-{manual[7:]}"
    unit["qr_text"] = re.search(r"QRCode : (MT:\S+)", codes)[1]
    for extra in (".txt", ".png", ".bin", ".cbor", ".json"):
        output.with_suffix(extra).unlink(missing_ok=True)
    (home / "unit.json").write_text(json.dumps(unit, indent=2) + "\n")
    name = config["CHIP_DEVICE_PRODUCT_NAME"]
    (home / "label.svg").write_text(label(serial, name, unit["manual_code"], unit["qr_text"]))
    devices = folder / "README.md"
    if not devices.exists():
        devices.write_text(LIST_HEAD)
    with devices.open("a") as file:
        file.write(f"| [{serial}]({serial}/label.svg) | | {name} | {unit['manual_code']} | `{unit['qr_text']}` | {unit['made']} | |\n")
    return unit


def make_image(home, build, device):
    """Firmware and identity in one file. The identity is never changed here."""
    image = IntelHex(str(build / device / "zephyr/zephyr.hex"))
    if image.minaddr() != APPLICATION or image.maxaddr() >= FACTORY_DATA:
        sys.exit(f"The firmware is at {image.minaddr():#x} to {image.maxaddr():#x}, which does not fit the dongle.")
    data = IntelHex(str(home / "factory_data.hex"))
    if data.minaddr() != FACTORY_DATA or data.maxaddr() >= SETTINGS:
        sys.exit("The factory data is at the wrong place.")
    data.start_addr = None
    image.merge(data, overlap="error")
    image.write_hex_file(str(home / "image.hex"))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=("new", "update"))
    parser.add_argument("name", help="the device for new, such as light. The serial number for update, such as light-3f7a")
    parser.add_argument("--builds", type=Path, required=True)
    parser.add_argument("--matter", type=Path, required=True)
    args = parser.parse_args()
    folder = store()
    device = args.name if args.command == "new" else args.name.rsplit("-", 1)[0]
    build = args.builds / f"nrf-{device}"
    if not (build / device / "zephyr/zephyr.hex").exists():
        sys.exit(f"Build it first: nrf/build.sh {device}")
    if args.command == "new":
        unit = new_unit(folder, device, build_config(build, device), args.matter)
    else:
        path = folder / args.name / "unit.json"
        if not path.exists():
            sys.exit(f"{args.name} is not in {folder}")
        unit = json.loads(path.read_text())
    make_image(folder / unit["serial"], build, device)
    print(f"\n{unit['serial']} is ready to flash. Image, code and label are in {folder / unit['serial']}")


if __name__ == "__main__":
    main()
