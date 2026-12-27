# Wallpapers

A moving or still wallpaper for KDE Plasma 6, and a small app to choose it. KDE's own video player shows it, so no extra program runs in the background.

    ./install.sh            copies the files, your wallpaper stays until you choose one in the app
    ./install.sh remove     choose another wallpaper in KDE's settings first

Needs Quickshell, Qt Multimedia for QML, FFmpeg and KDialog:

    sudo apt install qml6-module-qtmultimedia ffmpeg kdialog

The app shows what is in `~/Pictures/Wallpapers`. **Add** copies files into it. In a folder of its own, pictures next to a video count as its stills and are not shown.

The grass is not included: it is from [Living ASCII](https://github.com/yusen-dev/living-ascii) by Yusen (MIT).

`wallpapers set FILE`, `next`, `pause`, `resume`, `dim 45` and the rest work without the window, see `wallpapers help`.

## Known limits

- Early version, only tried in a test desktop. There it used 9% of one processor core while playing, and none behind a maximized window.
- With "Pause behind windows" on, the video may stay paused while Win+D shows the desktop.
- Two windows side by side do not count as covering.
- Every screen gets the same wallpaper.
- Nothing else in this repository uses it yet: the widgets, the island and the theme's night mode still talk to Lite Wallpaper.

`python3 tests/test.py` checks the command.
