# Learning from fixes

Design for issue #98. Approved by the owner on 1 January 2027. Nothing here is built except where it says so.

## Why

Today, fixing "cloud" to "Claude" once turns every later "cloud" into "Claude", even when the user said cloud. The owner's words: "it's like a hard switch, it should not be that." Rakta should learn names and unusual words from fixes, and leave ordinary speech alone.

This is for Rakta as a daily driver on the Mac, in English and Hinglish. The rules live in `core/` so that Android can use them later.

## Goals

1. After one fix, the right word comes out far more often than before.
2. A word the user really said stays as they said it.
3. When Rakta gets it wrong, one action puts it right. A wrong swap does not come back. If favouring caused it, Rakta offers to stop listening for that name.
4. No noticeable wait.

**Failure, even if it works technically:** the user stops trusting what Rakta writes, because ordinary words turn into names.

When goals 1 and 2 conflict, 2 wins. A missed name is a familiar annoyance. A correct word made wrong is worse.

## Not in this design

- Watching edits made in other apps. Possible later, off by default, as suggestions only.
- Reading names from the screen. Possible later, off by default.
- Retraining the speech model.
- A language model. The optional AI cleanup (#28) may use the list of words later.
- Snippets (#22).

## How it works

A is what Rakta wrote. B is what the user fixed it to.

| Step | When | What happens |
| --- | --- | --- |
| 1. Favour | Every dictation | Recognition leans gently towards B, at the library's own strength. Built in #99 |
| 2. Always change | A is marked Always change | A becomes B every time. Built in #99 |
| 3. Known mishearing | A comes back exactly, and is not a real word ("versal") | A becomes B |
| 4. Near mishearing | A word that is not real looks like A or B ("versale") | Rakta listens again to that bit of audio. It becomes B only if B is heard |
| 5. Real word | A comes back exactly, and is a real word ("cloud") | It stays. If listening again hears B, Home offers B |

Steps 2 to 5 run once, after the key is released, on the text that is about to be saved. Live words show step 1 and step 2 only, so a word may change once at release. That already happens today when the full pass replaces live words.

Step 5 is only for an A the user has fixed before. A real word that merely looks like a name is never checked, so "mera" is never tested against Meera.

Steps 3 to 5 skip any word that is already B, and any place step 2 changed. Nothing Rakta wrote is changed again.

### What counts as a real word

A word is real if any of these knows it, whatever its capitals and with any "'s" removed:

- The Mac's spelling checker, in US, British or Indian English. It works offline and is part of macOS.
- Rakta's own Hindi and English lists in `core/letters_words.blood`.
- A word the user has favoured.

The speech pack makes no difference: both checks always apply. In Devanagari text, only Rakta's lists and favoured words apply. `core/` asks through a service with one question, "is this a word?", so Android can answer it in its own way. If the checker cannot answer, the word counts as real, which means it is left alone.

Words in history do **not** count as real. A name misheard ten times would otherwise protect its own misspelling.

Two words heard as one name ("cuber needs" for Kubernetes) are treated as real if both words are real.

### What looks alike

Compare letters only, in lower case: 1 minus the edit distance divided by the longer length. A word is near if that is at least 0.7 against A or B. Check single words, and pairs of neighbouring words with the space removed. Words in Devanagari are compared after Rakta's own conversion to English letters, whichever letters the user chose.

If two favoured words are near, listen for the nearer one only. If they are equally near, leave the word alone.

### Listening again

- Use the audio already in memory: from 0.3 seconds before the word to 0.3 seconds after it, favouring only B (with its Devanagari spellings in the Hindi pack).
- Strength 2.6 for the English pack and 2.0 for the Hindi pack.
- It agrees if B appears as a whole word.
- **Limits for step 4:** one place after another, earliest first, at most 300 ms in total. Start the next only if it fits in the time left, judging by how long the last one took. The first is judged by the length of its audio. Places that do not fit stay as they were heard.
- **Limits for step 5:** it runs **after** the words have been inserted, so it never adds to the wait and does not share step 4's time. At most 2 places in a dictation. It gives up if another dictation starts.
- If the library reports an error, or the audio is incomplete, the word stays.

Listening again is never used alone. Without the spelling check it heard "Claude" in everyday Hindi words such as हैं and कल.

## Learning

| The user does this | Rakta does this |
| --- | --- |
| Fixes A to B, and B is a name or unusual word | Changes that entry, and learns A and B |
| Fixes A to B, and B is an ordinary word ("there" to "their", "teh" to "the") | Changes that entry only. Nothing is learned |
| Changes a favoured B to a real word ("Nikhil" to "nickel") | See "When favouring is wrong" |
| Turns on Always change | Learns an exact swap, whatever the words are |
| Adds a word on the Words page | Learns it, with no test: the user asked for it. The form stays as it is |
| Changes a swapped word back | See below |

B is **ordinary** if its small-letter form is a real word, unless the user gave it a capital in the middle of a sentence. So "Claude" is learned, "Cursor" is learned mid-sentence, and "Their" at the start of a sentence is not. A B that is already favoured is always learned, so a second mishearing of it counts.

**Changing back.** History remembers which words Rakta changed in steps 2 to 4. In Fix a word, choosing one of them shows "Rakta heard versal" and a **Change back** button. That restores the entry and remembers "never turn versal into Vercel", which stops steps 3 to 5 for that pair. B is still favoured. If the word came from Always change, changing it back turns Always change off for that pair. Typing A by hand in place of B does the same as the button. Fixing A to B again lifts the block.

"Never" pairs are kept in their own list, not as corrections. So changing "versale" back blocks only that pair: "versal" still becomes Vercel, and "versale" does not appear on the Words page.

**When favouring is wrong.** Favouring can make Rakta hear Nikhil when the user said nickel. No swap happened, so there is nothing to block. After the user changes Nikhil to nickel, Fix a word shows one line: "Stop listening for Nikhil?" with **Stop** and **Keep**. Stop ends favouring and steps 3 to 5 for that name, and the Words page shows it as off, with a way to turn it on again. Keep is remembered, and it is not asked again for that pair. Rakta asks because nothing tested could separate the two words: favouring both still wrote Nikhil for nickel 3 times, and stopping lost all 6 Nikhils that favouring had won.

**Fixed twice.** When the user fixes the same A to the same B in a second dictation, Fix a word shows one line after saving: "Always change cloud to Claude?" with **Always change** and **No**. No is remembered, and it is not asked again for that pair.

## Suggestions

When step 5 hears B, the entry in Home gets one quiet line: "Did you mean Claude?" with **Change** and **Dismiss**.

- **Change** fixes that entry. It counts as a fix.
- **Dismiss** removes the line, and that pair is not suggested again. It does not stop steps 3 and 4.
- At most one for each entry, and never a notification or a sound. The app is not opened for it.
- Suggestions are kept in the history entry. Deleting the entry deletes them. Nothing is suggested when history is off.

## What is stored

All of it stays on the Mac.

- **`words.json`, version 2.** #99 is not merged, so its version can still grow. Each correction gains how many dictations it was fixed in and whether the name is off. A separate list holds, for each pair, what the user has settled: never swap, do not ask about Always change, do not ask about stopping, do not suggest. Fixing A to a different word leaves that list alone. Version 1 files still open, and their words become favoured, not swapped.
- **History entries** gain the list of changes Rakta made and the open suggestion. Entries without them still open. An older Rakta may ignore the new parts but must still show the text.
- **Audio** is not stored for this. It is dropped once step 5 ends.

Save the text before inserting it, as now. If anything in steps 3 to 5 fails, save and insert the text as it was heard. Never log the words, the audio or the pairs.

## Context comes second

The owner asked whether nearby words could help. They can, in one place: step 5, where A is a real word and the voice also allows B. "Put the drinks in the cooler" was heard as Kula, and only the other words settle it.

Version one does not use context to change words, because there is little to gain yet: deciding step 5 automatically would have put right 3 more of 120 test sentences and broken one more. So version one asks instead, and every answer is a labelled example on the user's own Mac.

Version two would let context turn a suggestion into a change, by counts and not a language model: which words stood beside A and beside B, and which app was in front, in entries the user has settled. It needs its own design and at least 30 answered suggestions to test on.

## Measured

On 1 January 2027, with the Mac's own voices. **Synthetic, not a result**: real speech will be harder. 15 names, each with a word that sounds like it; the fix is learned from one sentence and tested on another.

| English, 120 sentences each | Name right | Similar word made wrong |
| --- | --- | --- |
| Nothing learned | 40 | 0 |
| Favour only (#99 now) | 73 | 4 |
| Favour, and always swap A | 92 | 10 |
| **This design, steps 1, 3 and 4** | **89** | **4** |
| This design, if step 5 changed words by itself | 92 | 5 |

- All 4 wrong ones come from favouring, not from the new steps: nickel heard as Nikhil three times, cooler as Kula once. That is why Rakta offers to stop listening for a name.
- The time limit in step 4 was not applied here. With it, a few names may be missed when a dictation has several.
- The new steps changed nothing in 68 sentences that had nothing to do with the names.
- The spelling limit of 0.7 and the strengths were chosen on these same clips, so new clips must confirm them.

| Listening again | English | Hindi |
| --- | --- | --- |
| Time for one place, typical | 180 ms on one core, with four running at once | 140 ms |
| Everyday words heard as a name, without the spelling check | not measured | 8 of 230 at strength 2.6, 1 of 230 at 2.0 |

Listening to the whole dictation instead of a slice took about 475 ms and found one more name.

Not measured yet: the whole design in Hinglish, real voices, and how often suggestions are useful.

## Approaches considered

| Approach | Seen in | Good | Bad |
| --- | --- | --- | --- |
| Swap A for B every time | Rakta today | Simple and predictable | The hard switch this replaces |
| Swap anything that looks like B | Handy | Finds new misspellings | Turns "mera" into Meera and "rasta" into Rakta |
| Only favour B | #99 | The voice decides | Misses 47 of 120 names |
| **Spelling and voice must agree** | TypeWhisper does something close | Nearly as many names as always swapping, without the damage | More work, and a short wait on some dictations |
| Ask a language model | Several apps | Understands context | Slow, large, and can rewrite what was said |

The owner chose the fourth, with fixes made inside Rakta as the only source of learning.

## It is done when

Each is a test that can fail. A computer voice is enough unless it says otherwise.

- [ ] **Names:** at least 85 of the 120 English sentences above come out right.
- [ ] **Similar words:** no more than 4 of 120 are made wrong.
- [ ] **New clips:** 10 names and 60 sentences not used to choose the limits. Steps 3 and 4 make no correct word wrong.
- [ ] **Hinglish:** 100 everyday Hinglish sentences, with 20 names saved that include Meera, Rakta and Neeto. Steps 3 and 4 change no correct word. "Mera", "rasta", "raat" and "neeta" are among them.
- [ ] **Wait:** release to text is unchanged when nothing looks like a favoured word, and at most 300 ms longer otherwise, on the owner's Mac.
- [ ] **Changing back:** the same swap does not happen again in the next dictation, or after Rakta restarts. Other mishearings of the same name still work.
- [ ] **Stop listening:** after Stop, the name is never favoured or swapped in, until it is turned on again.
- [ ] **Failures:** if listening again or the spelling checker fails, the text is saved and inserted as heard.
- [ ] **Old files:** version 1 `words.json` and existing history open with nothing lost.
- [ ] **The owner's voice:** about 20 short sentences, half of them Hinglish, including names and the words they are confused with. No correct word is made wrong by steps 3 and 4. Then a week of normal use.

If the Hinglish test fails, steps 3 and 4 stay off for the Hindi pack until it passes. Favouring, Always change and suggestions still work there.

## Order of work

1. Finish #99: favouring, Always change, and the fuller `words.json`. Merge it after #96.
2. A repeatable measuring tool in `tools/`, starting from the sentences at the end of this document, with the audio made on the spot.
3. Steps 3 and 4, the list of changes in history, and Change back.
4. Step 5, suggestions, and the "fixed twice" question.

Rakta is usable after each one. 3 ships only if its tests pass.

## Left to the builder

File layout, names and types, how the new history fields are written, the exact look of the new lines in Home within `design/tokens.json`, and how the tests are split.

## The test sentences

Each was spoken by the Mac voices Samantha, Daniel, Rishi and Karen, with 0.3 seconds of silence at each end. The mishearing is learned from one name sentence and tested on the other, both ways round, with the same voice. All 15 names are favoured at once.

| Name | Name said | Similar word said |
| --- | --- | --- |
| Claude | I asked Claude to write the letter. Claude found the mistake in my code. | There is a dark cloud over the hill. We moved the files to the cloud last week. |
| Neeto | I work at Neeto on the calendar team. Neeto released a new version today. | Her desk is always neat and clean. That was a neat trick. |
| Rakta | I wrote this message with Rakta. Rakta runs on my laptop. | The rocket reached space in ten minutes. They built a small rocket at school. |
| Redis | Store the session in Redis. Redis went down last night. | Measure the radius of the circle. The radius is about ten metres. |
| Vercel | We deploy the site on Vercel. Vercel sent us a new invoice. | The vessel left the harbour at noon. Blood flows through the vessel. |
| JSON | Send the answer as JSON please. The file is written in JSON. | Jason is coming to dinner tonight. I met Jason at the station. |
| Meera | We watched the film with Meera. Meera called me this morning. | We watched the film with Myra. Myra called me this morning. |
| Postgres | We keep the orders in Postgres. Postgres is faster than before. | The children sat on the grass. Please cut the grass on Sunday. |
| Prisma | We read the table with Prisma. Prisma has a new release. | He spent two years in prison. The old prison is a museum now. |
| Kula | We are meeting the Kula team today. Kula makes hiring software. | The evening is cooler than the morning. Put the drinks in the cooler. |
| Supabase | The login uses Supabase now. Supabase has a free plan. | The soup is too hot to eat. I made tomato soup for lunch. |
| Ankur | Ankur will join the call at five. Please send the report to Ankur. | Drop the anchor near the beach. The anchor weighs fifty kilos. |
| Shweta | Shweta will join the call at five. Please send the report to Shweta. | She wore a red sweater to work. This sweater is too small for me. |
| Nikhil | Nikhil will join the call at five. Please send the report to Nikhil. | The coin is made of nickel. Nickel is a hard metal. |
| Tailwind | The page is styled with Tailwind. Tailwind makes this easy. | She told us a long tale about the sea. It was a sad tale. |
