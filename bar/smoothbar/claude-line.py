"""Claude Code's status line. It tells this program how much of the limits is used, the documented way to know without touching the account.
claude-line.py on|off: connects it, or puts back what was there before. Without a word it is the status line itself.
claude-line.py ask: only a terminal has a status line, so this has Claude Code's own /usage tell the numbers; no model runs. `check` runs the self-test."""
import datetime as dt, json, os, re, shlex, shutil, subprocess, sys, time, zoneinfo
SETTINGS = os.path.realpath(os.path.join(os.environ.get("CLAUDE_CONFIG_DIR") or os.path.expanduser("~/.claude"), "settings.json"))
KEEP = os.path.join(os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state"), "smoothbar")
LIMITS, EARLIER, NAME = os.path.join(KEEP, "claude.json"), os.path.join(KEEP, "claude-line.json"), "claude-line.py"

def write(path, value, mode=0o600):
    os.makedirs(os.path.dirname(path), mode=0o700, exist_ok=True)
    with open(path + ".new", "w") as f:
        json.dump(value, f, indent=2, ensure_ascii=False); f.write("\n")
    os.chmod(path + ".new", mode); os.replace(path + ".new", path)
def load(path):
    try:
        with open(path) as f: return json.load(f)
    except FileNotFoundError: return None
def ours(line): return isinstance(line, dict) and NAME in str(line.get("command", ""))

def connect(on):
    if not os.path.isdir(os.path.dirname(SETTINGS)): sys.exit("Claude Code was not found on this computer")
    try: s = load(SETTINGS)
    except ValueError: sys.exit("Claude Code's settings file cannot be read, so it was left alone")
    if s is None: s = {}
    if not isinstance(s, dict): sys.exit("Claude Code's settings file cannot be read, so it was left alone")
    line = s.get("statusLine")
    if ours(line) == on: return
    if on:
        write(EARLIER, line)
        if os.path.exists(SETTINGS) and not os.path.exists(SETTINGS + ".before-smoothbar"): shutil.copy2(SETTINGS, SETTINGS + ".before-smoothbar")
        s["statusLine"] = {**(line if isinstance(line, dict) else {}), "type": "command", "command": "python3 -I " + shlex.quote(os.path.abspath(__file__))}
    else:
        before = load(EARLIER)
        if before: s["statusLine"] = before
        else: del s["statusLine"]
    write(SETTINGS, s, os.stat(SETTINGS).st_mode & 0o777 if os.path.exists(SETTINGS) else 0o600)

def show():
    text = sys.stdin.read()
    try: j = json.loads(text)
    except ValueError: j = {}
    limits = j.get("rate_limits") or {}
    wins = [{"length": n, "used": float(limits[k]["used_percentage"]), "resets": int(limits[k]["resets_at"])} for k, n in (("five_hour", 18000), ("seven_day", 604800)) if (limits.get(k) or {}).get("used_percentage") is not None and limits[k].get("resets_at")]
    if wins: write(LIMITS, {"seen": int(time.time()), "windows": wins})      # Only the numbers, nothing about the work
    try: before = load(EARLIER)
    except ValueError: before = None
    if isinstance(before, dict) and before.get("command"): sys.exit(subprocess.run(["sh", "-c", before["command"]], input=text, text=True).returncode)
    print(" · ".join([(j.get("model") or {}).get("display_name") or "Claude"] + [f"{'5h' if w['length'] < 86400 else '7d'} {100 - w['used']:.0f}% left" for w in wins]))

def moment(text, now):     # "Dec 27, 12:40am (Europe/Helsinki)", "6pm (Europe/Helsinki)": the next time it is that late
    m = re.match(r"(?:([A-Z][a-z]{2}) (\d+)(?:, (\d{4}))?(?:,| at) )?(\d+)(?::(\d\d))?([ap])m \((.+?)\)", text)
    if not m: return 0
    month, day, year, hour, minute, half, zone = m.groups()
    try:
        here = dt.datetime.fromtimestamp(now, zoneinfo.ZoneInfo(zone))
        t = here.replace(hour=int(hour) % 12 + 12 * (half == "p"), minute=int(minute or 0), second=0, microsecond=0)
        if not month: return int((t if t > here else t + dt.timedelta(1)).timestamp())
        t = t.replace(year=int(year or here.year), month=dt.datetime.strptime(month, "%b").month, day=int(day))
        return int((t if year or t > here - dt.timedelta(180) else t.replace(year=t.year + 1)).timestamp())
    except (ValueError, zoneinfo.ZoneInfoNotFoundError): return 0
def usage(text, now):
    wins = []
    for name, n in (("Current session", 18000), ("Current week (all models)", 604800)):
        m = re.search("^" + re.escape(name) + r": ([\d.]+)% used(?:.*?resets (.+))?", text, re.M)
        if m: wins.append({"length": n, "used": float(m[1]), "resets": moment(m[2] or "", now)})
    return wins
def ask():
    try:
        if time.time() - load(LIMITS)["seen"] < 240: return       # The status line was here just now
    except (ValueError, KeyError, TypeError): pass
    claude = shutil.which("claude") or os.path.expanduser("~/.local/bin/claude")
    os.makedirs(KEEP, mode=0o700, exist_ok=True)
    try: text = subprocess.run([claude, "-p", "/usage", "--no-session-persistence", "--setting-sources", "", "--strict-mcp-config", "--tools", ""], stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=45, cwd=KEEP, env={**os.environ, "DISABLE_AUTOUPDATER": "1"}).stdout
    except (OSError, subprocess.TimeoutExpired): return
    wins = usage(text, time.time())
    if wins: write(LIMITS, {"seen": int(time.time()), "windows": wins})      # Without an answer the old numbers stay
def check():
    now = 1798321260        # 26 December 2026, 23:41 in Helsinki
    t = "Current session: 44% used · 4h of 5h · resets Dec 27, 12:40am (Europe/Helsinki)\nCurrent week (all models): 51% used · day 3 of 7 · resets Dec 31, 6pm (Europe/Helsinki)\nCurrent week (Opus): 9% used\n"
    assert usage(t, now) == [{"length": 18000, "used": 44, "resets": 1798324800}, {"length": 604800, "used": 51, "resets": 1798732800}], usage(t, now)
    assert moment("12:40am (Europe/Helsinki)", now) == 1798324800 and moment("Jan 2, 6pm (Europe/Helsinki)", now) == 1798905600 and moment("soon", now) == 0
    assert usage("Current session: 0% used", now) == [{"length": 18000, "used": 0, "resets": 0}] and usage("Not signed in", now) == []
    print("claude line ok")

{"on": lambda: connect(True), "off": lambda: connect(False), "ask": ask, "check": check}.get((sys.argv[1:] or [""])[0], show)()
