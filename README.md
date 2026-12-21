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

## 每台电脑单独选画质

新安装默认使用轻量档。需要高配时，将根目录的 `machine.conf.example` 复制为 `machine.conf`。文件只写一行 `profile=powerful` 或 `profile=lite`，保存后重启播放器。原来直接改过 `profiles.conf` 的机器，更新前先将旧选择记入本机文件。选择文件不进 Git 和备份 ZIP，迁移时单独保留。

| 选择 | 工作方式 |
| --- | --- |
| `powerful` | 浮点帧缓冲、EWA LanczosSharp 放大与色度重建、双通道抗振铃。 |
| `lite` | 自动帧缓冲、双线性缩放和内置 fast，不加载高配增强。 |

`scripts/machine.lua` 启动时只应用一档。未找到本机文件时使用 lite，内容无效时另记警告。显式启动参数 `--profile=lite` 或 `--profile=powerful` 优先于本机文件。不要同时指定两档。普通启动依赖脚本自动加载。排查时在控制台执行 `show-text "${user-data/machine/profile} / ${scale} / ${fbo-format}"`。画面异常可先单次启动 lite 对照。

## 已有配置的恢复

如果目标电脑已经有配置，先备份以下本机运行数据，再同步仓库文件：

- `machine.conf`（如有）
- `cache/`
- `watch_later/`
- `screenshots/`
- `subtitles/`

这些本机文件和目录，不参与 GitHub 同步。配置文件、脚本、字体、许可证和文档则以 GitHub 源码仓库为准。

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
- 保留本机 machine.conf 以及 cache/、watch_later/、screenshots/、subtitles/ 等本地运行时目录及其中内容。
- 不要修改或推送 GitHub，除非我另外明确要求。

完成后报告：远程提交号、实际同步的文件范围、保留的本地运行时内容、MPV 版本、UOSC 是否加载，以及最小启动验证结果。若发现错误，保留错误信息并停止，不要用默认值掩盖问题。
```

## 文件结构

```text
portable_config/
├── mpv.conf
├── input.conf
├── profiles.conf
├── machine.conf.example   # 复制为本机 machine.conf 后生效
├── 一键启用倍速同步.bat
├── syncplay/             # 仅 Syncplay 启动时加载的倍速扩展
├── tools/
│   ├── set-syncplay-speed.ps1
│   ├── test-playback.py
│   ├── test-cache.lua
│   ├── test-syncplay-speed.py
│   └── push-and-backup.ps1  # 推送 GitHub 并保存版本备份
├── script-opts/uosc.conf
├── scripts/
│   ├── uosc/             # uosc 5.13.0 的 Lua 文件
│   ├── shortcuts.lua     # F1 中文速查表
│   ├── stats.lua         # mpv-stats
│   ├── machine.lua
│   ├── speed-steps.lua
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
- `profiles.conf`：定义独立的 `powerful` 和 `lite` 两档；HDR 输出由 `mpv.conf` 根据 Windows 当前显示状态自动选择。
- `tools/push-and-backup.ps1`：将当前分支推送到 GitHub，并把对应提交打包备份到 `Z:\downloads\mpv`。
- `input.conf`：快捷键与 uosc 自定义菜单。隐藏三个删除源文件入口，保留文件导航和播放列表操作。
- `script-opts/uosc.conf`：UOSC 的外观和行为配置。
- `scripts/stats.lua`：统计页，通过 `I` 显示或隐藏。
- `scripts/cache-display.lua`：本地只显示时钟。网络媒体显示按当前倍速折算的缓存时长，mpv 报告网络速率时同时显示读速。UNC 和映射网络盘不把磁盘读取量当网速。正常播放时低于 5 秒持续 2 秒提示缓存不足，回升至 10 秒解除。暂停、跳转和已缓存至片尾时不提示。
- `fonts/`：UOSC 图标、纹理和中文字幕字体。

### 字幕与音轨选择

- 字幕使用 `slang`，简体中文语言标签优先于繁体中文和未细分的中文标签。
- 字幕由 mpv/libass 原生加载、排版、切轨及续播，不生成播放副本或调用外部字幕处理程序。
- 默认倍率为 `1.5`，用 `Alt+[` / `Alt+]` 缩小或放大。双语不再区分语言缩放，文字和图片字幕共用当前倍率；已有续播记录可能覆盖默认值。
- 主字幕时间偏移默认是 `0` 秒，负数提前，正数延后。切换文件时恢复默认偏移，新写入的续播记录仍保存播放进度，省略字幕偏移。旧续播记录中的偏移仍可能恢复，可按 `Ctrl+Backspace` 归零。
- SRT 使用霞鹜文楷、白字黑边和阴影；ASS 保留原字体与样式，使用 `sub-ass-override=scale` 和 `sub-scale-signs=no`，尽量避免缩放定位字幕。
- 换行和双语间距遵循原字幕及原生渲染规则；复杂 ASS、禁止换行的对白或放大的 PGS 仍可能超出画面，可手动缩小。旧 `subtitles/layout/` 缓存保留，但不再使用。
- 未设置 `alang`，音轨完全使用 MPV 默认选择：优先采用媒体文件标记的 `default` 音轨，没有明确标记时按容器顺序选择。
- 音频输出由 mpv 自动选择，不固定驱动或设备。播放中切换输出设备及其他机器的兼容性尚未验证。
- 播放过程中需要切换音轨时，使用 UOSC 的音轨菜单；配置不会根据影片国家或文件名猜测语言。

网络缓存配置：

```text
cache=yes
cache-pause=no
```

前向与后向缓存容量使用 mpv 默认值，不显式设置上限。当前安装版本的默认值分别为 150 MiB 和 50 MiB，具体值可能随 mpv 版本变化。普通整理或审查时不要擅自调整缓存策略。

## Syncplay 房间倍速同步

在每台 Windows 电脑首次启用一次。以后只要播放器路径不变，退出 Syncplay 和 mpv 后，照常整包替换 `portable_config`，再启动 Syncplay 即可。不要把个人的 `syncplay.ini`、服务器密码或续播记录分发给别人。

1. 用默认路径安装 Syncplay（已验证 1.7.6），在 Syncplay 中选择与 `portable_config` 同级的 `mpv.exe`，保存并退出客户端。
2. 双击配置目录下的 **一键启用倍速同步.bat**。它会备份本机 `%APPDATA%\syncplay.ini`，为这个播放器添加启动参数，打开播放器聊天输出并关闭失步自动降速。原有自动快进和回退设置不变。
3. 重新打开 Syncplay，加入启用了聊天的同一房间。按 `F1`，看到「查询房间倍速」就表示扩展已加载。让一人按 `]`，确认其他人的 uosc 也变成 1.25×，再从另一台电脑调回 1×。

若工具提示已有自定义播放器参数，它会停止并保留原值。可在 Syncplay 的播放器参数中手动加入 `--script=~~/syncplay/syncplayintf.lua`，确保只有一个 `--script=` 参数，并手动调整上述两项聊天和降速设置。若移动 mpv，先更新 Syncplay 中的播放器路径，再检查启动参数。

### 如何使用

- 房间内任何人都能用 `[`、`]` 或 uosc 倍速控件调速。范围是 0.10–2.00×，连续操作结束约 120 毫秒后发送最终值。独立启动 mpv 仍保留原来的 2.5× 和 3× 档位。
- 新启动的播放器会查询房间现有倍速。Windows LuaJIT 版 mpv 会在检测到 Syncplay 重新建立 TCP 连接后再次查询。手动换房、网络恢复后仍不一致或不支持自动检测时，按 `F2` 重新查询。有在线成员才能返回房间状态，空房间没有历史值。
- 进度、暂停和跳转继续由 Syncplay 管理。倍速扩展不会自行跳转或把亮度、伽马等本地设置发给其他人。多人调速以服务端转发的顺序为准。

### 通信和限制

**服务器必须允许聊天。** 如果 Syncplay 提示「该服务器不支持聊天功能」，暂停和进度仍能同步，但倍速指令无法转发。Windows 服务端不要使用 `--disable-chat`。使用 `dnomd343/syncplay` 的 Docker Compose 时设 `DISABLE_CHAT=OFF`，在无人播放时重新创建该服务。保留密码和房间隔离，无需新开端口。

如果只有某个入口启动时 F1 缺少「查询房间倍速」，请检查播放器路径大小写。Syncplay 按完整字符串查找启动参数。新版一键工具兼容全小写路径、首字母大写的盘符及安装路径。受影响的旧版用户覆盖配置后再运行一次 BAT 即可。

扩展借用 Syncplay 房间聊天传递 `!mpvs` 消息。Syncplay 聊天记录及未装扩展的客户端能看到这些消息，扩展只在 mpv 画面中过滤它们。适合可信的私人房间，聊天权限足以发起调速，即使在有房主的房间也一样。

速度以百分之一倍为单位，例如 `!mpvs 150` 表示 1.5×。查询与应答带一次性编号。只处理限定格式的数字，不执行来自聊天的命令。服务器禁用聊天、客户端关闭聊天输出或普通 mpv 单独启动时，都无法接收房间倍速。核对网络和设置后用 `F2` 重试。

卸载前退出 Syncplay，在配置目录运行以下命令移除启动参数。此命令保留聊天和降速偏好，如需完全恢复可使用工具生成的本地 `.bak`。回退到不含 `syncplay/` 的旧配置包前也要先移除启动参数。

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\set-syncplay-speed.ps1 -Remove
```

开发验证可在安装后运行 `python tools/test-syncplay-speed.py`。需要 Python 3.10+、mpv 同目录的 ffmpeg.exe 和默认目录中的 Syncplay 服务端。测试只连接临时回环服务端，使用合成片源和四个无窗口客户端，覆盖双向调速、上限、后加入、房间隔离、暂停及跳转。实际跨电脑仍需在同一房间检查显示设备、网络延迟和声音同步。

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
| `[` / `]` | 向下 / 向上选相邻倍速，到达边界停止 |
| `Backspace` | 恢复 1×，房间内同步 |
| `Left` / `Right` | 后退/前进 5 秒 |
| `Alt+[` / `Alt+]` | 字幕缩小/放大 |
| `Alt+Backspace` | 恢复字幕大小 1.5× |
| `Shift+↑` / `Shift+↓` | 主字幕上移 / 下移 1 个位置单位 |
| `Shift+Backspace` | 字幕位置恢复默认，不更改大小或延迟 |
| `Ctrl+←` / `Ctrl+→` | 主字幕提前 / 延后 0.1 秒 |
| `Alt+←` / `Alt+→` | 主字幕提前 / 延后 1 秒 |
| `Ctrl+Backspace` | 重置主字幕时间偏移为 0 秒 |
| `Alt+-` / `Alt+=` / `Alt+0` | 亮度（整体明暗）减 1 / 加 1 / 复位为 0 |
| `Ctrl+-` / `Ctrl+=` / `Ctrl+0` | 伽马（中间调明暗）减 1 / 加 1 / 复位为 0 |
| `` ` `` | 打开 MPV 控制台 |
| `I` | 打开/关闭统计页 |

倍速档位为 1、1.25、1.5、1.75、2、2.5、3×，Syncplay 截止 2×。滚轮在倍速控件上每格调整 0.1×，右键恢复 1×。1.6× 时按 `[` 到 1.5×，按 `]` 到 1.75×。低于 1× 时减速键不再降低，加速键回到 1×。高于最高档时同理。

字幕位置提示以默认位置（`sub-pos=100`）为基准。位置为 123 时显示「字幕位置：下移 23」，向上调一步显示「字幕位置：下移 22」。回到基准时显示「字幕位置：默认」。

亮度和伽马使用主键区减号、等号（无需 Shift）和数字 0。亮度和伽马仅影响本机，调节时同时显示两项数值。切换文件归零，续播记录排除这两项。伽马默认值为 0，HDR 转 SDR 不额外提亮。

## 回归检查

在仓库根目录运行 `python tools/test-playback.py`，使用上层目录的 mpv.com 在隔离目录验证档位、键位、uosc 菜单和缓存逻辑。该测试使用空输出，画质与实机性能仍需单独测试。Syncplay 联测见上文。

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
