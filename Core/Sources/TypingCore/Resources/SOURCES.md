# Sources of the practice texts

## words-en.txt
- Source: FrequencyWords by Hermit Dave, `content/2018/en/en_50k.txt` (word and count, from OpenSubtitles 2018)
  https://github.com/hermitdave/FrequencyWords
- Licence: content CC-BY-SA-4.0 (code MIT). Attribution: "English word list derived from FrequencyWords by Hermit Dave (https://github.com/hermitdave/FrequencyWords), based on OpenSubtitles 2018, licensed CC BY-SA 4.0." Share-alike applies to this derived list (words-en.txt).
- Processing: first 1000 entries in frequency order that are a-z only and appear in lower case in the Mac's word list (/usr/share/dict/words), which leaves out names; single letters other than "a" and "i", contraction pieces (don, t, ll ...), filler sounds (uh, yeah ...) and swear and violence words removed.
- (27 Nov 2026: replaced the first list, google-10000-english, whose licence advises against wider use.)

## words-sv.txt
- Source: FrequencyWords by Hermit Dave, `content/2018/sv/sv_50k.txt` (word and count, from OpenSubtitles 2018)
  https://github.com/hermitdave/FrequencyWords
- Licence: content CC-BY-SA-4.0 (code MIT). Attribution: "Swedish word list derived from FrequencyWords by Hermit Dave (https://github.com/hermitdave/FrequencyWords), based on OpenSubtitles 2018, licensed CC BY-SA 4.0." Note: share-alike applies to this derived list (words-sv.txt).
- Processing: first 1000 entries in frequency order that are a-z plus a-umlaut, a-ring, o-umlaut only, with first names, English words, swear words, abbreviations and single letters (except "i" and "å") removed.

## quotes.json
- 60 English and 40 Swedish quotes. All authors died before 1950 or the quote is a traditional proverb.
- Checked against: English Wikiquote (https://en.wikiquote.org) pages of each author, Swedish Wikiquote (https://sv.wikiquote.org: author pages and the page "Svenska ordspråk", from which the Swedish proverbs are taken), and Project Gutenberg texts (Walden, Rasselas, Essays by Emerson, The Picture of Dorian Gray, Areopagitica, Alice's Adventures in Wonderland, Jane Eyre).
- The three English proverbs/folk sayings (journey of a thousand miles, one who asks a question, he who is afraid of asking) are traditional and carry the author "Proverb"; the line "If at first you don't succeed, try, try again" is credited to W. E. Hickson.
- Translated authors (Confucius, Seneca) are given in the public-domain English renderings in common use.

## openings.json
- 12 English openings, copied from Project Gutenberg plain texts (https://www.gutenberg.org, mirror gutenberg.pglaf.org): Pride and Prejudice (1342), Moby-Dick (2701), Emma (158), Alice's Adventures in Wonderland (11), Great Expectations (1400), Jane Eyre (1260), Wuthering Heights (768), The Adventures of Sherlock Holmes (1661), The Wonderful Wizard of Oz (55), Little Women (514), Adventures of Huckleberry Finn (76), The Wind in the Willows (289).
- 8 Swedish openings, copied from Swedish Wikisource (https://sv.wikisource.org), which holds the public-domain texts: Det går an (Almqvist), Den allvarsamma leken, Doktor Glas and Martin Bircks ungdom (Söderberg), Nils Holgerssons underbara resa genom Sverige, Gösta Berlings saga, Kejsarn av Portugallien and Jerusalem (Lagerlöf).
- Typographic changes only: curly quotes and guillemets to straight quotes, dashes to " - ", underscores (italics) and page marks removed, whitespace joined into one line; the first word of Gösta Berlings saga, set in capitals in the source, is written normally. Original (old) spelling is kept.
- All books are in the public domain (authors died before 1950).
