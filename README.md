# Boron OS

Private OpenComputers project with two programs:

- central.lua: Boron Central OS, the admin-protected control computer.
- display.lua: Boron Display OS, the receiver for attached screens.

This project only broadcasts and displays warning messages and countdowns. It has no explosion, weapon, or destructive-control functions.

## Network requirements

Each computer needs a compatible OpenComputers modem. Boron Central broadcasts on port 28420. Display computers must be on the same reachable modem network.

## First setup

1. Copy central.lua to the central computer and display.lua to each display computer.
2. Both programs currently use the same Boron network key. Keep the repository private if you do not want that key to be public.
3. Run lua central.lua on the central computer. On first run, create an admin password, then sign in.
4. Run lua display.lua on each display computer.

The initial version stores the admin password locally in /etc/boron-admin.cfg. This is a simple local password check, not encrypted storage. Protect access to the central computer and its disk. The network key is a basic message filter, not strong cryptographic authentication.

## Countdown and audio

The default countdown is 396.867 seconds (6 minutes, 36.867 seconds), based on the duration supplied for ESDSOC.ogg. Both programs now scan the connected components at startup for an audio-capable component by its available methods (open/play/send), instead of storing a hardware UUID. Audio playback is not integrated yet: the OGG file still needs conversion and the exact streaming calls need an in-game test.

## Multiple screens

The display program searches for screens attached to the display computer and attempts to render the same view on each screen using its GPU. It also searches dynamically for the audio component. Hardware combinations vary and must be tested in-game.

## Compatibility

Written for OpenComputers / OpenComputers Rebooted Lua environments. This initial prototype has not yet been tested in-game.
