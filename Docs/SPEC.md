# AMS Typing Tutors 0.1 (build 1) — specification

A Mac app (macOS 26) that teaches touch typing. The rules live in `Core/` (package `TypingCore`), the screens in `App/`.

## 1. Pages

| Part | Shortcut | Colour | What it is |
|---|---|---|---|
| Today | ⌘1 | #F2762E | Goal ring, streak, next lesson, daily challenge, 7-day speed, weakest keys, quote |
| Learn | ⌘2 | #2F6FEB | The course of 30 lessons |
| Practice | ⌘3 | #2FA84F | Free typing against the clock |
| Arcade | ⌘4 | #9B4DDB | Ghost race, Falling words, Daily challenge, Word sprint |
| Statistics | ⌘5 | #D6409F | All your typing |
| Settings | ⌘6 | #6B7280 | Sound, goal, languages, typing, keyboard, help, data |

The side bar lists the parts (Settings at the bottom), shows the version, and a flame with the streak next to Today when the streak is above 0. Window: default 1120 × 860, minimum 980 × 720. A "Go" menu has the six parts with ⌘1 to ⌘6.

## 2. The course

Four stages: Home row, Top row, Bottom row, "Capitals, numbers and real text". A lesson opens when it is lesson 1 or the lesson before has at least one star. The lesson to do next is the first one without a star (else the last one).

| # | Stage | Kind | Title | New keys | Target wpm |
|---|---|---|---|---|---|
| 1 | Home row | new keys | Index fingers | F J | 10 |
| 2 | Home row | new keys | Middle fingers | D K | 10 |
| 3 | Home row | new keys | Ring fingers | S L | 10 |
| 4 | Home row | new keys | Little fingers | A Ö | 12 |
| 5 | Home row | new keys | Stretch inwards | G H | 12 |
| 6 | Home row | new keys | Little finger reach | Ä | 12 |
| 7 | Home row | review | Review: home row | – | 14 |
| 8 | Top row | new keys | Up with the middle fingers | E I | 14 |
| 9 | Top row | new keys | Up with the index fingers | R U | 14 |
| 10 | Top row | new keys | Index reach and ring finger | T O | 15 |
| 11 | Top row | review | Review: the first top keys | – | 16 |
| 12 | Top row | new keys | Inner reach and little finger | Y P | 16 |
| 13 | Top row | new keys | Ring finger and little finger | W Å | 16 |
| 14 | Top row | new keys | Top corner | Q | 16 |
| 15 | Top row | review | Review: top row | – | 18 |
| 16 | Bottom row | new keys | Down with the index finger | N M | 18 |
| 17 | Bottom row | new keys | Index finger, down and in | V B | 18 |
| 18 | Bottom row | new keys | Middle fingers down | C , | 18 |
| 19 | Bottom row | new keys | Ring fingers down | X . | 18 |
| 20 | Bottom row | new keys | Little fingers down | Z - | 18 |
| 21 | Bottom row | review | Review: every letter | – | 20 |
| 22 | More | capitals | Capitals with Shift | – | 20 |
| 23 | More | sentences | Sentences | – | 20 |
| 24 | More | numbers | Numbers 1 to 5 | 1 2 3 4 5 | 18 |
| 25 | More | numbers | Numbers 6 to 0 | 6 7 8 9 0 | 18 |
| 26 | More | symbols | Question and exclamation | ? ! | 20 |
| 27 | More | symbols | Colon, quotes and brackets | : ; " ( ) | 20 |
| 28 | More | quotes | Real text: quotes | – | 22 |
| 29 | More | openings | Real text: book openings | – | 22 |
| 30 | More | test | Final test | – | 25 |

The key places follow the Swedish layout (Å Ä Ö, the keys are placed by the Mac's physical key numbers). Headlines on the lesson card: "New letter: F", "New letters: F and J", "New numbers: 1 2 3 4 5", "New signs: ? !"; other kinds show their title.

### Stars
- Pass accuracy: 95 % (0.95).
- 1 star: speed ≥ target and accuracy ≥ 95 %.
- 2 stars: speed ≥ target + 5 and accuracy ≥ 97 %.
- 3 stars: speed ≥ target + 10 and accuracy ≥ 98 %.
- Otherwise 0. A lesson keeps its best stars, best speed, best accuracy and the number of tries. Total stars possible: 90.

### Lesson length (characters)
| Stage | Characters |
|---|---|
| Home row | 120 |
| Top row | 160 |
| Bottom row | 180 |
| More | 200 |

## 3. Speed, accuracy, time

- The cursor waits for the right key. A wrong key is counted, the place is marked as missed, and you cannot type past it.
- Return counts as the right key for a line break in the text.
- Words per minute: 5 characters = 1 word. Untimed run: (characters typed right − 1) ÷ 5 ÷ minutes, minutes from the first key to the last right key; needs at least 2 characters and more than 0.5 s, otherwise 0.
- Timed run, live: characters ÷ 5 ÷ minutes since the first key. Timed run, final: characters ÷ 5 ÷ seconds used.
- Accuracy: right presses ÷ (right presses + wrong presses). Shown as whole percent, rounded down.
- Speed chart: speed in slices of 5 seconds. A slice is shown when it lasts more than 0.5 s.
- A run with fewer than 5 characters is not saved.

## 4. Mastery, weak keys

- Per key and per pair of keys the app keeps: presses, first-press misses, timed presses, total seconds, a recent time and a recent miss rate. Each new press moves the recent values 10 % towards it (new = old × 0.9 + press × 0.1).
- A time counts only when the press and the one before were right and the gap is between 0 and 2.0 seconds.
- Key speed: 12 ÷ recent seconds (one press = one fifth of a word).
- Mastery (0 to 1): below 5 presses = 0 (0.1 when at least one press); else min(1, key wpm ÷ target) × min(1, recent accuracy ÷ 0.95). The lesson tile shows the average over the lesson's new keys (or the weak keys in a review).
- Weakness = recent miss rate × 4 + slowness, where slowness = max(0, 1 − key wpm ÷ target), or 0.5 when the key has no time yet. Target = the target wpm of the current lesson (20 if none).
- Weakest keys: letters with at least 8 presses, highest weakness first (3 on Today, Practice and lessons). Tricky pairs: at least 6 presses, target 20 wpm, top 5. Pairs: only two typed characters without a space; the 400 most typed pairs are kept when there are more than 600.
- Keys to watch (after a run): letters of the run, sorted by recent miss rate × 4 − key wpm ÷ 100, top 3.

## 5. Streak and daily goal

- Daily goal: 5, 10 (default), 15 or 20 minutes.
- Minutes of a day = all run seconds of that day ÷ 60.
- A day counts when its minutes reach the goal. Streak = days in a row that count. Today counts once reached; until then the streak runs up to yesterday, so it is not lost in the morning. Best streak = the longest row ever.
- Practice days: 12 weeks, 7 rows; goal reached = full colour, some practice = 35 % colour.

## 6. Making the texts

- Words: 1,000 most common English and 1,000 Swedish words (lower case). A built-in short list is used if a list file is missing.
- Languages (Settings): English, Swedish or both (at least one). With both, the words take turns, duplicates dropped.
- Lesson words: 2 to 9 letters, only letters known at that lesson.
- New-key lessons: words are picked 3 × more likely per focus letter they hold (weight 1 + 3 × count of focus letters), where focus = the new letters plus your weak keys known so far. Never the same word twice in a row. When 12 or more words fit, 25 % of the parts are letter groups (2 to 4 letters, new letters in twice as often); with fewer, all parts are groups.
- Review lessons: focus = your weak keys; 10 % letter groups (all groups when under 12 words fit).
- Capitals: 60 words, half of them at random with a capital.
- Sentences: 3 to 7 words each, first word capital, ends with a full stop, a comma after the third word in half of the longer ones (more than 4 words).
- Numbers: words and groups of 1 to 4 digits made from the lesson's digits and the digits learnt earlier.
- Symbols: a sign is put round or after a word in 60 % of the words: ( ) round the word, " round the word, - between two words, others after the word.
- Quotes lessons: quotes of your languages, one after another until the text is long enough. Openings: one book opening. Final test: 80 common words from the top 300.
- Practice: common words from the top 200 (count = (seconds × 12 + 200) ÷ 5); quotes; openings; weak keys (words holding your weak keys; needs 5 such words, else common words). Word sprint: 160 words from the top 150.
- Parts are added until the text reaches the lesson length, so it ends on a whole word.

### Cleaning of text
Curly quotes become straight; long and short dashes become -; "…" becomes "..."; line breaks, tabs and hard spaces become one space; double spaces collapse; an accented letter with no key of its own loses the accent (é → e on a Swedish keyboard); anything without a key is left out.

### Daily challenge
One quote or book opening a day, the same all day: all passages of your languages are sorted, and the day number × 7919 modulo the count picks one. Today also shows a quote of the day (day number × 31).

## 7. The typing screen

- Head card (colour of the part): lesson number and stage, the lesson headline, the letters you know (at most 8 of the older ones when more than 10) and the new ones, and the way back (Course, Practice or Arcade).
- Tiles: Speed, Accuracy, Time (Time left in timed runs), and a fourth tile by kind: lesson = how well the new letters are learnt; Word sprint = Points with the multiplier; Ghost race = letters ahead or behind; Daily = best today; Practice = your best.
- Cursor colour = finger of the next letter (red after a wrong key). Typed right = normal; missed = red and underlined; next letter after a wrong press = red on a pale red ground; not yet typed = faint.
- Hint line under the hands: the next key, its finger in words, "Shift with the …" for capitals, and "Esc = start again · Tab = new text".
- Keys: Esc = same text again; Tab = new text; Return after a run = go on (next lesson when this one has a star, else a new text).
- Fading: while you type (a key within the last 2 seconds) the head card, tiles and side bar fade to 35 %, if "Fade" is on (default on).
- The clock starts with the first key.
- Menu shortcuts (⌘ or ⌃) and keys typed into a sheet go their normal way.
- Typewriter sound pack: a bell at the end of each line.

## 8. Keyboard and hands

The keyboard is drawn from the layout set on this Mac (14.5 key widths wide, at most 52 points per key); Swedish – Pro is used when the layout cannot be read or has fewer than 20 letters. Rows: numbers, top, home, bottom, space. F and J carry a bump. Keys are placed by the Mac's physical key numbers (ISO keyboard).

### Finger colours
| Finger | Colour |
|---|---|
| Left little | #D6409F |
| Left ring | #F08A24 |
| Left middle | #E0A800 |
| Left index | #3FA34D |
| Thumb | #8E8E93 |
| Right index | #2F6FEB |
| Right middle | #6E56CF |
| Right ring | #A855F7 |
| Right little | #9A6230 |

Capitals use the Shift on the other hand (left little finger for a right-hand key, right little finger for a left-hand key). Red (#E5484D) means only a mistake.

### Key looks (lessons and practice)
Known keys: finger colour at 20 % fill, 40 % edge. Not yet learnt keys: 7 % fill, 18 % edge, pale letter. New keys of the lesson: dashed edge in full finger colour, bold. Next key: full colour, white letter, soft glow. Pressed key: a small press; a wrong key: red. In the last stage (capitals, numbers and real text) all keys count as known.
Statistics keyboard: red from 8 % to 83 % strength; 17 % missed or more = full red; keys never typed are plain.
Hands: drawn with skin #F7EFE7 (day) / #3A3632 (night) and edge #C4B2A0 / #8A7E72; the finger to use is filled in its colour. "Show the hands" can be switched off.

## 9. Arcade

### Ghost race
- 8 tracks: quotes of 80 or more characters, sorted, the first 8 of your languages.
- The next track offered is the first without a ghost, else a random one.
- First time the ghost runs at an even pace of 25 wpm (characters per second = 25 × 5 ÷ 60). Later it replays your best run character by character.
- A faster finish (a finished run only) replaces the ghost. "You beat the ghost!" / "The ghost was faster".

### Falling words
- Words of your languages from the top 400, 3 to 9 letters, all typeable on the layout.
- 3 lives. A word on the floor costs one life. The game ends at 0 lives.
- Fall time top to floor: 9 s at level 1, 10 % less each level (9 × 0.9^(level − 1)), never under 3 s.
- A new word every 2.2 s at level 1, × 0.88 each level, never under 0.8 s; the first after 0.3 s.
- Level up every 8 words cleared.
- A word is picked by its first letter (the lowest one first) and typed to the end. A wrong key while a word is picked, or a first letter that matches no word, is a mistake. Space is ignored between words.
- Points per word: letters × 10 × level (a one-letter word: 10 × level).
- Best points are kept. Records are saved when at least one letter was typed. Esc = new game; Return or Space starts.

### Daily challenge
Today's passage, typed through once. The best of today shows on the card and the tile.

### Word sprint
- 60 seconds of common words (160 words from the top 150).
- Each word typed without a mistake grows the combo by 1; a mistake sets it to 0 at once.
- Multiplier = 1 + min(combo, 20) ÷ 10, from ×1.0 up to ×3.0 at 20 clean words.
- Points per word = round(letters × 10 × multiplier), counted when the space (or the last letter) is typed.
- Result shows points, words, best combo and your best points.

## 10. Records and what counts

- A personal best is a faster speed than an earlier best of the same mode, with a run of at least 10 seconds, for Practice, Daily, Ghost and Sprint (not lessons, not Falling words). It plays the record sound and confetti.
- Falling words does not count in speed statistics.
- Every run counts toward the daily goal, Arcade included.
- History: the last 5,000 runs are kept.

## 11. Statistics page

Tiles: Speed (average of the last 10 runs of 10 seconds or more, not Falling words), Best speed, Accuracy (average over the last 30 days, per day weighted by characters), Streak. Cards: Speed and accuracy over 30 days (day points weighted by characters), Your keyboard (heat), Weakest keys, Tricky letter pairs, Personal bests (Practice, Daily challenge, Ghost race, Word sprint, Lesson), Course (stars of 90, lessons of 30), Practice days.

## 12. Sounds

All sounds are made by the app itself (no sound files), 44.1 kHz, 8 players, 4 slightly different variants of each sound.

| Pack | Key sound |
|---|---|
| Soft mechanical (default) | deep low thock, 150 Hz body, short soft click |
| Typewriter | sharp strike, metal ring at 2,300 Hz, bell at line end |
| Bubbles | a short rising pop |
| Crisp click | a bright short tick (40 ms) |
| No key sound | silent keys |

Space has its own deeper sound in each pack. A soft low sliding tone on a mistake (on by default, can be switched off, no buzzer). Success chord at the end of a run; a two-note star sound when a lesson gets a new star; a four-note record chord for a new best. Volume 0 to 100 % (default 60 %). "Try" plays four keys.

## 13. Settings

| Setting | Values | Default |
|---|---|---|
| Key sound | 5 packs | Soft mechanical |
| Volume | 0–100 % | 60 % |
| Soft tone on a mistake | on / off | on |
| Daily goal | 5 / 10 / 15 / 20 min | 10 |
| Languages | English, Swedish (at least one) | both |
| Fade while typing | on / off | on |
| Show the hands | on / off | on |
| Practice length | 30 s / 1 min / 2 min (on the Practice page) | 60 s |

Also: Keyboard (name, "Read again"), How it works (0.1.1: its first line `guide-course` "Course: learn it with a practice screen" opens https://claude.ai/artifact/DjhmuD3iMGdnATN3XF7VBG), What's new, Your data (Show in Finder), the version. Every change applies and is saved at once.

## 14. Part colours
Card colours of Learn's four stages: #2F6FEB, #6E56CF, #9B4DDB, #D6409F. Practice sources: words #2FA84F, quotes #F2762E, openings #2F6FEB, weak keys #D6409F. Arcade games: Ghost race #6E56CF, Falling words #2F6FEB, Daily challenge #F2762E, Word sprint #D6409F. Amber for stars #E0A800. Accuracy tiles #2FA84F, time tiles #F08A24, mastery and points #9B4DDB.

## 15. Data

- One JSON file `progress.json` in `~/Library/Application Support/AMS Typing Tutors/` (format 1): settings, lessons, key and pair numbers, runs, ghosts, Arcade bests.
- Safety copies: before the first save of a day, the file as it was is copied to `Safety copies/progress-yyyy-MM-dd.json` (only if it can be read). The newest 7 are kept.
- Tolerant reading: every field has a default, so older, newer and partly filled files open. A file that cannot be read is kept as `progress-unreadable-<time>.json` and the newest readable safety copy is used; if none, a fresh start.
- Saves are atomic. Nothing leaves the Mac; there is no account and no network use.

## 16. Picture mode
`"AMS Typing Tutors" --pictures <folder>` draws every page with invented values (lessons 1–3 done, 14 days of practice, a few weak keys; never your own), by day and by night, as `<name>-day.png` and `<name>-night.png` at 1120 × 860 points, twice the size, then quits and saves nothing. Names: today, learn, lesson, result, practice, arcade, ghost, falling, statistics, settings. Texts use a fixed seed and the sound is muted. `-sample` opens the app with the invented values (nothing saved); `-part <name>` opens a part.

## 17. Tests
Rule tests in `Core/Tests/TypingCoreTests/RulesTests.swift` (run `swift test --package-path Core`): Swedish keys and fingers; the course opens letters in order; stars need accuracy first; the run waits for the right key; adding a lesson gives stars, opens the next and learns keys; a personal best only beats an earlier best; streak and the morning; weakest keys; lesson text uses only known letters; the cleaner; the daily challenge is stable; sprint combo; falling words; ghost; store safety copy and fallback; old or partial files.
