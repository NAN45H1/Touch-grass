import QtQuick

StyledText {
    property real fill
    property int grade: Colours.light ? 0 : -25
    property font fontStyle: Tokens.font.icon.small
    property real fontScale: 1

    swapFromScale: 0.25

    font: Qt.font({ family: "Material Symbols Rounded", pointSize: Math.max(1, Math.round(fontStyle.pointSize * fontScale)), variableAxes: { opsz: Math.round(fontStyle.pointSize * fontScale), wght: 400, FILL: fill, GRAD: grade } })
}
