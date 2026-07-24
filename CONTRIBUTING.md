# Contributing to KarrotListKit

## Setup

- macOS with the Xcode version CI uses — see `.github/workflows/ci.yml`.
- Open `Package.swift` in Xcode, or open `Examples/KarrotListKitSampleApp/KarrotListKitSampleApp.xcodeproj` to try changes in the sample app.

## Running tests

Run the `KarrotListKit` scheme tests on an iOS simulator, using the destination from `.github/workflows/ci.yml`:

```bash
xcodebuild test -scheme KarrotListKit \
  -destination "platform=iOS Simulator,name=<device from ci.yml>,OS=<OS from ci.yml>"
```

Note: the test suite requires an iOS simulator; `swift build` alone does not run it.

## Pull requests

1. Title in English with a conventional-commit prefix (`feat:`, `fix:`, `test:`, `ci:`, `docs:`).
2. Fill in the PR template (Background / Changes / Test Methods / Review Notes / Screenshots).
3. Apply one release label — use the labels defined in `.github/release-drafter.yml`; release notes are generated from them.
4. Code owners (see `.github/CODEOWNERS`) are auto-requested for review; PRs are merged with merge commits.

See [AGENTS.md](./AGENTS.md) for code style and testing conventions.
