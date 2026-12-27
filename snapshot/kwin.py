#!/usr/bin/python3 -I
"""kwin.py list: the windows on the screen under the mouse, as JSON.  raise ID, focus ID: that window comes to the front."""
import json, os, sys, tempfile
import dbus, dbus.lowlevel, dbus.mainloop.glib
from gi.repository import GLib

SCRIPTS = {
    "list": """const s = workspace.screenAt(workspace.cursorPos) ?? workspace.activeScreen, o = s.geometry;
answer({ screen: s.name, windows: workspace.stackingOrder.filter(w => (w.normalWindow || w.dialog) && !w.minimized && w.output === s
    && (w.onAllDesktops || w.desktops.includes(workspace.currentDesktop))
    && (w.activities.length === 0 || w.activities.includes(workspace.currentActivity))).map(w => ({ address: String(w.internalId),
    title: w.caption, class: String(w.desktopFileName || w.resourceClass), at: [w.frameGeometry.x - o.x, w.frameGeometry.y - o.y], size: [w.frameGeometry.width, w.frameGeometry.height] })) });""",
    "raise": "find(w => workspace.raiseWindow(w));",
    "focus": "find(w => workspace.activeWindow = w);",
}
what, target = sys.argv[1], (sys.argv[2:] or [""])[0]
dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
bus, loop, got = dbus.SessionBus(), GLib.MainLoop(), []

def message(_, m):
    if m.get_member() == "snapshotAnswer" and m.get_sender() == bus.get_name_owner("org.kde.KWin"):
        got.append(str(m.get_args_list()[0]))
        loop.quit()
        return dbus.lowlevel.HANDLER_RESULT_HANDLED
    return dbus.lowlevel.HANDLER_RESULT_NOT_YET_HANDLED

bus.add_message_filter(message)
with tempfile.NamedTemporaryFile("w", suffix=".js", dir=os.environ.get("XDG_RUNTIME_DIR")) as f:
    f.write("function answer(x) { callDBus(%s, '/', 'local.Snapshot', 'snapshotAnswer', JSON.stringify(x)); }\n" % json.dumps(bus.get_unique_name()))
    f.write("function find(then) { const w = workspace.stackingOrder.find(w => String(w.internalId) === %s); if (w) then(w); answer(!!w); }\n" % json.dumps(target))
    f.write(SCRIPTS[what])
    f.flush()
    name = "snapshot-%d" % os.getpid()
    scripting = dbus.Interface(bus.get_object("org.kde.KWin", "/Scripting", introspect=False), "org.kde.kwin.Scripting")
    number = scripting.loadScript(f.name, name, signature="ss")
    try:
        dbus.Interface(bus.get_object("org.kde.KWin", "/Scripting/Script%d" % number), "org.kde.kwin.Script").run()
        GLib.timeout_add(2000, loop.quit)
        if not got:
            loop.run()
    finally:
        scripting.unloadScript(name)
if not got:
    sys.exit("KWin did not answer")
print(got[0])
