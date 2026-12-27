#!/bin/sh
# Copies the bar into your own folders and starts it at every login. "remove" brings KDE's panel back and takes the bar out; its settings stay.
set -eu
cd "$(dirname "$0")"
conf="${XDG_CONFIG_HOME:-$HOME/.config}" apps="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
to="$conf/quickshell/smoothbar" unit="$conf/systemd/user/smoothbar.service"
if [ "${1:-}" = remove ]; then
    [ ! -e "$unit" ] || "$HOME/.local/bin/smoothbar-swap" off
    rm -rf "$to"; rm -f "$unit" "$HOME/.local/bin/smoothbar-swap" "$apps"/smoothbar-*.desktop
    systemctl --user daemon-reload
    exit
fi
for p in qs python3 cava wl-copy spectacle nmcli; do command -v $p > /dev/null || echo "Not found: $p (see the README)"; done
command -v qs > /dev/null || exit 1
python3 -c 'import dateutil' || { echo "Online calendars need python3-dateutil"; }
systemctl --user stop smoothbar.service 2> /dev/null || true
rm -rf "$to"; mkdir -p "$to" "$conf/systemd/user" "$apps" "$HOME/.local/bin"
cp -r smoothbar/. LICENSE "$to/"
# Without it, what you choose in the clipboard is only copied, not pasted
if command -v cc > /dev/null && pkg-config --exists wayland-client 2> /dev/null; then cc -O2 -o "$to/paste" smoothbar/paste.c $(pkg-config --cflags --libs wayland-client); else echo "No C compiler or wayland-client headers: the clipboard will copy instead of paste"; fi
cp smoothbar.service "$unit"; cp applications/*.desktop "$apps/"; install -m 755 smoothbar-swap "$HOME/.local/bin/"
kbuildsycoca6 > /dev/null 2>&1 || true
systemctl --user daemon-reload
"$HOME/.local/bin/smoothbar-swap" on
echo "The bar is on. If KDE's own panel is still there: right-click it, Show Panel Configuration, Remove."
echo "Back to KDE's panel at any time: smoothbar-swap off"
