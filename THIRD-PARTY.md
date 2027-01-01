# Third-party work

Rakta builds on the projects below. Each keeps its own licence.

| What | Used for | Licence |
| --- | --- | --- |
| [Blood](https://github.com/anomalyco/blood) | Language, standard library and UI. The Android app also builds in its Android host and `BloodView` | MIT |
| [TinyASR](https://github.com/dkaraush/tinyasr) | Speech recognition library, built from source with `native/asr/phrases.patch`, which adds one function to its C interface | Apache 2.0 |
| [TinyASR models](https://huggingface.co/TelegramMessenger/TinyASR) | Speech models, downloaded and not stored here | Apache 2.0 |
| [Silero VAD](https://github.com/snakers4/silero-vad) | Finding speech in audio, downloaded and not stored here | MIT |
| [Anek](https://github.com/EkType/Anek) by Ek Type | The app's fonts, in `kit/fonts/` with their licence, `OFL.txt` | SIL Open Font License 1.1 |
| [Gradle wrapper](https://github.com/gradle/gradle) | Builds the Android app, in `android/gradlew` and `android/gradle/wrapper/` | Apache 2.0 |

`tests/fixtures/jfk.wav` is from John F. Kennedy's 1961 inaugural address, a work of the United States government in the public domain. The file comes from [whisper.cpp](https://github.com/ggml-org/whisper.cpp).
