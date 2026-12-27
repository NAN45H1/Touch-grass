"""Online calendars, as Smooth reads them: fetches the https addresses in $SMOOTHBAR_CALENDARS (a JSON list, as they are private) and
prints what happens from 60 days ago to 370 ahead. calendars.py <folder>: the last copies are kept there. `check` runs the self-test."""
import datetime as dt, hashlib, io, json, os, re, sys, urllib.request
from dateutil import rrule, tz
DAYS = ["MO", "TU", "WE", "TH", "FR", "SA", "SU"]
MOST = 20 << 20
EVENTS = 20000

def unescape(s): return re.sub(r"\\([nN,;\\])", lambda m: " " if m[1] in "nN" else m[1], s).strip()     # "C:\\temp" stays
def prop(line):     # A colon or semicolon in quotes belongs to a parameter
    m = re.match(r'([\w-]+)((?:;(?:"[^"]*"|[^":;])*)*):(.*)$', line)
    if not m: return None
    params = {k.upper(): v.strip('"') for k, _, v in (p.partition("=") for p in re.findall(r';((?:"[^"]*"|[^";])*)', m[2]))}
    return m[1].upper(), params, m[3]
def stamp(v):       # -> naive time, is a whole day, is UTC
    m = re.match(r"(\d{4})(\d\d)(\d\d)(?:T(\d\d)(\d\d)(\d\d))?", v)
    if not m: raise ValueError(v)
    n = [int(x or 0) for x in m.groups()]
    return dt.datetime(*n[:5], min(n[5], 59)), m[4] is None, v.endswith("Z")
def length(v):
    m = re.fullmatch(r"\+?P(?=.)(?:(\d+)W)?(?:(\d+)D)?(?:T(?=\d)(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?", v.strip())
    return dt.timedelta(**{k: int(x) for k, x in zip(("weeks", "days", "hours", "minutes", "seconds"), m.groups()) if x}) if m else None

def zones(text):    # Those the calendar describes itself
    all = {}
    for block in re.findall(r"^BEGIN:VTIMEZONE$(.*?)^END:VTIMEZONE$", text, re.S | re.M):
        name, keep = None, ["BEGIN:VTIMEZONE", "TZID:Z"]
        for line in block.splitlines():
            p = prop(line)
            if not p: continue
            if p[0] == "TZID": name = unescape(p[2])
            elif p[0] in ("BEGIN", "END", "TZOFFSETFROM", "TZOFFSETTO", "DTSTART", "RRULE", "RDATE"): keep.append(p[0] + ":" + p[2])
        try: all[name] = tz.tzical(io.StringIO("\n".join(keep + ["END:VTIMEZONE", ""]))).get("Z")
        except Exception: pass      # Then its times are taken as local ones, or by its name
    return all

def times(rule, first, zone, lo, hi):
    """When it repeats, by the clocks of its zone."""
    r = dict(p.split("=", 1) for p in rule.split(";") if "=" in p)
    freq = {"DAILY": rrule.DAILY, "WEEKLY": rrule.WEEKLY, "MONTHLY": rrule.MONTHLY, "YEARLY": rrule.YEARLY}.get(r.get("FREQ"))
    if freq is None: return [first]
    nums = lambda k, a, b: [n for n in (int(x) for x in r.get(k, "").split(",") if re.fullmatch(r"[+-]?\d+", x)) if n and a <= n <= b] or None
    by = [(int(m[1] or 0), DAYS.index(m[2])) for m in (re.fullmatch(r"([+-]?\d+)?(MO|TU|WE|TH|FR|SA|SU)", x) for x in r.get("BYDAY", "").split(",")) if m]
    until = None
    if "UNTIL" in r:
        until, day, utc = stamp(r["UNTIL"])
        if day: until += dt.timedelta(days=1, seconds=-1)
        elif utc: until = until.replace(tzinfo=dt.UTC).astimezone(zone).replace(tzinfo=None)
    n = lambda k, least: max(least, int(r[k])) if re.fullmatch(r"\d+", r.get(k, "")) else None
    it = rrule.rrule(freq, first, interval=n("INTERVAL", 1) or 1, wkst=DAYS.index(r["WKST"]) if r.get("WKST") in DAYS else 0,
        byweekday=[rrule.weekday(d, k or None) if freq in (rrule.MONTHLY, rrule.YEARLY) else d for k, d in by] or None,
        bymonth=nums("BYMONTH", 1, 12), bymonthday=nums("BYMONTHDAY", -31, 31), bysetpos=nums("BYSETPOS", -366, 366))
    count, out = n("COUNT", 0), []
    for i, t in enumerate(it):
        if t >= hi or until and t > until or count is not None and i >= count: break
        if t >= lo: out.append(t)
    return out

def events(text, lo, hi):
    """What touches lo..hi, two local midnights. Bad entries are left out, not the whole calendar."""
    text = re.sub(r"\n[ \t]", "", text.replace("\r\n", "\n"))
    known = zones(text)
    def zone(params, day, utc):     # None: the clocks here
        name = params.get("TZID")
        return dt.UTC if utc else None if day or not name else known.get(unescape(name)) or ("/" in name and tz.gettz(name)) or None
    def at(t, z): return t.replace(tzinfo=z).timestamp()     # A naive time counts as local
    def read(params, v): t, day, utc = stamp(v); return at(t, zone(params, day, utc))
    raws, cur, deep = [], None, 0
    for line in text.split("\n"):
        p = prop(line)
        if not p: continue
        k, params, v = p
        if k == "BEGIN" and v == "VEVENT": cur, deep = {"skip": set()}, 0; continue
        if cur is None: continue
        if k == "END" and v == "VEVENT": raws.append(cur); cur = None; continue
        if k in ("BEGIN", "END"): deep += 1 if k == "BEGIN" else -1; continue
        if deep: continue
        try:
            if k == "SUMMARY": cur["title"] = unescape(v)[:300]
            elif k == "LOCATION": cur["place"] = unescape(v)[:300]
            elif k == "DTSTART": t, day, utc = stamp(v); cur["start"] = (t, day, zone(params, day, utc))
            elif k == "DTEND": cur["end"] = read(params, v)
            elif k == "DURATION": cur["length"] = length(v)
            elif k == "RRULE": cur["rule"] = v
            elif k == "RDATE":
                for x in v.split(","): t, day, utc = stamp(x.split("/")[0]); cur.setdefault("more", []).append((t, zone(params, day, utc)))
            elif k == "EXDATE": cur["skip"] |= {read(params, x) for x in v.split(",")}
            elif k == "RECURRENCE-ID": cur["moved"] = read(params, v)
            elif k == "UID": cur["uid"] = v
            elif k == "STATUS": cur["off"] = v.upper() == "CANCELLED"
        except (ValueError, OverflowError): pass
    moved = {(r.get("uid"), r["moved"]) for r in raws if "moved" in r}
    a, b, far, out = lo.timestamp(), hi.timestamp(), dt.timedelta(days=2), []
    for r in raws:
        if "start" not in r or r.get("off"): continue
        first, day, z = r["start"]
        try:
            start = at(first, z)
            long = max(0, r["end"] - start if "end" in r else r["length"].total_seconds() if r.get("length") else 86400 if day else 0)
            many = "rule" in r and "moved" not in r
            all = {at(t, z) for t in (times(r["rule"], first, z, lo - far - dt.timedelta(seconds=long), hi + far) if many else [first])}
            if "moved" not in r: all |= {at(t, z2) for t, z2 in r.get("more", [])}
            for s in all:
                if s in r["skip"] or "moved" not in r and (r.get("uid"), s) in moved: continue
                if s < b and (s + long > a or s >= a): out.append({"title": r.get("title", ""), "place": r.get("place", ""), "at": int(s * 1000), "end": int((s + long) * 1000), "all": day})
        except (ValueError, OverflowError, OSError): pass
    return sorted(out, key=lambda e: (e["at"], e["title"]))[:EVENTS]

def main(folder):
    urls = [u for u in json.loads(os.environ.get("SMOOTHBAR_CALENDARS", "[]")) if isinstance(u, str) and u.startswith("https://")]
    os.makedirs(folder, mode=0o700, exist_ok=True)
    today = dt.datetime.now().replace(hour=0, minute=0, second=0, microsecond=0)
    all, failed, copies = [], [], {os.path.join(folder, hashlib.sha256(u.encode()).hexdigest()[:16] + ".ics"): u for u in urls}
    for old in os.listdir(folder):
        if old.endswith(".ics") and os.path.join(folder, old) not in copies: os.remove(os.path.join(folder, old))
    for copy, u in copies.items():
        text = ""
        try:
            with urllib.request.urlopen(urllib.request.Request(u, headers={"User-Agent": "Mozilla/5.0"}), timeout=20) as f: text = f.read(MOST).decode("utf-8", "replace")
        except (OSError, ValueError): pass
        if "BEGIN:VCALENDAR" in text:
            with open(os.open(copy + ".new", os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as f: f.write(text)
            os.replace(copy + ".new", copy)
        else:
            failed.append(u)
            try: text = open(copy).read()
            except OSError: text = ""
        all += events(text, today - dt.timedelta(60), today + dt.timedelta(370))
    print(json.dumps({"events": sorted(all, key=lambda e: e["at"]), "failed": failed}))

def check():        # Smooth's own cases, one hour ahead of UTC like there
    import time
    os.environ["TZ"] = "XXX-1"; time.tzset()
    def got(body, y, m, d, n):
        lo = dt.datetime(y, m, d)
        return [(e["title"], dt.datetime.fromtimestamp(e["at"] / 1000).strftime("%m-%d %H:%M")) for e in events("BEGIN:VCALENDAR\r\n" + body.replace("\n", "\r\n") + "\r\nEND:VCALENDAR", lo, lo + dt.timedelta(n))]
    def one(rule, start, *day): return [t for _, t in got(f"BEGIN:VEVENT\nSUMMARY:x\nDTSTART:{start}\nRRULE:{rule}\nEND:VEVENT", *day)]
    def same(a, b): assert a == b, (a, b)
    same(got("BEGIN:VEVENT\nSUMMARY:Design\\, rev\n iew\nDTSTART:20261224T130000Z\nDTEND:20261224T140000Z\nBEGIN:VALARM\nSUMMARY:no\nEND:VALARM\nEND:VEVENT", 2026, 12, 24, 1), [("Design, review", "12-24 14:00")])
    ny = "BEGIN:VTIMEZONE\nTZID:%s\nX-LIC-LOCATION:x\nBEGIN:DAYLIGHT\nTZOFFSETFROM:-0500\nTZOFFSETTO:-0400\nDTSTART:19700308T020000\nRRULE:FREQ=YEARLY;BYMONTH=3;BYDAY=2SU\nEND:DAYLIGHT\nBEGIN:STANDARD\nTZOFFSETFROM:-0400\nTZOFFSETTO:-0500\nDTSTART:19701101T020000\nRRULE:FREQ=YEARLY;BYMONTH=11;BYDAY=1SU\nEND:STANDARD\nEND:VTIMEZONE\n"
    N = "TZID=America/New_York"
    def at(event, *day, own=True): return [t for _, t in got((ny % "America/New_York" if own else "") + f"BEGIN:VEVENT\nUID:a\nSUMMARY:x\n{event}\nEND:VEVENT", *day)]
    for own in (True, False):
        same(at(f"DTSTART;{N}:20261207T093000\nRRULE:FREQ=WEEKLY;BYDAY=MO", 2027, 3, 8, 14, own=own), ["03-08 15:30", "03-15 14:30"])
        same(at(f"DTSTART;{N}:20261204T200000\nRRULE:FREQ=WEEKLY;BYDAY=FR", 2026, 12, 12, 7, own=own), ["12-12 02:00"])
        same(at(f"DTSTART;{N}:20261207T093000\nRRULE:FREQ=DAILY;UNTIL=20261211T143000Z\nEXDATE;{N}:20261208T093000\nEXDATE:20261209T143000Z\nEND:VEVENT\nBEGIN:VEVENT\nUID:a\nRECURRENCE-ID;{N}:20261210T093000\nDTSTART;{N}:20261210T110000", 2026, 12, 7, 7, own=own), ["12-07 15:30", "12-10 17:00", "12-11 15:30"])
    same(at(f"DTSTART;VALUE=DATE;{N}:20261224", 2026, 12, 24, 1), ["12-24 00:00"]); same(at("DTSTART;TZID=Nowhere:20261224T093000", 2026, 12, 24, 1), ["12-24 09:30"])
    same([t for _, t in got(ny % "(UTC-05:00) Eastern Time\\, US" + 'BEGIN:VEVENT\nSUMMARY:x\nDTSTART;TZID="(UTC-05:00) Eastern Time, US":20260601T093000\nRRULE:FREQ=MONTHLY;BYMONTHDAY=1\nEND:VEVENT', 2026, 10, 15, 60)], ["11-01 15:30", "12-01 15:30"])
    same(one("FREQ=YEARLY;BYMONTH=11;BYDAY=4TH", "20251127T090000", 2026, 11, 1, 400), ["11-26 09:00", "11-25 09:00"])
    same(one("FREQ=MONTHLY;BYMONTHDAY=1,-1", "20251101T090000", 2026, 11, 1, 61), ["11-01 09:00", "11-30 09:00", "12-01 09:00", "12-31 09:00"])
    same(one("FREQ=YEARLY;BYMONTH=2;BYMONTHDAY=30", "20260101T090000", 2026, 11, 1, 400), [])
    same(len(one("FREQ=DAILY;COUNT=3", "20261224T100000", 2026, 12, 20, 30)), 3); same(len(one("FREQ=DAILY;INTERVAL=2;UNTIL=20261230", "20261224T100000", 2026, 12, 20, 30)), 4)
    same(one("FREQ=MONTHLY;BYDAY=-1FR", "20261127T100000", 2026, 12, 1, 31), ["12-25 10:00"]); same(one("FREQ=MONTHLY", "20260131T100000", 2026, 3, 1, 31), ["03-31 10:00"])
    same(one("FREQ=YEARLY", "19900315", 2027, 3, 1, 31), ["03-15 00:00"]); same(len(one("FREQ=SECONDLY", "20261224T100000", 2026, 12, 24, 1)), 1)
    same(one("FREQ=MONTHLY;BYDAY=TU;BYSETPOS=2", "20261201T090000", 2026, 12, 1, 62), ["12-08 09:00", "01-12 09:00"]); same(one("FREQ=MONTHLY;BYDAY=MO,TU,WE,TH,FR;BYSETPOS=-1", "20261201T090000", 2026, 12, 1, 62), ["12-31 09:00", "01-29 09:00"])
    same(one("FREQ=DAILY;BYDAY=MO,TU,WE,TH,FR;COUNT=7", "20261221T090000", 2026, 12, 21, 14)[-2:], ["12-28 09:00", "12-29 09:00"])
    same(at("DTSTART:20261201T090000\nRDATE:20261209T100000,20261217T090000\nRDATE:20261203T090000", 2026, 12, 1, 31), ["12-01 09:00", "12-03 09:00", "12-09 10:00", "12-17 09:00"])
    same(at("DTSTART:20261201T090000\nRRULE:FREQ=WEEKLY;COUNT=2\nRDATE:20261208T090000,20261210T090000", 2026, 12, 1, 31), ["12-01 09:00", "12-08 09:00", "12-10 09:00"])
    same(at(f"DTSTART;{N}:20261201T093000\nRDATE;{N}:20261202T093000\nRDATE;VALUE=PERIOD:20261203T143000Z/PT1H", 2026, 12, 1, 31), ["12-01 15:30", "12-02 15:30", "12-03 15:30"])
    same(at("DTSTART:20261201T090000\nRDATE:20261209T090000,20261210T090000\nEXDATE:20261209T090000", 2026, 12, 1, 31), ["12-01 09:00", "12-10 09:00"])
    same(unescape("C:\\temp\\, a\\nb\\\\"), "C:\\temp, a b\\")
    same([x and int(x.total_seconds() / 60) for x in map(length, ["PT1H30M", "P2D", "P1W", "P1M", "PT", "P", "-PT1H", "PT1H5"])], [90, 2880, 10080, None, None, None, None, None])
    same(got("BEGIN:VEVENT\nDTSTART:2026\nDTSTART:ąąąą\nRRULE:FREQ=WEEKLY;BYDAY=X\nEND:VEVENT\nBEGIN:VEVENT\nDTSTART:20261224T250000\nEND:VEVENT", 2026, 1, 1, 400), [])
    holiday = events("BEGIN:VEVENT\nSUMMARY:h\nDTSTART;VALUE=DATE:20261224\nDTEND;VALUE=DATE:20261226\nEND:VEVENT", dt.datetime(2026, 12, 25), dt.datetime(2026, 12, 26)); same([(e["all"], e["end"] - e["at"]) for e in holiday], [(True, 172800000)])
    print("calendars ok")

if __name__ == "__main__": check() if sys.argv[1] == "check" else main(sys.argv[1])
