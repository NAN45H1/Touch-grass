pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Screenshots and the colour picker
Singleton {
    id: root
    property var shot: null         // The one just taken, as in the stash
    signal taken()
    function take() {
        if (shooter.running) return;
        shooter.file = Smooth.home + "/Pictures/Screenshots/" + Qt.formatDateTime(new Date(), "yyyy-MM-dd hh-mm-ss") + ".png";
        shooter.running = true;
    }
    // Spectacle asks for a part of the screen; when that is cancelled there is no file
    Process {
        id: shooter
        property string file
        command: ["sh", "-c", 'mkdir -p "${1%/*}"; spectacle -r -b -n -o "$1"; for i in 1 2 3 4 5 6 7 8 9 10; do [ -s "$1" ] && exit 0; sleep .1; done; exit 1', "sh", file]
        onExited: code => { if (code === 0) root.offer(file); }
    }
    function offer(file) {
        const item = Day.keep({ kind: "image", text: "", files: ["file://" + encodeURI(file).replace(/#/g, "%23").replace(/\?/g, "%3F")], shot: true });
        Day.copy(item);
        if (!Smooth.cfg.shots) return;
        shot = item;
        taken();
    }
    function draw(item) { Smooth.run(["spectacle", "-E", Day.path(item)]); }
    function show(item) { Smooth.run(["dolphin", "--select", Day.path(item)]); }
    // A screenshot goes to the bin, not away for good
    function bin(item) { Smooth.run(["kioclient", "move", Day.path(item), "trash:/"]); Day.forget(item.id); if (shot?.id === item.id) shot = null; }

    function colour() { picker.running = true; }
    Process {
        id: picker
        command: ["busctl", "--user", "--json=short", "--timeout=60", "call", "org.kde.KWin", "/ColorPicker", "org.kde.kwin.ColorPicker", "pick"]
        stdout: StdioCollector { onStreamFinished: {
            let c;
            try { const d = JSON.parse(text).data[0]; c = Array.isArray(d) ? d[0] : d; } catch (e) { return; }     // Cancelled
            const hex = "#" + (c & 0xffffff).toString(16).padStart(6, "0");
            Day.copy(Day.keep({ kind: "text", text: hex, files: [] }));
            News.say(hex, "Copied", "color:" + hex);
        } }
    }
}
