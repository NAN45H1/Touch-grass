// Runs inside KWin: the window goes to a point of the desktop, as Smooth's `landing` has it. A maximised or full-screen one stays so.
function carry(uuid, x, y) {
    const w = workspace.windowList().find(w => String(w.internalId) === uuid);
    const to = workspace.screens.find(s => x >= s.geometry.x && x < s.geometry.x + s.geometry.width && y >= s.geometry.y && y < s.geometry.y + s.geometry.height);
    if (!w || !to || !w.moveable && !w.fullScreen) return;
    const free = workspace.clientArea(KWin.MaximizeArea, to, workspace.currentDesktop), g = w.frameGeometry, whole = w.fullScreen || w.maximizeMode === 3;
    if (whole) { if (w.output !== to) workspace.sendClientToScreen(w, to); }
    else {
        const wide = w.resizeable ? Math.min(g.width, free.width) : g.width, tall = w.resizeable ? Math.min(g.height, free.height) : g.height;
        w.frameGeometry = { x: Math.max(free.x, Math.min(x - wide / 2, free.x + free.width - wide)), y: Math.max(free.y, Math.min(y - tall / 2, free.y + free.height - tall)), width: wide, height: tall };
    }
    w.minimized = false;
    workspace.activeWindow = w;
}
