# Dirty Type

A playful, native macOS typing app for kids, built with Swift and SwiftUI. It starts with a short, friendly welcome, then drops you into a clay-style meadow where you can learn to type, race the clock against your own ghost, and play typing games. Rewards are candies, daily streaks and a sticker book.

<p align="center">
  <img src="docs/screenshots/home.jpg" alt="Dirty Type home screen" width="860">
</p>

## Screenshots

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/onboarding.jpg" alt="Onboarding"><br><sub><b>Welcome</b>: tell Woolly your name, pop some candy, pick a picture</sub></td>
    <td width="50%"><img src="docs/screenshots/learn.jpg" alt="Learn hub"><br><sub><b>Learn</b>: 10 units, a spin wheel and Woolly the lamb</sub></td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/screenshots/lesson.jpg" alt="Lesson intro"><br><sub><b>Lessons</b>: short slides, read aloud on request</sub></td>
    <td width="50%"><img src="docs/screenshots/drill.jpg" alt="Lesson drill"><br><sub><b>Drills</b>: finger hints and a colour-coded keyboard</sub></td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/screenshots/candies.jpg" alt="Candy rewards"><br><sub><b>Candies</b>: up to three per lesson, with a candy shower for a perfect one</sub></td>
    <td width="50%"><img src="docs/screenshots/speed-test.jpg" alt="Speed test"><br><sub><b>Speed test</b>: ghost racer, blur mode and a keyboard that presses with you</sub></td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/screenshots/games.jpg" alt="Games menu"><br><sub><b>Games</b>: pick a game, see your best score</sub></td>
    <td width="50%"><img src="docs/screenshots/word-rain.jpg" alt="Word Rain"><br><sub><b>Word Rain</b>: type each falling word to pop it</sub></td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/screenshots/key-runner.jpg" alt="Key Runner"><br><sub><b>Key Runner</b>: press the letter to jump the obstacle</sub></td>
    <td width="50%"><img src="docs/screenshots/profile.jpg" alt="Profile"><br><sub><b>Profile</b>: goal, answers, text size and narrator voice</sub></td>
  </tr>
  <tr>
    <td colspan="2"><img src="docs/screenshots/stickers.jpg" alt="Sticker book"><br><sub><b>Sticker book</b>: 16 stickers to collect</sub></td>
  </tr>
</table>

## Download

Every push builds a ready-to-run macOS app on GitHub Actions.

1. Open the **Actions** tab, pick the latest **Build** run, and download the `DirtyType-macOS` artifact.
2. Unzip it and drag `DirtyType.app` anywhere (Applications is fine).
3. The app is ad-hoc signed, not notarized. On first launch, right-click it, choose **Open**, then confirm.

Tagged versions (`v0.1.0`, ...) also appear under **Releases**.

Requires macOS 14 (Sonoma) or later. Universal binary (Apple Silicon and Intel).

## Run from source

You need macOS 14+ and Xcode 16 (or the Swift 6 toolchain).

```bash
git clone https://github.com/apreezofficial/dirty-type.git
cd dirty-type
swift run DirtyType
```

Or open `Package.swift` in Xcode, select the `DirtyType` scheme and press Run.

To build the distributable app yourself:

```bash
./scripts/package-app.sh      # creates dist/DirtyType.app and dist/DirtyType-macOS.zip
```

## What's inside

**Welcome**: Woolly asks your name, you pop five candy letters, pick two pictures and play. No sentences to type.

1. Type your name and watch each letter land as a chunky key, or roll the dice for a silly one.
2. Pop C-A-N-D-Y with the keyboard or the mouse. The next key glows on a picture of the keyboard.
3. Pick what sounds fun, then turtle, bunny or rocket. That quietly sets the speed goal and how hard the games are.
4. A candy party, then Home. Woolly reads every step aloud.

**Home**: clay hills, floating keys, grazing goats and three cards.

| Card | What it does |
| --- | --- |
| **Learn** | 10 units and 37 lessons: hand placement, home/top/bottom rows, numbers, capitals, punctuation, common words, sentences and speed building. Each lesson pays up to three candies. A finger-coloured keyboard shows which finger types the next key, plus a Spin-to-Learn wheel and Woolly the lamb. |
| **Speed test** | A calm, silent typing arena. Four passage modes, a ghost that races at your best pace, blur-ahead mode, and a Keychron-style keyboard that presses down for every key you hit. |
| **Games** | Word Rain, Key Runner, Candy Jar and Spear Duel, with best scores and a pause when you leave the app. |

**Speed test tools**

- **Keyboard**: a chunky full board. Right keys light up green, wrong keys red, and modifiers yellow. The next key is outlined. Turn on *Candy keys* to colour keys by finger.
- **Ghost**: a faded lamb races you at your personal best (or your goal until you have one). Beat it for a sticker.
- **Blur ahead**: blurs the words you haven't reached yet so you can't read ahead.
- **No click sounds** while you type, so it stays calm. A soft lo-fi track plays instead.

**Games**

- **Word Rain**: words fall from the sky. Type each one to pop it before it lands. Three hearts, rising levels and combos.
- **Key Runner**: Woolly runs across the meadow. Press the letter above each rock or bush to jump over it.
- **Candy Jar**: words drop toward a jar. Type each one to catch it as candy. Eight candies is a level up.
- **Spear Duel**: finish eight words before the goat's spear reaches the middle. The goat goes at your pace.
- Every game **pauses automatically** when you switch to another app, and you can pause with the button or Esc.

**Rewards**

- **Candies** (up to 3 per lesson), a **daily streak** and a **sticker book** with 16 stickers: First Steps, Candy Catcher, Hot Streak, Speed Starter, Ghost Buster, Goal Getter and more.
- **Candy animations**: each candy bounces in with a burst of mini candies, a perfect lesson sets off a candy shower, the counters wobble, and candies drift across the Home hills.

**Sound and voice** (all built in code, no audio files, fully offline)

- Synthesized sound effects for buttons, keys, the space bar, jumps, hearts, candies and stickers.
- Three looping tunes: a gentle meadow track, an upbeat arcade track and a lo-fi focus track.
- A **read-aloud narrator** for lessons, hints, games and the welcome. Pick a voice in Profile. Download an Enhanced or Premium voice in System Settings (Accessibility, Spoken Content) for a more natural sound.
- Separate buttons switch **music**, **sound effects** and the **voice** on or off.
- Lesson text comes in three sizes (Normal, Big, Huge).

**For grown-ups**: the Profile page shows lessons finished, candies, streaks and the daily goal. Dirty Type works fully offline. There are no accounts, ads, links or chat. Everything is saved on this Mac only, and *Erase everything* removes it.

## Project layout

```
Package.swift                    Swift package, macOS 14+, executable target
Sources/DirtyType/
  DirtyTypeApp.swift             app lifecycle, welcome flow, navigation
  HomeView.swift                 clay home: backdrop, cards, trees, logo mark, card previews
  PixelScene.swift               the earlier pixel-art welcome scene (kept, not shown) and shared text styles
  Onboarding.swift               the welcome, led by Woolly, and its sunny meadow
  Curriculum.swift               units, lessons, drills and the progress store
  LearnView.swift                Learn hub: stats card, unit tiles, continue card, spin wheel
  LessonView.swift               lesson player (slides, drills, results) and the Woolly mascot
  KeyboardDiagram.swift          finger-coloured QWERTY diagram and clay hands
  SpeedTest.swift                Speed test: modes, ghost, blur, live stats, race bar
  PhysicalKeyboard.swift         Keychron-style board and the key press tracker
  GamesMenu.swift                game picker
  GameParts.swift                shared pause card, pause button and game pace
  CandyJar.swift                 Candy Jar game
  SpearDuel.swift                Spear Duel game
  WordRain.swift                 Word Rain game
  KeyRunner.swift                Key Runner game
  Rewards.swift                  streaks, stickers, best scores
  Candy.swift                    the drawn candy reward
  CandyAnimations.swift          candy rain, candy bursts and the wobbling counter candy
  ProfileView.swift              profile, sticker book, grown-ups corner, reset
  SoundFX.swift                  synthesizer, sound effects, music, narrator, audio controls
scripts/package-app.sh           builds and zips DirtyType.app
.github/workflows/build.yml      CI: build + upload app (+ release on tags)
docs/screenshots/                images used in this README
```

## How it measures

- WPM = passage characters / 5 / elapsed minutes. The clock starts on the first character.
- Accuracy counts every incorrect character you type, even if you correct it later.
- This is a friendly warm-up, not a certified speed test. Paste is not blocked.
- Keyboard detection reads the active macOS input source; it can't identify physical keyboard hardware.

## Contributing / workflow

- `main` is the default branch and holds owner-approved releases.
- `staging` is the working branch. Each change lives on a `codex/<feature>` branch, is built and verified, merged into `staging`, then deleted.
- See [AGENTS.md](AGENTS.md) for the working agreement.

## Roadmap

- WPM history charts and a review mode for weak keys
- Keyboard themes and an optional key-press sound for the Speed test
- A notarized release and a downloadable `.dmg`

## About the author

Built by [@apreezofficial](https://github.com/apreezofficial): a perpetual coder, full-time open-sourcerer and randomized builder, originally from Oyo State, Nigeria. Laravel and Next.js fanboy, 8+ hours of code a day, for fun and for a living.

- Software Engineer and CEO of **Voieform**.
- Working remotely as a developer for [Geeks Global](https://geeksglobal.com).
- Off the keyboard: Subway Surfers, the gym, and vibecoding cool stuff.
- Notes and thoughts at [penna.dev/apcodesphere](https://penna.dev/apcodesphere).

## Credits

Design inspiration: [Keythm](https://github.com/aayushbharti/keythm) for the keyboard-first typing view, Mavis Beacon for guided lessons and progress, and playful clay-style web design for the home. All code and art here are original.
