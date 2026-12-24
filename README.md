# Boron OS

Private OpenComputers project with two programs:

- `central.lua`: Boron Central OS, the admin-protected control computer.
- `display.lua`: Boron Display OS, the receiver for attached screens.
- `audio_probe.lua`: component/API inspector for the audio hardware.

This project only broadcasts and displays warning messages and countdowns. It has no explosion, weapon, or destructive-control functions.

## Network requirements

Each computer needs a compatible OpenComputers modem. Boron Central broadcasts on port 28420. Display computers must be on the same reachable modem network.

## First setup

1. Copy `central.lua` to the central computer and `display.lua` to each display computer.
2. Both programs currently use the same Boron network key. Keep the repository private if you do not want that key to be public.
3. Run `lua central.lua` on the central computer. On first run, create an admin password, then sign in.
4. Run `lua display.lua` on each display computer.

The initial version stores the admin password locally in `/etc/boron-admin.cfg`. This is a simple local password check, not encrypted storage. The network key is a basic message filter, not strong cryptographic authentication.

## Audio status

The target version is OpenComputers Rebooted v1.9.4-5. Its release notes do not include the new v1.9.5 tape/DFPWM audio system. Boron now searches components by audio/sound/speaker type names and by common playback-control method sets, including start/pause/resume.

Actual playback is not enabled yet: the exact component method signatures and supported file format must be confirmed on the in-game hardware first. Run `lua audio_probe.lua` on a display computer and inspect its output. The probe only reads component method names and documentation; it does not start playback. Do not assume an OGG file can be played directly by the component.

## Countdown and screens

The default countdown is 396.867 seconds, matching the duration previously supplied for `ESDSOC.ogg`; verify this duration against the actual audio file before relying on it. Display computers render the same warning and countdown on attached screens. The code has not yet been validated in-game.
