"""Windows integration check. Run after enabling this mpv in Syncplay."""
import os
import secrets
import socket
import subprocess
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MPV = ROOT.parent / "mpv.exe"
SYNCPLAY = next(
    Path(os.environ[name]) / "Syncplay"
    for name in ("ProgramFiles(x86)", "ProgramFiles")
    if name in os.environ and (Path(os.environ[name]) / "Syncplay/SyncplayConsole.exe").is_file()
)

# Keep mpv's IPC pipe available to the real client. This probe reads only a
# fixed set of test actions, and reports observed state; it never relays speed.
PROBE = """
local base = [==[PROBE_PATH]==]
mp.add_timeout(65, function() mp.command('quit') end)
local actions = {
    up = 'keypress ]', cap = 'set speed 3', refresh = 'keypress F2',
    other = 'set speed 1.75', reset = 'keypress BS', fine = 'set speed 1.6', down = 'keypress [', play = 'set pause no',
    pause = 'set pause yes', jump = 'seek 30 absolute+exact', quit = 'quit',
}
mp.add_periodic_timer(0.05, function()
    local file = io.open(base .. '.in', 'r')
    if file then
        local key = file:read('*l')
        file:close()
        os.remove(base .. '.in')
        if actions[key] then mp.command(actions[key]) end
    end
    if not mp.get_property_native('user-data/syncplay-speed/active') then return end
    local out = io.open(base .. '.state', 'w')
    if out then
        out:write(mp.get_property_number('speed'), ' ', mp.get_property('pause'), ' ',
                  mp.get_property_number('time-pos', -1))
        out:close()
    end
end)
"""


def wait_for(label, check, timeout=6):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        if check():
            print("PASS", label, flush=True)
            return
        time.sleep(0.05)
    raise RuntimeError(label)


def run(folder):
    processes = []
    names = []
    password = secrets.token_hex(16)
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        port = str(sock.getsockname()[1])

    def start(exe, *args):
        proc = subprocess.Popen(
            [SYNCPLAY / exe, *args], cwd=folder, stdin=subprocess.PIPE,
            stdout=subprocess.DEVNULL, stderr=subprocess.STDOUT,
            creationflags=subprocess.CREATE_NO_WINDOW,
        )
        processes.append(proc)
        return proc

    def client(name, room="main"):
        names.append(name)
        lua = folder / (name + ".lua")
        lua.write_text(PROBE.replace("PROBE_PATH", (folder / name).as_posix()), encoding="utf8")
        start("SyncplayConsole.exe", "--no-gui", "--no-store", "--language", "en",
              "-a", "127.0.0.1:" + port, "-p", password, "-r", room, "-n", name,
              "--player-path", str(MPV).lower() if name == "A" else str(MPV),
              media, "--", "--vo=null", "--ao=null", "--save-position-on-quit=no",
              "--no-resume-playback", "--scripts-append=" + str(lua),
              "--log-file=" + str(folder / (name + ".log")))

    def send(name, action):
        tmp = folder / (name + ".tmp")
        tmp.write_text(action, encoding="ascii")
        tmp.replace(folder / (name + ".in"))

    def matches(group, rate, paused="yes", position=None):
        for name in group:
            try:
                speed, state, pos = (folder / (name + ".state")).read_text().split()
            except (OSError, ValueError):
                return False
            if float(speed) != rate or state != paused or float(pos) < 0:
                return False
            if position is not None and abs(float(pos) - position) > 0.5:
                return False
        return True

    media = folder / "sample.mp4"
    subprocess.run([MPV.with_name("ffmpeg.exe"), "-v", "error", "-f", "lavfi",
                    "-i", "color=s=320x180:r=24", "-t", "90", "-preset", "ultrafast",
                    media], check=True)
    try:
        server = start("syncplayServer.exe", "--ipv4-only", "--interface-ipv4",
                       "127.0.0.1", "--port", port, "--password", password)
        time.sleep(2)
        if server.poll() is not None:
            raise RuntimeError("Loopback server failed to start")
        client("A")
        client("B")
        client("C", "other")
        wait_for("adapter loaded", lambda: matches("ABC", 1), 15)
        time.sleep(4)
        send("A", "up")
        wait_for("bracket", lambda: matches("AB", 1.25))
        send("B", "fine")
        wait_for("fractional speed", lambda: matches("AB", 1.6))
        send("A", "down")
        wait_for("adjacent lower step", lambda: matches("AB", 1.5))
        send("B", "other")
        wait_for("reverse", lambda: matches("AB", 1.75))
        send("B", "refresh")
        wait_for("F2 requests current speed", lambda:
                 (folder / "B.log").read_bytes().count(b"[cplayer] <chat>!mpvs ? ") >= 2)
        client("D")
        wait_for("late join", lambda: matches("ABD", 1.75), 15)
        send("A", "cap")
        wait_for("2x limit and room isolation", lambda: matches("ABD", 2) and matches("C", 1))
        send("B", "play")
        wait_for("play", lambda: matches("ABD", 2, "no"))
        time.sleep(1)
        send("A", "pause")
        wait_for("pause", lambda: matches("ABD", 2))
        send("B", "jump")
        wait_for("seek", lambda: matches("ABD", 2, position=30))
        send("D", "reset")
        wait_for("reset", lambda: matches("ABD", 1))
    finally:
        for name in names:
            send(name, "quit")
        time.sleep(1)
        for proc in reversed(processes):
            if proc.poll() is None:
                proc.terminate()
            proc.wait(timeout=5)
            proc.stdin.close()


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="mpv-syncplay-") as temp:
        run(Path(temp))
