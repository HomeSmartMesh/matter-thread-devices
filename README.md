# matter-thread-devices

Firmware for our own Matter over Thread devices, on Nordic nRF and Espressif ESP chips.

Each device behaves like one bought in a shop. Any Matter controller can pair it, and nothing in this repository knows which server is used. [What that means in detail](devices/README.md).

| Folder | Content |
| --- | --- |
| [devices](devices/README.md) | What each device does, independent of the chip. Both platforms follow it |
| [nrf](nrf/README.md) | Nordic: nRF Connect SDK with the Matter add-on. First hardware is the nRF52840 USB dongle |
| [esp](esp/README.md) | Espressif: ESP-IDF with ESP-Matter. No boards yet |

The two platforms share the device descriptions and no source code. Their SDKs have different build systems and different ways to define a Matter device.

## State on 2026-12-30

Structure only. No firmware has been built or flashed from here yet. The next step is the [first image on a dongle](nrf/README.md#first-image).

## Elsewhere

- The server side, from Matter to MQTT, is in [home-automation](https://github.com/HomeSmartMesh/home-automation).
- The overall plan is in [electro-context](https://github.com/VectorMind/electro-context).

## License

[MIT](LICENSE). Files taken from the Nordic, Matter or Espressif SDKs keep their own license and its header.
