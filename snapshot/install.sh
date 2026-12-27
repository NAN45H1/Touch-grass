#!/bin/sh
# Copies the screenshot tool into your own folders and gives it Win+Shift+S, A and D. "remove" takes it out and gives the keys back.
set -eu
cd "$(dirname "$0")"
to="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/snapshot" apps="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
if [ "${1:-}" = remove ]; then
    [ ! -e "$to/keys" ] || "$to/keys" off
    rm -rf "$to"; rm -f "$apps/snapshot.desktop"
    exit
fi
rm -rf "$to"; mkdir -p "$to" "$apps"
cp *.qml kwin.py keys snapshot README.md LICENSE "$to/"
sed "s|@HERE@|$to|" snapshot.desktop > "$apps/snapshot.desktop"
kbuildsycoca6 > /dev/null 2>&1 || true
"$to/keys" on
