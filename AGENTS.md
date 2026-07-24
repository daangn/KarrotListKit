# KarrotListKit — Agent Guide

Declarative list UI framework for UIKit (`UICollectionView` + DifferenceKit diffing + Swift macros). SPM package; sample app in `Examples/KarrotListKitSampleApp`.

## Build & test

CI (`.github/workflows/ci.yml`) builds and tests on macOS with an iOS simulator; it is the source of truth for the Xcode/macOS versions and the simulator destination. Mirror it locally, filling in the destination from ci.yml:

```bash
xcodebuild build-for-testing -scheme KarrotListKit \
  -destination "platform=iOS Simulator,name=<device from ci.yml>,OS=<OS from ci.yml>" \
  -configuration Debug ENABLE_TESTABILITY=YES
xcodebuild test-without-building -scheme KarrotListKit \
  -destination "platform=iOS Simulator,name=<device from ci.yml>,OS=<OS from ci.yml>" \
  -configuration Debug ENABLE_TESTABILITY=YES
```

- `swift build` may compile (macOS platform is declared), but it does NOT run the test suite — the library is UIKit-only (`#if canImport(UIKit)`); the simulator commands above are the verified path.
- Never claim tests passed unless you actually ran them; if you couldn't run them, say so and rely on CI.
- Macro code (`Sources/KarrotListKitMacros`) must build across the swift-syntax version range declared in `Package.swift` — CI checks this; preserve existing version guards.

## Code style

- 2-space indentation.
- Copyright comment at the top of each file — copy the format from neighboring files.
- `///` doc comments (with `- Parameters:`) on all public API.
- `// MARK: -` section dividers (e.g. `// MARK: - Initializer`).
- Wrap UIKit code in `#if canImport(UIKit)`.

## Tests

- XCTest, in `Tests/KarrotListKitTests` (library) and `Tests/KarrotListKitMacrosTests` (macros).
- Library test naming: `test_given_X_when_Y_then_Z` with `// given / // when / // then` comments; test doubles in `Tests/KarrotListKitTests/TestDoubles/`.

## Pull requests

- Title: English, conventional-commit prefix (`feat:`, `fix:`, `test:`, `ci:`, `docs:`).
- Apply one release label — use the labels defined in `.github/release-drafter.yml`; release notes are generated from them.
- Use the PR template sections (Background / Changes / Test Methods / Review Notes / Screenshots).
- PRs are merged with merge commits (don't squash); code owners (see `.github/CODEOWNERS`) review.
