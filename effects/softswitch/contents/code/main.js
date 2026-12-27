// SPDX-License-Identifier: GPL-2.0-or-later
// A window that was hidden behind the previous one fades in when it is switched to.
// Windows + D fades the windows out and in, in place of KDE's windowaperture, which has to be off.
"use strict";

const DURATION = 200; // ms, before the system-wide animation speed
const GROW = 0.97;    // size of the window at the start
const COVERED = 0.95; // share of the window that has to be hidden behind the previous one
const SETTLE = 300;   // ms other effects need for a window that was just opened or restored

let previous = null;
let away = [];    // the windows Windows + D has hidden
let left = 0;     // when
let cameBack = 0; // and when they returned

// KWin calls Quickshell's panels normal windows. Caelestia's settings window is org.quickshell and stays an app.
function isPanel(window) {
    return !window.normalWindow || /(^| )quickshell$/.test(window.windowClass);
}

function covers(top, below) {
    const w = Math.min(top.x + top.width, below.x + below.width) - Math.max(top.x, below.x);
    const h = Math.min(top.y + top.height, below.y + below.height) - Math.max(top.y, below.y);
    return w > 0 && h > 0 && w * h >= COVERED * below.width * below.height;
}

function activated(window) {
    if (!window || isPanel(window)) {
        return;
    }
    const from = previous;
    previous = window;
    if (Date.now() - cameBack < SETTLE) {
        fadeAll(window, true);
        return;
    }
    const duration = animationTime(DURATION);
    if (!from || from === window || from.deleted || from.minimized || !from.onCurrentDesktop
            || from.fullScreen || window.fullScreen || effects.hasActiveFullScreenEffect
            || duration < 2 || Date.now() - (window.softSwitchReady || 0) < SETTLE || !covers(from, window)) {
        return;
    }
    // Alt+Tab's preview fades the window in itself and hides the others, so a second fade would show the wallpaper.
    if (effects.activeEffects.includes("highlightwindow")) {
        return;
    }
    if (window.softSwitch) {
        cancel(window.softSwitch);
    }
    window.softSwitch = animate({
        window: window,
        duration: duration,
        curve: QEasingCurve.OutCubic,
        animations: [
            { type: Effect.Opacity, from: 0.0, to: 1.0 },
            { type: Effect.Scale, from: GROW, to: 1.0 }
        ]
    });
}

function fade(window, from, to, scale, lasting) {
    if (window.softSwitch) {
        cancel(window.softSwitch);
    }
    window.softSwitch = (lasting ? set : animate)({
        window: window,
        duration: animationTime(DURATION),
        curve: QEasingCurve.OutCubic,
        animations: [
            { type: Effect.Opacity, from: from, to: to },
            { type: Effect.Scale, from: scale[0], to: scale[1] }
        ]
    });
}

// Only what can be seen fades. What is behind another window stays away until that one is solid, or goes at once.
function fadeAll(top, showing) {
    away = away.filter(w => !w.deleted && !w.minimized);
    away.forEach((w, i) => {
        const behind = w !== top && (top && covers(top, w) || away.some((x, j) => j > i && covers(x, w)));
        if (behind) {
            fade(w, 0.0, 0.0, [GROW, GROW], !showing);
        } else if (!showing) {
            fade(w, 1.0, 0.0, [1.0, GROW], true);
        } else if (cameBack - left > animationTime(DURATION) || !redirect(w.softSwitch, Effect.Backward)) {
            fade(w, 0.0, 1.0, [GROW, 1.0], false);
        }
    });
}

function desktopShown(showing) {
    if (showing) {
        left = Date.now();
        away = effects.stackingOrder.filter(w => w.hiddenByShowDesktop && w.visible && !w.dock);
        fadeAll(null, false);
    } else {
        cameBack = Date.now();
        fadeAll(isPanel(effects.activeWindow || {}) ? null : effects.activeWindow, true);
    }
}

function manage(window) {
    window.minimizedChanged.connect(() => { window.softSwitchReady = Date.now(); });
}

effects.windowAdded.connect(window => {
    window.softSwitchReady = Date.now();
    manage(window);
});
effects.windowDeleted.connect(window => {
    if (previous === window) {
        previous = null;
    }
    away = away.filter(w => w !== window);
});
effects.stackingOrder.forEach(manage);
effects.windowActivated.connect(activated);
effects.showingDesktopChanged.connect(desktopShown);
