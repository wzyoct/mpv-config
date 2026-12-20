@echo off
setlocal
chcp 65001 >nul
echo 请先退出 Syncplay。此工具将开启播放器聊天输出、关闭失步自动降速并启用房间倍速同步。
echo.
if not exist "%APPDATA%\syncplay.ini" (
    echo 请先运行 Syncplay，选好本目录上一级的 mpv.exe，保存并退出后再双击此文件。
    pause
    exit /b 1
)
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\set-syncplay-speed.ps1" -ConfigurePlayback
if errorlevel 1 (
    echo 未完成。请按上面的提示处理后重试。
    pause
    exit /b 1
)
echo 设置完成。以后直接启动 Syncplay 即可，同路径覆盖更新无需重复运行。
pause
exit /b 0
