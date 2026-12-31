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
| ESP-IDF, all chips | v5.5.7 | `~/sdk/espressif` | [Our devices](esp/README.md) build for the ESP32-C6 |
| ESP-Matter | 1.6 | None. Each project fetches it as a component | Built as part of our devices. Component and build take about 1.5 GB per project |

To change a version, edit it at the top of the script, run it, and delete the old folder when nothing needs it.

## Build with Nordic

```
bash nrf/build.sh light
```

This builds one of [our devices](nrf/README.md) into `~/build/nrf-light`, about 600 MB. `nrf/build-light-example.sh` builds the unchanged lighting example of the Matter SDK into `~/build/light-example`.

## Build with ESP-IDF

```
bash esp/build.sh light
```

This builds one of [our devices](esp/README.md) into `~/build/esp-light`.

Other projects:

```
. ~/sdk/espressif/activate.sh
idf.py set-target esp32c6 build
```

For Matter add `espressif/esp_matter` to the project's `main/idf_component.yml`. Espressif's [managed_component_light](https://github.com/espressif/esp-matter/tree/release/v1.6.1/examples/managed_component_light) is the example that does this. For Thread on the ESP32-C6 it needs `-DSDKCONFIG_DEFAULTS="sdkconfig.defaults;sdkconfig.defaults.c6_thread"`.

PlatformIO projects keep their own tools in the user folder of Windows and are not affected.

## Flash from Windows

### nRF52840 dongle

[How to flash a dongle](doc/flash.md). It uses `C:\Projects\sdk\nordic\nrfutil\nrfutil.exe`, with its data in `nrfutil\home`. **No device has been flashed yet**, only the packaging was tried.

### ESP32

[How to flash a board](doc/flash.md) with one of our devices. For another project, Windows reads the files of Ubuntu at `\\wsl.localhost\Ubuntu\home\<user>\build`. Tool: `C:\Projects\sdk\espressif\esptool\esptool.exe` v5.7.0. In the `build` folder of the project, which holds the list of images in `flash_args`:

```
esptool --chip esp32c6 -p COM5 -b 460800 write-flash "@flash_args"
```
