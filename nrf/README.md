# Nordic nRF

Versions looked up on 2026-12-30. The lighting example builds, and has not been flashed.

| Part | Version | Note |
| --- | --- | --- |
| [Matter add-on](https://github.com/nrfconnect/ncs-matter) | v1.0.1 | Pinned in [west.yml](west.yml) |
| nRF Connect SDK | v3.4.0 | Selected by the add-on |

## Workspace

Use the shared installation described in [SDKS.md](../SDKS.md#install), not a copy per project.

[west.yml](west.yml) pins the same versions, for a computer or build server without it. It makes the repository a west workspace, with the SDK in the parent folder of the repository:

```
west init -l --mf nrf/west.yml matter-thread-devices
west update
```

## First image

The lighting example of the Matter SDK, unchanged, on an nRF52840 dongle. It proves radio, pairing and server before any code of our own. [build-light-example.sh](build-light-example.sh) builds it.

The dongle has no debugger, so it is [flashed over USB from Windows](../SDKS.md#nrf52840-dongle), through its bootloader.

## Limits of the dongle

- The Matter SDK supports it in its example. The add-on's template sample does not list it, so our own applications need a board configuration. The [one of the lighting example](https://github.com/nrfconnect/sdk-connectedhomeip/blob/ncs-matter-v1.0.1/examples/lighting-app/nrfconnect/boards/nrf52840dongle_nrf52840.conf) is the model.
- That configuration switches off factory data. All dongles with the example then probably share the SDK's test pairing code, so pair one at a time. Our own firmware needs a code per unit.
- It also switches off updates over Thread.
- One usable button, needed for the factory reset.

## Applications

One folder per device in `apps`, named as in [devices](../devices/README.md).
