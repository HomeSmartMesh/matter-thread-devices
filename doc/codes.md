# Pairing codes and QR codes

![unit.sh makes a random code once. It goes into the dongle, onto a label and into the private list. The label or the list is used for pairing](img/codes.svg)

| Question | Answer |
| --- | --- |
| Who decides the code? | The computer. `nrf/unit.sh new light` picks a random one. Nobody chooses it |
| When? | Once for each dongle, before it is flashed the first time |
| Does it change? | No. It stays through new firmware, a new pairing and a factory reset |
| Where is it kept? | In a private folder in Google Drive, `home-automation/matter/devices` in the projects folder, next to the secrets of the home server and the Zigbee network. Its `README.md` is the list |
| And on the dongle? | A label with the QR code. The dongle's memory only has a value to check the code, not the code itself |
| Devices from a shop? | The maker prints the code on the device. Add it to the same list by hand, because a lost code cannot be made again |
| When is it needed? | Only to pair. After that the server and the device use their own keys |

## The number and the QR code

Both belong to the same dongle, and either one is enough. The QR text starts with `MT:` and also tells the kind of device. The number has 11 digits and is for typing.

## Which dongle is which

Each chip carries two numbers from the factory that never change. Windows reads them over USB, without other tools:

| Number | Digits | Seen when | Example |
| --- | --- | --- | --- |
| `DEVICEADDR` | 12 | The dongle is ready to flash, with any or no firmware | `C1A2B3C4D5E6` |
| `DEVICEID` | 16 | Our firmware is running | `123456789ABCDEF0` |

The first `.\flash` writes both next to the pairing code, in `dongle.json` and in the list. From then on the dongle is recognised:

- `.\flash light` takes the right one of several lights without asking.
- It asks before a light becomes a button, and before one code goes onto a second dongle.
- `.\flash` alone says which dongles are plugged in.

For the home server the dongle is its serial number, such as `light-3f7a`. That is the same name as in the list, and the server reads it while pairing.

`DEVICEID` is written as the older [Thread SensorTags](https://github.com/HomeSmartMesh/nrf52_thread_sensortag/blob/main/PROTOCOL.md) send it, so both kinds fit in one list. USB shows its two halves the other way round.

This follows from the source of Nordic's bootloader (nRF5 SDK 15.3, `nrf_dfu_serial_usb.c` and `app_usbd_serial_num.c`) and of Zephyr's USB driver. It is tested with invented numbers, **not yet with a real dongle**.

## The private folder

| File | Content |
| --- | --- |
| `README.md` | List of all devices, with codes and a column for where each one is |
| `light-3f7a/label.svg` | Label to print, 50 x 25 mm |
| `light-3f7a/unit.json` | Name, code and date |
| `light-3f7a/dongle.json` | Numbers of the chip that has this identity, after the first flashing |
| `light-3f7a/factory_data.hex` | The identity, the same for every firmware version |
| `light-3f7a/image.hex` | Firmware and identity, ready to flash |

Another place is possible, with its path in the variable `MATTER_DEVICES`, in Linux and in Windows.

## Why not in Git

This repository is public. Whoever has the code and is close by can pair a dongle that is waiting for it. So codes, QR codes, labels and images of real dongles stay out of it. `light-3f7a` on these pages is an invented name.

## Test certificates

A device from a shop carries a certificate of its maker. Ours carry the public test certificates of the Matter SDK, so a server has to allow test devices, or it refuses to pair them. In the [Matter Server of home-automation](https://github.com/HomeSmartMesh/home-automation/tree/main/matter/bridge) this is one setting.
