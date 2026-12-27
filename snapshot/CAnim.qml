import QtQuick

ColorAnimation {
    duration: Colours.switchingTheme ? 0 : Tokens.anim.durations.expressiveSlowEffects
    easing: Tokens.anim.expressiveSlowEffects
}
