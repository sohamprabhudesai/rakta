# Measuring names

`scripts/names-test.sh` measures how often saved names come out right, and how often they appear when something else was said. The Mac's own voices read the sentences, and the app's own code listens. **Synthetic, not a result**: real speech will be harder.

```sh
scripts/names-test.sh            # everything
scripts/names-test.sh hinglish   # or design, new, unrelated
```

One set takes under a minute. Everything takes about 100 seconds, and about 3 minutes the first time. It runs at low priority. The clips and `report.md`, which lists every miss, are in `build/names-test/`.

| Set | What it has | Names saved |
| --- | --- | --- |
| `design` | The 15 names and 120 sentences in the design, in four voices | 15 |
| `new` | 10 other names and 60 sentences, in four voices. No limit was chosen on them | 10 |
| `hinglish` | 20 names with two sentences each, and 100 everyday sentences without them | 20 |
| `unrelated` | 17 English sentences about other things, in four voices | 15 |

- Each name is taught by what Rakta heard in one sentence, and tested on another in the same voice. All names in the set are saved at once.
- Every name is saved, even one the app would not learn from that fix.
- A name in the `hinglish` set that is also an ordinary word, such as अंकुर, counts as said when the sentence has that word.
- The sentences are in `tools/names-test/sentences.txt`. **Do not change a limit or a word list because of a miss in `new` or `hinglish`.** Write new sentences first, or the numbers stop meaning anything.

## Results

On 1 January 2027, with favouring only.

| Sentences | Names saved | Name right | A name that was not said |
| --- | --- | --- | --- |
| design | no | 40 of 120 | 0 of 120 |
| design | yes | 73 of 120 | 4 of 120 |
| new | no | 42 of 120 | 0 of 120 |
| new | yes | 86 of 120 | 1 of 120 |
| hinglish | no | 14 of 40 | 0 of 100 |
| hinglish | yes | 19 of 40 | 1 of 100 |
| unrelated | yes | - | 0 of 68 |

With names saved, 4 of the 100 everyday Hinglish sentences changed, and none of the 68 unrelated ones.
