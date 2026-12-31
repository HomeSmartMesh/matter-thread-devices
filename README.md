# matter-thread-devices

Two small smart home devices, a light and a button. Each is made from one ready board, with nothing to solder. They speak Matter over Thread, like devices from a shop.

Two boards can be used, and both do the same:

- the [Nordic nRF52840 USB dongle](https://www.nordicsemi.com/Products/Development-hardware/nRF52840-Dongle)
- the ESP32-C6 mini board with USB-C, two buttons and a colour LED, sold under many names

## The light

![A dongle. The colour LED near the USB plug is the lamp, the round button switches it, the green LED shows the connection](doc/img/light.svg)

![An ESP32-C6 mini board. The colour LED is the lamp, the BOOT button switches it, the small blue LED next to the USB plug shows the connection](doc/img/c6-light.svg)

Switch it from your smart home, or with the button on the board.

## The button

![A dongle. The round button is the push button, the colour LED is blue while it is pressed, the green LED shows the connection](doc/img/button.svg)

![An ESP32-C6 mini board. BOOT is the push button, the colour LED is blue while it is pressed, the small blue LED shows the connection](doc/img/c6-button.svg)

Each press is sent to your smart home. What happens then is decided there, for example that it switches the light.

## Flash it from Windows

1. Plug the board in. An ESP32-C6 is ready at once. On a dongle push **RESET** first, until the LED fades in and out in red:

   ![Push the RESET button towards the USB plug. The colour LED then fades in and out in red](doc/img/flash.svg)

2. Open PowerShell in the folder of this repository and start one of these:

   ```
   .\flash light
   .\flash button
   ```

3. The status LED blinks once a second, green on the dongle and blue on the ESP32-C6. The device waits to be paired.

The command sees which board is plugged in, and refuses one with another chip. It remembers which board is which. Flashing the same one again keeps its code, and it asks before one takes the place of another.

[A new board, updates and problems](doc/flash.md)

## Pair it

Give the code from the device's label to your Matter server. The status LED then stays on.

Each device has its own code. [Who makes the codes, and where they are kept](doc/codes.md)

**Start again:** hold the button for 10 seconds, the round one on the dongle or BOOT on the ESP32-C6. All LEDs blink fast after 5 seconds, and letting go then cancels. The code stays the same.

## State on 2026-12-31

Both devices build for both boards. **Nothing has been tried on real hardware yet.** The pins of the ESP32-C6 come from the schematic of the [common board](esp/README.md#the-board), so another maker's board could differ.

## More

| Page | Content |
| --- | --- |
| [doc/flash.md](doc/flash.md) | Prepare, flash and update a board |
| [doc/codes.md](doc/codes.md) | Pairing codes, QR codes and labels |
| [devices](devices/README.md) | What each device does exactly, and which come next |
| [nrf](nrf/README.md) | Firmware for Nordic chips: build, memory, limits |
| [esp](esp/README.md) | Firmware for the ESP32-C6: board, build, memory, limits |
| [SDKS.md](SDKS.md) | The development kits and where they are installed |

The server side, from Matter to MQTT, is in [home-automation](https://github.com/HomeSmartMesh/home-automation). The firmware does not depend on it, any Matter server can pair these devices. The overall plan is in [electro-context](https://github.com/VectorMind/electro-context).

## License

[MIT](LICENSE). Files taken from the Nordic, Matter or Espressif SDKs keep their own license and its header.
