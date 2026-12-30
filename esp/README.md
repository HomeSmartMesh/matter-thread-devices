# Espressif ESP

No boards yet. ESP-IDF is installed and tested, see [SDKS.md](../SDKS.md#build-with-esp-idf). Versions looked up on 2026-12-30.

## Which chip

Matter over Thread needs an 802.15.4 radio:

- **ESP32-C6** has Thread, Bluetooth LE and Wi-Fi. It is the more flexible first board.
- **ESP32-H2** has Thread and Bluetooth LE, without Wi-Fi.
- The ESP32, ESP32-S3 and ESP32-C3 have no Thread radio.

## SDK

| Part | Version | Note |
| --- | --- | --- |
| [ESP-Matter](https://github.com/espressif/esp-matter) | 1.6.1 | Latest release in the [component registry](https://components.espressif.com/components/espressif/esp_matter), 1.7 is in work |
| ESP-IDF | v5.5.7 | Version 1.6.0 of ESP-Matter recommended v5.5.5, its 1.7 branch v6.0.2. Version 1.6.1 builds with v5.5.7 for the ESP32-C6 |

Applications take ESP-Matter as a managed component, declared in their `idf_component.yml`. That avoids a checkout of the whole ESP-Matter repository.

Espressif supports Linux and macOS, and Windows [only through WSL2](https://docs.espressif.com/projects/esp-matter/en/latest/esp32c6/developing.html).

## Applications

One folder per device in `apps`, named as in [devices](../devices/README.md). The first is the `light`, from Espressif's example, to prove the chain as on Nordic.
