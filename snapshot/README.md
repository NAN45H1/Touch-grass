# Snapshot

Caelestia's screenshot overlay by itself, without the rest of Caelestia. It starts for one picture and ends afterwards.

    snapshot          pick a part of the screen or a window (Win+Shift+S)
    snapshot lens     search it with Google Lens (Win+Shift+A)
    snapshot ocr      copy the text in it (Win+Shift+D)
    keys on | off     the three keys; off gives Win+Shift+A back to KDE

Uses spectacle, ImageMagick, wl-clipboard, swappy (right mouse button), tesseract, curl and jq.
Google Lens needs a web address, so that mode uploads the picture to uguu.se, a public file host, as it did in Caelestia.

From github.com/caelestia-kde/caelestia, commit b5bc04ba8, `shell/modules/screenshot` and `shell/components`,
Copyright (C) ladybug-me, soramanew and the Caelestia contributors, GPL-3.0-or-later (see LICENSE).
Changed 2026-12-26: recording and circle selection left out; `Tokens.qml`, `Colours.qml` ("touch grass"), `kwin.py` and
`shell.qml` replace Caelestia's plugin and services; hovering a window raises it without giving it the keyboard;
the right button also annotates a picked window.
