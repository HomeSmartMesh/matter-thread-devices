# SDKs

What is installed for this repository, where, and how to repeat it.

## Where SDKs go

Rule of the owner, 2026-12-30: **SDKs are in Linux, Windows only flashes.** On a Windows computer Linux is Ubuntu under WSL2. A Linux computer uses the same folders and scripts.

| What | Where |
| --- | --- |
| SDKs and compilers | `~/sdk/<vendor>` in Linux, never in a repository |
| Builds | `~/build`, on the Linux file system. Builds below `/mnt/c` are slow |
| Flashing tools | `C:\Projects\sdk\<vendor>` on Windows, no compilers there |

Why Linux: ESP-Matter is supported on Windows only through WSL2, and the Matter SDK contains symbolic links that Git on Windows does not create. Windows Smart App Control also blocks Nordic's compiler, and it can stay on this way.

Which version is on which computer and how much space it takes is in `SDKS.md` in the Google Drive projects folder. The inventory of [electro-context](https://github.com/VectorMind/electro-context) writes it, from the `sdk.json` in each vendor folder.

## Install

The scripts need `git`, `curl` and, for Espressif, `uv`. They need no root, and running them again continues where they stopped.

```
bash sdk/install-nordic.sh
bash sdk/install-espressif.sh
```

| SDK | Version | Folder | Tested on omni, 2026-12-30 |
| --- | --- | --- | --- |
| nRF Connect SDK with the Matter add-on | v3.4.0 with v1.0.1 | `~/sdk/nordic` | The Matter SDK's lighting example builds for the nRF52840 dongle |
| ESP-IDF, all chips | v5.5.7 | `~/sdk/espressif` | `hello_world` and Espressif's Matter light over Thread build for the ESP32-C6 |
| ESP-Matter | 1.6 | None. Each project fetches it as a component | Built as part of the Matter light. Component and build take about 1.5 GB per project |

To change a version, edit it at the top of the script, run it, and delete the old folder when nothing needs it.

## Build with Nordic

```
bash nrf/build-light-example.sh
```

This builds the lighting example of the Matter SDK for the dongle, into `~/build/light`. The script shows how to start a build with the shared SDK. It also leaves the Matter add-on out of the build, because the example brings its own Matter module and the two clash. The build takes about 600 MB.

The image for flashing is `~/build/light/nrfconnect/zephyr/zephyr.hex`. It starts at `0x1000` and ends below the settings at `0xdc000` and the dongle's bootloader at `0xe0000`.

## Build with ESP-IDF

```
. ~/sdk/espressif/activate.sh
idf.py set-target esp32c6 build
```

For Matter add `espressif/esp_matter` to the project's `main/idf_component.yml`. Espressif's [managed_component_light](https://github.com/espressif/esp-matter/tree/release/v1.6.1/examples/managed_component_light) is the example that does this. For Thread on the ESP32-C6 it needs `-DSDKCONFIG_DEFAULTS="sdkconfig.defaults;sdkconfig.defaults.c6_thread"`.

PlatformIO projects keep their own tools in the user folder of Windows and are not affected.

## Flash from Windows

The tools below run on omni, and the first step for the dongle was tried with the image above. **No device has been flashed yet**, so the rest is the plan from the vendors' documentation. Windows reads the files of Ubuntu at `\\wsl.localhost\Ubuntu\home\<user>\build`.

### nRF52840 dongle

Tool: `C:\Projects\sdk\nordic\nrfutil\nrfutil.exe`, with its data in `nrfutil\home`.

1. Package the image. `--hw-version 52` and `--sd-req 0x00` belong to the dongle.

   ```
   set NRFUTIL_HOME=C:\Projects\sdk\nordic\nrfutil\home
   nrfutil nrf5sdk-tools pkg generate --hw-version 52 --sd-req 0x00 --application zephyr.hex --application-version 1 light.zip
   ```

2. Press the reset button, on the side away from the USB plug. The red LED fades in and out.
3. Flash it, with the port that Windows shows in the device manager:

   ```
   nrfutil nrf5sdk-tools dfu usb-serial -pkg light.zip -p COM5
   ```

[Source: Zephyr's page of the dongle](https://docs.zephyrproject.org/latest/boards/nordic/nrf52840dongle/doc/index.html).

### ESP32

Tool: `C:\Projects\sdk\espressif\esptool\esptool.exe` v5.7.0. In the `build` folder of the project, which holds the list of images in `flash_args`:

```
esptool --chip esp32c6 -p COM5 -b 460800 write-flash "@flash_args"
```
