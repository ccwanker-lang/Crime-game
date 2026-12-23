"""Run Godot for tests / tools WITHOUT disturbing the user (HARD RULE, user 2026-12-23, CLAUDE.md).

    python tools/bg_godot.py [--timeout S] [--log FILE] <godot args...>
    python tools/bg_godot.py --check        (exit 0 = pc free for a window, 3 = a game runs; prints why)

RULE 1: a windowed run first checks for a running game (cs2.exe + GAMES, any fullscreen foreground window that is
not ours, the user's own Godot game instance). Busy -> NO window, exit code 3 ("wacht op vrije pc": queue it).
RULE 2: a windowed run writes <project>/override.cfg (display/window/size/mode = 1 minimized, no_focus = true),
starts Godot minimized without activation (SW_SHOWMINNOACTIVE = what `start /min` does) and removes the
override.cfg afterwards (a backup of an existing one is restored).

e.g.  python tools/bg_godot.py --timeout 600 --headless --path . -- --selftest --port=7792
      python tools/bg_godot.py --timeout 900 --path . --resolution 1600x900 -- --map-review --port=7790

- Always `--audio-driver Dummy` (no sound).
- Headless runs: no console window (CREATE_NO_WINDOW).
- Windowed runs (screenshots, map review, FPS): the GUI exe is started with SW_SHOWMINNOACTIVE (the window never
  becomes the foreground window), placed left-below all monitors (off screen), and gets the user arg `--bg`
  (`BackgroundRun` autoload: WINDOW_FLAG_NO_FOCUS, master bus muted, never fullscreen / on top).
  A `--position` in the args is replaced by the off-screen spot.
- Output is streamed to stdout (and --log FILE); on timeout the whole process tree is killed.
Exit code = Godot's exit code (124 on timeout).
"""
import ctypes
import os
import subprocess
import sys
import threading
import time

GODOT_DIR = (r"C:\Users\alexc\AppData\Local\Microsoft\WinGet\Packages"
             r"\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe")
GUI_EXE = os.environ.get("GODOT_GUI", os.path.join(GODOT_DIR, "Godot_v4.6.3-stable_win64.exe"))
CREATE_NO_WINDOW = 0x08000000
SW_SHOWMINNOACTIVE = 7  # = `start /min`
STARTF_USESHOWWINDOW = 0x1
## Games that block any window (lower case exe names). Plus: anything fullscreen in the foreground.
GAMES = ("cs2.exe", "csgo.exe", "valorant.exe", "valorant-win64-shipping.exe", "r5apex.exe", "fortnite",
         "rocketleague.exe", "gta5.exe", "eldenring.exe", "overwatch.exe", "leagueclient.exe", "league of legends.exe",
         "dota2.exe", "eafc", "fifa", "minecraft", "javaw.exe", "robloxplayerbeta.exe", "steamwebhelper-game")
OVERRIDE = """[display]

window/size/mode=1
window/size/no_focus=true
"""


def _procs() -> list:
    """[(exe lower, pid, command line)] via WMIC-free PowerShell CIM (one call)."""
    out = subprocess.run(["powershell", "-NoProfile", "-Command",
                          "Get-CimInstance Win32_Process | ForEach-Object { $_.Name + '|' + $_.ProcessId + '|' + "
                          "$_.CommandLine }"], capture_output=True, text=True, encoding="utf-8", errors="replace",
                         creationflags=CREATE_NO_WINDOW).stdout
    res = []
    for line in out.splitlines():
        parts = line.split("|", 2)
        if len(parts) == 3:
            res.append((parts[0].lower(), parts[1], parts[2] or ""))
    return res


def _fullscreen_foreground() -> str:
    try:
        import ctypes.wintypes as wt
        u = ctypes.windll.user32
        h = u.GetForegroundWindow()
        if not h:
            return ""
        r = wt.RECT()
        u.GetWindowRect(h, ctypes.byref(r))
        mon = u.MonitorFromWindow(h, 2)

        class MI(ctypes.Structure):
            _fields_ = [("cbSize", wt.DWORD), ("rcMonitor", wt.RECT), ("rcWork", wt.RECT), ("dwFlags", wt.DWORD)]
        mi = MI()
        mi.cbSize = ctypes.sizeof(MI)
        u.GetMonitorInfoW(mon, ctypes.byref(mi))
        m = mi.rcMonitor
        if r.left <= m.left and r.top <= m.top and r.right >= m.right and r.bottom >= m.bottom:
            n = u.GetWindowTextLengthW(h)
            buf = ctypes.create_unicode_buffer(n + 1)
            u.GetWindowTextW(h, buf, n + 1)
            cls = ctypes.create_unicode_buffer(256)
            u.GetClassNameW(h, cls, 256)
            if cls.value in ("Progman", "WorkerW", "Shell_TrayWnd"):
                return ""  # the desktop itself
            return "fullscreen foreground window '%s'" % buf.value
    except Exception:
        pass
    return ""


def busy_reason() -> str:
    """Why no window may open now ("" = free)."""
    for exe, pid, cmd in _procs():
        if any(g in exe for g in GAMES):
            return "game running: %s (pid %s)" % (exe, pid)
        if exe.startswith("godot") and "--headless" not in cmd and "--bg" not in cmd and " -e" not in cmd                 and "--editor " not in cmd and "--project-manager" not in cmd and cmd.count(" ") > 1:
            return "a Godot game instance runs (user / other session): pid %s" % pid
    return _fullscreen_foreground()


def offscreen(w: int, h: int) -> tuple:
    """Left-below the whole virtual desktop (every monitor)."""
    try:
        m = ctypes.windll.user32.GetSystemMetrics
        vx, vy, vw, vh = m(76), m(77), m(78), m(79)
    except Exception:
        vx, vy, vw, vh = 0, 0, 1920, 1080
    return vx - w - 200, vy + vh + 200


def main() -> int:
    args = sys.argv[1:]
    if args == ["--check"]:
        why = busy_reason()
        print("[bg_godot] " + ("BUSY: " + why if why else "free"))
        return 3 if why else 0
    timeout = 0.0
    log = None
    while args and args[0] in ("--timeout", "--log"):
        if args[0] == "--timeout":
            timeout = float(args[1])
        else:
            log = open(args[1], "w", encoding="utf-8")
        args = args[2:]
    if "--" in args:
        engine, user = args[:args.index("--")], args[args.index("--") + 1:]
    else:
        engine, user = args, []
    headless = "--headless" in engine
    override = None
    if not headless:
        why = busy_reason()
        if why:
            print("[bg_godot] BUSY (%s): no window opened - wacht op vrije pc (queue it, retry in 10 min)" % why)
            return 3
        root = engine[engine.index("--path") + 1] if "--path" in engine else "."
        override = os.path.join(os.path.abspath(root), "override.cfg")
    if "--audio-driver" not in engine:
        engine = ["--audio-driver", "Dummy"] + engine
    if not headless:
        w, h = 1280, 720
        if "--resolution" in engine:
            rw, rh = engine[engine.index("--resolution") + 1].split("x")
            w, h = int(rw), int(rh)
        if "--position" in engine:
            i = engine.index("--position")
            del engine[i:i + 2]
        x, y = offscreen(w, h)
        engine += ["--position", "%d,%d" % (x, y)]
        for bad in ("--fullscreen", "-f", "--always-on-top", "-t", "--maximized", "-m"):
            if bad in engine:
                engine.remove(bad)
        if "--bg" not in user:
            user.append("--bg")
    cmd = [GUI_EXE] + engine + (["--"] + user if user else [])
    si = subprocess.STARTUPINFO()
    si.dwFlags |= STARTF_USESHOWWINDOW
    si.wShowWindow = SW_SHOWMINNOACTIVE
    backup = None
    if override:
        if os.path.exists(override):
            backup = open(override, encoding="utf-8").read()
        with open(override, "w", encoding="utf-8") as f:
            f.write(OVERRIDE)
    try:
        return _run(cmd, si, timeout, log)
    finally:
        if override:
            if backup is not None:
                with open(override, "w", encoding="utf-8") as f:
                    f.write(backup)
            elif os.path.exists(override):
                os.remove(override)


def no_power_throttling(pid: int) -> bool:
    """Windows 11 runs minimized / unfocused processes under EcoQoS (lower CPU clocks), which skews FPS numbers.
    Opt this process out of execution-speed throttling (focus and window stay untouched)."""
    try:
        import ctypes
        from ctypes import wintypes

        class State(ctypes.Structure):
            _fields_ = [("Version", wintypes.ULONG), ("ControlMask", wintypes.ULONG), ("StateMask", wintypes.ULONG)]

        k32 = ctypes.windll.kernel32
        h = k32.OpenProcess(0x0200, False, pid)  # PROCESS_SET_INFORMATION
        if not h:
            return False
        st = State(1, 0x1, 0x0)  # PROCESS_POWER_THROTTLING_EXECUTION_SPEED off
        ok = bool(k32.SetProcessInformation(h, 4, ctypes.byref(st), ctypes.sizeof(st)))  # ProcessPowerThrottling
        k32.CloseHandle(h)
        return ok
    except Exception:
        return False


def _run(cmd, si, timeout, log) -> int:
    proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
                            startupinfo=si, creationflags=CREATE_NO_WINDOW, text=True, encoding="utf-8",
                            errors="replace")
    if "--headless" not in cmd:
        print("[bg_godot] EcoQoS off: %s" % no_power_throttling(proc.pid))

    def pump() -> None:
        for line in proc.stdout:
            sys.stdout.write(line)
            sys.stdout.flush()
            if log:
                log.write(line)
                log.flush()

    t = threading.Thread(target=pump, daemon=True)
    t.start()
    t0 = time.time()
    code = None
    while code is None:
        code = proc.poll()
        if code is None and timeout > 0 and time.time() - t0 > timeout:
            subprocess.run(["taskkill", "/T", "/F", "/PID", str(proc.pid)], capture_output=True)
            print("[bg_godot] timeout after %.0f s: killed" % timeout)
            code = 124
            break
        time.sleep(0.2)
    t.join(2.0)
    if log:
        log.close()
    return code


if __name__ == "__main__":
    sys.exit(main())
