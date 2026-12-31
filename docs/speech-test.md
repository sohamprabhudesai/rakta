# Speech test

How well does TinyASR understand Indian English, Hindi and mixed Hindi-English? One person reads 100 short sentences aloud, half in a quiet room and half with noise. A scorer compares what TinyASR heard with what was read.

## Results

**Not yet measured.** The real recordings have not been made. Do not quote numbers from this page until this line is gone.

| Speech | Pack | Clips | Quiet | Noisy | All | All, letters as written |
| --- | --- | --- | --- | --- | --- | --- |
| Indian English | English | 0 | not measured | not measured | not measured | not measured |
| Indian English | Hindi | 0 | not measured | not measured | not measured | not measured |
| Hindi | Hindi | 0 | not measured | not measured | not measured | not measured |
| Mixed Hindi-English | English | 0 | not measured | not measured | not measured | not measured |
| Mixed Hindi-English | Hindi | 0 | not measured | not measured | not measured | not measured |

Each number is a word error rate: lower is better, and it can pass 100% when extra words are written. When the recordings are scored, replace the table and add the date, the Mac and the microphone.

## Record

```sh
scripts/speech-test.sh record
```

Allow about 20 to 25 minutes, in one sitting or several. Use a normal terminal window with Hindi text visible in it.

1. Press Space, wait for “Speak now”, read the sentence, and press Space again just after the last word. The next sentence appears.
2. R goes back and redoes the last one, or starts again while recording. P plays the last one. S skips. Q stops.
3. The 50 quiet sentences come first. The recorder then asks for noise before the other 50.

Run the same command to carry on where it stopped; skipped sentences come up again. To redo particular ones, name them: `scripts/speech-test.sh record e05 m12`.

Read what is on the screen, including the numbers as words. If you say something else, press R, because the score compares against the screen.

Recordings stay on the Mac, in `recordings/` in the main copy of the repository, even when the command runs in another worktree. Git ignores the folder. Set `RAKTA_RECORDINGS_DIR` to use another one. Delete the folder when the results are written down.

## Score

```sh
scripts/speech-test.sh score
```

This downloads the Hindi pack (32 MB) the first time, checks its SHA-256, and prints the table above. `recordings/report.md` lists what was read and heard for every clip. It stays in the same ignored folder.

To check the scorer without recording, `scripts/speech-test.sh synthetic` has the Mac's own Indian English and Hindi voices read the sentences.

## Method

- **Sentences:** 34 Indian English, 32 Hindi and 34 mixed, in `tools/speech-test/sentences.txt`. They are original, and include names, places, numbers and amounts. Quiet and noisy have the same number of each kind.
- **Audio:** the same microphone code as the app, saved as 16 kHz, 16-bit mono.
- **Recognition:** the same library, threads and 100 ms steps as the app, with no vocabulary set.
- **Packs:** English uses `en-ru-uk`; Hindi uses `hi-mr-ur`. TinyASR takes one language per session and has no Hindi-English pack, so mixed clips are scored with both. English clips are too, to see if the Hindi pack could serve all three.
- **Error rate:** wrong, missing and extra words, using the fewest possible, divided by the words read. Words are added up over all clips, so long sentences weigh more.

What counts as the same word:

| Matter | Rule |
| --- | --- |
| Punctuation and capitals | Ignored. Hyphens split words; apostrophes do not. |
| Numbers and amounts | Words or digits are both right if the value is right: “four hundred and fifty rupees”, “₹450”. They count as the words read aloud. |
| Hindi spelling | Marks that writers use loosely are joined: with or without the dot in फ़ and ज़ (also ड़ and ढ़), ँ and ं, हिन्दी and हिंदी, गयी and गई. |
| Hindi or Latin letters | “All” accepts either: मीटिंग is right for “meeting”, and “kal” for कल. Latin Hindi must match a listed spelling. |
| Letters as written | The last column accepts only the letters shown on screen, plus digits. It shows how often the words are right but in the other script. |
| Names | Must match a listed spelling, in either script. |

The accepted spellings were listed before any real recording was scored. If one turns out to be missing, add it to `sentences.txt`, score everything again, and say so here.

## Limits

- One speaker, one microphone and one kind of noise. It guides decisions about Rakta; it is not a general benchmark.
- Quiet and noisy use different sentences, so small gaps between them mean little.
- Two runs over the same clips can differ slightly.

## Synthetic check

**Synthetic, not a result.** Made on 31 December 2026 with the Mac voices Rishi (English) and Lekha (Hindi and mixed). They speak clearly and no noise was added, so “quiet” and “noisy” are just the two halves of the list. This shows that the tools work, not how well TinyASR hears people.

| Speech | Pack | Clips | First half | Second half | All | All, letters as written |
| --- | --- | --- | --- | --- | --- | --- |
| Indian English | English | 34 | 7.8% | 11.0% | 9.3% | 9.3% |
| Indian English | Hindi | 34 | 5.6% | 11.0% | 8.1% | 9.3% |
| Hindi | Hindi | 32 | 0.8% | 0.9% | 0.8% | 0.8% |
| Mixed Hindi-English | English | 34 | 76.6% | 76.3% | 76.4% | 81.5% |
| Mixed Hindi-English | Hindi | 34 | 8.0% | 9.4% | 8.7% | 22.5% |

Two things to look for in the real recordings:

- The Hindi pack may handle all three kinds of speech.
- Speech that begins on the very first sample. TinyASR can lose the whole sentence, as below.

### Speech from the first sample

**Synthetic, not a result.** The same 100 clips, cut so that each starts on its first sound, on 31 December 2026. Before the fix the English pack returned nothing for 5 clips and the Hindi pack for 5. Rakta now feeds each session half a second of silence first, and neither pack loses any.

| Speech | Pack | Before | With silence first |
| --- | --- | --- | --- |
| Indian English | English | 10.1% | 9.3% |
| Indian English | Hindi | 9.9% | 7.2% |
| Hindi | Hindi | 1.7% | 0.8% |
| Mixed Hindi-English | English | 78.6% | 76.4% |
| Mixed Hindi-English | Hindi | 25.0% | 9.4% |

100 ms of silence still lost one clip. 200 ms lost none, but first words were steadier with 500 ms. The final pass after release took 32 ms with the silence and 36 ms without it in the English pack, and 72 ms and 67 ms in the Hindi pack: no difference beyond the noise of a busy Mac.

### Language setting for the Hindi pack

**Synthetic, not a result.** TinyASR takes one language per session. The 100 clips were scored with each language the Hindi pack has, on 31 December 2026. Hindi is best for all three kinds of speech, so Rakta always uses it with this pack.

| Speech | Hindi | Marathi | Urdu |
| --- | --- | --- | --- |
| Indian English | 7.5% | 9.6% | 9.6% |
| Hindi | 1.3% | 24.2% | 100.4% |
| Mixed Hindi-English | 9.8% | 19.6% | 96.7% |

Urdu is written in its own letters, which the scorer does not accept for Hindi.

### Speed and memory

On an M4 with other work running, over six short synthetic clips:

| Pack | Final pass after release | Memory when loaded | Most while listening |
| --- | --- | --- | --- |
| English | 22 ms | 56 MB | 72 MB |
| Hindi | 57 ms | 62 MB | 76 MB |

This is speech recognition only. Turning Hindi into English letters adds about 0.01 ms for a sentence of 23 words and under 0.1 ms for 230. Saving and insertion come on top and do not depend on the pack.
