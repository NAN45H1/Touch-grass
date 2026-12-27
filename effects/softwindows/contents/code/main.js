// SPDX-License-Identifier: GPL-2.0-or-later
// Structure follows KWin's own squash effect.
"use strict";

const DURATION = 220; // ms, before the system-wide animation speed
const SHRINK = 0.88;  // size of the window at the end of the fade
const DROP = 90;      // px it sinks towards the bar

function play(window, hiding) {
    if (effects.hasActiveFullScreenEffect) {
        return;
    }
    // Alt+Tab's preview already faded this window in, so a second fade would make it blink.
    // The preview still counts it as minimized and would fade it out again: reloading drops that.
    if (!hiding && effects.activeEffects.includes("highlightwindow")) {
        effects.unloadEffect("highlightwindow");
        effects.loadEffect("highlightwindow");
        if (window.softAnimation) {
            cancel(window.softAnimation);
        }
        return;
    }
    // Reversed halfway: play the running animation back instead of jumping.
    if (window.softAnimation && redirect(window.softAnimation, hiding === window.softHiding ? Effect.Forward : Effect.Backward)) {
        return;
    }
    if (window.softAnimation) {
        cancel(window.softAnimation);
    }
    window.setData(Effect.WindowForceBlurRole, true);
    const shown = { opacity: 1.0, scale: 1.0, drop: 0 };
    const hidden = { opacity: 0.0, scale: SHRINK, drop: DROP };
    const from = hiding ? shown : hidden;
    const to = hiding ? hidden : shown;
    window.softAnimation = animate({
        window: window,
        duration: animationTime(DURATION),
        curve: hiding ? QEasingCurve.InOutCubic : QEasingCurve.OutCubic,
        keepAlive: false,
        animations: [
            { type: Effect.Opacity, from: from.opacity, to: to.opacity },
            { type: Effect.Scale, from: from.scale, to: to.scale },
            { type: Effect.Translation, from: { value1: 0, value2: from.drop }, to: { value1: 0, value2: to.drop } }
        ]
    });
    window.softHiding = hiding;
}

function manage(window) {
    window.minimizedChanged.connect(() => play(window, window.minimized));
}

effect.animationEnded.connect(window => window.setData(Effect.WindowForceBlurRole, null));
effects.windowAdded.connect(manage);
effects.stackingOrder.forEach(manage);
