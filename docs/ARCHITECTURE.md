# Architecture

Decisions and screens live in Blood. Anything that talks to the operating system lives in a small native shell.

## Layers

| Layer | Mac | Android | Shared |
| --- | --- | --- | --- |
| Logic: states, dictionary, snippets, history | Blood | Blood | Yes |
| Screens | `ui` and `ui.app` | `ui` inside `BloodView` | Controls and tokens; layouts differ |
| Speech | TinyASR C library, own process | TinyASR C library | Yes |
| Microphone | AVAudioEngine | AudioRecord | No |
| Trigger | Fn through an event tap | Voice keyboard | No |
| Insertion | Accessibility, paste, copy | InputConnection | No |
| Downloads, secrets | URLSession, Keychain | System HTTPS, Keystore | No |

## Folders

```text
rakta/
  core/            pure Blood: states, words, history, text cleanup, insertion rules
  app/             Mac windows, overlay line, menu bar
  dictate/         the threads that carry out a dictation, from Fn to saved and inserted text
  kit/             theme from design/tokens.json, controls, artery line, logo
  engine/          the speech process and its message format
  store/           reads and writes the history and settings files
  native/asr/      Blood bindings to tinyasr.h and tinylid.h
  native/mac/      Objective-C: keys, microphone, insertion, screen settings, menu bar, downloads
  android/         Kotlin shell and Gradle project
  scripts/  tests/  docs/  design/
```

## Threads in the Mac app

| Thread | Work |
| --- | --- |
| Main | The window and the line. It never holds up the others |
| Keys | Waits for Fn events |
| Rules | Runs the dictation states and tells the others what to do |
| Ear | Starts and reads the microphone, measures the level, finds the text cursor |
| Scribe | Runs TinyASR, saves the text, inserts it and records what happened |
| Reader | Reads the history from disk the first time the window opens |

They talk through channels. While you speak, Scribe sends Main the words that settled and the ones that may still change, numbered by dictation so late words never show in the next one. Words are never printed or logged. The text is saved and goes in as soon as it is ready, without waiting for a frame: Rules is a thread of its own for this reason. Scribe keeps the audio until it has the words, so if TinyASR fails during a recording, the whole recording is recognised once more. Task 1.2 moves TinyASR to its own process.

With the Hindi pack, Scribe turns Devanagari into English letters (`core/writer.blood`) as soon as TinyASR returns it. History, insertion, Undo and the live words all get the same converted text. The word lists are loaded once, before Rakta says it is ready. See [hinglish.md](hinglish.md).

Ear builds the microphone engine before it is needed, because building it takes about as long as starting it. The microphone itself stays off until Fn goes down. If the default microphone has changed since, Ear builds a new engine.

## The Mac app

`scripts/build-app.sh` puts the program, the speech models and the icons in `build/Rakta.app`. [MAC-APP.md](MAC-APP.md) covers installing, signing and permissions.

- **Models** are looked for in the app, then in `~/Library/Application Support/Rakta/models/`. A build run from the repository uses its `models/` folder first.
- **One copy.** Rakta holds a lock on `running.lock` in its folder while it runs. A second copy says so and closes.
- **The icon's place.** macOS hides the leftmost menu bar icons when they do not fit beside the notch, and a new app starts leftmost. Rakta asks for a place near the right the first time it runs. After that macOS keeps the place, including one chosen by dragging with ⌘.
- **Problems** show in the menu bar: a `!` beside the icon, the reason at the top of the menu, and a shortcut to System Settings when a permission is missing. If Rakta cannot start, an alert says why.
- **Speech pack and letters** are chosen in the menu. A change is saved at once. The threads stop and start again with it as soon as no dictation is in progress, so nothing said is lost. If the pack is missing, Rakta stays open so another can be chosen.
- **The window** opens from the menu or when the app is opened again (`app/window.blood`). `core/diary.blood` holds what Home shows. Scribe sends Main each entry as it is saved and again when its fate is known, so Home never reads the disk twice. Home shows 40 entries at a time and offers more. `tools/history-speed` measures reading and searching 10,000 made-up entries.
- **Changes made in the window** go to the thread that reads history (`mind_shelf`), one at a time, so the disk never holds up Main. A deleted entry stays in memory and on disk for six seconds so it can be brought back. It is erased then, or when the window closes or Rakta quits. If Rakta is stopped by force first, the entry is still there next time. Fix and Delete are not offered while an entry is still on its way to an app, because Scribe is about to write it again.
- **Dictating into Rakta itself** uses paste. macOS answers questions about an app's own window on the thread that asks, and only Main may touch the window, so Scribe and Ear do not ask.
- **The line's place** is changed by dragging it, or from the menu. A small window over the resting line takes the mouse and stays still during a drag. The window that draws the line ignores the mouse. `core/place.blood` holds the placement rules.
- **Open at Login** is off until it is chosen in the menu. macOS keeps the setting.

## Dictation states

| State | Event | Next |
| --- | --- | --- |
| Ready | Fn down | Listening |
| Listening | Fn up after 350 ms or more | Finishing |
| Listening | Fn up before 350 ms | Locked |
| Listening | Another key pressed while Fn is held | Ready, discard the audio |
| Listening, Locked | Escape | Ready, discard the audio |
| Locked | Fn down, or Stop | Finishing |
| Finishing | Text ready, field accepts it | Inserted |
| Finishing | Text ready, field refuses it | Problem, with Copy |
| Finishing | No speech found | Ready |
| Finishing | 10 seconds pass | Problem, audio kept for Retry |
| Inserted | Undo within 4 seconds | Ready, text removed |
| Inserted | 4 seconds pass | Ready |
| Any | Microphone or permission lost | Problem, with the fix |
| Problem | Fixed, dismissed or Fn down | Ready or Listening |

After a tap locks dictation, the matching Fn release must not end it.

`core/dictation.blood` holds these rules. It takes events with their times and returns actions. It never sees the text or the audio, only the number of each dictation.

- **Save first.** Text is inserted only after its save is confirmed. If the save fails, the text is kept and shown as a problem.
- **Overlap.** Fn down while Finishing or Inserted starts a new dictation. The earlier one carries on behind it, and texts go in in the order they were spoken. Only the newest can be undone.
- **Late text.** Text that arrives after the 10 seconds is saved and offered with Copy. It is not inserted, because the cursor may have moved.
- **Lost microphone or permission.** Recording stops, and the words already said are still finished.
- **Not saved.** Words that could not be saved are held in memory and tried again every second. Once saved, they are in history but are not inserted.
- **Clearing a problem** lets go of the words in memory. It never deletes them from history.
- **Several problems.** The newest shows first. Fn down clears a problem unless it holds audio or text that is saved nowhere else; that one returns after the new recording.

## Speech engine

Every engine offers the same five actions, so models can be swapped:

| Action | Input | Output |
| --- | --- | --- |
| load | model files, language | ready, or why not |
| start | language, vocabulary | session |
| audio | 16 kHz mono float samples | settled words, changing words |
| finish | | final text with word times |
| unload | | memory returned |

It also declares its languages and whether it supports live words, vocabulary and word times. The interface hides what a model cannot do.

Four ways to add a model: a TinyASR pack, a supported model file (stage 5), a server with `/v1/audio/transcriptions` (stage 3), and a program that speaks the engine's message format (stage 5).

### TinyASR notes

- Functions are in `include/tinyasr.h`. A live session is `tinyasr_session_new`, `_push`, `_finish`, `_free`.
- Results are JSON events: `commit` (final words), `partial` (not final), `replace` (full-context text at the end) and `eou` (end of turn).
- A session takes exactly one language. English is in `en-ru-uk` and `en-es-it-pt`; Hindi in `hi-mr-ur`, always with the language set to `hi` (see [speech-test.md](speech-test.md)); Odia in `gu-bn-pa-si-or-as`.
- `tinyasr_session_set_context_phrases` favours exact words, one on each line. The Rust library has it but its C header does not, so `scripts/build-tinyasr.sh` applies `native/asr/phrases.patch` to the pinned commit. `tinyasr_session_set_context`, which the header does have, skips every Devanagari word with a joined letter, such as क्लॉड.
- TinyASR can lose a sentence that begins on the first sample, so `native/asr` feeds every session half a second of silence first and takes it off the word times.
- Licence: Apache 2.0 since 29 December 2026. Do not use older copies.

## Inserting text on Mac

1. If secure input is on, or the field is a secure text field, refuse and show Problem.
2. Set the selected text through Accessibility, then read it back to confirm.
3. If that fails, save the clipboard, paste, and restore the clipboard.
4. If that fails, keep the text and show Copy.

### The space in front

`core/spacing.blood` holds the rule. Before the words go in, Rakta reads up to two UTF-16 units before the cursor, the size of one emoji or two letters, and puts one space in front of the words unless:

| Case | Why |
| --- | --- |
| The cursor is at the start of the field or a line, or follows a space | Nothing to part |
| It follows an opening bracket or quote | A straight quote opens if it stands at the start or after a space, bracket or opening quote |
| It follows `/ \ @ # _ -` or a currency sign | These join on to the next word |
| The words start with a space or with punctuation such as `, . ? ) । ؟` | These follow the word before directly |
| Either side is Chinese, Japanese, Thai, Lao, Khmer, Burmese or Tibetan | Words are not parted by spaces. Hindi, Korean and emoji are spaced as English is |
| The text before the cursor cannot be read | Rakta does not guess |

The character before the cursor is not enough in Chromium. At the start of a new paragraph it reports the end of the one before, and in some empty fields the end of the hint. So where a space seems needed, Rakta also asks how long the text is between the start of the paragraph and the cursor. If that is 0, no space is added. Only the length is read. Apps that cannot answer this are judged by the character alone.

The space is part of what Rakta inserted, so Undo removes it with the words. History keeps the words without it. The text around the cursor is never logged or stored, and nothing is read in a password field.

### Undo

`core/undo.blood` holds the rules. Undo removes exactly the words Rakta inserted, or nothing.

1. The same field in the same app must have focus, and the words must still be where they went in, with the text around them no longer or shorter than before.
2. Rakta selects those words and reads the selection back. If it is not exactly those words, the cursor goes back and nothing is removed.
3. If the words went in through Accessibility, they are removed the same way. If they were pasted, Rakta presses Delete.

| App | Undo |
| --- | --- |
| Takes text through Accessibility | Offered |
| Takes only paste, but its text can be read, selected and edited | Offered |
| Takes only paste, and its text cannot be read back | Not offered: Rakta cannot tell what it would remove |
| Shows text that cannot be edited in place, such as a terminal | Not offered: Delete would remove one letter |
| Any app, when the words replaced a selection | Not offered: the replaced text would not come back |

Where Undo is not offered, no chip appears. Undone words stay in history.

### Keys

The event tap only listens. It reports Fn, Escape, and that some other key was pressed while Fn was held, never which one. Escape still reaches the app in front. Keys that Rakta sends itself are ignored.

System-wide typing does not fit the Mac App Store sandbox, so ship a signed, notarised download.

## Data on the device

In `~/Library/Application Support/Rakta/`: `settings.json`, `words.json` (dictionary and snippets), `history/` and `models/`. Write to a temporary file and rename it. Keep a version number in each file. History can be turned off and cleared. Audio is kept only while a dictation is unfinished.

### Settings

`core/settings.blood` decides the format and lists the speech packs; `store/settings.blood` reads and writes the file. The Models and Settings screens should use the same functions.

- **Speech pack:** chosen in the menu bar menu. From a terminal, `scripts/run-mac.sh hindi` or `scripts/run-mac.sh english` starts Rakta with that pack and remembers it. English is used before any choice. The Hindi pack is downloaded the first time it is chosen.
- **Letters for Hindi:** chosen in the same menu, or with `scripts/run-mac.sh devanagari` or `scripts/run-mac.sh latin`, alone or after the pack. English letters (`latin`) are the default. This changes nothing with the English pack.
- **The line's place:** saved as `line`, with `x` and `y` as shares of the screen's width and height, so it suits displays of any size. It is left out while the line is in its usual place.
- **Unreadable files:** Rakta says so and uses the defaults. A damaged file is replaced at the next choice. A file from a newer version is never overwritten.

### History

`history/` holds one JSON file for each dictation, named after the time it was saved. `core/history.blood` decides the format and the rules; `store/` touches the disk.

- **Order:** save the words as `waiting`, insert them, then record what happened: `inserted`, `unconfirmed` or `not_inserted`. Entries still `waiting` or `not_inserted` can be offered again.
- **Flushing:** each file is written under a temporary name, flushed in order (`F_BARRIERFSYNC`) and renamed. A forced quit loses nothing that was saved. A power cut can lose the last moments, but does not leave a broken file in place of a good one. A full flush would guard those moments too, at 5 to 10 ms instead of about 1 ms.
- **Starting up:** a save that was cut off just before its rename is finished. Half a file is dropped.
- **Unreadable files:** damaged files and files from a newer version are counted and left alone. Only deleting them or clearing history removes them.
- **Password fields:** nothing is saved while a password field has focus. If a password field refuses the words, their entry is deleted.
- **History off:** an entry is deleted once its words are inserted. Words that never arrived stay until they are dealt with.
- **Suggestion:** an entry may have one open suggestion, `offer`, described under Suggestions.
- **Changes:** an entry also lists the words Rakta changed: what it heard, what it wrote, and the byte where that starts. `core/changes.blood` moves the places when another word is fixed. Entries without the list still open. The version stays 1, because an older Rakta skips the list and shows the words.
- **Access:** folders are created `0700` and files `0600`.

### Corrected words

Fixing a word is a hint: Rakta favours the right word from then on, and the voice decides. **Always change** replaces the wrong word every time instead. It is off unless chosen.

`words.json` holds what Rakta wrote and what it should have written. `core/words.blood` decides the format, `core/writer.blood` picks the words to favour, `core/corrector.blood` makes the replacements, and `store/words.blood` reads and writes the file. Android and import and export use the same format:

```json
{"version": 2,
 "corrections": [{"heard": "nicole", "written": "Nikhil", "always": false, "times": 1, "off": false}],
 "settled": [{"heard": "nickel", "written": "Nikhil", "never_swap": false, "no_always": false, "no_stop": true, "no_suggest": false}]}
```

- `times` is how many dictations it was fixed in. 0 means it was added on the Words page, or changed back.
- `off` means the name is not favoured or written in place of anything, until it is turned on again.
- `settled` holds what the user has decided about a pair. It is not shown as a word. Removing a word leaves it, so a wrong swap does not come back with the word.

Version 1 had only `heard` and `written`. Those files still open, and their words are favoured. The next change saves the file as version 2, which older copies of Rakta leave alone.

Snippets will be a second list beside `corrections`. Adding them raises the version, so that a Rakta that does not know them never drops them.

- **Order:** Hindi is converted to English letters first, then the words marked Always change are replaced, then known and near mishearings. History, insertion and Undo get the finished text. Live words get the first two.
- **Matching:** whole words only, whatever the capitals. "Nita's" follows "nita", but "basic" does not follow "bas". The words of a longer correction may have spaces or hyphens between them, not other punctuation. The longest correction wins.
- **Capitals:** a correction is written as the user typed it. At the start of a sentence, a correction with no capitals of its own gets one if the word had one.
- **No chains:** what a correction wrote is never corrected again. If the user corrects such a word, the older correction is changed too. The exception is two favoured words that are each heard as the other: both stay favoured.
- **Live words:** a settled word that may be the start of a longer correction stays dimmed until the next words decide it.
- **The Words page** (`kit/lexicon.blood`) lists corrections by what is written, newest first. Adding, changing and removing a word is one save each (`respell_words`), made by the same thread as changes to history.
- **Picking up changes:** Scribe reads the file at the start of each dictation, so a new correction applies to the next one.
- **Damaged or newer files** are handled as `settings.json` is: a message is shown once, the next change replaces a damaged file, and a newer file is never overwritten. Until the file can be read, Rakta uses the corrections it last read, or none.
- **Damaged files are kept:** before one is replaced, it is renamed to `words-damaged-1.json`, or the next free number, so no earlier copy is overwritten.
- **Fixing an old dictation** changes the word everywhere in that entry, and nothing else in it.

#### What a fix teaches

The design is in `docs/superpowers/specs/2027-01-01-learning-from-fixes-design.md`. `core/lesson.blood` holds the rules.

- **Learned:** names and unusual words. A fix to an ordinary word changes that entry only. A word is ordinary if its small-letter form is real, unless the user gave it a capital in the middle of a sentence.
- **Real words** (`core/known.blood`): the Mac's spelling checker in US, British and Indian English, Rakta's Hindi and English lists, everyday Hindi (`core/everyday.blood`) and favoured words. In Devanagari the checker is not asked.
- **The checker** is a service, `rakta.core.Speller`, with one question. `native/mac/spell` answers it. If it takes more than 200 ms or cannot answer, the word counts as real and is left alone. It says every word in capitals is right, so words in capitals are checked in small letters.
- **Stop listening:** changing a favoured name to a real word teaches nothing. Home asks “Stop listening for Nikhil?” instead.

#### Known and near mishearings

Once the key is released, Scribe checks the finished text before it is saved (`core/draft.blood` and `dictate/again.blood`). Live words do not show these changes.

- **Known:** what Rakta heard before a fix, word for word, becomes the name if it is not a real word. “versal” becomes Vercel. “cloud” stays.
- **Near:** a word that is not real, and has at least 7 letters in 10 in common with a name or a mishearing of it, is listened to again. It becomes the name only if the name is heard. Two neighbouring words can be one name.
- **Listening again** uses the recording from 0.3 s before the word to 0.3 s after it, and favours that name alone, at strength 2.6 in English and 2.0 in Hindi.
- **Time:** 300 ms in all. The next place is tried only if it fits, judging by the last one. A place that turns out slow is given up before its last step, which is expected to take as long as the steps before it. Nothing can stop that last step, so a very busy Mac can still go over. Places that do not fit stay as heard.
- **Left alone:** words changed by Always change, names already right, names that are off, pairs the user changed back, and a word as near to one name as to another.
- **Trouble:** if the library fails or the audio does not reach the word, it stays as heard.
- **Change back** restores every place in the entry where Rakta made that change, and never makes it again. Typing the heard word back does the same. Fixing it to the name once more allows it again. Words heard right are not touched by Change back.

#### Suggestions

“cloud” is a real word, so Rakta never changes it to Claude by itself, even after that fix. It listens again and asks (`dictate/later.blood`).

- **When:** after the words are inserted and the entry is settled, so it adds nothing to the wait. At most two places in a dictation. It gives up as soon as another job arrives, such as a new dictation. No audio is lost: it waits in the queue.
- **Audio** is kept only for those places, and dropped once they are checked or the next dictation starts.
- **Who writes it:** Scribe only tells the app. The thread that makes the window's changes to history reads the entry again and writes the suggestion, so a deleted or fixed entry never comes back (`Store.offer`).
- **Kept** in the entry as `offer`. It goes when its words are fixed or the entry is deleted.
- **Dismiss** sets `no_suggest` for the pair. Known and near mishearings of the name still work. Nothing is suggested for pairs changed back, names that are off, or when both words are favoured.
- **Fixed twice:** the second fix of the same pair asks “Always change cloud to Claude?”. No sets `no_always`, and it is not asked again. Until it is answered, later fixes ask again.

The measurements are in `docs/names-test.md`.

#### Favoured words

- **Strength:** the library's own default. At 2 and above, “Jason” becomes “JSON”.
- **How many:** the newest 64 spellings, because the library reads no more. In English that is 64 words. In Hindi it is at least 21, since each word can take three.
- **Hindi:** the pack writes most words in Devanagari, so a word is favoured in both scripts. `core/devanagari.blood` works out up to two Devanagari spellings, with hard and soft t and d: Neeto is नीटो or नीतो. Whichever comes back is written as the user typed it. Everyday words keep their usual spelling.
- **What it cannot do:** some names are never heard right, however they are favoured. Always change is for those, and for words that sound the same.

Measured on 31 December 2026 with the Mac's own voices. **Synthetic, not a result**: real speech will be harder.

| Clips | Nothing favoured | Favoured |
| --- | --- | --- |
| English, the right word was said | 40 of 120 right | 73 of 120 right |
| English, the similar word was said | 120 of 120 kept | 116 of 120 kept |
| Hindi in English letters, the right word was said | 7 of 24 right | 17 of 24 right |
| Hindi in English letters, the similar word was said | 17 of 17 kept | 17 of 17 kept |

The four that were not kept are nickel, heard as Nikhil three times, and cooler, heard as Kula once.

| Words saved | English sentences changed | Hindi and mixed sentences changed | Release to text, English | Release to text, Hindi |
| --- | --- | --- | --- | --- |
| 0 | none | none | 60 ms | 63 ms |
| 10 | 7 of 136 | 0 of 132 | 62 ms | 68 ms |
| 100 | 9 of 136 | 1 of 132 | 63 ms | 68 ms |
| 1,000 | 9 of 136 | 1 of 132 | 59 ms | 69 ms |

These sentences were not about the favoured words. Nearly every change was to a name or word already heard wrongly.

| For the screens | Does |
| --- | --- |
| `load_words(root)` | Lists the corrections |
| `correct_word(root, heard, written, always)` | Adds or changes one. False if there is no word to correct or nothing to write |
| `forget_word(root, heard)` | Removes one |
| `Store.fix_word(id, heard, written, always)` | Fixes a word in a history entry and learns from it. Returns the changed entry and a question, if there is one |
| `answer_ask(root, ask, yes)` | Remembers the answer to that question |
| `respell_words(root, old, rows)` | Adds, changes, removes or turns on a word in one save |
