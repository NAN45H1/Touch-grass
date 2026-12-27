# Wallpapers

A moving or still wallpaper for KDE Plasma 6, and a small app to choose it. KDE's own video player shows it, so no extra program runs in the background.

    ./install.sh            copies the files, your wallpaper stays until you choose one in the app
    ./install.sh remove     choose another wallpaper in KDE's settings first

Needs Quickshell, Qt Multimedia for QML, FFmpeg and KDialog:

    sudo apt install qml6-module-qtmultimedia ffmpeg kdialog

The app shows what is in `~/Pictures/Wallpapers`. **Add** copies files into it. In a folder of its own, pictures next to a video count as its stills and are not shown.

The grass is not included: it is from [Living ASCII](https://github.com/yusen-dev/living-ascii) by Yusen (MIT).

`wallpapers set FILE`, `next`, `pause`, `resume`, `dim 45` and the rest work without the window, see `wallpapers help`.

The bar and the island read `~/.config/wallpapers/state.json` for their colours, the widgets `now.ini` next to it, and `touch-grass` dims it at night.

## Known limits

- Early version, used on one laptop. In a test desktop it took 9% of one processor core while playing, and none behind a maximized window.
- Two windows side by side do not count as covering.
- Every screen gets the same wallpaper.

`python3 tests/test.py` checks the command.
