"""One line of JSON every two seconds. stats.py: processor, memory, disks, network. stats.py top: the apps that use the most."""
import json, os, re, sys, time

def app(cgroup, comm):
    """The app a process belongs to: the desktop file name systemd was given, or the program's own name."""
    for unit in reversed(cgroup.strip().split("/")):
        unit = re.sub(r"\\x([0-9a-f]{2})", lambda m: chr(int(m[1], 16)), unit)
        m = re.match(r"snap\.([^.]+)\.([^.]+?)(-[0-9a-f-]{36})?\.(scope|service)$", unit)
        if m: return f"{m[1]}_{m[2]}"
        m = re.match(r"app-(?:(?:gnome|flatpak|KDE|dbus-:[\d.]+)-)?(.+?)(?:@[^@]*\.service|-[0-9a-f]+\.scope|\.service)$", unit)
        if m: return m[1]
    return comm

def named(path):
    """For a program file named after its version: the folder that says what it is."""
    return next((p for p in reversed(path.split("/")) if p and p != "versions" and not re.fullmatch(r"[\d.]+", p)), "")

def read(path):
    with open(path) as f: return f.read()

def processor():
    n = [int(x) for x in read("/proc/stat").split("\n", 1)[0].split()[1:9]]
    return sum(n), n[3] + n[4]

def processes():
    page, all_ = os.sysconf("SC_PAGE_SIZE"), {}
    for pid in filter(str.isdigit, os.listdir("/proc")):
        try:
            head, tail = read(f"/proc/{pid}/stat").rsplit(")", 1)
            field, m = tail.split(), read(f"/proc/{pid}/statm").split()
            # Shared pieces are left out, or every process of a browser would count them again
            comm = head.split("(", 1)[1]
            if re.fullmatch(r"[\d.]+", comm): comm = named(os.readlink(f"/proc/{pid}/exe")) or comm
            if m[1] != "0": all_[pid] = (app(read(f"/proc/{pid}/cgroup"), comm), (int(m[1]) - int(m[2])) * page, int(field[11]) + int(field[12]))
        except (OSError, IndexError, ValueError): pass      # It just ended
    return all_

def top(old, new, ticks):
    sums = {}
    for pid, (name, memory, used) in new.items():
        s = sums.setdefault(name, [0, 0])
        s[0] += memory
        if pid in old and old[pid][0] == name: s[1] += max(0, used - old[pid][2])
    rows = [{"app": n, "memory": m, "cpu": c / max(ticks, 1)} for n, (m, c) in sums.items()]
    best = lambda key: sorted(rows, key=lambda r: -r[key])[:6]
    return {"memory": best("memory"), "cpu": best("cpu")}

def drives():
    seen, all_ = set(), []
    for line in read("/proc/self/mounts").splitlines():
        dev, path = line.split()[:2]
        path = re.sub(r"\\([0-7]{3})", lambda m: chr(int(m[1], 8)), path)
        if not dev.startswith("/dev/") or dev.startswith("/dev/loop") or path.startswith(("/boot", "/snap", "/var/snap")) or dev in seen: continue
        seen.add(dev)
        try: v = os.statvfs(path)
        except OSError: continue
        all_.append({"dev": os.path.basename(os.path.realpath(dev)), "path": path, "name": "System" if path == "/" else os.path.basename(path), "free": v.f_bavail * v.f_frsize, "total": (v.f_blocks - v.f_bfree + v.f_bavail) * v.f_frsize})
    return sorted(all_, key=lambda d: d["path"] != "/")

def work():     # Milliseconds each disk was busy
    return {f[2]: int(f[12]) for f in map(str.split, read("/proc/diskstats").splitlines())}

def traffic():  # Real network cards only, or a VPN would count twice
    down = up = 0
    for line in read("/proc/net/dev").splitlines()[2:]:
        name, n = line.split(":", 1)
        if os.path.exists(f"/sys/class/net/{name.strip()}/device"): down += int(n.split()[0]); up += int(n.split()[8])
    return down, up

def main():
    tops = sys.argv[1:] == ["top"]
    look = lambda: (time.monotonic(), processor(), processes() if tops else None, work(), traffic())
    old, wait = look(), 0.5
    while True:
        time.sleep(wait); wait = 2
        new = look(); secs = new[0] - old[0]; ticks = new[1][0] - old[1][0]
        if tops: out = top(old[2], new[2], ticks)
        else:
            m = {k: int(v.split()[0]) * 1024 for k, v in (l.split(":") for l in read("/proc/meminfo").splitlines())}
            disks = drives()
            for d in disks: d["busy"] = min(1, max(0, new[3].get(d["dev"], 0) - old[3].get(d["dev"], 0)) / 1000 / secs)
            out = {"cpu": 1 - (new[1][1] - old[1][1]) / max(ticks, 1), "used": m["MemTotal"] - m["MemAvailable"], "total": m["MemTotal"], "disks": disks,
                   "down": max(0, new[4][0] - old[4][0]) / secs, "up": max(0, new[4][1] - old[4][1]) / secs}
        print(json.dumps(out), flush=True)
        old = new

def check():
    assert app(r"0::/user.slice/app.slice/app-org.kde.konsole-32603.scope/tab(32618).scope", "bash") == "org.kde.konsole"
    assert app(r"0::/a/app-org.kde.dolphin@0f3a.service", "x") == "org.kde.dolphin"
    assert app(r"0::/a/app-brave\x2dbrowser-1a2b.scope", "x") == "brave-browser"
    assert app(r"0::/a/app-gnome-firefox-123.scope", "x") == "firefox"
    assert app("0::/a/snap.spotify.spotify-0c0f8c3e-0000-4000-8000-000000000000.scope", "x") == "spotify_spotify"
    assert app("0::/a/pipewire.service", "pipewire") == "pipewire"
    assert named("/home/me/.local/share/claude/versions/2.1.358") == "claude"
    t = top({"1": ("a", 5, 10)}, {"1": ("a", 5, 30), "2": ("a", 6, 99), "3": ("b", 50, 1)}, 40)
    assert t["memory"][0]["app"] == "b" and t["cpu"][0] == {"app": "a", "memory": 11, "cpu": 0.5}
    print("ok")

if __name__ == "__main__":
    try: check() if sys.argv[1:] == ["check"] else main()
    except (BrokenPipeError, KeyboardInterrupt): pass
