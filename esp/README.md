# Espressif ESP32-C6

Both [devices](../devices/README.md) build for the ESP32-C6 mini board, over Thread. Nothing has been flashed yet.

## The board

A small board with an ESP32-C6, USB-C, the buttons BOOT and RST, and a WS2812 colour LED. Many shops sell it, often as "ESP32-C6 Super Mini". The pins come from the board's [schematic](https://github.com/svitrix/greenhouse/tree/main/docs/hardware/boards/esp32-c6-supermini) and agree with the board definitions of the Arduino core and of CircuitPython (`makergo_esp32c6_supermini`):

| Part | Pin | Used for |
| --- | --- | --- |
| Colour LED, WS2812 | GPIO 8 | The lamp of the light. Blue while the button is pressed |
| Blue LED, lights at high level | GPIO 15 | Connection |
| BOOT, connects to ground | GPIO 9 | The button |
| RST | Reset of the chip | Restart only |
| Second LED, `BAT` | None | Belongs to the battery charger |

Another maker's board may use other pins. They are settings, in [common/Kconfig.projbuild](common/Kconfig.projbuild) with these defaults. To change one, add a line such as `CONFIG_BOARD_RGB_GPIO=8` to [common/sdkconfig.defaults](common/sdkconfig.defaults) and build again.

Shops sometimes show the picture of the ESP32-S3 version, with GPIO 33 to 48 on it. That chip has no Thread radio. `.\flash` reads the type of the chip and refuses anything but an ESP32-C6.

## Which chip

Matter over Thread needs an 802.15.4 radio:

- **ESP32-C6** has Thread, Bluetooth LE and Wi-Fi.
- **ESP32-H2** has Thread and Bluetooth LE, without Wi-Fi.
- The ESP32, ESP32-S3 and ESP32-C3 have no Thread radio.

## Build

| Command, in Linux | Result |
| --- | --- |
| `bash esp/build.sh light` | Firmware in `~/build/esp-light`, without an identity |
| `bash esp/unit.sh new light` | Image for one new board, with its [own pairing code](../doc/codes.md) |
| `bash esp/unit.sh update light-c6-3f7a` | Newest firmware for a board that exists, same code |

| Device | Firmware on 2026-12-31 | Of 1,966,080 bytes |
| --- | --- | --- |
| `light` | 1,683,904 bytes | 86 % |
| `button` | 1,663,920 bytes | 85 % |

The build works on a copy of the source in `~/build/esp-<device>/src`, because ESP-IDF puts the downloaded components next to the source. The versions are pinned by `dependencies.lock` of each device.

`unit.sh` uses Espressif's `esp-matter-mfg-tool`, which `uv` downloads. The test certificates come from the Matter SDK inside the [Nordic SDK](../SDKS.md#install), because Espressif's component does not contain them. So that one has to be installed too.

## SDK

| Part | Version | Note |
| --- | --- | --- |
| [ESP-Matter](https://github.com/espressif/esp-matter) | 1.6.1 | From the [component registry](https://components.espressif.com/components/espressif/esp_matter), declared in [common/idf_component.yml](common/idf_component.yml) |
| ESP-IDF | v5.5.7 | See [SDKS.md](../SDKS.md#install) |

Espressif supports Linux and macOS, and Windows [only through WSL2](https://docs.espressif.com/projects/esp-matter/en/latest/esp32c6/developing.html).

## Flash memory of the board

| Address | Content | Changed by |
| --- | --- | --- |
| `0x000000` | Bootloader and partition table | Every flashing, with the same content |
| `0x010000` | Pairing, Thread network, last state | The device itself. A factory reset empties it |
| `0x020000` | Firmware | Every flashing |
| `0x200000` | Free, for updates over Thread later | |
| `0x3e0000` | Identity: serial number, check value of the pairing code, certificates | Every flashing, with the same content |

## How it differs from the dongle

- Same behaviour, times and button logic, which is one [shared file](../common/gestures.h). The rest is written for each SDK.
- The colour LED is dimmed, because a WS2812 at full power dazzles. The setting is `CONFIG_BOARD_RGB_LEVEL`.
- Product numbers `0x8012` for the light and `0x8013` for the button. The dongles have `0x8010` and `0x8011`.
- Holding BOOT while the board gets power starts the chip's bootloader instead of the firmware. RST or new power leaves it.
