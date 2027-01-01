# Learning from fixes: build plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task by task. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Rakta learns names from fixes, and leaves ordinary speech alone.

**Architecture:** All rules are in `core/`. It asks one service, `Speller`, whether something is a word. The Mac answers it from a small package, `native/mac/spell`. Scribe (`dictate/workers.blood`) listens again. `store/` reads and writes.

**Tech stack:** Blood 0.0.28, TinyASR at its pinned commit, AppKit's `NSSpellChecker`.

**Spec:** `docs/superpowers/specs/2027-01-01-learning-from-fixes-design.md`, in the pull request from `docs/learning`. The owner approved it and said to build without another review.

## Global constraints

- No comments in code. No attribution in commits or pull requests. No new outside dependency.
- Never log words, audio or pairs. Never open `~/Library/Application Support/Rakta`. Tests use temporary folders and made-up words.
- Save the text before inserting it. If anything in steps 3 to 5 fails, the text is saved and inserted as heard.
- Near means at least 0.7. Listening again uses 0.3 s each side, at strength 2.6 for English and 2.0 for Hindi. Step 4 has 300 ms in all. Step 5 has 2 places.
- Limits do not move to make a test pass. A miss is reported with its number.
- Only colours and sizes from `design/tokens.json`. Respect Reduce Motion.
- One pull request for each part, stacked, all drafts. Nothing is merged.

## Review focus

1. **The same name twice in one entry, one heard and one swapped.** Change back restores only swapped ones. Pinned in part 3.
2. **Fixing another word in an entry that has swaps.** The remembered places move with the text. Pinned in part 3.
3. **The spelling checker is slow, missing or wrong-threaded.** It gives up after a set time and the word counts as real. Pinned in part 1.
4. **A new dictation starts while step 5 listens.** No audio is lost and the suggestion is dropped. Pinned in part 4.
5. **The user deletes or fixes the entry while a suggestion is being written.** The entry is not brought back, and no suggestion is left for words that are gone. Pinned in part 4.

## Part 1: finish #99 (`feat/favour-words`, onto `feat/words-page`)

**Files**
- Create `core/known.blood` (what is a real word), `core/lesson.blood` (what a fix teaches), `core/ask.blood` (one-line questions), `native/mac/spell/` and tests for each.
- Change `core/words.blood`, `core/spellings.blood`, `core/corrector.blood`, `store/words.blood`, `kit/home.blood`, `kit/lexicon.blood`, `kit/controls.blood`, `kit/desk.blood`, `app/window.blood`, `app/main.blood`, `tools/window/main.blood` and the docs.

**Interfaces**
- `pub service Speller { fn knows(word: str) -> bool }`
- `Known.new() -> Known`, `Known.real(text: str, favoured: [str]) -> bool needs { Speller }`, `Known.ordinary(text: str) -> bool needs { Speller }`
- `Correction` gains `times: u64 = 1` and `off: bool = false`. `Words` gains `settled: Vec<Choice>`, where `Choice { heard, written, never_swap, no_always, no_stop, no_suggest }`.
- `Words.learn(mut, fix: Fix) -> Lesson needs { Speller }`, where `Fix { heard, written, always, capital: bool }` and `Lesson { Nothing, Learned, Back, Stop }`
- `Words.change_back(mut, heard, written)`, `Words.stop(mut, written)`, `Words.respell(mut, old: [str], rows: [Correction])`, `Words.answer(mut, ask: Ask, yes: bool)`
- `Ask { id: u64, question: Question, heard: str, written: str }`, `Question { Stop, Always }`

**Tasks**
- [ ] The file: version 2 holds the new parts. Tests: a version 1 file opens with nothing lost and `times` 1; a version 2 file from before these parts opens; everything reads back as written.
- [ ] Real words: the service, Rakta's lists and the Mac's checker. Tests: `hai`, `मीटिंग` and `cloud` are real; `versal` is not; `Cloud's` is real; a checker that cannot answer makes every word real.
- [ ] What is learned: every row of the design's Learning table that does not need history. Tests: `versal>Vercel` learned; `there>their` and `teh>the` not; `cursor>Cursor` learned mid-sentence; `There>Their` at a start not; a second mishearing of a favoured name counts; Always change learns anything; fixing twice gives `times` 2.
- [ ] Stop listening: `Nikhil>nickel` asks. Stop turns the name off, so `Words.favoured()` and the corrector leave it out. Keep is not asked again for that pair. The Words page shows it as off, with Turn on. Undoing a deletion keeps both facts.
- [ ] Checks, docs, commit, push, update #99, watch CI.

## Part 2: the measuring tool (`feat/measure-names`)

**Files:** `tools/names-test/` (`main.blood`, `sentences.txt`, `new.txt`, `hinglish.txt`, `unrelated.txt`), `scripts/names-test.sh`, `docs/names-test.md`.

- `scripts/names-test.sh` makes the clips with `say` in `build/names-test/`, then listens with the app's own code and prints one table. It uses at most 4 processes at once and aims for a minute.
- [ ] The design's 120 sentences, both ways round: learned from one, tested on the other, all 15 names saved.
- [ ] New clips: 10 names and 60 sentences that no limit was chosen on. They are written and committed before steps 3 and 4 exist.
- [ ] Hinglish: 100 everyday sentences with 20 names saved, including Meera, Rakta and Neeto. Mera, rasta, raat and neeta are among the words.
- [ ] It prints names right, similar words made wrong, unrelated sentences changed and time. Part 2 reports nothing learned, and favouring.

## Part 3: known and near mishearings (`feat/near-words`)

**Files:** create `core/near.blood`, `core/changes.blood`, `dictate/again.blood`. Change `core/writer.blood`, `core/corrector.blood`, `core/history.blood`, `core/mend.blood`, `dictate/workers.blood`, `dictate/keeper.blood`, `native/asr/asr.blood`, `store/`, `kit/home.blood`, `tools/names-test`.

**Interfaces**
- `Asr.finish_words(mut) -> Vec<Word>`; `Asr.finish` stays as its text.
- `alike(a: str, b: str) -> f64`
- `Writer.draft(words: [Part]) -> Draft needs { Speller }`. A `Draft` has the text, the swaps of steps 2 and 3, `doubts` (step 4) and `guesses` (step 5). Each is a `Place { heard, written, from, to }` with seconds in the audio.
- `Draft.accept(mut, i)`, `Draft.finish() -> Written { text, changes: Vec<Swap> }`, where `Swap { heard, written, at }` and `at` is a byte place in the text.
- `Entry.changes: Vec<Swap> = []`, in the same version 1 file. An older Rakta must still open it: proved with the decoder from before this branch.
- `Entry.change_back(at) -> Option<Entry>`

**Tasks**
- [x] Nearness and places. Tests: 0.7 counts, below does not; pairs of neighbours; the nearer name wins and a tie is left alone; a real word is never a doubt; a blocked pair is never a doubt; B is never a doubt.
- [x] Listening again, with the time limit. Tests: stays as heard when the library fails, when audio is incomplete, and when time is up.
- [x] Changes in history, and Change back. Tests: the next dictation and a restart do not swap again; other mishearings of the name still do; an Always change pair is turned off; review focus 1 and 2.
- [x] Measure. If the Hinglish test fails, steps 3 and 4 are off for the Hindi pack in the code. If any other number misses, the pull request says it is not ready.

## Part 4: suggestions and fixed twice (`feat/suggestions`)

**Files:** change `dictate/again.blood`, `dictate/workers.blood`, `store/store.blood`, `core/history.blood`, `core/ask.blood`, `kit/home.blood`, `app/window.blood`.

- `Entry.offer: Option<Offer>`, where `Offer { heard, written }`. `Question` gains `Suggest`.
- [x] Step 5 runs after insertion, at most 2 places, and gives up when a dictation starts. Tests: review focus 4 and 5, and nothing when history is off.
- [x] "Did you mean Claude?" with Change and Dismiss. Change counts as a fix. Dismiss is remembered for the pair and does not stop steps 3 and 4.
- [x] "Always change cloud to Claude?" after a second fix. No is remembered.
