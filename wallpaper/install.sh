#!/bin/bash
# install.sh [remove]: only copies files. The wallpaper changes when you choose one in the app.
set -eu
cd "$(dirname "$(readlink -f "$0")")"
data=${XDG_DATA_HOME:-$HOME/.local/share} config=${XDG_CONFIG_HOME:-$HOME/.config}
plugin=$data/plasma/wallpapers/touchgrass.wallpaper app=$config/quickshell/wallpapers
if [ "${1:-}" = remove ]; then
    rm -rf "$plugin" "$app" "$HOME/.local/bin/wallpapers" "$data/applications/wallpapers.desktop"
    echo "Removed. Your wallpapers are still in ~/Pictures/Wallpapers."; exit
fi
for need in qs ffmpeg busctl kdialog python3; do command -v $need >/dev/null || { echo "Missing: $need"; exit 1; }; done
[ -e /usr/lib/*/qt6/qml/QtMultimedia ] || [ -e /usr/lib/qt6/qml/QtMultimedia ] || { echo "Missing: Qt Multimedia for QML"; exit 1; }
mkdir -p "$plugin" "$app" "$HOME/.local/bin" "$data/applications" "$config/wallpapers"
cp -r plugin/. "$plugin/"
cp app/*.qml "$app/"
install -m 755 wallpapers "$HOME/.local/bin/wallpapers"
cp wallpapers.desktop "$data/applications/"
echo "Installed. Open \"Wallpapers\" from the menu."
