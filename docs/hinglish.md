# Hinglish in English letters

The Hindi pack writes Hindi, and many English words, in Devanagari. `core/letters.blood` turns that into what people type: “इस मंथ का बजट 50 हज़ार रुपये है.” becomes “Is month ka budget 50 hazaar rupaye hai.”

The app uses it with the Hindi pack. English letters are the default; `scripts/run-mac.sh devanagari` keeps Devanagari, and `scripts/run-mac.sh latin` goes back. The English pack's text is never converted.

## How a word is spelled

The first match wins:

1. A spelling the user taught (`Letters.teach`). The dictionary in task 2.3 can use this.
2. Names and common Hindi words whose usual spelling breaks the rules: नहीं is “nahi”, क्योंकि is “kyunki”.
3. English words: मीटिंग is “meeting”. Small spelling differences are allowed in longer words, and so are endings (“meetings”, “teacheron”) and joined words (“headlight”).
4. Words the user has fixed, if they sound like this one: नीटो is “Neeto” once Neeto is favoured.
5. Rules for everything else: silent vowels are dropped, nasal sounds become n or m, and long vowels are doubled only where people usually do.

A word is spelled the same wherever it appears, apart from a capital at the start of a sentence. So live words do not change spelling as more is heard. `Letters.write` takes a whole text; `Letters.write_next` takes one piece at a time.

Text already in English letters, numbers and punctuation are left alone. “।” becomes a full stop and Devanagari digits become 0 to 9.

## The word lists

`core/letters_words.blood` has about 3,570 Devanagari spellings in 90 KB: 290 names, 620 Hindi words and 2,500 English words. They were written for Rakta, not copied from another list. Each line is the English-letter spelling, then the Devanagari forms.

`core/everyday.blood` is different. It has about 1,000 everyday Hindi words, and 160 verbs with their endings, that the rules already spell well. Nothing is converted with it. Rakta uses it only to tell real words from misheard names.

## Accuracy

Measured once, on 31 December 2026, on 120 sentences that were written separately and not looked at while the converter was built. The version measured is commit `87bef61`.

| Speech | Words | Wrong | Error rate |
| --- | --- | --- | --- |
| Hindi | 502 | 6 | 1.2% |
| Mixed Hindi-English | 595 | 20 | 3.4% |
| Marathi | 104 | 13 | 12.5% |

- This measures spelling only, on typed Devanagari. It says nothing about how well speech is heard.
- Every word counts, including the easy ones and those already in English letters. A word is right if it matches any listed spelling, and some lists are generous. Capitals are ignored.
- An AI model wrote both the sentences and the word lists, so they may share habits. Real speech may do worse.

The mistakes were then read and the general ones fixed. The same sentences now give 3, 5 and 8 wrong words. **Do not quote those as accuracy**: the sentences are no longer unseen. A new figure needs new sentences.

| File in `tests/hinglish/` | Use |
| --- | --- |
| `build.txt` | 107 sentences used while building. Not a measure of accuracy. |
| `check.txt` | The 120 sentences above. Now a guard against getting worse. |

The 100 sentences in [speech-test.md](speech-test.md) are not counted here, because they were read before the converter was designed.

See every mistake with `blood test core -k hinglish --show-output`.

## Speed

On an M4 Mac, four sentences take about 0.012 ms. Loading the lists takes about 2 ms, once.

## Known limits

- Words that mean two things get one spelling: बस is always “bas”, never “bus”, and पे is “pe”, never “pay”.
- English words not in the list are spelled by sound: ब्लॉकर्स becomes “blocars”. Fixing the word teaches Rakta its spelling; see `docs/ARCHITECTURE.md`.
- Names that are also ordinary words stay lowercase, such as कविता. So do names with a Marathi ending, such as पुण्याला.
- Words the pack hears wrongly stay wrong.
- Marathi is readable, but follows Hindi spelling habits.
