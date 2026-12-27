// SPDX-License-Identifier: MIT
//@ pragma AppId wallpapers
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: root
    readonly property string tool: Quickshell.env("HOME") + "/.local/bin/wallpapers"
    readonly property string config: Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"
    function parse(text, fallback) { try { return JSON.parse(text); } catch (e) { return fallback; } }

    FloatingWindow {
        title: "Wallpapers"
        implicitWidth: 900; implicitHeight: 640
        minimumSize: Qt.size(420, 380)
        color: view.color
        onVisibleChanged: if (!visible) Qt.quit()
        View { id: view; anchors.fill: parent; onRun: args => act.go(args) }
    }

    Process { id: list; command: [root.tool, "list"]; running: true; stdout: StdioCollector { onStreamFinished: { view.all = root.parse(text, []); view.ready = true; } } }
    Process { id: status; command: [root.tool, "status"]; running: true; stdout: StdioCollector { onStreamFinished: view.now = root.parse(text, {}) } }
    Process {
        id: act
        property bool added
        function go(args) { if (running) return; added = args[0] === "add"; view.problem = ""; command = [root.tool].concat(args); running = true; }
        stderr: StdioCollector { id: said }
        onExited: code => { if (code !== 0) view.problem = said.text.trim() || "That did not work."; status.running = true; if (added) list.running = true; }
    }
    FileView {
        path: root.config + "/touch-grass.json"; watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: view.night = root.parse(text(), {}).active === "night"
    }
    FileView {
        path: root.config + "/litewidgets/look.ini"; printErrors: false
        onLoaded: { const want = /^font=(.+)$/m.exec(text())?.[1] ?? "", full = want.replace(/ (Extra|Semi|Ultra|Demi)?(Thin|Light)$/i, ""); view.family = [full, want].find(f => Qt.fontFamilies().includes(f)) ?? view.family; }
    }
}
