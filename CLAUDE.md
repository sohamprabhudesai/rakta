# Rakta

Rakta is a private dictation app. Hold Fn, speak, let go, and the words appear in the app you are using. Speech is recognised on the device with TinyASR. Mac first, then Android. It is written in Blood (https://blood-lang.org).

## Read first

1. `docs/PLAN.md`: stages, tasks and gates. Start at stage 0.
2. `docs/ARCHITECTURE.md`: layers, states and interfaces.
3. `docs/DESIGN.md`: how the app looks and behaves, with `design/screens/`.
4. `docs/REFERENCES.md`: source code worth reading before writing native code.

## Rules

- Blood is early pre-alpha and changes often. Pin `toolchain: "0.0.28"`. Do not write Blood from memory: run `blood guide`, `blood guide ui` and `blood guide ffi`, and read `pkg/ui` in the installed toolchain.
- Prove things on real hardware. A passing build is not a passing gate. Ask the owner to test anything that needs a microphone, a permission or a phone.
- Keep app logic in `core/`, free of system calls, with tests. Native code only talks to the system.
- Never lose words. Save the transcript before inserting it.
- Never type into, read or log password fields. Never log transcripts or audio.
- No network requests except model downloads, update checks and servers the user adds. Use the system's networking: Blood's own TLS is unaudited.
- Follow `design/tokens.json`. Do not add colours, sizes or shadows that are not there.
- Respect Reduce Motion everywhere.
- Copying from Bloodtype, blood-stt (Apache 2.0) or VoxBlu (MIT) is allowed if their notices are kept in `THIRD-PARTY.md`.

## Commands

Create these in task 0.1 and keep them working:

- `scripts/check.sh`: checks and tests everything
- `scripts/build-tinyasr.sh`: builds the speech library
- `scripts/get-models.sh`: downloads and verifies models
- `scripts/run-mac.sh`: builds the Mac app and runs it from the terminal
- `scripts/build-app.sh`: builds `build/Rakta.app`

## Decisions already made

- New app, not a fork of Bloodtype.
- Blood's official `ui` package, not Serum.
- TinyASR through its own C library, because it can favour the user's vocabulary and already runs on Android.
- Speech recognition runs in its own process on Mac.
- Dark theme only for 1.0.
- Android ships as a bubble first, on Android 14 and later.

## Ask the owner before

- Choosing a licence or making the repository public
- Changing the pinned Blood version
- Adding a dependency, an account or any telemetry
- Moving past a gate
