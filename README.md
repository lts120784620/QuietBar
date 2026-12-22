<p align="center"><img src="docs/icon.png" width="100" alt="QuietBar"></p>

# QuietBar

[简体中文](README.zh-CN.md) · [Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md)

A macOS menu bar app that turns down Spotify to zero during detected ads and restores the previous volume when music returns. Other apps keep their sound. Ads continue to play.

**macOS 13+** · Apple silicon and Intel · Spotify desktop app · English and Simplified Chinese · MIT

**[Download QuietBar for macOS](https://github.com/lts120784620/QuietBar/releases/latest)** · DMG / ZIP

<p align="center"><img src="docs/demo-en.gif" width="484" alt="QuietBar setup and simulated music, muted ad and restored music states"></p>

*The preview uses simulated playback. No listening history is captured.*

## Try it

1. Quit any earlier copy of QuietBar from its music-note menu. If you have the DMG, open it and drag QuietBar to Applications. With a ZIP, extract the app and move it there. To build from source, see below.
2. Launch QuietBar and choose **Connect to Spotify**. Allow macOS Automation access to Spotify. If you choose **Later**, monitoring stays off until you connect.
3. Play a song on this Mac at audible volume. Choose **Test mute for 2 seconds** to verify that Spotify becomes silent and returns to the same volume.
4. Close the setup window. Click the music notes in the menu bar to check status, pause, or quit. Reopen from Finder for settings. **Launch at login** is optional and off by default. If approval is requested, review Login Items in System Settings.

Choose **Language → System / 简体中文 / English** in the menu bar or setup window. Changes take effect immediately and survive a restart. System follows your macOS language preference. macOS manages the language of permission dialogs. Builds here are ad-hoc signed and have no Apple notarization. macOS may refuse downloaded copies. If you prefer, inspect the source and build locally.

## Build locally

Install the Apple command line tools with Swift 5.9 or later. Run these commands at the repository root.

```sh
make test
make build
open .build/QuietBar.app
```

`make package` also produces universal DMG and ZIP files in `dist/`. Run `shasum -a 256 -c SHA256SUMS` inside that directory to check them. See [contributing](CONTRIBUTING.md) for validation, previews and the draft release workflow.

## How it works

QuietBar uses Spotify's AppleScript interface. A playback notification triggers a fresh read of the track identifier. The app also checks near expected track changes and periodically during playback. When Spotify exits, scheduled polling stops. QuietBar has no network client, analytics, microphone access or account login. It stores setup completion, your language preference and a recovery volume locally. macOS manages the login item.

- Manual volume changes take priority. A previously silent player stays silent.
- Select **Pause and restore volume** to stop monitoring for this session. Quitting tries to restore any outstanding volume. After an interruption, start both apps and play music to retry recovery.
- For denied access, open **System Settings → Privacy & Security → Automation → QuietBar**, enable Spotify and choose **Check again**.
- Missing identifiers or delayed events can cause missed ads or briefly audible transitions. The browser player, remote devices and ads embedded in audio are outside the supported scope.
- Before uninstalling, turn off launch at login, quit from the menu bar and move QuietBar to Trash.

## Terms and license

QuietBar is independent of Spotify. [Spotify's User Guidelines, item 10](https://www.spotify.com/us/legal/user-guidelines/) prohibit circumventing or blocking ads and creating or distributing tools designed to block them. The guidelines do not explicitly address automated volume changes. Consider the potential account and distribution risks before use or redistribution.

[MIT license](LICENSE) © 2026 QuietBar contributors.
