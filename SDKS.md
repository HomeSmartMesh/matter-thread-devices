# SDKs

What is installed for this repository, where, and how to repeat it. State of 2026-12-30.

## Where SDKs go

On every Windows computer SDKs are in `C:\Projects\sdk\<vendor>`, never in a repository and never in the vendor's default folder. Look there before installing one. The same rule for all projects is in [electro-context](https://github.com/VectorMind/electro-context).

| SDK | Version | Folder | State on omni |
| --- | --- | --- | --- |
| ESP-IDF | v5.5.7, all chips | `C:\Projects\sdk\espressif` | Works. `hello_world` built for ESP32-C6 on 2026-12-30, not flashed |
| nRF Connect SDK with Matter add-on | v3.4.0 with add-on v1.0.1 | `C:\Projects\sdk\nordic` | **Does not build on omni**, see [below](#windows-blocks-the-nordic-compiler) |
| ESP-Matter | | | Not installed. Espressif supports it on Windows only through WSL2 |

Two settings of Windows and Git:

- Git needs `git config --global core.longpaths true`. No other Git version is needed. Without it the Matter add-on fails with `Filename too long`.
- Windows needs `LongPathsEnabled`, which is on in omni.

## ESP-IDF

| Folder in `C:\Projects\sdk\espressif` | Content |
| --- | --- |
| `v5.5.7\esp-idf` | ESP-IDF itself |
| `tools` | Compilers, Python environment and the list of versions, `eim_idf.json`. `IDF_TOOLS_PATH` points here |
| `eim` | Espressif's installer and `eim_config.toml`, which repeats this installation |
| `Microsoft.v5.5.7_profile.bat`, `Microsoft.v5.5.7.PowerShell_profile.ps1` | Activate ESP-IDF in a terminal |

To build, open PowerShell or the command prompt. **Git Bash does not work**, ESP-IDF refuses it.

```
. C:\Projects\sdk\espressif\Microsoft.v5.5.7.PowerShell_profile.ps1
idf.py set-target esp32c6 build
```

To install it on another computer, take the command line version of the [ESP-IDF Installation Manager](https://github.com/espressif/idf-im-ui/releases), save it as `C:\Projects\sdk\espressif\eim\eim.exe`, and run:

```
eim.exe install -p C:\Projects\sdk\espressif -i v5.5.7 -t all -n true --tool-install-folder-name C:\Projects\sdk\espressif\tools --tool-download-folder-name C:\Projects\sdk\espressif\dist --esp-idf-json-path C:\Projects\sdk\espressif\tools --activation-script-path-override C:\Projects\sdk\espressif --create-bat-activation-script true --cleanup true
```

- Without `--esp-idf-json-path` the installer writes to `C:\Espressif\tools`. Pass it to its other commands too, such as `eim list`.
- The VS Code extension finds it through `idf.eimIdfJsonPath`, the full path of `eim_idf.json`.
- PlatformIO projects have their own tools in the user folder and do not use this installation.

## nRF Connect SDK

| Folder in `C:\Projects\sdk\nordic` | Content |
| --- | --- |
| `ncs-matter-v1.0.1` | West workspace: SDK, Zephyr and the Matter SDK in `modules/lib/matter` |
| `toolchains` | Compiler and tools of SDK v3.4.0 |
| `nrfutil` | Nordic's command line tool. Its own data is in `nrfutil\home`, set by `NRFUTIL_HOME` |

It was installed with:

```
set NRFUTIL_HOME=C:\Projects\sdk\nordic\nrfutil\home
nrfutil install sdk-manager device nrf5sdk-tools
nrfutil sdk-manager config install-dir set C:\Projects\sdk\nordic
nrfutil sdk-manager toolchain install --ncs-version v3.4.0
git clone -b v1.0.1 https://github.com/nrfconnect/ncs-matter.git ncs-matter-v1.0.1/ncs-matter
cd ncs-matter-v1.0.1
west init -l ncs-matter
west update --narrow -o=--depth=1
```

### Windows blocks the Nordic compiler

Smart App Control of Windows 11 is on in omni. It refuses to run `arm-zephyr-eabi-g++.exe` and `ld.bfd.exe` of the toolchain, while the C compiler runs. CMake then only reports that the toolchain cannot build a dummy C file. The reason is in the event log `Microsoft-Windows-CodeIntegrity/Operational`, event 3077. ESP-IDF is not affected.

The Nordic SDK stays on Windows. Its owner intends to turn Smart App Control off, in Windows Security under App & browser control. Until then no Nordic firmware can be built on omni. An agent leaves that setting alone.

### Links in the Matter SDK

The Matter SDK contains symbolic links, which Git on Windows checks out as text files. An example then fails with `is not a valid zephyr module`. Before building the lighting example, replace that text file by a directory junction, which needs no special rights:

```
cd C:\Projects\sdk\nordic\ncs-matter-v1.0.1\modules\lib\matter
del examples\lighting-app\nrfconnect\third_party\connectedhomeip
mklink /J examples\lighting-app\nrfconnect\third_party\connectedhomeip .
```

Remove it after the build with `rmdir` and the same path, which deletes only the link. It points to its own parent, so a program that follows it while reading the SDK folder never ends. Linux does not have this problem.
