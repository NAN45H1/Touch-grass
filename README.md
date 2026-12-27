# Touch grass

A KDE Plasma 6 desktop: a floating taskbar, a dynamic island, desktop widgets, soft window animations and a green theme with a day and a night. Take all of it, or only the parts you like.

![The whole desktop: island, widgets, bar and grass](pictures/desktop.webp)

| Folder | What it is | Needs |
| --- | --- | --- |
| [bar](bar) | A taskbar in the style of [Smooth](https://github.com/fursonek/smooth): Start and search, Alt+Tab, previews, music, notifications, clipboard, quick settings | Quickshell |
| [island](island) | A dynamic island at the top of the screen | Quickshell |
| [widgets](widgets) | Clock, calendar, music, weather, to-do and more, on the desktop | [wallpaper](wallpaper), for their glass |
| [theme](theme) | Colours, lock screen and login screen, for day and night | python3-pil |
| [effects](effects) | Windows shrink, drop and fade when minimized, and fade when switched to | |
| [wallpaper](wallpaper) | Moving or still wallpapers that rest when nobody sees them, and an app to choose them. Early version | Quickshell, Qt Multimedia, FFmpeg |
| [snapshot](snapshot) | Screenshots of a part of the screen, with text recognition and Google Lens | Quickshell |

## Install

Made and tried on one computer: Kubuntu 26.04, Plasma 6.6, Wayland, [Quickshell](https://quickshell.org) 0.3.2. Expect rough edges elsewhere.

1. Install Quickshell 0.3, and then what the parts use:

       sudo apt install cava wl-clipboard kde-spectacle network-manager python3-dateutil python3-pil gcc pkg-config libwayland-dev

   The screenshot tool also uses `imagemagick swappy tesseract-ocr curl jq`.
2. Get this repository and choose your parts:

       git clone https://github.com/NAN45H1/Touch-grass.git
       cd Touch-grass
       ./install.sh bar island theme effects

3. The bar does not touch a KDE panel you already have. Right-click that panel, *Show Panel Configuration*, and remove it, or move it to the top.

Nothing of this needs sudo, except the login screen. Everything goes into your own folders.

**Take it out again:** `./install.sh remove bar island theme effects`. To only pause the bar: `smoothbar-swap off` gives you KDE's default panel, `smoothbar-swap on` the bar.

## The bar

![The bar in the touch grass theme](pictures/bar.jpg)
![The bar with Home open, and the island](pictures/bar-home.jpg)

It starts with Smooth's own look and order. Right-click it for the settings: theme, islands, size, position, hiding. Everything is kept in `~/.config/smoothbar.json`.

| Keys | |
| --- | --- |
| Win, Win+Space | Start and search |
| Alt+Tab | Switch windows |
| Win+V | What you copied |
| Win+N | Notifications |
| Win+Ctrl+V | Sound of every app |

![What you copied](pictures/bar-clipboard.jpg)

Compared with Smooth 0.6 it lacks the other languages, the updater and coding agents in the pill. It has islands Smooth does not have, and an island can be pinned to the middle. The [README of the bar](bar/smoothbar/README.md) says what each file does.

## The island and the widgets

![The island opened](pictures/island.jpg)
![The widgets](pictures/widgets.jpg)

Both have their own settings, see [island](island/README.md) and [widgets](widgets/README.md). The sound widgets (mixer, outputs, soundscape) are not tested yet.

## The theme

![Lock screen by day and by night](pictures/lock.jpg)

    touch-grass auto 21:00 07:00     night from nine to seven
    touch-grass day | night          until the next change
    touch-grass off                  the colours from before
    touch-grass-lock on | off        the lock screen, from the next login
    sudo ~/.local/bin/touch-grass-login on | off     the login screen (SDDM)

If the lock or login screen fails to load, KDE's own one comes instead.

## What it uses

Measured on the laptop above (Intel i5-1135G7, 8 threads, 20 GB of memory). 100% would be one thread fully busy.

| Part | Processor | Memory |
| --- | --- | --- |
| Bar | 0.3 to 1.4% | 99 MB |
| Island | 0.4% | 61 MB |
| Widgets and wallpaper, resting behind a maximized window | 0.3% | 247 MB, with KDE's own desktop |
| Widgets and wallpaper, grass moving | about 9% | not measured |

Widgets and wallpaper run inside KDE's desktop program (plasmashell), so their share of its memory can't be told apart. No music was playing in the first three rows. What KDE's window manager and the graphics chip do is not counted.

## What goes online

Only what you switch on: weather asks Open-Meteo, lyrics ask LRCLIB, the GitHub island reads a public profile, calendars and AI limits read the addresses you add. Google Lens in the screenshot tool uploads that picture to the public host uguu.se. Song covers come from where your player keeps them.

## Credits and licences

- **bar**: GPL-3.0. Design and behaviour follow [Smooth](https://github.com/fursonek/smooth) by fursonek; parts from [Slosh](https://github.com/mythiumv/slosh-linux) by mythiumv (MIT, see `LICENSE-slosh`). Not made or supported by either.
- **snapshot**: GPL-3.0, from [Caelestia](https://github.com/caelestia-kde/caelestia) by ladybug-me, soramanew and contributors.
- **effects**, and the lock screen in **theme**: GPL-2.0-or-later. The login screen: LGPL-2.0-or-later.
- **The grass picture**: MIT, by Yusen, see `theme/grass/LICENSE.txt`.
- Everything else: MIT, see `LICENSE`. The island and widgets were written from scratch after the looks of [Lite Wallpaper](https://github.com/HM-dev3/lite-wallpaper).
