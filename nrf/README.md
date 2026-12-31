# Nordic nRF

Versions looked up on 2026-12-30. Both devices build. Nothing has been flashed yet.

| Part | Version | Note |
| --- | --- | --- |
| [Matter add-on](https://github.com/nrfconnect/ncs-matter) | v1.0.1 | Pinned in [west.yml](west.yml) |
| nRF Connect SDK | v3.4.0 | Selected by the add-on |

## Workspace

Use the shared installation described in [SDKS.md](../SDKS.md#install), not a copy per project.

[west.yml](west.yml) pins the same versions, for a computer or build server without it. It makes the repository a west workspace, with the SDK in the parent folder of the repository:

```
west init -l --mf nrf/west.yml matter-thread-devices
west update
```

## Devices

One folder per device in `apps`, named as in [devices](../devices/README.md). What they share is in `common`. The button logic is in [common](../common/gestures.h) of the repository, because the ESP32-C6 uses it too.

| Command, in Linux | Result |
| --- | --- |
| `bash nrf/build.sh light` | Firmware in `~/build/nrf-light`, without an identity |
| `bash nrf/unit.sh new light` | Image for one new dongle, with its [own pairing code](../doc/codes.md) |
| `bash nrf/unit.sh update light-3f7a` | Newest firmware for a dongle that exists, same code |
| `bash tests/run.sh` | Tests of the button logic, without a dongle |
| In Windows: `powershell -NoProfile -ExecutionPolicy Bypass -File tests\boards_test.ps1` | Tests of how boards are recognised, without a board |

| Device | Firmware on 2026-12-31 | Of 876,544 bytes | RAM |
| --- | --- | --- | --- |
| `light` | 743,712 bytes | 85 % | 72 % |
| `button` | 739,012 bytes | 84 % | 72 % |

The clusters of a device are in `src/<device>.zap`. The build script makes the `.matter` file next to it.

The unchanged lighting example of the Matter SDK builds with [build-light-example.sh](build-light-example.sh). It helps to find out whether a problem is in our code.

## Flash of the dongle

| Address | Content | Changed by |
| --- | --- | --- |
| `0x01000` | Firmware | Every flashing |
| `0xd7000` | Identity: serial number, check value of the pairing code, certificates | Every flashing, with the same content |
| `0xd8000` | Pairing, Thread network, last state | The device itself. A factory reset empties it |
| `0xe0000` | USB bootloader of Nordic | Nobody |

## Limits of the dongle

- No updates over Thread, there is no room for a second image.
- One usable button. RESET only starts the bootloader.
- The write protection of the identity is off, because the USB bootloader probably uses the same hardware for itself. This is an assumption.
- Its log comes over USB as a serial port, once the firmware runs.
