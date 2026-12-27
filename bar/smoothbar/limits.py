"""Prints the limits of AI plans, as Smooth finds them: what claude-line.py kept, what Codex and T3 Code write down on this computer, and
files or https addresses of one's own. limits.py <claude.json> <JSON: own ones> <JSON: read Codex> <JSON: read T3 Code>. `check` runs the self-test."""
import datetime as dt, glob, json, os, sys, time, urllib.request
H, DAY = 3600, 86400
HOME = os.path.expanduser("~")

def num(v, *keys):
    x = next((v[k] for k in keys if v.get(k) is not None), None)
    try: return None if x is None or isinstance(x, bool) else float(x)
    except (TypeError, ValueError): return None
def moment(v):      # Unix seconds, or written out
    if isinstance(v, (int, float)): return int(min(max(v / 1000 if v > 1e11 else v, 0), 1e11))
    try:
        t = dt.datetime.fromisoformat(v)
        return int((t if t.tzinfo else t.replace(tzinfo=dt.UTC)).timestamp())
    except (TypeError, ValueError): return 0
def plan(id, name, maker, windows, seen, spare=0): return {"id": id, "name": name, "maker": maker, "windows": windows, "seen": seen, "spare": spare} if windows else None
def win(label, used, resets, length): return {"label": label, "used": min(max(used, 0), 100), "resets": int(resets or 0), "length": int((length or 0))}

def claude(path):
    try: j = json.load(open(path)); return plan("claude", "Claude", "Claude", [win("", w["used"], w["resets"], w["length"]) for w in j["windows"]], j["seen"])
    except (OSError, ValueError, KeyError, TypeError): return None
def codex_of(text, seen):
    for line in reversed(text.splitlines()):
        if "rate_limits" not in line: continue
        try: j = json.loads(line)
        except ValueError: continue
        limits = (j.get("payload") or {}).get("rate_limits") or j.get("rate_limits") or {}
        wins = []
        for k, usual in (("primary", 5 * H), ("secondary", 7 * DAY)):
            w = limits.get(k)
            if not isinstance(w, dict): continue
            used, resets, after, mins = num(w, "used_percent", "usedPercent"), num(w, "resets_at", "resetsAt", "reset_at"), num(w, "resets_in_seconds"), num(w, "window_minutes")
            if used is None or resets is None and after is None: continue
            wins.append(win("", used, resets if resets is not None else seen + after, mins * 60 if mins else usual))
        if wins: return plan("codex", "Codex", "Codex", wins, seen)
def codex():        # The limits are repeated all the time, so the end of the newest files is enough
    files = sorted(glob.glob(os.path.join(glob.escape(os.environ.get("CODEX_HOME") or HOME + "/.codex"), "sessions/*/*/*/*.jsonl")), key=os.path.getmtime)[-5:]
    for f in reversed(files):
        with open(f, "rb") as h:
            h.seek(max(0, os.path.getsize(f) - (512 << 10)))
            p = codex_of(h.read().decode("utf-8", "replace"), int(os.path.getmtime(f)))
        if p: return p
def t3(v):          # One of the files in which T3 Code keeps what it knows about a provider
    if not isinstance(v, dict) or v.get("enabled") is False or not isinstance(v.get("usageLimits"), dict): return None
    limits, driver, instance = v["usageLimits"], str(v.get("driver") or ""), str(v.get("instanceId") or "")
    wins = [win("" if w.get("label") in (None, "", "Session", "Weekly", "Monthly", "Overall") else str(w["label"]), num(w, "usedPercent"), moment(w.get("resetsAt")), (num(w, "windowDurationMins") or 0) * 60) for w in limits.get("windows") or [] if isinstance(w, dict) and num(w, "usedPercent") is not None]
    maker, id = {"claudeAgent": "Claude", "opencode": "OpenCode"}.get(driver, driver[:1].upper() + driver[1:]), {"claudeAgent": "claude", "": driver}.get(instance, instance)
    return plan(id, v.get("displayName") or maker, maker, wins, moment(limits.get("checkedAt")), int(((limits.get("resetCredits") or {}).get("availableCount")) or 0)) if id else None
def own(text, source, seen):
    """One account, a list of them, or {"accounts": […]}: {"name": "…", "windows": [{"label": "…", "used": 42, "of": 100, "resets_at": …, "minutes": 10080}]}"""
    try: v = json.loads(text)
    except ValueError: return []
    if t3(v): return [t3(v)]
    all = v.get("accounts", v) if isinstance(v, dict) else v
    out = []
    for a in all if isinstance(all, list) else [all]:
        if not isinstance(a, dict) or not isinstance(a.get("name"), str): continue
        wins = [win(str(w.get("label") or ""), num(w, "used") / ((num(w, "of") or 0) if (num(w, "of") or 0) > 0 else 100) * 100, moment(w.get("resets_at")), (num(w, "minutes") or 0) * 60) for w in a.get("windows") or [] if isinstance(w, dict) and num(w, "used") is not None]
        out.append(plan(source + "#" + a["name"], a["name"], a["name"], wins, moment(a.get("seen")) or seen))
    return [p for p in out if p]
def read(source):
    try:
        if source.startswith("https://"):
            with urllib.request.urlopen(urllib.request.Request(source, headers={"User-Agent": "Mozilla/5.0"}), timeout=15) as f: return own(f.read(1 << 20).decode("utf-8", "replace"), source, int(time.time()))
        with open(source) as f: return own(f.read(1 << 20), source, int(os.path.getmtime(source)))
    except (OSError, ValueError): return []
def merge(all):     # The same account can be read in more than one way: the newest numbers count
    out = {}
    for p in filter(None, all):
        if p["id"] not in out or p["seen"] > out[p["id"]]["seen"]: out[p["id"]] = p
    makers = [p["maker"] for p in out.values()]
    return sorted(out.values(), key=lambda p: {"claude": 0, "codex": 1}.get(p["id"], 2 + makers.index(p["maker"])))

def main(kept, sources, with_codex, with_t3):
    theirs, home = [], os.environ.get("T3CODE_HOME") or HOME + "/.t3"
    for f in sorted(glob.glob(os.path.join(glob.escape(home), "caches/*.json"))):
        try: theirs.append(t3(json.load(open(f))))
        except (OSError, ValueError): pass
    theirs = [p for p in theirs if p]
    newest = max((p["seen"] for p in theirs), default=0)      # One that stayed behind was removed there
    mine = [read(s) for s in sources]
    theirs = [p for p in theirs if p["seen"] > newest - DAY]
    print(json.dumps({"plans": merge([claude(kept), codex() if with_codex else None] + (theirs if with_t3 else []) + sum(mine, [])), "own": [len(m) for m in mine], "t3": len(theirs) if os.path.isdir(home) else None}))
def check():
    f = '{"payload":{"rate_limits":{"primary":{"used_percent":10,"resets_at":5}}}}\n{"rate_limits":{"primary":{"used_percent":46,"window_minutes":300,"resets_at":99},"secondary":{"used_percent":61,"resets_in_seconds":10}}}\nnot json rate_limits\n{}'
    assert codex_of(f, 100)["windows"] == [win("", 46, 99, 5 * H), win("", 61, 110, 7 * DAY)]
    assert codex_of("nothing", 0) is None
    p = own('{"name":"Budget","windows":[{"label":"Tokens","used":40,"of":200,"resets_at":"2027-02-01","minutes":43200},{"label":"bad"}]}', "x", 7)
    assert p == [plan("x#Budget", "Budget", "Budget", [win("Tokens", 20, 1801440000, 30 * DAY)], 7)], p
    assert len(own('{"accounts":[{"name":"a","windows":[{"used":"5"}]},{"name":"b"},3]}', "x", 0)) == 1 and own("[", "x", 0) == [] and own("3", "x", 0) == []
    t = t3({"driver": "claudeAgent", "instanceId": "claudeAgent", "usageLimits": {"checkedAt": "2026-12-26T17:50:51.000Z", "windows": [{"label": "Session", "usedPercent": 30, "windowDurationMins": 300, "resetsAt": 1800000000000}]}})
    assert t["id"] == "claude" and t["seen"] == 1798307451 and t["windows"] == [win("", 30, 1800000000, 5 * H)], t
    assert [p["seen"] for p in merge([plan("a", "a", "a", [1], 1), plan("a", "a", "a", [1], 3), None, plan("claude", "", "", [1], 0)])] == [0, 3]
    print("limits ok")
if __name__ == "__main__": check() if sys.argv[1] == "check" else main(sys.argv[1], *map(json.loads, sys.argv[2:]))
