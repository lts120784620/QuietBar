# Changelog

## 1.1.0

- Add a Windows x64 tray app, a per-user installer and a portable ZIP.
- Use Windows media sessions, Spotify window titles and per-session Core Audio muting. Preserve the volume slider and respect manual unmute.
- Add English and Simplified Chinese controls, a two-second test and optional launch at login on Windows.
- Keep universal macOS support. Build and test both platforms in one release workflow.

## 1.0.1

- Switch between System, 简体中文 and English in setup or the menu bar. The choice persists across launches.
- Refresh the window, status, menu, and tooltip immediately without restarting playback monitoring.

## 1.0.0 (local build)

- Open setup on first launch or when reopening QuietBar from Finder.
- Use English or Simplified Chinese for setup, the menu and the Automation permission explanation.
- Let users opt in to launch at login and review macOS approval.
- Respond to Spotify playback events, anticipate track boundaries and back off during inactivity.
- Respect manual volume changes, remember the pre-mute volume and offer a two-second test.
- Build universal macOS 13+ packages, SHA-256 checksums and a draft-only release workflow.
