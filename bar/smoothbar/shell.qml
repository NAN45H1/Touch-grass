//@ pragma UseQApplication
//@ pragma AppId smoothbar
import QtQuick
import Quickshell
import Quickshell.Io
import org.kde.taskmanager as TM

ShellRoot {
    id: root
    // For trying things without a mouse: qs -c smoothbar ipc call smoothbar pill true
    property bool held: false
    property real pointAt: -1
    // Keys open things on the screen of the window in front
    function here() { const M = Smooth.windows, on = M.activeTask, at = on.valid ? Smooth.spotOf(M.data(on, TM.AbstractTasksModel.ScreenGeometry)) : ""; return bars.instances.find(b => b.spot === at) ?? bars.instances[0]; }
    IpcHandler {
        target: "smoothbar"
        function pill(open: bool): void { root.held = open; }
        // Pretends the pointer is over the n-th app; -1 ends it
        function point(n: int): void { root.pointAt = n < 0 ? -1 : (n + 1.5) * 42; }
        // "windows" or "menu" of the n-th app
        function demo(what: string, n: int): void { bars.instances[0].demo(what, n); }
        // For keyboard shortcuts
        function start(): void { root.here().start(); }
        function quick(): void { root.here().quick(); }
        function clips(): void { root.here().clips(); }
        function notes(): void { root.here().notes(); }
        function mixer(): void { root.here().mixer(); }
        function shot(): void { Shots.take(); }
        function colour(): void { Shots.colour(); }
        function settings(page: string): void { Smooth.settings(page); }
        function windows(): string { return JSON.stringify({ settings: settings.item?.visible ? settings.item.report() : null, welcome: welcome.item?.report() ?? null, front: Smooth.windows.data(Smooth.windows.activeTask, TM.AbstractTasksModel.Geometry) }); }
        function home(): void { const b = root.here(); b.home(!b.homely); }
        function turn(back: bool): void { root.here().turn(back); }
        function app(n: int, another: bool): void { root.here().app(n, another); }
        function state(): string { return JSON.stringify(bars.instances[0].report()); }
        function states(): string { return JSON.stringify(bars.instances.map(b => b.report())); }
        function set(key: string, value: string): void { Smooth.cfg[key] = JSON.parse(value); }
    }
    Connections { target: Smooth; function onSettings(page) { settings.active = true; settings.item.page = page || "general"; settings.item.visible = true; } }
    LazyLoader { id: settings; Settings {} }
    LazyLoader { id: welcome; active: !Smooth.cfg.welcomed; Welcome { onVisibleChanged: if (!visible) Smooth.cfg.welcomed = true } }
    Variants {
        id: bars
        model: Smooth.cfg.allScreens ? Quickshell.screens : Quickshell.screens.slice(0, 1)
        Bar { held: root.held; pointAt: root.pointAt }
    }
}
