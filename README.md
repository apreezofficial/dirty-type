# Dirty Type

A native macOS typing app built with Swift and SwiftUI. It starts with a short, personal onboarding, then drops you into a clay-style home where you can learn, test your speed, and (soon) play.

<p align="center">
  <img src="docs/screenshots/home.png" alt="Dirty Type home screen" width="860">
</p>

<p align="center">
  <img src="docs/screenshots/onboarding.png" alt="Dirty Type onboarding" width="860">
</p>

## Download

Every push builds a ready-to-run macOS app on GitHub Actions.

1. Open the **Actions** tab, pick the latest **Build** run, and download the `DirtyType-macOS` artifact.
2. Unzip it and drag `DirtyType.app` anywhere (Applications is fine).
3. The app is ad-hoc signed, not notarized. On first launch, right-click it, choose **Open**, then confirm.

Tagged versions (`v0.1.0`, …) also appear under **Releases**.

Requires macOS 14 (Sonoma) or later. Universal binary (Apple Silicon and Intel).

## Run from source

You need macOS 14+ and Xcode 16 (or the Swift 6 toolchain).

```bash
git clone https://github.com/apreezofficial/dirty-type.git
cd dirty-type
git checkout staging
swift run DirtyType
```

Or open `Package.swift` in Xcode, select the `DirtyType` scheme and press Run.

To build the distributable app yourself:

```bash
./scripts/package-app.sh      # creates dist/DirtyType.app and dist/DirtyType-macOS.zip
```

## What's inside

**Onboarding** — a pixel-art meadow where two teams throw spears across the field.

1. Asks your first name.
2. Detects your active keyboard layout automatically.
3. Two short typing rounds (case-insensitive) that measure your speed and accuracy.
4. Why you're here, three quick questions, then a goal picker (Steady, Ambitious, Fast, or fine-tune).
5. Explicit "you're in" confirmation before the main app appears.

**Home** — clay hills, floating keys that type "TYPE", and three cards:

| Card | What it does |
| --- | --- |
| **Learn** | 10 units and 37 lessons: hand placement, home/top/bottom rows, numbers, capitals, punctuation, common words, sentences and speed building. Star ratings, a finger-colored keyboard that shows which finger types the next key, a Spin-to-Learn wheel, and Woolly the lamb. |
| **Speed test** | Race the clock on a passage; shows your goal and a live typing preview. |
| **Games** | Placeholder with last played and what's coming (Word Rain, Key Runner, Spear Duel). |

**Practice room** — Flow, Home row and Reach passages with positional character feedback, a next-key guide for US/ABC/British layouts, and `⌘R` to restart.

## Project layout

```
Package.swift                    Swift package, macOS 14+, executable target
Sources/DirtyType/
  DirtyTypeApp.swift             app lifecycle, onboarding flow, navigation, profile state
  HomeView.swift                 clay home: backdrop, cards, trees, logo mark, card previews
  PixelScene.swift               animated pixel-art onboarding scene
  TypingSession.swift            typing input, feedback, key guide, speed/accuracy results
  Curriculum.swift               units, lessons, drills and the star-progress store
  LearnView.swift                Learn hub: stats card, unit tiles, continue card, spin wheel
  LessonView.swift               lesson player (intro slides, drills, results) and the Woolly mascot
  KeyboardDiagram.swift          finger-colored QWERTY diagram and clay hands
scripts/package-app.sh           builds and zips DirtyType.app
.github/workflows/build.yml      CI: build + upload app (+ release on tags)
docs/screenshots/                images used in this README
```

## How it measures

- WPM = passage characters ÷ 5 ÷ elapsed minutes. The clock starts on the first character.
- Accuracy counts every incorrect character you type, even if you correct it later.
- This is a friendly warm-up, not a certified speed test. Paste is not blocked.
- Keyboard detection reads the active macOS input source; it can't identify physical keyboard hardware.

## Contributing / workflow

- `staging` is the working branch and the repo default. `main` is reserved for owner-approved releases.
- One `codex/<feature>` branch per change, built and verified, merged into `staging`, then deleted.
- See [AGENTS.md](AGENTS.md) for the working agreement.

## Roadmap

- Daily streaks and a review mode for weak keys
- Saved progress and history for baselines and speed tests
- First game: Word Rain
- Real app icon

## Credits

Design inspiration: [Keythm](https://github.com/aayushbharti/keythm) for the focused typing view, Mavis Beacon for guided lessons and progress, and playful clay-style web design for the home. All code and art here are original.
