# Flash a board

Firmware is built in Linux, which is Ubuntu under WSL on a Windows computer. Windows only flashes.

## A new board

1. In Ubuntu, in the folder of this repository. The first line is only needed once per firmware version:

   ```
   bash nrf/build.sh light
   bash nrf/unit.sh new light
   ```

   These are for the dongle. For an ESP32-C6 use `esp/build.sh` and `esp/unit.sh`.

   The second line gives the device a name such as `light-3f7a`, or `light-c6-3f7a` for an ESP32-C6, and its own [pairing code](codes.md). For the other device write `button` instead of `light`.

2. In Windows, with the board plugged in. The LED of a dongle has to fade in red:

   ```
   .\flash light
   ```

   A new board gets a light that no other board has. If several are free it asks which one, and `.\flash light-3f7a` names it directly. After that [the board is recognised](codes.md#which-board-is-which). The commands are the same in PowerShell and in the command prompt.

3. Print `label.svg` from the device's folder and stick it on, so that it is never mixed up.

## New firmware for a device

```
bash nrf/build.sh light
bash nrf/unit.sh update light-3f7a
```

The same with `esp/` for an ESP32-C6.

Then flash it as above. The name and the code stay. The pairing should stay too, because flashing does not write to that part of the memory. This has not been tried.

A name belongs to one board. A second light needs its own `unit.sh new light`, or both would have the same code.

## Which board is this?

Plug it in and start `.\flash` alone. It lists the boards that are plugged in with their names, and changes nothing.

## When it does not work

| What you see | What it is |
| --- | --- |
| `Found no board` | A dongle is not ready. Push RESET again, until the LED fades in red. An ESP32-C6 shows up when its cable also carries data |
| `Found 2 boards` | Two are ready. Unplug one, or name the port: `.\flash light -Port COM5` |
| `This board is not an ESP32-C6` | The seller sent another chip, or it is one of your other boards. Nothing was changed on it |
| `The board does not answer` | ESP32-C6: hold BOOT while you plug it in, and flash again |
| The ESP32-C6 is flashed and all LEDs stay dark | Press RST once, or unplug it and plug it in again |
| The ESP32-C6 blinks, but the colour LED or the button does nothing | The board of this maker may use other pins, see [esp](../esp/README.md#the-board) |
| The LED of a dongle fades in red after plugging it in | No firmware on it, or RESET was pushed. Flash it, or unplug it and plug it in again |
| `Every light already belongs to another board` | This board is new. Make an identity for it with `unit.sh new light` |
| `This board is light-3f7a. Turn it into …?` | It was flashed as something else before. Only `yes` goes on |
| `nrfutil is missing` or `esptool is missing` | The flashing tool is not installed, see [SDKS.md](../SDKS.md) |
| Not found while pairing | Pairing closes one hour after the device got power. Press its button once, and it opens again |

A failed attempt does not break a board. Flashing never touches the dongle's USB bootloader, and the one of the ESP32-C6 cannot be overwritten, so you can always flash again.
