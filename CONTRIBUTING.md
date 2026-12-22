# Contributing

Use a branch and keep each change focused. Both English and Chinese reports are welcome.

## Windows checks

Use Visual Studio Build Tools with the .NET desktop workload, .NET Framework 4.8 targeting pack and Windows 10 SDK (18362 or newer). Build from PowerShell on x64 Windows. The Roslyn compiler is located via vswhere. No NuGet packages are needed.

- `./Windows/build.ps1` compiles and runs the simulation tests, then builds `.build/win/QuietBar.exe`.
- `./Windows/build.ps1 -Smoke` also draws the real English and Chinese settings windows using synthetic playback. It captures only the app form.
- `./Windows/build.ps1 -Smoke -Package` requires Inno Setup 6.3+ (6.x). It adds the installer, portable ZIP and SHA-256 manifest. On GitHub-hosted Windows runners, this also tests installation and removal.
- For hardware testing use a local Spotify desktop session. Verify a real ad break, the two-second test, an already muted session, pause and exit, a playback-device change and concurrent audio from another app. Do not share media metadata or account details.

## macOS checks

Use macOS 13 or later with Swift 5.9 or newer.

- `make test` runs the simulator and scheduling, localization and login policy checks without sending Apple events.
- `make build` builds the app in `.build/` for Intel and Apple silicon.
- `make validate` needs a macOS graphical session with Spotify installed. It compiles the scripts and creates the menu, then exits without controlling playback.
- `make preview` also renders simulated setup states into the two GIFs in `docs/`. Use `make icon` to rebuild the app icon from the vector drawing.
- `make package` runs tests, builds both architectures and creates the DMG, ZIP and SHA-256 file in `dist/`. The disk image step requires access to macOS disk image services.

## Review checklist

For UI changes, verify both languages, appearance modes, first launch, reopening, permission refusal, and closing the window. For playback changes, test consecutive ads, missing metadata, pause, manual changes and exit while muted. Use an isolated account for live login tests. Turn launch at login back off after testing. Share only sanitized diagnostics.

## Layout

Windows code lives in `Windows/Sources/`. `Player.cs` reads metadata, `Audio.cs` wraps Core Audio, and `Engine.cs` tracks ownership. The macOS player adapter lives in `macOS/Sources/Spotify.swift`. Volume ownership and recovery live in `Engine.swift`. Timing policy lives in `Monitor.swift`. The menu and OS events are coordinated in `main.swift`. Keep bilingual text together and update both localized InfoPlist files if the permission explanation changes.

## Release review

The workflow tests pull requests, pushes to main and manual runs. A pushed version tag matching the app version additionally creates a **draft** with the checksummed packages. Only that job has repository write permission. Drafts need human review. Rebuilding an existing tag will not overwrite an existing release.

Before making a release public, check the name, license, platform terms and signing plan. Verify `SHA256SUMS`, test a clean installation and upgrades on both architectures, update the changelog, and review the generated release notes. Current Windows builds are unsigned. macOS builds use ad-hoc signatures and have no Apple notarization.
