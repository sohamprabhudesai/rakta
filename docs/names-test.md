# Measuring names

`scripts/names-test.sh` measures how often saved names come out right, and how often they appear when something else was said. The Mac's own voices read the sentences, and the app's own code listens. **Synthetic, not a result**: real speech will be harder.

```sh
scripts/names-test.sh            # everything
scripts/names-test.sh hinglish   # or design, new, unrelated, several
```

One set takes about a minute. Everything takes about 2 minutes, and 4 the first time or after the sentences change. A busy Mac can double that. It runs at low priority. The clips and `report.md`, which lists every miss, are in `build/names-test/`.

| Set | What it has | Names saved |
| --- | --- | --- |
| `design` | The 15 names and 120 sentences in the design, in four voices | 15 |
| `new` | 10 other names and 60 sentences, in four voices. No limit was chosen on them | 10 |
| `hinglish` | 20 names with two sentences each, and 100 everyday sentences without them | 20 |
| `unrelated` | 17 English sentences about other things, in four voices | 15 |
| `several` | 5 sentences with four to six of the design's names each, in four voices | 15 |

- Each name is taught by what Rakta heard in one sentence, and tested on another in the same voice. All names in the set are saved at once.
- Every name is saved, even one the app would not learn from that fix.
- A name in the `hinglish` set that is also an ordinary word, such as अंकुर, counts as said when the sentence has that word.
- The sentences are in `tools/names-test/sentences.txt`. **Do not change a limit or a word list because of a miss in `new`, `hinglish` or `several`.** Write new sentences first, or the numbers stop meaning anything.

- Words are first listened to without the time limit, so a busy Mac does not change the counts. Sentences with a doubtful word, and some without, are then timed as the app runs them, one at a time and with the limit.
- **Made worse** means the sentence is further from what was said than it was after favouring alone.

## Results

On 1 January 2027, on an M4. Step 1 is favouring. Steps 3 and 4 are known and near mishearings.

| Sentences | Steps | Name right | A name that was not said | Changed by steps 3 and 4 | Made worse by steps 3 and 4 |
| --- | --- | --- | --- | --- | --- |
| design | none | 40 of 120 | 0 of 120 | - | - |
| design | 1 | 73 of 120 | 4 of 120 | - | - |
| design | 1, 3, 4 | 89 of 120 | 4 of 120 | 16 of 240 | 0 of 240 |
| new | none | 42 of 120 | 0 of 120 | - | - |
| new | 1 | 86 of 120 | 1 of 120 | - | - |
| new | 1, 3, 4 | 94 of 120 | 1 of 120 | 8 of 240 | 0 of 240 |
| hinglish | none | 14 of 40 | 0 of 100 | - | - |
| hinglish | 1 | 19 of 40 | 1 of 100 | - | - |
| hinglish | 1, 3, 4 | 22 of 40 | 1 of 100 | 3 of 140 | 0 of 140 |
| unrelated | 1, 3, 4 | - | 0 of 68 | 0 of 68 | 0 of 68 |
| several | 1, 3, 4 | - | 0 of 20 | 14 of 20 | 0 of 20 |

None of the 100 everyday Hinglish sentences was changed by steps 3 and 4. The 3 that changed are about names.

| Time added after release | How many | Middle | Longest |
| --- | --- | --- | --- |
| Nothing like a name | 56 | 0 ms | 3 ms |
| Listened again | 43 | 136 to 154 ms | 255 to 261 ms |

Those are three runs while the Mac had other work, at a load of 6 to 9. Two later runs at a load of 4 to 8 stayed at 253 ms or less. The time limit changed 6 of the 43, all in `several`: it leaves room for about one name. Before Rakta gave up on slow places, a load of 8 to 17 took single places past 300 ms, up to 565 ms. The last step of listening cannot be stopped, so that can still happen on a very busy Mac.

| Suggestions | Made | Right |
| --- | --- | --- |
| design | 6 | 4 |
| new | 5 | 5 |
| hinglish | 2 | 2 |
| unrelated | 0 | - |
| several | 5 | 5 |

Both wrong ones were "cooler" heard as Kula. None was made in the 100 everyday Hinglish sentences.
