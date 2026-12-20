# mpv-config

这是我的 Windows 便携版 MPV 配置仓库。仓库保存 `portable_config/` 内需要跨设备同步的配置、脚本、字体、许可证和文档；不保存 MPV 主程序、媒体文件或本机运行时数据。

## 先看这里：源码还是发行版

本仓库的 GitHub 源码是配置的唯一事实来源。Git 提交会记录每次配置变化，适合恢复新电脑和同步最新配置。

GitHub Releases 是某个时间点的打包快照，不会随着后续源码提交自动更新。只有在需要固定使用某个已经验证过的版本时，才使用发行版；普通情况下，新电脑应直接从源码仓库恢复。

推荐选择：

- 新电脑恢复或获取最新配置：使用 `git clone`，或者下载 GitHub 仓库当前分支的 ZIP。
- 需要复现某个明确版本：下载对应的 Release ZIP，并以发行版说明为准。
- 只想快速安装且不关心最新提交：可以使用最新 Release，但先确认其发布日期和内容没有落后于源码。

## 新电脑安装

1. 从 [MPV 官方安装页](https://mpv.io/installation/) 下载 Windows MPV，解压或安装到目标目录，并确认其中存在 `mpv.exe`。
2. 在 MPV 程序目录中准备 `yt-dlp.exe`。网络视频解析功能依赖它。
3. 将本仓库恢复为 MPV 程序目录下的 `portable_config/`。
4. 可选：从 [Jellyfin MPV Player Releases](https://github.com/wzyoct/jellyfin-mpv-player/releases) 下载播放器，并按其 README 配置 MPV 的完整路径。

使用 Git 恢复时：

```powershell
cd <MPV 程序目录>
git clone https://github.com/wzyoct/mpv-config.git portable_config
```

如果不使用 Git，也可以在 GitHub 仓库页面选择 `Code` -> `Download ZIP`，解压后将仓库目录重命名为 `portable_config`，放到 `mpv.exe` 旁边。不要产生 `portable_config/portable_config/` 嵌套目录。

最终目录关系应为：

```text
mpv/
├─ mpv.exe
├─ yt-dlp.exe
└─ portable_config/
```

`mpv.conf` 会从 `portable_config/` 的上一级查找 `yt-dlp.exe`。如果移动 `portable_config/`，请保持这个相对位置。

## 已有配置的恢复

如果目标电脑已经有配置，先备份以下本机运行数据，再同步仓库文件：

- `cache/`
- `watch_later/`
- `screenshots/`
- `subtitles/`

这些目录属于本机运行数据，不参与 GitHub 同步。配置文件、脚本、字体、许可证和文档则以 GitHub 源码仓库为准。

推荐使用 Codex 执行恢复时使用以下要求：

```text
请把当前目录恢复为 GitHub 仓库 https://github.com/wzyoct/mpv-config.git 的最新 master 内容，并以 GitHub 源码为唯一配置源。

请先检查：
1. 当前目录确实是 portable_config，不要创建 portable_config/portable_config 嵌套目录。
2. 读取当前目录的 AGENTS.md、README.md 的“已有配置的恢复”及相关安装段落，并遵守其中的规则；需要时再查阅其他段落。
3. 获取远程 master 的最新提交和文件清单。

同步要求：
- 完整同步 GitHub 中已跟踪的配置、脚本、字体、许可证和文档。
- 清理仓库管理范围内已经从 GitHub 删除的旧文件。
- 不要删除 mpv.exe、ffmpeg.exe、yt-dlp.exe 或其他播放器程序。
- 保留 cache/、watch_later/、screenshots/、subtitles/ 等本地运行时目录及其中内容。
- 不要修改或推送 GitHub，除非我另外明确要求。

完成后报告：远程提交号、实际同步的文件范围、保留的本地运行时内容、MPV 版本、UOSC 是否加载，以及最小启动验证结果。若发现错误，保留错误信息并停止，不要用默认值掩盖问题。
```

## 文件结构

```text
portable_config/
├── mpv.conf
├── input.conf
├── profiles.conf
├── tools/
│   └── push-and-backup.ps1  # 推送 GitHub 并保存版本备份
├── script-opts/uosc.conf
├── scripts/
│   ├── uosc/             # uosc 5.13.0 的 Lua 文件
│   ├── stats.lua         # mpv-stats
│   └── cache-display.lua # 本仓库自有脚本
└── fonts/
    ├── LXGWWenKai-Regular.ttf
    ├── uosc_icons.otf
    └── uosc_textures.ttf
```

本配置保留 UOSC 的播放界面、快捷键、统计页和字体，但不再分发 Ziggy Windows 辅助程序。因此 UOSC 的字幕搜索/下载功能不可用；基本界面、播放控制、音轨和本地字幕加载不受影响。

配置要求 Windows 10/11（64 位）和 MPV 0.41 或更高版本。播放器目录中的 `mpv.exe`、`ffmpeg.exe` 和 `yt-dlp.exe` 属于运行环境，不放入本配置仓库。

## 配置说明

现行行为以配置和 README 当前说明为准；CHANGELOG 记录带日期的历史，发现不一致时先核对配置和适用版本。

- `mpv.conf`：渲染、硬件解码、HDR、窗口、字幕、音轨默认选择、网络播放、截图和脚本选项。
- `profiles.conf`：按机器性能切换 `powerful`、`lite` 和 `default` profile；HDR 输出由 `mpv.conf` 根据 Windows 当前显示状态自动选择。
- `tools/push-and-backup.ps1`：将当前分支推送到 GitHub，并把对应提交打包备份到 `Z:\downloads\mpv`。
- `input.conf`：快捷键。UOSC 的菜单操作由 UOSC 自己管理。
- `script-opts/uosc.conf`：UOSC 的外观和行为配置。
- `scripts/stats.lua`：统计页，通过 `Shift+I` 显示或隐藏。
- `scripts/cache-display.lua`：计算缓存可观看时长和网速，并显示在 UOSC 顶栏。
- `fonts/`：UOSC 图标、纹理和中文字幕字体。

### 字幕与音轨选择

- 字幕使用 `slang`，简体中文语言标签优先于繁体中文和未细分的中文标签。
- 字幕由 mpv/libass 原生加载、排版、切轨及续播，不生成播放副本或调用外部字幕处理程序。
- 默认倍率为 `1.5`，用 `Alt+[` / `Alt+]` 缩小或放大。双语不再区分语言缩放，文字和图片字幕共用当前倍率；已有续播记录可能覆盖默认值。
- 主字幕时间偏移默认是 `0` 秒，负数提前，正数延后。切换文件时恢复默认偏移，新写入的续播记录仍保存播放进度，省略字幕偏移。旧续播记录中的偏移仍可能恢复，可按 `Ctrl+Backspace` 归零。
- SRT 使用霞鹜文楷、白字黑边和阴影；ASS 保留原字体与样式，使用 `sub-ass-override=scale` 和 `sub-scale-signs=no`，尽量避免缩放定位字幕。
- 换行和双语间距遵循原字幕及原生渲染规则；复杂 ASS、禁止换行的对白或放大的 PGS 仍可能超出画面，可手动缩小。旧 `subtitles/layout/` 缓存保留，但不再使用。
- 未设置 `alang`，音轨完全使用 MPV 默认选择：优先采用媒体文件标记的 `default` 音轨，没有明确标记时按容器顺序选择。
- 音频输出使用 OpenAL，避免本机 WASAPI 在应用音频路由切换时卡住起播；不固定具体输出设备。播放中切换输出设备及其他机器的兼容性尚未验证。
- 播放过程中需要切换音轨时，使用 UOSC 的音轨菜单；配置不会根据影片国家或文件名猜测语言。

网络缓存配置：

```text
cache=yes
cache-pause=no
```

前向与后向缓存容量使用 mpv 默认值，不显式设置上限。当前安装版本的默认值分别为 150 MiB 和 50 MiB，具体值可能随 mpv 版本变化。普通整理或审查时不要擅自调整缓存策略。

## 常用快捷键

按 `F1` 或点击底栏的键盘图标打开中文速查表，用方向键或滚轮浏览，按 `F1` 或 `Esc` 关闭。表中条目不会执行播放命令。新增按键时在 `input.conf` 对应行末尾写上 `# 速查 功能名称`。右键菜单的「工具 → 键位绑定」仍可查看运行时命令。

| 按键 | 行为 |
| --- | --- |
| `Space` | 暂停/继续 |
| `Enter`、双击鼠标左键 | 切换全屏 |
| `Esc` | 退出全屏 |
| 鼠标右键 | 打开 UOSC 主菜单 |
| `Ctrl+V` | 从剪贴板加载链接或路径播放 |
| `Up` / `Down` | 音量增加/减少 5 |
| `[` / `]` | 循环调整播放速度 |
| `Left` / `Right` | 后退/前进 5 秒 |
| `Alt+[` / `Alt+]` | 字幕缩小/放大 |
| `Ctrl+←` / `Ctrl+→` | 主字幕提前 / 延后 0.1 秒 |
| `Alt+←` / `Alt+→` | 主字幕提前 / 延后 1 秒 |
| `Ctrl+Backspace` | 重置主字幕时间偏移为 0 秒 |
| `Alt+8` / `Alt+9` / `Alt+0` | 画面亮度减 1 / 加 1 / 复位为 0 |
| `Ctrl+8` / `Ctrl+9` / `Ctrl+0` | 画面伽马减 1 / 加 1 / 复位为 0 |
| `` ` `` | 打开 MPV 控制台 |
| `Shift+I` | 打开/关闭统计页 |

亮度和伽马仅影响本机，调节时同时显示两项数值。切换文件归零，续播记录排除这两项。HDR 转 SDR 默认不额外提亮，需要时可在控制台执行 `apply-profile hdr-to-sdr-brighter` 将伽马设为 5。

## 修改边界

播放基础行为改 `mpv.conf`，性能档位改 `profiles.conf`，快捷键改 `input.conf`，UOSC 外观和菜单改 `script-opts/uosc.conf`，顶栏缓存信息改 `scripts/cache-display.lua`，GitHub 推送和版本备份改 `tools/push-and-backup.ps1`。除非确实是在维护第三方组件，不要直接改 UOSC 内部 Lua。

字幕配置修改后，使用隔离的续播目录验证 SRT、ASS、PGS 的加载、切轨、缩放快捷键和续播，并检查窗口与全屏画面；不要改写用户已有续播记录。

## GitHub 推送与备份

每次完成修改、验证并提交后，在仓库根目录执行：

```powershell
.\tools\push-and-backup.ps1
```

脚本会推送当前分支并备份对应提交；备份位置、命名和完成要求见 AGENTS.md，具体检查以脚本为准。

## 许可

本仓库自有配置、`cache-display.lua` 和文档使用 [MIT License](LICENSE)。第三方内容及其完整许可文本见 [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) 和 `LICENSES/`：

- uosc 5.13.0、UOSC 图标/纹理字体：LGPL-2.1。
- mpv-stats：LGPL-2.1。
- 霞鹜文楷 `LXGWWenKai-Regular.ttf`：SIL Open Font License 1.1。
