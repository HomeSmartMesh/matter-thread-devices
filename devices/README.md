# Devices

## Like a device from a shop

- Paired with a QR or manual code over Bluetooth. No Thread credentials, node ids or server addresses are built in.
- Only standard Matter device types and clusters. No private clusters that a server would need to know.
- It describes itself: vendor and product id, product name, serial number, firmware version and, with a battery, its level.
- Each unit has its own pairing code, discriminator and serial number.
- Battery devices are sleepy end devices. Mains and USB devices are Thread routers.
- It keeps its pairing through a restart and a power cut. Only a factory reset with the button removes it.

Two differences from a certified product remain:

- It carries test certificates, so the controller must allow uncertified devices.
- The nRF52840 dongle has no external flash, so it is updated over USB and not over Thread.

## Planned

Names are the folder names in `nrf/apps` and `esp/apps`.

| Device | Matter device type | Thread role | nRF | ESP |
| --- | --- | --- | --- | --- |
| `light` | On/Off or Dimmable Light | Router | SDK example first | Later |
| `contact-sensor` | Contact Sensor | Sleepy end device | Planned | Later |
| `climate-sensor` | Temperature Sensor and Humidity Sensor | Sleepy end device | Planned | Later |
| `plug` | On/Off Plug-in Unit | Router | Planned | Later |

A dongle has no sensors. Until some are connected, its sensor values are simulated, and the product name says so.
