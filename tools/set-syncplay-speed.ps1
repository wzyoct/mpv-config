[CmdletBinding()]
param([switch]$Remove, [switch]$ConfigurePlayback)

$ErrorActionPreference = 'Stop'
$ini = Join-Path $env:APPDATA 'syncplay.ini'
$argument = '--script=~~/syncplay/syncplayintf.lua'
if (Get-Process -Name Syncplay,SyncplayConsole -ErrorAction SilentlyContinue) {
    throw '请先退出 Syncplay 客户端，再重新运行。'
}
$utf8 = [Text.UTF8Encoding]::new($true, $true)
$text = [IO.File]::ReadAllText($ini, $utf8)
function Get-SyncplaySetting([string]$Name) {
    $found = [regex]::Matches($text, "(?im)^$Name[ \t]*=[ \t]*([^\r\n]*)")
    if ($found.Count -ne 1) { throw "无法唯一识别 $Name，请先运行 Syncplay 并保存设置。" }
    return $found[0].Groups[1]
}

$player = (Get-SyncplaySetting 'playerpath').Value.Trim()
$setting = Get-SyncplaySetting 'perplayerarguments'
# Syncplay matches the path as a case-sensitive Python dictionary key.
# The GUI normalizes case, while --player-path preserves the launcher's spelling.
$expected = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\mpv.exe'))
if (-not $player) { throw '请先在 Syncplay 选择 mpv.exe 并保存。' }
$lower = $player.ToLowerInvariant()
$paths = @()
foreach ($path in @($lower, ($lower.Substring(0,1).ToUpperInvariant() + $lower.Substring(1)), $expected, $player)) {
    if ($path -eq $player -and $paths -cnotcontains $path) { $paths += $path }
}
$entries = foreach ($path in $paths) {
    $escaped = $path.Replace('\','\\').Replace("'", "\'")
    "'$escaped': ['$argument']"
}
$entry = '{' + ($entries -join ', ') + '}'
$legacy = '{' + @($entries)[0] + '}'
$owned = $setting.Value -ceq $entry -or $setting.Value -eq $legacy
if ($Remove) {
    if ($setting.Value -eq '{}') { return }
    if (-not $owned) { throw "已有其他参数，请在 Syncplay 播放器参数中只移除 $argument" }
    $replacement = '{}'
} else {
    if ($player -ne $expected -or -not (Test-Path -LiteralPath $expected -PathType Leaf)) { throw "请先在 Syncplay 中选择 $expected" }
    if (-not (Test-Path (Join-Path $PSScriptRoot '..\syncplay\syncplayintf.lua'))) { throw '缺少倍速扩展。' }
    if (-not (Test-Path "${env:ProgramFiles(x86)}\Syncplay\resources\syncplayintf.lua") -and
        -not (Test-Path "$env:ProgramFiles\Syncplay\resources\syncplayintf.lua")) { throw '请先安装 Syncplay 到默认目录。' }
    if (-not $owned -and $setting.Value -ne '{}') { throw "已有自定义参数，请手动为 mpv 追加 $argument 并确保只有一个 --script 参数。" }
    $chat = Get-SyncplaySetting 'chatoutputenabled'
    $slow = Get-SyncplaySetting 'slowondesync'
    if ($chat.Value -ne 'True' -or $slow.Value -ne 'False') {
        if (-not $ConfigurePlayback) { throw '请先开启播放器聊天输出、关闭失步自动降速，保存并退出 Syncplay。' }
    } elseif ($setting.Value -ceq $entry) { Write-Output '倍速同步已启用。'; return }
    $replacement = $entry
}
$updated = $text.Remove($setting.Index, $setting.Length).Insert($setting.Index, $replacement)
if ($ConfigurePlayback -and -not $Remove) {
    $updated = $updated -replace '(?im)^(chatoutputenabled[ \t]*=[ \t]*)[^\r\n]*', '${1}True'
    $updated = $updated -replace '(?im)^(slowondesync[ \t]*=[ \t]*)[^\r\n]*', '${1}False'
}
$temp = "$ini.$([guid]::NewGuid()).tmp"
$backup = "$ini.$(Get-Date -Format yyyyMMdd-HHmmssfff).bak"
try {
    [IO.File]::WriteAllText($temp, $updated, $utf8)
    if ([IO.File]::ReadAllText($ini, $utf8) -cne $text) { throw '设置已变更，请重试。' }
    [IO.File]::Replace($temp, $ini, $backup)
} finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp }
}
Write-Output "已更新 Syncplay 播放器参数，原设置保存在 $backup"
