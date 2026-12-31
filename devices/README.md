# Devices

## Like a device from a shop

- Paired with a QR or manual code over Bluetooth. No Thread credentials, node ids or server addresses are built in.
- Only standard Matter device types and clusters. No private clusters that a server would need to know.
- It describes itself: vendor and product id, product name, serial number, firmware version and, with a battery, its level.
- Each unit has its own pairing code, discriminator and serial number.
- Battery devices are sleepy end devices. Mains and USB devices are Thread routers.
- It keeps its pairing through a restart and a power cut. It goes back to the factory state after a factory reset with the button, or when its last server removes it.

Two differences from a certified product remain:

- It carries test certificates, so the controller must allow uncertified devices.
- It is updated over USB and not over Thread. The nRF52840 dongle has no room for that. The ESP32-C6 has, but it is not built in yet.

## Light and button

Both run on a bare nRF52840 dongle and on a bare ESP32-C6 mini board, and behave the same. [What the LEDs and the button do](../README.md) is on the first page.

| | `light` | `button` |
| --- | --- | --- |
| Matter device type | On/Off Light | Generic Switch |
| Tells the server | On or off, also after a press on the board | Single, double, triple and long press |
| Takes from the server | On, off, toggle | Nothing |
| After a power cut | Comes back as it was | |
| Identify | Colour LED blinks red | Colour LED blinks red |

Each board has one usable button, so it does everything. The time decides:

| Press | Effect |
| --- | --- |
| Short | Light: toggles. Button: a press. On a device that is not paired, it also opens pairing again for an hour |
| Again within 0.4 s | Button: double or triple press |
| Longer than 0.6 s | Button: long press |
| 5 s | All LEDs blink fast, as a warning. Releasing now cancels |
| 10 s | Factory reset. The pairing is gone, the pairing code stays the same |

A long hold for the factory reset is also reported as a long press, because it is one until the 5 s are over.

The light on the dongle has no Scenes cluster, although Matter requires it for this device type. Nordic's own light sample leaves it out too. On the ESP32-C6 the light has it, because Espressif's SDK adds it.

## List

Names are the folder names in `nrf/apps` and `esp/apps`.

| Device | Matter device type | Thread role | nRF | ESP |
| --- | --- | --- | --- | --- |
| `light` | On/Off Light | Router | Builds, not flashed yet | Builds, not flashed yet |
| `button` | Generic Switch | Router | Builds, not flashed yet | Builds, not flashed yet |
| `contact-sensor` | Contact Sensor | Sleepy end device | Planned | Later |
| `climate-sensor` | Temperature Sensor and Humidity Sensor | Sleepy end device | Planned | Later |
| `plug` | On/Off Plug-in Unit | Router | Planned | Later |

These boards have no sensors. Until some are connected, its sensor values are simulated, and the product name says so.
