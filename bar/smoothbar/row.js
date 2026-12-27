.pragma library
// Where the islands go, and where a window dragged from its preview lands. As in Smooth, for which see its core/src/layout.rs.

// widths: [name, width at rest] in order. `who` has turned into a panel `w` wide: it stays over its place, opens away from the pill,
// and the others make room. Who no longer fits is out.
function row(widths, total, gap, margin, who, w) {
    const sum = widths.reduce((n, i) => n + i[1], gap * (widths.length - 1)), out = {};
    let x = Math.round((total - sum) / 2);
    const rest = widths.map(i => { const p = { name: i[0], x: x, w: i[1] }; x += i[1] + gap; return p; });
    for (const p of rest) out[p.name] = { x: p.x, rest: p.x, out: false };
    const at = rest.findIndex(p => p.name === who), mid = rest.findIndex(p => p.name === "pill");
    if (at < 0) return out;
    const hold = at < mid ? 1 : at > mid ? 0 : 0.5, me = Math.max(margin, Math.min(rest[at].x + (rest[at].w - w) * hold, Math.max(total - margin - w, margin)));
    out[who].x = me;
    let left = me, right = me + w + gap, gone = false;
    for (const p of rest.slice(0, at).reverse()) { left -= gap + p.w; gone = gone || left < margin; out[p.name] = { x: left, rest: p.x, out: gone }; }
    gone = false;
    for (const p of rest.slice(at + 1)) { gone = gone || right + p.w > total - margin; out[p.name] = { x: right, rest: p.x, out: gone }; right += p.w + gap; }
    return out;
}

// The same with the button for the desktop at the end: it stands alone in the corner while there is room beside the others
function cornered(widths, total, gap, margin, who, w) {
    const last = widths[widths.length - 1], rest = widths.slice(0, -1), at = total - margin - (last?.[1] ?? 0), end = r => Math.max(...rest.filter(i => !r[i[0]].out).map(i => r[i[0]].x + (i[0] === who ? w : i[1]) + gap));
    if (last?.[0] !== "desktop" || !rest.length || end(row(rest, total, gap, margin)) > at) return row(widths, total, gap, margin, who, w);
    const out = row(rest, total, gap, margin, who, w);
    out.desktop = { x: at, rest: at, out: end(out) > at, corner: true };
    return out;
}

// The order with `id` where both of its sides are closest to equal
function balance(widths, id) {
    const me = widths.find(i => i[0] === id), rest = widths.filter(i => i !== me), sum = l => l.reduce((n, i) => n + i[1] + 8, 0), off = n => Math.abs(sum(rest.slice(0, n)) - sum(rest.slice(n)));
    if (!me) return widths.map(i => i[0]);
    const at = rest.concat([me]).reduce((a, i, n) => off(n) < off(a) ? n : a, 0);
    return rest.slice(0, at).concat([me], rest.slice(at)).map(i => i[0]);
}

// Centred on the pointer, not larger than the free part of the screen and all of it there
function land(size, at, free) {
    const w = Math.min(size.width, free.width), h = Math.min(size.height, free.height);
    return { x: Math.max(free.x, Math.min(at.x - w / 2, free.x + free.width - w)), y: Math.max(free.y, Math.min(at.y - h / 2, free.y + free.height - h)), width: w, height: h };
}
