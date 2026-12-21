"""Exercise portable mpv in a disposable config with no visible window or audio."""
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
MPV = ROOT.parent / "mpv.com"

PROBE = """
local queue = {}
local function check(key, name, expected)
    table.insert(queue, function()
        mp.commandv('keypress', key)
        mp.add_timeout(0.08, function()
            local actual = mp.get_property_number(name)
            if not actual or math.abs(actual - expected) > 0.00001 then
                mp.msg.error(key, name, actual, 'expected', expected)
                mp.command('quit 1')
                return
            end
            table.remove(queue, 1)()
        end)
    end)
end
for _,v in ipairs({
    {0.8,0.8,1}, {1,1,1.25}, {1.1,1,1.25}, {1.6,1.5,1.75},
    {2,1.75,2.5}, {3,2.5,3}, {3.5,3,3.5}
}) do
    for i,key in ipairs({'[',']'}) do
        table.insert(queue, function()
            mp.set_property_number('speed', v[1])
            table.remove(queue, 1)()
        end)
        check(key, 'speed', v[i+1])
    end
end
check('BS', 'speed', 1)
table.insert(queue, function()
    mp.set_property_number('sub-pos', 122.5)
    table.remove(queue, 1)()
end)
check('Shift+DOWN', 'sub-pos', 123.5)
check('Shift+BS', 'sub-pos', 100)
table.insert(queue, function()
    mp.set_property_number('sub-pos', 122)
    table.remove(queue, 1)()
end)
check('Shift+DOWN', 'sub-pos', 123)
check('Shift+UP', 'sub-pos', 122)
check('Shift+BS', 'sub-pos', 100)
check('Shift+DOWN', 'sub-pos', 101)
check('Shift+UP', 'sub-pos', 100)
check('Shift+UP', 'sub-pos', 99)
check('Shift+UP', 'sub-pos', 98)
check('Shift+DOWN', 'sub-pos', 99)
check('Alt+[', 'sub-scale', 1.4)
check('Alt+BS', 'sub-scale', 1.5)
check('Alt+]', 'sub-scale', 1.6)
check('Alt+LEFT', 'sub-delay', -1)
check('Ctrl+LEFT', 'sub-delay', -1.1)
check('Alt+RIGHT', 'sub-delay', -0.1)
check('Ctrl+BS', 'sub-delay', 0)
check('Ctrl+RIGHT', 'sub-delay', 0.1)
check('Shift+BS', 'sub-pos', 100)
table.insert(queue, function()
    assert(math.abs(mp.get_property_number('sub-scale') - 1.6) < 0.00001)
    assert(math.abs(mp.get_property_number('sub-delay') - 0.1) < 0.00001)
    table.remove(queue, 1)()
end)
check('Alt+BS', 'sub-scale', 1.5)
check('Ctrl+BS', 'sub-delay', 0)
for k,name in pairs({Alt='brightness',Ctrl='gamma'}) do
    check(k..'+-', name, -1)
    check(k..'+=', name, 0)
    check(k..'+=', name, 1)
    check(k..'+0', name, 0)
end
table.insert(queue, function()
    mp.commandv('keypress', 'F1')
    mp.add_timeout(0.2, function() table.remove(queue, 1)() end)
end)
table.insert(queue, function()
    mp.msg.info('PASS keys')
    mp.command('quit')
end)
mp.add_timeout(0.5, function() table.remove(queue,1)() end)
mp.add_timeout(8, function() mp.command('quit 2') end)
"""


def run(folder, *args):
    result = subprocess.run([
        MPV, f"--config-dir={folder}", "--vo=null", "--ao=null", "--no-resume-playback",
        "--no-input-terminal", "--term-status-msg=",
        "--term-playing-msg=CHECK ${user-data/machine/profile} ${scale} ${fbo-format} ${scale-antiring} ${cscale-antiring}",
        *args, "av://lavfi:color=s=320x180:r=24:d=20",
    ], timeout=15, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    output = result.stdout.decode("utf-8", "replace")
    if result.returncode or "Lua error" in output or "Error parsing" in output:
        raise RuntimeError(output[-2000:])
    return output


with tempfile.TemporaryDirectory(prefix="mpv-playback-") as tmp:
    folder = Path(tmp)
    for name in ("scripts", "script-opts", "fonts"):
        shutil.copytree(ROOT / name, folder / name)
    for name in ("mpv.conf", "profiles.conf", "input.conf"):
        shutil.copy(ROOT / name, folder)
    # Inspect uosc's own parsed menu inside the disposable copy only.
    menu = folder / "scripts/uosc/main.lua"
    with menu.open("a", encoding="utf8") as script:
        script.write("""
mp.register_event('file-loaded', function()
    local parsed = require('mp.utils').format_json(get_menu_items())
    assert(not parsed:find('uosc/delete%-file'))
    for _,item in ipairs({'uosc/next', 'uosc/prev', 'uosc/open-file', 'uosc/chapters'}) do
        assert(parsed:find(item, 1, true))
    end
    mp.msg.info('PASS menu')
end)
""")
    for choice, override, expected in [
        (None, None, "lite"), ("bad", None, "lite"), ("lite", None, "lite"),
        ("powerful", None, "powerful"), ("powerful", "lite", "lite"),
        ("lite", "powerful", "powerful"),
    ]:
        if choice:
            (folder / "machine.conf").write_text("profile=" + choice, encoding="utf8")
        args = ["--profile=" + override] if override else []
        log = run(folder, "--frames=1", *args)
        pattern = "lite bilinear auto" if expected == "lite" else "powerful ewa_lanczossharp rgba16f"
        check = next((line for line in log.splitlines() if line.startswith("CHECK ")), "")
        strength = 0 if expected == "lite" else 0.6
        if (not check.startswith("CHECK " + pattern + " ") or
                list(map(float, check.split()[-2:])) != [strength, strength]):
            raise RuntimeError(log)
        print("PASS", choice, override, pattern, strength)
    cache_test = ROOT / "tools/test-cache.lua"
    log = run(folder, "--load-scripts=no", "--keep-open=no", "--frames=1", "--script=" + str(cache_test))
    if "PASS cache" not in log:
        raise RuntimeError(log)
    print("PASS cache")
    # Capture messages and the read-only F1 payload in the disposable copy.
    shortcuts = folder / "scripts/shortcuts.lua"
    with shortcuts.open("a", encoding="utf8") as script:
        script.write("""
local osd, command = mp.osd_message, mp.commandv
mp.osd_message = function(text, ...)
    mp.msg.info('OSD', text)
    return osd(text, ...)
end
mp.commandv = function(...)
    local cmd, target, action, data = ...
    if target == 'uosc' and action == 'open-menu' then
        local groups, position = 0, false
        for _, item in ipairs(utils.parse_json(data).items) do
            assert(item.value == 'ignore')
            if item.separator then groups = groups + 1 end
            if item.hint == 'Shift+Backspace' then position = item.title == '字幕位置恢复默认' end
        end
        assert(groups == 6 and position)
        mp.msg.info('PASS F1')
    end
    return command(...)
end
""")
    probe = folder / "probe.lua"
    probe.write_text(PROBE, encoding="utf8")
    log = run(folder, "--pause", "--script=" + str(probe))
    if "PASS keys" not in log or "PASS menu" not in log:
        raise RuntimeError(log)
    for message in ("PASS F1", "字幕时间：提前 1.1 秒", "字幕时间：延后 0.1 秒", "字幕时间：0 秒"):
        if message not in log:
            raise RuntimeError(log)
    positions = [line.split("字幕位置：", 1)[1].strip() for line in log.splitlines()
                 if "字幕位置：" in line]
    if positions != ["下移 23.5", "默认", "下移 23", "下移 22", "默认", "下移 1",
                     "默认", "上移 1", "上移 2", "上移 1", "默认"]:
        raise RuntimeError(positions)
    print("PASS keys, menu, F1 and subtitle delay/position OSD")
