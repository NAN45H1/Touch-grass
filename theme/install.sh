#!/bin/sh
# Colours, lock picture and the day and night switch. "remove" puts back what was there before.
# The lock screen and the login screen are extra steps, see the README.
set -eu
cd "$(dirname "$0")"
data="${XDG_DATA_HOME:-$HOME/.local/share}" conf="${XDG_CONFIG_HOME:-$HOME/.config}" bin="$HOME/.local/bin"
if [ "${1:-}" = remove ]; then
    [ ! -e "$bin/touch-grass" ] || "$bin/touch-grass" off || true
    [ ! -e "$bin/touch-grass-lock" ] || "$bin/touch-grass-lock" off
    [ ! -e /usr/share/sddm/themes/touchgrass ] || echo "The login screen is still there: sudo $PWD/bin/touch-grass-login off"
    rm -rf "$data/touch-grass" "$data/plasma/shells/touchgrass" "$data/plasma/shells/touchgrass.off"
    rm -f "$bin/touch-grass" "$bin/touch-grass-lock" "$bin/touch-grass-login" "$conf/systemd/user/touch-grass.service" "$conf/systemd/user/touch-grass.timer" "$data/color-schemes/TouchGrass.colors" "$data/color-schemes/TouchGrassNight.colors"
    systemctl --user daemon-reload
    exit
fi
python3 -c 'import PIL' || { echo "Needs python3-pil"; exit 1; }
mkdir -p "$bin" "$data/touch-grass/pictures" "$data/color-schemes" "$data/plasma/shells" "$conf/systemd/user"
cp grass/grass-still.png grass/LICENSE.txt "$data/touch-grass/pictures/"
rm -rf "$data/touch-grass/login" "$data/plasma/shells/touchgrass"
cp -r login "$data/touch-grass/"; cp -r lock/touchgrass "$data/plasma/shells/"
python3 make-scheme.py; python3 make-lock-picture.py
install -m 755 bin/* "$bin/"; cp systemd/touch-grass.service "$conf/systemd/user/"
"$bin/touch-grass" auto || echo "The files are in place, but not everything could be switched, see above"
