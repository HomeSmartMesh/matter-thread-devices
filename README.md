# matter-thread-devices

Two small smart home devices, each made from a [Nordic nRF52840 USB dongle](https://www.nordicsemi.com/Products/Development-hardware/nRF52840-Dongle). Nothing to solder, no other parts. They speak Matter over Thread, like devices from a shop.

## The light

![A dongle. The colour LED near the USB plug is the lamp, the round button switches it, the green LED shows the connection](doc/img/light.svg)

Switch it from your smart home, or with the button on the dongle.

## The button

![A dongle. The round button is the push button, the colour LED is blue while it is pressed, the green LED shows the connection](doc/img/button.svg)

Each press is sent to your smart home. What happens then is decided there, for example that it switches the light.

## Flash a dongle from Windows

![Push the RESET button towards the USB plug. The colour LED then fades in and out in red](doc/img/flash.svg)

1. Plug the dongle in and push **RESET**. The LED fades in and out in red.
2. Open PowerShell in the folder of this repository and start one of these:

   ```
   .\flash light
   .\flash button
   ```

3. The green LED blinks once a second. The dongle waits to be paired.

It remembers which dongle is which. Flashing the same one again keeps its code, and it asks before one takes the place of another.

[A new dongle, updates and problems](doc/flash.md)

## Pair it

Give the code from the dongle's label to your Matter server. The green LED then stays on.

Each dongle has its own code. [Who makes the codes, and where they are kept](doc/codes.md)

**Start again:** hold the round button for 10 seconds. All LEDs blink fast after 5 seconds, and letting go then cancels. The code stays the same.

## State on 2026-12-31

Both devices build and can be packaged for flashing. **They have not been tried on a real dongle yet.**

## More

| Page | Content |
| --- | --- |
| [doc/flash.md](doc/flash.md) | Prepare, flash and update a dongle |
| [doc/codes.md](doc/codes.md) | Pairing codes, QR codes and labels |
| [devices](devices/README.md) | What each device does exactly, and which come next |
| [nrf](nrf/README.md) | Firmware for Nordic chips: build, memory, limits |
| [esp](esp/README.md) | Firmware for Espressif chips, no boards yet |
| [SDKS.md](SDKS.md) | The development kits and where they are installed |

The server side, from Matter to MQTT, is in [home-automation](https://github.com/HomeSmartMesh/home-automation). The firmware does not depend on it, any Matter server can pair these devices. The overall plan is in [electro-context](https://github.com/VectorMind/electro-context).

## License

[MIT](LICENSE). Files taken from the Nordic, Matter or Espressif SDKs keep their own license and its header.
