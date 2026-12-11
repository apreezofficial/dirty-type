# Dirty Type

Native SwiftUI app. Initial development targets macOS 14 or later.

## Run

Open Package.swift in Xcode, select DirtyType, and Run; or use `swift run`.

## Workflow

Create one codex/feature-name branch from staging per feature. Build and verify, merge into staging, then delete the completed feature branch. Merge staging into main only when the owner explicitly requests it.

Visual design is pending owner inspiration. No remote branches have been published.

## First-run experience

First name → active macOS input source confirmation → personalized welcome passage → WPM and accuracy baseline → explicit intro completion → practice room. Name and completion status persist locally with UserDefaults. Profile restarts onboarding.

Practice includes Flow, Home row, and Reach passages, positional character feedback, restart, and an optional-layout key guide (US/ABC/British only). Input source detection uses macOS Text Input Sources; it does not identify keyboard hardware. Refresh after changing the system input source.

WPM uses completed passage characters / 5 / elapsed minutes. Timing starts on first text change and ends on an exact match. Accuracy includes incorrect inserted characters even after correction. This is a casual warm-up, not a certified speed test; text-field paste and input methods are not restricted. Baseline results are currently session-only. Home-row drills assume QWERTY.

## Design references

- Keythm: https://github.com/aayushbharti/keythm — focused passage, mechanical-key visual treatment, and results hierarchy. Original SwiftUI implementation; no source or assets copied.
- Mavis Beacon: https://help.imsidesign.com/docs/mavis-beacon-teaches-typing-2020-user-guide/take-a-lesson/lesson-dashboard/ — guided practice and progress feedback.

Validated with `swift build` and `git diff --check`. Interactive onboarding and keyboard-layout switching still need manual app verification.
