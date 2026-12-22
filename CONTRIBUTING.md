# Contributing

Use macOS 13 or later and a recent Apple toolchain with Swift 5.9 or newer. Use a branch and keep each change focused. Both English and Chinese reports are welcome.

## Local checks

- `make test` runs the simulator and scheduling, localization and login policy checks without sending Apple events.
- `make build` builds the app in `.build/` for Intel and Apple silicon.
- `make validate` needs a macOS graphical session with Spotify installed. It compiles the scripts and creates the menu, then exits without controlling playback.
- `make preview` also renders simulated setup states into the two GIFs in `docs/`. Use `make icon` to rebuild the app icon from the vector drawing.
- `make package` runs tests, builds both architectures and creates the DMG, ZIP and SHA-256 file in `dist/`. The disk image step requires access to macOS disk image services.

## Review checklist

For UI changes, verify both languages, appearance modes, first launch, reopening, permission refusal, and closing the window. For playback changes, test consecutive ads, missing metadata, pause, manual changes and exit while muted. Use an isolated account for live login tests. Turn launch at login back off after testing. Share only sanitized diagnostics.

## Layout

The player adapter lives in `Sources/Spotify.swift`. Volume ownership and recovery live in `Engine.swift`. Timing policy lives in `Monitor.swift`. The menu and OS events are coordinated in `main.swift`. Keep bilingual text together and update both localized InfoPlist files if the permission explanation changes.

## Release review

The workflow tests pull requests, pushes to main and manual runs. A pushed version tag matching the app version additionally creates a **draft** with the checksummed packages. Only that job has repository write permission. Drafts need human review. Rebuilding an existing tag will not overwrite an existing release.

Before making a release public, check the name, license, platform terms and signing plan. Verify `SHA256SUMS`, test a clean installation and upgrades on both architectures, update the changelog, and review the generated release notes. Current builds use ad-hoc signatures and have no Apple notarization.
