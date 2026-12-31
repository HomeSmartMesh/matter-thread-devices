# Flash a dongle

Firmware is built in Linux, which is Ubuntu under WSL on a Windows computer. Windows only flashes.

## A new dongle

1. In Ubuntu, in the folder of this repository. The first line is only needed once per firmware version:

   ```
   bash nrf/build.sh light
   bash nrf/unit.sh new light
   ```

   The second line gives the dongle a name such as `light-3f7a` and its own [pairing code](codes.md). For the other device write `button` instead of `light`.

2. In Windows, with the dongle plugged in and its LED fading in red:

   ```
   .\flash light
   ```

   A new dongle gets a light that no other dongle has. If several are free it asks which one, and `.\flash light-3f7a` names it directly. After that [the dongle is recognised](codes.md#which-dongle-is-which). The commands are the same in PowerShell and in the command prompt.

3. Print `label.svg` from the dongle's folder and stick it on, so that it is never mixed up.

## New firmware for a dongle

```
bash nrf/build.sh light
bash nrf/unit.sh update light-3f7a
```

Then flash it as above. The name and the code stay. The pairing should stay too, because flashing does not write to that part of the memory. This has not been tried.

A name belongs to one dongle. A second light needs its own `unit.sh new light`, or both would have the same code.

## Which dongle is this?

Plug it in and start `.\flash` alone. It lists the dongles that are plugged in with their names, and changes nothing.

## When it does not work

| What you see | What it is |
| --- | --- |
| `Found 0 dongles` | The dongle is not ready. Push RESET again, until the LED fades in red |
| `Found 2 dongles` | Two are ready. Unplug one, or name the port: `.\flash light -Port COM5` |
| The LED fades in red after plugging it in | No firmware on it, or RESET was pushed. Flash it, or unplug it and plug it in again |
| `Every light already belongs to another dongle` | This dongle is new. Make an identity for it with `unit.sh new light` |
| `This dongle is light-3f7a. Turn it into …?` | It was flashed as something else before. Only `yes` goes on |
| `nrfutil is missing` | Nordic's flashing tool is not installed, see [SDKS.md](../SDKS.md) |
| Not found while pairing | Pairing closes one hour after the dongle got power. Press the round button once, and it opens again |

Flashing never touches the dongle's USB bootloader, so RESET still works after a failed attempt and you can flash again.
