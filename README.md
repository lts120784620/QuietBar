<p align="center"><img src="docs/icon.png" width="100" alt="QuietBar"></p>

# QuietBar

[简体中文](README.zh-CN.md) · [Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md)

QuietBar mutes Spotify during detected ads and restores sound when music returns. It lives in the Windows notification area or macOS menu bar. Other apps keep their sound. Ads continue to play.

**Windows 10 (1903+) / 11 x64 · macOS 13+ (Apple silicon and Intel)** · Spotify desktop app · English and Simplified Chinese · MIT

**[Download QuietBar](https://github.com/lts120784620/QuietBar/releases/latest)**

| Platform | Installer | Portable archive |
| --- | --- | --- |
| Windows x64 | [EXE](https://github.com/lts120784620/QuietBar/releases/download/v1.1.0/QuietBar-1.1.0-Windows-x64.exe) | [ZIP](https://github.com/lts120784620/QuietBar/releases/download/v1.1.0/QuietBar-1.1.0-Windows-x64.zip) |
| macOS universal | [DMG](https://github.com/lts120784620/QuietBar/releases/download/v1.1.0/QuietBar-1.1.0-macOS-universal.dmg) | [ZIP](https://github.com/lts120784620/QuietBar/releases/download/v1.1.0/QuietBar-1.1.0-macOS-universal.zip) |

## Windows

<p align="center"><img src="docs/windows-en.png" width="500" alt="Windows settings with simulated music playback"></p>

1. Choose the **Windows-x64.exe** installer for a per-user installation. For a portable copy, extract **Windows-x64.zip** to a permanent folder and launch QuietBar.exe. The app requires .NET Framework 4.8.
2. Play a song through the Spotify desktop app on this PC. Choose **Test mute for 2 seconds** and check that other apps remain audible. This checks audio control only.
3. Close the window to leave QuietBar running. Double-click its tray icon to reopen it, or right-click for settings, pause, language and quit. Launch at login is optional.
4. Quit QuietBar before upgrading or uninstalling. For portable installs, disable launch at login before moving or removing the folder.

Windows CI exercises simulated playback, startup, tray controls and installation. Real ad breaks have not been verified on Windows. The Windows build is unsigned. Windows may show a publisher warning. Check the release hashes or build from reviewed source.

### Detection and recovery

Windows uses Spotify media-session metadata and window captions as hints. It only toggles the mute flag on Spotify Core Audio sessions, leaving the volume slider untouched. A session that was already muted stays muted. A manual unmute overrides the current break. Once metadata becomes unrecognizable, QuietBar limits how long it holds an existing mute. If Spotify or an audio device disappears, recovery is retried when its session becomes available. Use the Windows volume mixer if a session stays silent.

The app keeps the language selection and hashes of mute recovery identifiers under the current user's QuietBar preferences. Launch at login uses the current user's Run key. QuietBar sends no listening data to a server. Ad detection depends on Spotify's language, version and media integration. A generic Spotify Free window with active audio and missing metadata can lead to a false positive. Audio embedded in an episode, browser playback and remote devices are outside the supported scope.

## macOS

<p align="center"><img src="docs/demo-en.gif" width="484" alt="QuietBar setup and simulated music, muted ad and restored music states"></p>

*The preview uses simulated playback. No listening history is captured.*

### Install

1. Quit any earlier copy of QuietBar from its music-note menu. If you have the DMG, open it and drag QuietBar to Applications. With a ZIP, extract the app and move it there. To build from source, see below.
2. Launch QuietBar and choose **Connect to Spotify**. Allow macOS Automation access to Spotify. If you choose **Later**, monitoring stays off until you connect.
3. Play a song on this Mac at audible volume. Choose **Test mute for 2 seconds** to verify that Spotify becomes silent and returns to the same volume.
4. Close the setup window. Click the music notes in the menu bar to check status, pause, or quit. Reopen from Finder for settings. **Launch at login** is optional and off by default. If approval is requested, review Login Items in System Settings.

Choose **Language → System / 简体中文 / English** in the menu bar or setup window. Changes take effect immediately and survive a restart. System follows your macOS language preference. macOS manages the language of permission dialogs. Builds here are ad-hoc signed and have no Apple notarization. macOS may refuse downloaded copies. If you prefer, inspect the source and build locally.

### Build on macOS

Install the Apple command line tools with Swift 5.9 or later. Run these commands at the repository root.

```sh
make test
make build
open .build/QuietBar.app
```

`make package` also produces universal DMG and ZIP files in `dist/`. Run `shasum -a 256 -c SHA256SUMS` inside that directory to check them. See [contributing](CONTRIBUTING.md) for validation, previews and the draft release workflow.

### How it works

QuietBar uses Spotify's AppleScript interface. A playback notification triggers a fresh read of the track identifier. The app also checks near expected track changes and periodically during playback. When Spotify exits, scheduled polling stops. QuietBar has no network client, analytics, microphone access or account login. It stores setup completion, your language preference and a recovery volume locally. macOS manages the login item.

- Manual volume changes take priority. A previously silent player stays silent.
- Select **Pause and restore volume** to stop monitoring for this session. Quitting tries to restore any outstanding volume. After an interruption, start both apps and play music to retry recovery.
- For denied access, open **System Settings → Privacy & Security → Automation → QuietBar**, enable Spotify and choose **Check again**.
- Missing identifiers or delayed events can cause missed ads or briefly audible transitions. The browser player, remote devices and ads embedded in audio are outside the supported scope.
- Before uninstalling, turn off launch at login, quit from the menu bar and move QuietBar to Trash.

## Build on Windows

With Visual Studio Build Tools, .NET Framework 4.8 targeting pack and a Windows 10/11 SDK installed, run `./Windows/build.ps1` from PowerShell. Add `-Package` with Inno Setup 6.3+ installed to produce a per-user installer and portable ZIP. [Build and test details](CONTRIBUTING.md).

## Terms and license

QuietBar is independent of Spotify. [Spotify's User Guidelines, item 10](https://www.spotify.com/us/legal/user-guidelines/) prohibit circumventing or blocking ads and creating or distributing tools designed to block them. The guidelines do not explicitly address automated volume changes. Consider the potential account and distribution risks before use or redistribution.

[MIT license](LICENSE) © 2026 QuietBar contributors.
