# Rakta development plan

Work through the stages in order. Do not start a stage until the gate before it has passed on real hardware. Tick a task only when its "Done when" is true.

## Stage 0: Prove it

The riskiest parts, as plain as possible, on real devices.

- [x] **0.1** Create the project: `workspace.blood`, `package.blood` pinned to `toolchain: "0.0.28"`, and `scripts/check.sh` that runs `blood check` and `blood test`.
  - Done when: `scripts/check.sh` passes on an empty app.
- [x] **0.2** Script the TinyASR build for macOS arm64 at commit `c2e03f26442ab2e4b9e14c3919a85eede2f86d84` with `cargo build --release --features c-api`. Wrap it in `native/asr/rk_asr.c`.
  - Done when: A Blood test transcribes a known WAV file.
- [x] **0.3** Script the download of the `en-ru-uk` pack and `silero_vad` from Hugging Face. Record a SHA-256 for each file and refuse a mismatch.
  - Done when: A corrupted file is rejected with a clear message.
- [x] **0.4** Capture the microphone as 16 kHz mono float samples, and expose a level value for the line.
  - Done when: A recorded clip plays back cleanly; the level follows speech.
- [x] **0.5** Detect Fn down and up anywhere with an event tap. Ask for Accessibility permission.
  - Done when: Hold and release are reported while another app is in front.
- [x] **0.6** Insert text into the app in front.
  - Done when: Works in Notes, Chrome and Terminal.
- [x] **0.7** Show a plain red pill in an `OverlayHud` window.
  - Done when: It appears without taking focus from the app in front.
- [x] **0.8** Android spike: one Activity with `BloodView`, plus TinyASR built for `aarch64-linux-android`.
  - Done when: A bundled clip is transcribed on a physical phone.
- [ ] **0.9** Record 100 test clips and score TinyASR on them: Indian English, Hindi and mixed Hindi-English, quiet and noisy.
  - Done when: A table of word error rate by language in `docs/speech-test.md`.

**Gate:** Hold Fn, speak, release, and the words appear in another Mac app. A clip is transcribed on a real Android phone. Both use the same pinned Blood version.

## Stage 1: Core loop

Dictation that never loses a word.

- [ ] **1.1** Write the dictation state machine in pure Blood, with no system calls. Test every transition in `docs/ARCHITECTURE.md`.
  - Done when: All transitions covered by tests.
- [ ] **1.2** Move speech recognition to its own process. Restart it if it crashes; unload it after 90 seconds idle.
  - Done when: Killing it mid-dictation shows a problem, and the next dictation works.
- [ ] **1.3** Show live words: settled words in white, changing words dimmed. Run the full-context pass on release.
  - Done when: The final text replaces the live text without a flicker.
- [ ] **1.4** Build the line from `design/artery-line.json`: six states, a voice-driven swell, flowing cells and a quick close on release.
  - Done when: Matches the line states screen at 60 frames a second; it never delays the text; Reduce Motion shows still cells.
- [ ] **1.5** Build the insertion chain: Accessibility, then paste with the clipboard restored, then keep the text with a Copy button.
  - Done when: Refuses password fields; the clipboard is unchanged afterwards.
- [ ] **1.6** Save the transcript to history before trying to insert it.
  - Done when: A forced quit during insertion loses nothing.
- [ ] **1.7** Add tap to lock, Undo for four seconds, and cancel when another key is pressed with Fn.
  - Done when: Fn shortcuts such as Fn + arrow never start a dictation.
- [ ] **1.8** Handle sleep, unplugged microphones, revoked permissions and a full disk.
  - Done when: Each one shows a problem with a fix.

**Gate:** 100 dictations across 10 apps with no lost transcript.

## Stage 2: Daily use

The full window, so it can replace your current tool.

- [ ] **2.1** Turn `design/tokens.json` into a theme, and build the shared controls. Bundle the Anek fonts.
  - Done when: Hindi and Odia text renders correctly. Test this first: it is unproven in Blood.
- [ ] **2.2** Home: searchable history, voiceprint, copy, delete, and an off switch.
  - Done when: Finds a phrase among 10,000 entries without lag.
- [ ] **2.3** Words: dictionary and snippets. Pass dictionary terms to TinyASR as context, then correct what is left.
  - Done when: Names in the dictionary are right more often than without it, measured on the test clips.
- [ ] **2.4** Models: download, switch, delete, with progress and resume.
  - Done when: Losing the network mid-download recovers.
- [ ] **2.5** Settings: trigger key, live words, filler words, sound, open at login, history.
  - Done when: Every switch takes effect without a restart.
- [ ] **2.6** First run: language, permissions, the “Do Nothing” setting for the 🌐 key, first sentence.
  - Done when: A new user dictates a sentence without help.
- [ ] **2.7** Menu bar icon and the folding-artery launch animation.
  - Done when: The icon is legible on light and dark menu bars.
- [ ] **2.8** Marathi and Telugu: choose either, with Telugu's pack downloaded on demand.
  - Done when: A Marathi speaker and a Telugu speaker have each dictated for a day and are happy with it.

**Gate:** You use Rakta as your only dictation tool for a week.

## Stage 3: Mac 1.0

Ready for other people.

- [ ] **3.1** AI cleanup through an OpenAI-compatible chat address, such as a local Ollama. Off by default, with a two-second limit.
  - Done when: If it is slow or fails, the plain transcript is inserted.
- [ ] **3.2** Your own speech server through `/v1/audio/transcriptions`, with keys in the Keychain.
  - Done when: Test connection explains each kind of failure.
- [ ] **3.3** Accessibility pass: full keyboard use, VoiceOver labels, contrast, Reduce Motion.
  - Done when: Every task can be done without a mouse.
- [ ] **3.4** App bundle, icons, signing, notarisation, and a signed update check.
  - Done when: Opens without warnings on a Mac that has never run it.
- [ ] **3.5** Licences screen for TinyASR, Silero, Blood, Anek and any borrowed code.
  - Done when: Every bundled part is listed.
- [ ] **3.6** Trademark check on the name and logo.
  - Done when: A decision is written down.

**Gate:** A clean install works on a Mac that has never run it, within the speed targets.

## Stage 4: Android 1.0

The same core, as a bubble over any app. [ANDROID-BUBBLE.md](ANDROID-BUBBLE.md) has the design and the order of work. It needs Android 14.

- [ ] **4.1** The floating bubble. It starts with a trial on the owner's phone, which may run before the stage 3 gate. If the microphone fails, or inserting fails in two of the three apps, 5.5 comes first instead.
  - Done when: Works in WhatsApp, Gmail and Chrome.
- [ ] **4.2** Microphone, model downloads and storage in Kotlin; logic from the shared Blood core.
  - Done when: The shared tests pass on the device.
- [ ] **4.3** Home, Words, Models and Settings for the phone.
  - Done when: Matches the Android home design; TalkBack works.
- [ ] **4.4a** Import and export of dictionary and snippets as one JSON file on the Mac, with the format and code shared in `core/`.
  - Done when: A file exported on one Mac opens on another; damaged and newer files are refused.
- [ ] **4.4b** The same on Android.
  - Done when: A file from the Mac opens on Android and back.
- [ ] **4.5** Test on a Pixel, a Samsung and one mid-range phone.
  - Done when: Results written in `docs/android-test.md`.

**Gate:** Works on all three phones, and passes a Google Play internal test.

## Stage 5: Expand

Chosen from what people actually ask for.

- [ ] **5.1** Per-app writing styles.
- [ ] **5.2** Voice editing of selected text.
- [ ] **5.3** Larger models: Parakeet, Whisper, Cohere, through blood-stt.
- [ ] **5.4** File transcription and speaker labels.
- [ ] **5.5** A voice keyboard for Android, as the fallback where the bubble is refused.

**Gate:** Each one ships only after a written reason.

## Targets for Mac 1.0

- **100 ms**: Fn press to visible line
- **300 ms**: release to inserted text, for 12 seconds of speech
- **50 MB**: memory when idle, model unloaded
- **0**: network requests you did not ask for

## Risks

| Risk | What to do |
| --- | --- |
| A Blood update breaks the app | Stay on 0.0.28. Upgrade in a separate branch with `blood rewrite`, and only for a reason. |
| Mixed Hindi-English is poor | TinyASR has no Hindi-English pack and takes one language per session. Decide from the 100 clips before stage 2. |
| Devanagari or Odia renders badly in Blood | Tried in 1.3 on a Mac: both are right in the system font and in fixed-weight Anek files. Test again in 2.1 with the bundled fonts, and on Android. |
| Fn clashes with macOS | First run asks people to set the 🌐 key to “Do Nothing”. Offer Right Option as an alternative. |
| Insertion fails in some apps | The three-step chain always ends with the text saved and a Copy button. |
| BloodView fails inside the bubble | Draw the bubble in Kotlin and keep the core. |
| Google Play rejects the bubble | Move 5.5 up and ship the voice keyboard there. |
