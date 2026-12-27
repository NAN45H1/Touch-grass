//@ pragma NativeTextRendering
//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import Quickshell
import Quickshell.Io

// Caelestia's screenshot tool by itself: starts for one picture and ends afterwards
ShellRoot {
    id: root

    property var found: null

    Process {
        running: true
        command: [Quickshell.shellPath("kwin.py"), "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.found = JSON.parse(text); } catch (e) { root.found = { screen: "", windows: [] }; }
            }
        }
    }

    Loader {
        active: root.found !== null
        sourceComponent: RegionSelection {
            screen: Quickshell.screens.find(s => s.name === root.found.screen) ?? Quickshell.screens[0]
            windowRegions: root.found.windows
            action: ({ lens: ScreenshotAction.SnipAction.Search, ocr: ScreenshotAction.SnipAction.CharRecognition })[Quickshell.env("SNAPSHOT_MODE")] ?? ScreenshotAction.SnipAction.Copy
            onDismiss: Qt.quit()
        }
    }
}
