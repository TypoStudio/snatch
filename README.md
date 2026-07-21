<p align="center">
  <img src="assets/title.png" alt="Snatch" width="660">
</p>

<p align="center">
  Move and resize any macOS window <b>from anywhere</b> — just hold a modifier and move the mouse.<br>
  A tiny, single-purpose menu-bar app. No title bars, no window edges, ~23&nbsp;MB of memory.
</p>

<p align="center">
  <img src="assets/demo.png" alt="Hold ⌘⌃ and move the mouse to move the window" width="720">
</p>

## Features

- **Clickless move** — hold the modifier and just move the mouse; the window follows the cursor.
- **Resize too** — a second combo resizes from the nearest corner/edge.
- **Fully configurable** — pick the modifier keys and whether each gesture triggers on
  mouse-move or drag.
- **Fast on Electron/Chrome** — temporarily disables `AXEnhancedUserInterface` during a drag,
  the usual cause of laggy AX window moves.
- **Lightweight** — Swift + AppKit, no Electron, menu-bar only, ~23&nbsp;MB memory.

## Default gestures

| Action | Gesture |
| --- | --- |
| Move window | **⌘ ⌃ + move the mouse** |
| Resize window | **⌘ ⌥ + move the mouse** |

Change any of this in **Settings → 단축키** (menu-bar icon → 설정…). Each gesture takes any
combination of ⌃ ⌥ ⇧ ⌘ and a trigger of *mouse-move* or *drag*.

## Install

### Homebrew (cask)

```sh
brew install --cask TypoStudio/tap/snatch
```

> The cask lives at [`Casks/snatch.rb`](Casks/snatch.rb). Until a release is published, build
> the DMG yourself (below) or install from source.

### DMG

Download the latest `Snatch-x.y.dmg` from
[Releases](https://github.com/TypoStudio/snatch/releases), open it, and drag **Snatch** to
Applications.

### From source

```sh
git clone https://github.com/TypoStudio/snatch
cd snatch
./build-app.sh            # produces Snatch.app
open Snatch.app
```

Requires Xcode command-line tools and macOS 13+.

## First run

Snatch needs **Accessibility** permission to move windows:

1. Launch Snatch — macOS prompts for permission.
2. **System Settings → Privacy & Security → Accessibility** → enable **Snatch**.
3. Relaunch Snatch.

The menu-bar icon shows the four-way arrow when active; toggle **활성화** to turn gestures
on/off, and **로그인 시 실행** in Settings to start at login.

## Build & package

```sh
./build-app.sh            # Snatch.app (ad-hoc signed)
scripts/make-dmg.sh 0.1   # dist/Snatch-0.1.dmg + its sha256
```

> The DMG is ad-hoc signed for local use. For public distribution, sign with a Developer ID
> and notarize, then paste the DMG's sha256 into `Casks/snatch.rb`.

## How it works

A `CGEventTap` watches mouse events. When your configured modifier is held, Snatch finds the
window under the cursor via the Accessibility API and repositions/resizes it, coalescing the
writes onto the main run loop so the cursor never stutters. See the
[`Sources/Snatch`](Sources/Snatch) sources.

## License

© TypoStudio
