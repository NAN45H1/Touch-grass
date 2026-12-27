#!/bin/sh
# Two KWin effects: windows shrink, drop and fade when minimized, and fade when switched to. "remove" gives KDE's own back.
set -eu
cd "$(dirname "$0")"
to="${XDG_DATA_HOME:-$HOME/.local/share}/kwin/effects"
key() { kwriteconfig6 --file kwinrc --group Plugins --key "$@"; }
kwin() { gdbus call --session -d org.kde.KWin -o /Effects -m "org.kde.kwin.Effects.$1" "$2" > /dev/null || true; }
# These two would play at the same time: KDE's own minimizing, and windows flying to the corners on Win+D
theirs="squash windowaperture"
for e in softwindows softswitch; do kwin unloadEffect $e; rm -rf "${to:?}/$e"; done
if [ "${1:-}" = remove ]; then
    for e in softwindows softswitch; do key ${e}Enabled --delete; done
    for e in $theirs; do key ${e}Enabled --delete; kwin loadEffect $e; done
else
    mkdir -p "$to"; cp -r softwindows softswitch "$to/"
    for e in $theirs; do key ${e}Enabled false; kwin unloadEffect $e; done
    for e in softwindows softswitch; do key ${e}Enabled true; kwin loadEffect $e; done
fi
