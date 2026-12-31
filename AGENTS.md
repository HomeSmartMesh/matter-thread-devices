# Working in this repository

- Device firmware only. Server, bridge and MQTT code belongs in [home-automation](https://github.com/HomeSmartMesh/home-automation).
- Read [devices/README.md](devices/README.md) before changing a device. Change the description there first, then the firmware on each platform that has it.
- Never add anything that only works with our own server, and never ask the server to treat our devices specially.
- Applications go in `nrf/apps/<device>` and `esp/apps/<device>`, with the same device name on both sides. What both use, without an SDK, is in `common`, `tools` and `tests`.
- SDKs and builds are in Linux, which is WSL on a Windows computer. Windows only flashes. Use the shared SDKs in [SDKS.md](SDKS.md). Do not install another copy, and update that page when one changes.
- Pin SDK versions. Record what was built, on which board and with which SDK version, and say when something is untested.
- SDK checkouts, build output, keys, Thread credentials and the pairing codes of real devices stay out of git.
- Documentation is Markdown, with relative paths.
- The repository is public. Files copied from an SDK keep their license header.
- Merge what an agent learns into this repository's own documentation and knowledge, in the same change. Do not keep it in separate memory files of an agent. They are hard to maintain, and other computers and agents do not see them.
