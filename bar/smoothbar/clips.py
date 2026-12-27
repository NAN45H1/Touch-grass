#!/usr/bin/python3 -I
"""clips.py <after> <folder>: what KDE's Klipper kept since then, oldest first, as JSON. Its files are only read; pictures are copied to the folder."""
import json, os, re, shutil, sqlite3, sys

after, folder = float(sys.argv[1]), sys.argv[2]
home = (os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")) + "/klipper"
os.makedirs(folder, mode=0o700, exist_ok=True)
out = []
try:
    db = sqlite3.connect(f"file:{home}/history3.sqlite?mode=ro", uri=True, timeout=2)
    rows = db.execute("select uuid, max(added_time, coalesce(last_used_time, 0)) as at, text from main where at > ? order by at", (after,)).fetchall()
    for uuid, at, text in rows:
        def data(kind):
            r = db.execute("select data_uuid from aux where uuid = ? and mimetype = ?", (uuid, kind)).fetchone()
            path = r and re.fullmatch(r"[0-9a-fA-F-]+", uuid) and re.fullmatch(r"[0-9a-fA-F-]+", r[0]) and f"{home}/data/{uuid}/{r[0]}"
            return path if path and os.path.isfile(path) else None
        item = {"seen": at, "at": int(at * 1000)}
        urls, picture = data("text/uri-list"), data("image/png")
        if urls:
            with open(urls, encoding="utf-8", errors="replace") as f:
                files = [u for u in f.read(200000).split() if u.startswith("file://")]
            if files:
                out.append(item | {"kind": "files", "text": "", "files": files}); continue
        if picture and not (text or "").strip():
            if not 0 < os.path.getsize(picture) <= 64 << 20: continue
            to = f"{folder}/{uuid}.png"
            if not os.path.exists(to): shutil.copyfile(picture, to); os.chmod(to, 0o600)
            out.append(item | {"kind": "image", "text": "", "files": ["file://" + to]})
        elif (text or "").strip():
            out.append(item | {"kind": "text", "text": text[:200000], "files": []})
except sqlite3.Error as e:
    print("clipboard history:", e, file=sys.stderr)
print(json.dumps(out))
