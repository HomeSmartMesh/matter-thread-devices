# Nordic nRF

Versions looked up on 2026-12-30. Nothing here has been built yet.

| Part | Version | Note |
| --- | --- | --- |
| [Matter add-on](https://github.com/nrfconnect/ncs-matter) | v1.0.1 | Pinned in [west.yml](west.yml) |
| nRF Connect SDK | v3.4.0 | Selected by the add-on |

## Workspace

`west.yml` makes this repository a west workspace. The SDK is several gigabytes and lands in the parent folder of the repository, so clone the repository into a folder of its own for building, such as `matter-ws/matter-thread-devices`:

```
west init -l --mf nrf/west.yml matter-thread-devices
west update
```

On Windows, allow long paths first with `git config --global core.longpaths true`. Without it, the checkout of the Matter add-on fails with `Filename too long`, seen on 2026-12-30.

Tested on 2026-12-30 with west 1.5.0: the workspace starts and the add-on is fetched and leads to SDK v3.4.0. The full download has not been run.

## First image

The lighting example of the Matter SDK, unchanged, on an nRF52840 dongle. It proves radio, pairing and server before any code of our own. In `modules/lib/matter/examples/lighting-app/nrfconnect` of the workspace:

```
west build -b nrf52840dongle/nrf52840 --sysbuild
```

The dongle has no debugger, so it is flashed over USB through its bootloader. See the [Zephyr page of the dongle](https://docs.zephyrproject.org/latest/boards/nordic/nrf52840dongle/doc/index.html).

## Limits of the dongle

- The Matter SDK supports it in its example. The add-on's template sample does not list it, so our own applications need a board configuration. The [one of the lighting example](https://github.com/nrfconnect/sdk-connectedhomeip/blob/ncs-matter-v1.0.1/examples/lighting-app/nrfconnect/boards/nrf52840dongle_nrf52840.conf) is the model.
- That configuration switches off factory data. All dongles with the example then probably share the SDK's test pairing code, so pair one at a time. Our own firmware needs a code per unit.
- It also switches off updates over Thread.
- One usable button, needed for the factory reset.

## Applications

One folder per device in `apps`, named as in [devices](../devices/README.md).
