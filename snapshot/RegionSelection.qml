import QtQuick
import QtQuick.Controls
import QtCore
import Qt.labs.synchronizer
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: root

    visible: false
    color: "transparent"
    WlrLayershell.namespace: "osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive



    exclusionMode: ExclusionMode.Ignore
    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }

    property var action: ScreenshotAction.SnipAction.Copy

    signal dismiss()

    // Remembered from one use to the next, as before
    Settings {
        property alias showWindowOutlines: root.showWindowOutlines

        location: `file://${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/snapshot.ini`
        category: "Screenshot"
    }

    property color overlayColor: Qt.rgba("#000000".r, "#000000".g, "#000000".b, 1.0 - 0.4)

    property color brightSecondary: Colours.palette.m3secondary

    property color selectionBorderColor: brightSecondary

    property color selectionFillColor: "#33ffffff"

    property color windowBorderColor: brightSecondary

    property color windowFillColor: Qt.rgba(windowBorderColor.r, windowBorderColor.g, windowBorderColor.b, 1.0 - 0.85)

    property color onBorderColor: "#ff000000"

    property real targetRegionOpacity: 0.6

    property var windowRegions: []

    readonly property real monitorScale: (frozenImage.sourceSize.width > 0 && root.screen.width > 0) ? (frozenImage.sourceSize.width / root.screen.width) : (screen.devicePixelRatio || 1.0)

    property string screenshotPath: `${Quickshell.env("XDG_RUNTIME_DIR")}/snapshot-${Date.now()}.png`

    property real dragStartX: 0

    property real dragStartY: 0

    property real draggingX: 0

    property real draggingY: 0

    property real dragDiffX: 0

    property real dragDiffY: 0

    property bool draggedAway: (dragDiffX !== 0 || dragDiffY !== 0)

    property bool dragging: false

    property var mouseButton: null

    property bool showWindowOutlines: false

    property real targetedRegionX: -1

    property real targetedRegionY: -1

    property real targetedRegionWidth: 0

    property real targetedRegionHeight: 0

    property string targetedWindowAddress: ""

    property string lastHoverFocusedAddress: ""

    Timer {
        id: focusHoverTimer

        interval: 120
        repeat: false
        onTriggered: {
            if (root.showWindowOutlines && root.targetedWindowAddress
                    && root.targetedWindowAddress !== root.lastHoverFocusedAddress) {
                const stillVisible = root.windowRegions.some(
                    r => r.address === root.targetedWindowAddress
                );
                if (stillVisible) {
                    // Only raised: with the focus gone, Escape would no longer reach this window
                    Quickshell.execDetached([Quickshell.shellPath("kwin.py"), "raise", root.targetedWindowAddress]);
                    root.lastHoverFocusedAddress = root.targetedWindowAddress;
                }
            }
        }
    }

    function targetedRegionValid() {
        return (root.targetedRegionX >= 0 && root.targetedRegionY >= 0)
    }

    function setRegionToTargeted() {
        const padding = 0;
        root.regionX = root.targetedRegionX - padding;
        root.regionY = root.targetedRegionY - padding;
        root.regionWidth = root.targetedRegionWidth + padding * 2;
        root.regionHeight = root.targetedRegionHeight + padding * 2;
    }

    function updateTargetedRegion(x, y) {
        let clickedWindow = null;
        let smallestArea = Infinity;
        for (const region of root.windowRegions) {
            if (region.at[0] <= x && x <= region.at[0] + region.size[0]
                    && region.at[1] <= y && y <= region.at[1] + region.size[1]) {
                const area = region.size[0] * region.size[1];
                if (area < smallestArea) {
                    smallestArea = area;
                    clickedWindow = region;
                }
            }
        }
        if (clickedWindow) {
            root.targetedRegionX = clickedWindow.at[0];
            root.targetedRegionY = clickedWindow.at[1];
            root.targetedRegionWidth = clickedWindow.size[0];
            root.targetedRegionHeight = clickedWindow.size[1];
            const newAddr = clickedWindow.address || "";
            if (root.showWindowOutlines && newAddr && newAddr !== root.targetedWindowAddress) {
                root.targetedWindowAddress = newAddr;
                focusHoverTimer.restart();
            } else {
                root.targetedWindowAddress = newAddr;
            }
            return;
        }

        root.targetedRegionX = -1;
        root.targetedRegionY = -1;
        root.targetedRegionWidth = 0;
        root.targetedRegionHeight = 0;
        root.targetedWindowAddress = "";
    }

    property real regionWidth: Math.abs(draggingX - dragStartX)

    property real regionHeight: Math.abs(draggingY - dragStartY)

    property real regionX: Math.min(dragStartX, draggingX)

    property real regionY: Math.min(dragStartY, draggingY)

    Process {
        running: true
        command: ["timeout", "--kill-after=5", "15", "spectacle", "-b", "-n", "-m", "-o", root.screenshotPath]
        onExited: exitCode => {
            if (exitCode !== 0) {
                console.warn("[RegionSelection] snapshot failed with exit code", exitCode, "- backing out");
                root.dismiss();
                return;
            }
            root.preparationDone = true;
        }
    }

    property bool preparationDone: false

    property bool toolbarAtTop: false

    function toolbarShouldBeAtTop(dragging: bool, selectionBottom: real, screenHeight: real, barHeight: real): bool {
        if (!dragging || barHeight <= 0)
            return false;
        return selectionBottom >= screenHeight - barHeight - 24;
    }

    function updateToolbarPosition(): void {
        if (!root.dragging) {
            root.toolbarAtTop = false;
            return;
        }
        const barHeight = regionSelectionControls.height > 0 ? regionSelectionControls.height : regionSelectionControls.implicitHeight;
        const selectionBottom = Math.max(root.dragStartY, root.draggingY);
        root.toolbarAtTop = root.toolbarShouldBeAtTop(root.dragging, selectionBottom, root.height, barHeight);
    }

    property string frozenImageSource: ""

    onPreparationDoneChanged: {
        if (!preparationDone) return;
        root.frozenImageSource = "file://" + root.screenshotPath;
        root.toolbarAtTop = false;
        root.visible = true;
        mouseArea.forceActiveFocus();
    }

    Component.onDestruction: {
        if (!root.screenshotConsumed) {
            Quickshell.execDetached(["rm", "-f", root.screenshotPath]);
        }
    }

    property bool screenshotConsumed: false

    function snip() {
        root.screenshotConsumed = true;

        root.regionX = Math.max(0, Math.min(root.regionX, root.screen.width - root.regionWidth));
        root.regionY = Math.max(0, Math.min(root.regionY, root.screen.height - root.regionHeight));
        root.regionWidth = Math.max(0, Math.min(root.regionWidth, root.screen.width - root.regionX));
        root.regionHeight = Math.max(0, Math.min(root.regionHeight, root.screen.height - root.regionY));

        if (root.action === ScreenshotAction.SnipAction.Copy || root.action === ScreenshotAction.SnipAction.Edit) {
            root.action = root.mouseButton === Qt.RightButton ? ScreenshotAction.SnipAction.Edit : ScreenshotAction.SnipAction.Copy;
        }

        const command = ScreenshotAction.getCommand(
            root.regionX * root.monitorScale,
            root.regionY * root.monitorScale,
            root.regionWidth * root.monitorScale,
            root.regionHeight * root.monitorScale,
            root.screenshotPath,
            root.action
        )
        Quickshell.execDetached(command);
        root.dismiss();
    }

    function snipWindow(windowAddress) {
        root.screenshotConsumed = true;

        if (root.action === ScreenshotAction.SnipAction.Copy && root.mouseButton === Qt.RightButton)
            root.action = ScreenshotAction.SnipAction.Edit;

        const tmpFile = `${root.screenshotPath}.window.png`;
        const actionScript = ScreenshotAction.getScript(
            0, 0, 99999, 99999, tmpFile, root.action
        );

        // This window leaves the screen first, then the chosen one is captured by itself
        Quickshell.execDetached(["bash", "-c",
            `rm -f '${root.screenshotPath}'; '${Quickshell.shellPath("kwin.py")}' focus "$1" && sleep 0.2 && ` +
            `spectacle -b -a -n -o '${tmpFile}' && ${actionScript}`, "snapshot", windowAddress]);
        root.dismiss();
    }

    mask: Region {
        item: mouseArea
    }

    Image {
        id: frozenImage

        anchors.fill: parent
        source: root.frozenImageSource
        cache: false
        visible: !root.showWindowOutlines
    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        focus: root.visible
        Keys.onEscapePressed: root.dismiss()
        cursorShape: root.showWindowOutlines
            ? (root.targetedRegionValid() ? Qt.PointingHandCursor : Qt.ArrowCursor)
            : (root.draggedAway ? Qt.ArrowCursor : Qt.CrossCursor)
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        hoverEnabled: true

        onPressed: (mouse) => {
            mouse.accepted = true;
            root.mouseButton = mouse.button;
            if (root.showWindowOutlines) {
                root.toolbarAtTop = false;
                return;
            }
            root.dragStartX = mouse.x;
            root.dragStartY = mouse.y;
            root.draggingX = mouse.x;
            root.draggingY = mouse.y;
            root.dragging = true;
            root.updateToolbarPosition();
        }
        onReleased: (mouse) => {
            root.dragging = false;
            root.toolbarAtTop = false;
            if (root.showWindowOutlines) {
                if (root.targetedWindowAddress) {
                    root.snipWindow(root.targetedWindowAddress);
                } else if (root.targetedRegionValid()) {
                    root.setRegionToTargeted();
                    root.snip();
                }
                return;
            }

            if (root.draggingX === root.dragStartX && root.draggingY === root.dragStartY) {
                if (root.targetedRegionValid()) {
                    root.setRegionToTargeted();
                }
            }

            root.snip();
        }
        onPositionChanged: (mouse) => {
            root.updateTargetedRegion(mouse.x, mouse.y);
            if (root.showWindowOutlines || !root.dragging) {
                root.toolbarAtTop = false;
                return;
            }
            root.draggingX = mouse.x;
            root.draggingY = mouse.y;
            root.dragDiffX = mouse.x - root.dragStartX;
            root.dragDiffY = mouse.y - root.dragStartY;
            root.updateToolbarPosition();
        }
        onExited: root.toolbarAtTop = false

        Loader {
            z: 2
            anchors.fill: parent
            active: !root.showWindowOutlines
            sourceComponent: RectCornersSelectionDetails {
                regionX: root.regionX
                regionY: root.regionY
                regionWidth: root.regionWidth
                regionHeight: root.regionHeight
                mouseX: mouseArea.mouseX
                mouseY: mouseArea.mouseY
                color: root.selectionBorderColor
                overlayColor: root.overlayColor
            }
        }

        CursorGuide {
            z: 9999
            active: !root.showWindowOutlines && root.visible
            x: mouseArea.mouseX
            y: mouseArea.mouseY
            action: root.action
        }

        Repeater {
            model: ScriptModel {
                values: root.showWindowOutlines ? root.windowRegions : []
            }
            delegate: TargetRegion {
                z: targeted ? 99 : 2

                required property var modelData
                clientDimensions: modelData
                showIcon: true
                text: modelData.title || modelData["class"] || ""
                iconName: modelData["class"] || ""
                targeted: !root.draggedAway &&
                    (root.targetedRegionX === modelData.at[0]
                    && root.targetedRegionY === modelData.at[1]
                    && root.targetedRegionWidth === modelData.size[0]
                    && root.targetedRegionHeight === modelData.size[1])
                opacity: root.draggedAway ? 0 : (root.targetedRegionValid() && !targeted ? 0 : root.targetRegionOpacity)
                borderColor: root.windowBorderColor
                fillColor: targeted ? root.windowFillColor : Qt.alpha(root.windowFillColor, 0)
                radius: Tokens.rounding.medium
            }
        }

        Row {
            id: regionSelectionControls

            property bool revealed: false
            readonly property int edgeMargin: 8

            z: 10
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.toolbarAtTop ? edgeMargin : root.height - height - (revealed ? edgeMargin : 0)
            opacity: revealed ? 1 : 0

            Connections {
                target: root

                function onVisibleChanged() {
                    regionSelectionControls.revealed = root.visible;
                }
            }
            Behavior on opacity {
                animation: Anim { type: Anim.DefaultEffects }
            }
            Behavior on y {
                animation: Anim { type: Anim.FastSpatial }
            }

            spacing: 6

            OptionsToolbar {
                Synchronizer on action {
                    property alias source: root.action
                }
                Synchronizer on showWindowOutlines {
                    property alias source: root.showWindowOutlines
                }

                onDismiss: root.dismiss();
            }
            IconButton {
                id: fullscreenBtn

                anchors.verticalCenter: parent.verticalCenter
                icon: "fullscreen"
                onClicked: {
                    root.regionX = 0;
                    root.regionY = 0;
                    root.regionWidth = root.screen.width;
                    root.regionHeight = root.screen.height;
                    root.snip();
                }

                Tooltip {
                    parent: fullscreenBtn.Window.contentItem
                    target: fullscreenBtn
                    text: qsTr("Full Screen Screenshot")
                }
            }
            IconButton {
                id: closeBtn

                anchors.verticalCenter: parent.verticalCenter
                icon: "close"
                onClicked: root.dismiss()

                Tooltip {
                    parent: closeBtn.Window.contentItem
                    target: closeBtn
                    text: qsTr("Close")
                }
            }
        }

    }
}
