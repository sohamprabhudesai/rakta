# Android

A trial for issue #8: one bundled clip, transcribed on a physical phone and shown in a `BloodView`. It works on the one phone tried so far.

## Results

Galaxy S24 (SM-S921E), Android 17, English pack, 11 second clip, 1 January 2027. Every word was right in every completed run.

| | Time |
| --- | --- |
| Loading the model | 149 to 358 ms |
| Transcribing the whole clip, in the test program | 3.0 to 4.3 s |
| Transcribing the whole clip, in the app | 3.1 s in the one run read |
| Left to do after the last audio | 21 to 43 ms, across every choice of cores below |

- The audio was pushed as fast as it was accepted, not at the speed of speech. While someone speaks, most of the work is done before they stop. Dictation at real speed has not been measured.
- Using 1, 2, 3, 4 or 6 of the fast cores gave 2.9 to 4.7 s with no clear gain, so Rakta keeps to the fastest.
- The app used about 125 MB of memory after transcribing. It reopened after the home screen and started again four times without a crash.
- Not tried: rotation, TalkBack, a microphone, Hindi, `BloodView` inside a keyboard, and other phones.

## What you need

- Java 21, and the Android SDK in `~/Library/Android/sdk` or wherever `ANDROID_HOME` points
- SDK packages `platform-tools`, `platforms;android-36`, `build-tools;36.0.0` and `ndk;28.2.13676358`
- Rust from rustup with `rustup target add aarch64-linux-android`. Homebrew's Rust cannot build for Android, so the script uses the one in `~/.cargo/bin`. Set `RAKTA_CARGO` to use another
- A 64-bit ARM phone with Android 14 or later and USB debugging on

## Commands

| Command | Does |
| --- | --- |
| `scripts/probe-android.sh` | Builds TinyASR and a plain test program, runs it on the phone and prints the times |
| `scripts/build-android.sh` | Builds `build/Rakta.apk` |
| `scripts/run-android.sh` | Builds the app, installs it and opens it |

The app opens on the bubble trial from [ANDROID-BUBBLE.md](ANDROID-BUBBLE.md). `scripts/run-android.sh` opens the clip page instead.

## Parts

| Folder | What it is |
| --- | --- |
| `android/clip/` | Reads the clip and transcribes it. Tested on the Mac too |
| `android/probe/` | The plain test program |
| `android/native/` | The Blood library behind `BloodView`, and its bridge to Kotlin |
| `android/app/` | The Kotlin Activity and the Gradle project |

Kotlin unpacks the model and the clip into the app's private folder, because TinyASR opens files by path. It calls Blood on a thread of its own and posts the result to the view. The app asks for no permissions, and neither program logs the words. The test program only says whether they match.

## Blood 0.0.28 on Android

- It builds programs and shared libraries for `android-arm64`, not static libraries, so Blood and the C host are linked into one `librakta.so`.
- It reads only the `common` part of `ffi` in `package.blood`. `macos` and `linux` are ignored, so the Android packages name TinyASR themselves.
- Native paths cannot leave a package. `scripts/build-android.sh` copies Blood's Android host and Java files from the commit in `package.lock` into `build/` folders, which git ignores.
- `native/asr/rk_cores.c` counts the fast cores. On Android it also keeps the calling thread on them, as TinyASR's header advises.

## If Gradle cannot be downloaded

The Gradle wrapper tries only the first address of a server. If it times out, download the file named in `android/gradle/wrapper/gradle-wrapper.properties` with `curl` into the folder the wrapper made under `~/.gradle/wrapper/dists/`, then run the script again. The wrapper checks its SHA-256.
