A floating bar for KDE Plasma in the style of Smooth (https://github.com/fursonek/smooth), GPL-3.0 like Smooth itself, see LICENSE.
Sizes, colours, spring timings and behaviour follow Smooth's Rust source.
From Slosh (https://github.com/mythiumv/slosh-linux, MIT, see LICENSE-slosh): spring.js, Springy.qml, endtask.py, paste.c, tests/mouse.c.

Starts at login:                systemctl --user status smoothbar.service
KDE's own panel instead:    smoothbar-swap off        This bar again: smoothbar-swap on
Preview above another bar:      SMOOTHBAR_PREVIEW=1 qs -c smoothbar        Stop: qs -c smoothbar kill
Settings:                       right-click the bar, Settings (kept in ~/.config/smoothbar.json)
To-dos, events, stash, timer:   ~/.local/state/smoothbar/day.json, copied pictures in clips/ next to it

shell.qml        starts one Bar per screen, and the commands for testing (qs -c smoothbar ipc show)
Smooth.qml       what all parts share: settings, colours (from the wallpaper that Lite Wallpaper shows), windows, music, sound
Bar.qml          one screen: order of the islands, hiding, menus, full-screen windows, windows dragged by their preview
row.js           where the islands go when one of them grows into a panel, and where a dragged window lands; carry.js moves it, inside KWin
StatusIsland, PillIsland, AppsIsland    the islands
Day.qml          timer, to-dos, events, stash
News.qml         notifications, login codes, brightness, volume, keyboard language; this is the desktop's notification server
HomeView.qml     the pill opened
StartView.qml    Start and search; find.js has its ranking and sums
Switcher.qml     Alt+Tab, through: qs -c smoothbar ipc call smoothbar turn false
QuickView.qml    quick settings with the Wi-Fi, Bluetooth, sound, power and tray pages
ClipsView.qml    clipboard history; clips.py reads what KDE's own clipboard (Klipper) kept, never changes it
paste.c          presses Ctrl+V after choosing an item; KWin refuses it until it is given permission, then the bar only copies
                 build: see the first lines of paste.c
Shots.qml        screenshots through Spectacle, and the colour picker; ShotView.qml is the card
ExtraIsland.qml  the islands that can be switched off, from the bar menu: What is on the bar; ExtraView.qml has their panels
Stats.qml        processor, memory, disks, network; from stats.py, which only runs while something shows them
Feeds.qml        weather (Open-Meteo), GitHub's public calendar, screen time (~/.local/state/smoothbar/screen.json, only while its island is on)
                 nothing is asked of the web until "town" or "githubUser" is filled in; feeds.js reads the answers
Settings.qml     the settings window; Welcome.qml is the first-start one, shown until "welcomed" is true
claude-line.py   AI limits: only when switched on, Claude Code's status line tells the bar what is left. An earlier status line keeps
                 working and comes back when switched off; the settings before are in settings.json.before-smoothbar
                 every five minutes it also asks Claude Code's own /usage (no model runs), for sessions without a terminal
calendars.py     online calendars (.ics addresses from the settings), every half hour; the last copies are in ~/.local/state/smoothbar/calendars
limits.py        AI limits from claude-line.py, Codex, T3 Code, and files or addresses of one's own
                 both have a self-test: python3 calendars.py check
words.js         reads typed times and codes
Popover.qml      the panels: Start, clipboard, screenshot and quick settings grow out of their island (or float, a setting), the rest opens above the bar
tests/nested.sh  runs a command in a hidden desktop, so tests do not touch the real one
