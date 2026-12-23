"""Check for the 'never disturb the user' rule: run a command and watch the foreground window meanwhile.

    python tools/focus_watch.py <command...>

Prints the foreground window at the start, every change of foreground window during the run (title + process),
and a final verdict line `[FocusWatch] OK: focus never left <title>` or `[FocusWatch] FOCUS CHANGED ...`.
Also lists every visible top-level window whose process is Godot and whose rect touches a monitor (= would be seen).
"""
import ctypes
import ctypes.wintypes as wt
import subprocess
import sys
import threading
import time

user32 = ctypes.windll.user32
kernel32 = ctypes.windll.kernel32


def win_info(h) -> str:
    if not h:
        return "(none)"
    n = user32.GetWindowTextLengthW(h)
    buf = ctypes.create_unicode_buffer(n + 1)
    user32.GetWindowTextW(h, buf, n + 1)
    pid = wt.DWORD()
    user32.GetWindowThreadProcessId(h, ctypes.byref(pid))
    return "%s [pid %d, %s]" % (buf.value, pid.value, proc_name(pid.value))


def proc_name(pid: int) -> str:
    h = kernel32.OpenProcess(0x1000, False, pid)
    if not h:
        return "?"
    buf = ctypes.create_unicode_buffer(512)
    size = wt.DWORD(512)
    kernel32.QueryFullProcessImageNameW(h, 0, buf, ctypes.byref(size))
    kernel32.CloseHandle(h)
    return buf.value.split("\\")[-1]


def godot_on_screen() -> list:
    found = []
    vis = []
    mons = []

    def mon_cb(hm, hdc, rect, data):
        r = rect.contents
        mons.append((r.left, r.top, r.right, r.bottom))
        return True
    MONPROC = ctypes.WINFUNCTYPE(ctypes.c_bool, wt.HMONITOR, wt.HDC, ctypes.POINTER(wt.RECT), wt.LPARAM)
    user32.EnumDisplayMonitors(None, None, MONPROC(mon_cb), 0)

    def cb(h, _):
        if user32.IsWindowVisible(h):
            vis.append(h)
        return True
    ENUM = ctypes.WINFUNCTYPE(ctypes.c_bool, wt.HWND, wt.LPARAM)
    user32.EnumWindows(ENUM(cb), 0)
    for h in vis:
        info = win_info(h)
        if "godot" not in info.lower():
            continue
        r = wt.RECT()
        user32.GetWindowRect(h, ctypes.byref(r))
        on = any(r.left < m[2] and r.right > m[0] and r.top < m[3] and r.bottom > m[1] for m in mons)
        found.append("%s at (%d,%d)-(%d,%d)%s" % (info, r.left, r.top, r.right, r.bottom, " ON SCREEN" if on else ""))
    return found


def main() -> int:
    sys.stdout.reconfigure(errors="replace")
    start = user32.GetForegroundWindow()
    print("[FocusWatch] foreground at start: " + win_info(start), flush=True)
    changes = []
    seen_godot = set()
    done = threading.Event()

    def watch():
        last = start
        while not done.is_set():
            h = user32.GetForegroundWindow()
            if h != last:
                changes.append(win_info(h))
                print("[FocusWatch] foreground -> " + win_info(h), flush=True)
                last = h
            for g in godot_on_screen():
                if g not in seen_godot:
                    seen_godot.add(g)
                    print("[FocusWatch] godot window: " + g, flush=True)
            time.sleep(0.1)
    t = threading.Thread(target=watch, daemon=True)
    t.start()
    code = subprocess.call(sys.argv[1:])
    done.set()
    t.join(1.0)
    on_screen = [g for g in seen_godot if "ON SCREEN" in g]
    if changes or on_screen:
        print("[FocusWatch] FOCUS CHANGED / VISIBLE: %s %s" % (changes, on_screen))
    else:
        print("[FocusWatch] OK: focus never left " + win_info(start) + ", no Godot window on a monitor")
    return code


if __name__ == "__main__":
    sys.exit(main())
