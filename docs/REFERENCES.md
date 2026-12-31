# References

Read these before writing the matching part. They were read, not run, on 31 December 2026.

| Need | Where |
| --- | --- |
| Blood packages, C code and UI | `blood guide packages`, `blood guide ffi`, `blood guide ui`; https://github.com/anomalyco/blood/tree/dev/pkg/ui |
| Manifest that links TinyASR on Mac with Blood 0.0.28 | https://github.com/Vassity/voxblu `package.blood` |
| Calling TinyASR's C library | VoxBlu `native/voxblu_asr.c`, `src/engine/tinyasr.blood`, `scripts/build-tinyasr.sh` |
| Mac microphone in C | VoxBlu `native/voxblu_audio_mac.c` |
| Fn key, typing, secure fields, caret position, menu bar | https://github.com/leyscore/bloodtype `dictation/reach/mac.m` (key code 63 is Fn) |
| Mac app bundle and signing | Bloodtype `dictation/tools/mac-app.sh` |
| Overlay windows | Blood `pkg/ui/app/spec.blood`: `OverlayHud`, `FloatingPanel` |
| Tests without a window | Blood `ui.FakeShell`, in the `pkg/ui` README |
| Android view and host | Blood `pkg/ui/android/README.md` |
| Speech library, header and packs | https://github.com/dkaraush/tinyasr |
| Larger models in Blood | https://github.com/forktheseguys/blood-stt (targets Blood 0.0.23) |
| Google Play accessibility rules | https://support.google.com/googleplay/android-developer/answer/10964491 |

VoxBlu marks its Mac version as a CI build, not verified by hand, so treat its Mac code as a starting point.

## Published numbers to beat

Bloodtype reports 100 ms for 12 seconds of speech with TinyASR, 23 MB at rest, and a 4.4 MB app. These are its own figures.
