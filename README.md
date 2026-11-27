# AMS Typing Tutors

A Mac app that teaches touch typing with all ten fingers, on your own keyboard. A course of 30 lessons from the home row to real texts, free practice, four Arcade games (Ghost race, Falling words, Daily challenge, Word sprint) and statistics. Version 0.1 (build 1).

## Build
```
xcodegen generate
open AMSTypingTutors.xcodeproj
```
The rules live in `Core/` (package `TypingCore`), the screens in `App/`. The full specification is `Docs/SPEC.md`.

## Rule tests
```
swift test --package-path Core
```

## Pictures for How it works
```
"AMS Typing Tutors" --pictures <folder>
```
Draws every page with invented values, by day and by night (`<name>-day.png`, `<name>-night.png`), then quits. Nothing is saved.

## Where the data lives
`~/Library/Application Support/AMS Typing Tutors/progress.json`, with a safety copy each day (the last 7) in `Safety copies`. Nothing leaves the Mac.

## Credits
- Word lists (`words-en.txt`, `words-sv.txt`): derived from FrequencyWords by Hermit Dave (https://github.com/hermitdave/FrequencyWords), based on OpenSubtitles 2018, licensed CC BY-SA 4.0; the two derived lists are shared under the same licence.
- Quotes: authors who died before 1950, or traditional proverbs (English and Swedish Wikiquote).
- Book openings: public-domain texts from Project Gutenberg and Swedish Wikisource.
- Every source, with links: `Core/Sources/TypingCore/Resources/SOURCES.md`.
- Icons: the AMS Icon Library (github.com/marsch124/AMS-Icons).
