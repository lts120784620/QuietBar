<p align="center"><img src="docs/icon.png" width="100" alt="QuietBar"></p>

# QuietBar

[English](README.md) · [贡献指南](CONTRIBUTING.md) · [版本记录](CHANGELOG.md)

QuietBar 在 Windows 系统托盘或 macOS 菜单栏中运行。检测到广告时，它把 Spotify 的音量调到零，音乐继续时再恢复原音量。广告照常播放，其他应用的声音不受影响。

**Windows 10（1903 及以上）/ 11 x64 · macOS 13 及以上（Apple 芯片和 Intel）** · Spotify 桌面客户端 · 简体中文和英语 · MIT

**[下载 QuietBar](https://github.com/lts120784620/QuietBar/releases/latest)**

| 平台 | 安装包 | 便携压缩包 |
| --- | --- | --- |
| Windows x64 | [EXE](https://github.com/lts120784620/QuietBar/releases/download/v1.1.0/QuietBar-1.1.0-Windows-x64.exe) | [ZIP](https://github.com/lts120784620/QuietBar/releases/download/v1.1.0/QuietBar-1.1.0-Windows-x64.zip) |
| macOS 双架构 | [DMG](https://github.com/lts120784620/QuietBar/releases/download/v1.1.0/QuietBar-1.1.0-macOS-universal.dmg) | [ZIP](https://github.com/lts120784620/QuietBar/releases/download/v1.1.0/QuietBar-1.1.0-macOS-universal.zip) |

## Windows

<p align="center"><img src="docs/windows-zh.png" width="500" alt="Windows 设置窗口，使用模拟播放状态"></p>

1. 下载 **Windows-x64.exe** 为当前用户安装。如果需要便携版，解压 **Windows-x64.zip** 到固定目录，打开 QuietBar.exe。运行需要 .NET Framework 4.8。
2. 在本机 Spotify 桌面版播放一首歌，点「测试静音 2 秒」，确认其他应用仍有声音。该测试只验证音频控制。
3. 关闭窗口后应用留在系统托盘。双击图标重新打开，右键可切换语言、暂停或退出。登录启动默认关闭。
4. 升级或卸载前先退出 QuietBar。使用便携版时，请在移动或删除程序之前关闭登录启动。

Windows 云端构建已验证模拟播放逻辑、托盘操作和安装流程，尚未验证真实广告播放。Windows 版本未经代码签名，系统可能提示无法验证发布者。可以核对 Release 中的 SHA-256 校验值，或检查源码后自行构建。

### 识别和恢复

Windows 版读取 Spotify 的媒体会话信息和窗口标题，只切换 Spotify 音频会话的静音开关，保留音量滑块的位置。原本已静音的会话保持静音，手动取消静音时优先尊重手动选择。信息缺失时，应用会限时恢复之前的静音。音频设备断开或播放器退出后，会在会话再次可用时重试恢复。如果仍然无声，可在 Windows 音量混合器中检查 Spotify。

本机用户的 QuietBar 注册表项保存语言偏好和用于恢复的会话标识摘要，登录启动使用当前用户的 Run 项。应用不上传听歌信息。识别效果受 Spotify 版本、语言和媒体集成设置影响。只有「Spotify Free」窗口标题、没有媒体信息但有音频活动时可能误判。不支持网页版、远程播放和嵌入音轨的口播广告。

## macOS

<p align="center"><img src="docs/demo-zh-Hans.gif" width="484" alt="连接引导、正常播放、广告静音和音量恢复的模拟界面"></p>

*动图使用模拟播放状态，不含个人听歌记录。*

### 安装和首次使用

1. 如果旧版正在运行，先点菜单栏的音符图标，选择「退出 QuietBar」。打开 DMG，将 QuietBar 拖到「应用程序」。如果使用 ZIP，先解压再移动应用。也可以按下方步骤从源码构建。
2. 打开 QuietBar，点「连接 Spotify」。macOS 询问控制权限时选择「允许」。如果选择「稍后」，首次连接前不会开始监测。
3. 在本机播放一首听得见的歌曲，点「测试静音 2 秒」，确认 Spotify 短暂静音后恢复到原音量。
4. 关闭窗口，QuietBar 会留在菜单栏。点击音符图标可以看状态、暂停或退出。从访达再次打开应用，也能调出设置窗口。「登录时启动」默认关闭，如需批准，请到系统设置的「登录项」中确认。

在菜单栏或设置窗口的「语言」中选择「跟随系统」「简体中文」或「English」。切换立即生效，重启后保留选择。系统权限弹窗的语言由 macOS 决定。当前构建采用本地临时签名，未经 Apple 公证。macOS 可能限制从网络下载的版本，也可以检查源码后在本机编译。

### 在 macOS 上构建

使用包含 Swift 5.9 或更新版本的 Apple 命令行工具，在项目根目录执行以下命令。

```sh
make test
make build
open .build/QuietBar.app
```

执行 `make package` 可在 `dist/` 生成双架构的 DMG 和 ZIP。进入该目录后执行 `shasum -a 256 -c SHA256SUMS` 可校验文件。界面预览、验证模式和 Release 草稿工作流见[贡献指南](CONTRIBUTING.md)。

### 工作方式和常见问题

QuietBar 通过 Spotify 的 AppleScript 接口获取播放状态。收到播放通知后会重新读取曲目标识，平时定期检查，临近曲目结束时缩短检查间隔。Spotify 退出后停止定时检查。QuietBar 不联网，无需账号、录音或辅助功能权限。本地仅保存是否已完成连接步骤、语言偏好及待恢复音量，登录项由 macOS 管理。

- 手动调整音量优先，原本已静音时不会自动调高音量。
- 「暂停并恢复音量」可暂停本次运行中的自动调节。退出时会尝试恢复音量。若意外中断，重新打开两个应用并播放歌曲可再次尝试恢复。
- 若曾拒绝授权，前往「系统设置 → 隐私与安全性 → 自动化 → QuietBar」，允许控制 Spotify，再点「重新检查」。
- 标识缺失或事件延迟可能导致漏识别，广告开始时有时会听到短暂声音。不支持网页版、远程设备和嵌入音轨的口播广告。
- 卸载前请先关闭「登录时启动」，从菜单栏退出，再将应用移到废纸篓。

## 在 Windows 上构建

安装 Visual Studio Build Tools、.NET Framework 4.8 目标包和 Windows 10 或 11 SDK，在 PowerShell 运行 `./Windows/build.ps1`。安装 Inno Setup 6.3 或更新的 6.x 版后，可加 `-Package` 生成安装版和便携 ZIP。详见[贡献指南](CONTRIBUTING.md)。

## 使用条款与许可证

QuietBar 是独立项目，与 Spotify 无隶属关系。[Spotify 用户指南第 10 条](https://www.spotify.com/us/legal/user-guidelines/)禁止规避、屏蔽广告以及创建或分发旨在屏蔽广告的工具。指南未单独说明自动调节音量的适用情况，使用或分发前请留意账号和分发风险。

[MIT 许可证](LICENSE) © 2026 QuietBar contributors。
