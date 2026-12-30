# Light and button: where to continue

Stopped on 2026-12-30, because omni was switched off. Delete this page when the work is done.

Done: button logic with tests ([tests/run.sh](tests/run.sh)), and both devices build with [build.sh](build.sh) (`light` 743,680 bytes, `button` 738,980 bytes, of 876,544). Nothing has been flashed.

Open:

- `tools/unit.py`, named in the comments of `common/`, does not exist yet. Without it the firmware has no factory data and cannot be paired. It has to:
  - run `scripts/tools/nrfconnect/generate_nrfconnect_chip_factory_data.py` of the Matter SDK with a random passcode, a discriminator whose upper 4 bits no other unit uses, and a serial number. The partition is at `0xd7000`, 4 KB
  - use the test certificates `FFF1-8010` (light) and `FFF1-8011` (button) from `credentials/development/attestation`
  - merge the result with `zephyr.hex` and check that the image stays between `0x1000` and `0xd8000`
  - keep the data of each unit outside of git
- Package with `nrfutil nrf5sdk-tools` on Windows, perhaps with a small script that also flashes.
- Describe both devices in [devices](../devices/README.md) and this folder: the LEDs, the factory reset (hold 10 s, blinking starts after 5 s, release cancels), and that the Scenes cluster is missing, as in Nordic's sample.
- `build-light-example.sh` can use `sdk-env.sh`.
