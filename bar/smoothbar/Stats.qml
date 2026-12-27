pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Processor, memory, disks and network, from stats.py; only runs while something shows them
Singleton {
    id: root
    readonly property var kinds: ["memory", "cpu", "disk", "network"]
    property string open: ""        // The panel that is open
    property var now: ({ cpu: 0, used: 0, total: 0, disks: [], down: 0, up: 0 })
    readonly property real memory: now.total ? now.used / now.total : 0
    property var cpus: Array(60).fill(0)
    property var traffic: Array(60).fill([0, 0])
    property var top: ({ memory: [], cpu: [] })
    function tone(v) { return v > 0.92 ? Smooth.bad : v > 0.8 ? Smooth.warn : Smooth.leaf; }
    function percent(v) { return Math.round(v * 100) + "%"; }
    function read(line, take) { try { take(JSON.parse(line)); } catch (e) { console.warn("stats.py:", e.message); } }
    Process {
        running: kindsShown
        readonly property bool kindsShown: root.kinds.includes(root.open) || Smooth.cfg.order.some(i => root.kinds.includes(i))
        command: ["python3", "-I", Quickshell.shellPath("stats.py")]
        stdout: SplitParser { onRead: line => root.read(line, s => { root.now = s; root.cpus = root.cpus.slice(1).concat([s.cpu]); root.traffic = root.traffic.slice(1).concat([[s.down, s.up]]); }) }
    }
    Process {
        running: root.open === "memory" || root.open === "cpu"
        command: ["python3", "-I", Quickshell.shellPath("stats.py"), "top"]
        stdout: SplitParser { onRead: line => root.read(line, s => root.top = s) }
    }
}
