.pragma library
// Ranking, sums and web addresses for Start and Alt+Tab. Follows Smooth's search.rs and calc.rs (GPL-3.0).

function fold(s) { return s.toLowerCase().replace(/ł/g, "l").replace(/ß/g, "s").replace(/ø/g, "o").replace(/đ/g, "d").normalize("NFD").replace(/[\u0300-\u036f]/g, ""); }

const alnum = c => /[\p{L}\p{N}]/u.test(c);

// Higher is better, 0 when it does not match. Every word typed must be somewhere in the name.
function score(query, name) {
    const chars = [...name], low = chars.map(c => fold(c)[0] || c);
    const start = i => i === 0 || !alnum(low[i - 1]) || chars[i] !== chars[i].toLowerCase() && chars[i - 1] !== chars[i - 1].toUpperCase() || /\d/.test(low[i]) && !/\d/.test(low[i - 1]);
    const words = query.split(/\s+/).filter(w => w);
    let total = 0;
    for (const w of words) {
        const s = wordScore([...fold(w)], low, start);
        if (!s) return 0;
        total += s;
    }
    return words.length ? Math.max(1, total - Math.floor(low.length / 4)) : 0;
}

function wordScore(q, low, start) {
    const n = q.length;
    let best = 0;
    if (!n || n > low.length) return 0;
    for (let i = 0; i + n <= low.length; i++)
        if (q.every((c, k) => low[i + k] === c))
            best = Math.max(best, (i === 0 ? n === low.length ? 1000 : 800 : start(i) ? 600 : 300 - Math.min(i, 40)) + n * 4);
    if (best) return best;
    // Initials: "vsc" finds Visual Studio Code
    const initials = low.filter((c, i) => alnum(c) && start(i));
    if (n >= 2 && q.every((c, i) => initials[i] === c)) return 500 + n * 4;
    if (n < 3) return 0;
    // Letters in order from the start of a word, without big holes
    for (let s = 0; s < low.length; s++) {
        if (low[s] !== q[0] || !start(s)) continue;
        let at = s, gaps = 0;
        for (const c of q.slice(1)) {
            const next = low.indexOf(c, at + 1);
            if (next < 0) { gaps = Infinity; break; }
            gaps += next - at - 1;
            at = next;
        }
        if (gaps <= n) best = Math.max(best, 200 - gaps * 15);
    }
    return best;
}

const SITES = { yt: ["YouTube", "https://www.youtube.com/results?search_query="], gh: ["GitHub", "https://github.com/search?q="], wiki: ["Wikipedia", "https://en.wikipedia.org/w/index.php?search="],
    maps: ["Google Maps", "https://www.google.com/maps/search/"], so: ["Stack Overflow", "https://stackoverflow.com/search?q="], crates: ["crates.io", "https://crates.io/search?q="] };
SITES.w = SITES.wiki;
const ENGINES = { Google: "https://www.google.com/search?q=", DuckDuckGo: "https://duckduckgo.com/?q=", Bing: "https://www.bing.com/search?q=", Brave: "https://search.brave.com/search?q=" };

function shortcut(query) {      // "yt lofi"
    const m = /^(\S+)\s+(\S.*)$/.exec(query.trim()), site = m && Object.prototype.hasOwnProperty.call(SITES, m[1].toLowerCase()) && SITES[m[1].toLowerCase()];
    return site ? { name: site[0] + ": " + m[2], url: site[1] + encodeURIComponent(m[2]) } : null;
}
function address(q) {           // "example.com/x" is one, "file.txt" is not
    if (/\s/.test(q)) return "";
    if (/^https?:\/\//i.test(q)) return q.length > 10 ? q : "";
    const [, host, port] = /^([^\/?#:]*)(?::(\d+))?(?=[\/?#]|$)/.exec(q) ?? [, "", 0];
    return !host.includes("@") && (port ?? 0) < 65536 && /^[^.].*\.(com|org|net|io|dev|pl|eu|de|uk|app|ai|gg|tv|me|co|gov|edu|xyz|rs)$/i.test(host) ? "https://" + q : "";
}

const WORDS = { sqrt: Math.sqrt, sin: Math.sin, cos: Math.cos, tan: Math.tan, ln: Math.log, log: Math.log10, abs: Math.abs, round: Math.round };

// "5,000" is five thousand; "1,5" and "0,500" stay as they are
function ungroup(s) { return s.replace(/[\d.,]+/g, n => { const whole = n.split(".")[0]; return /^[1-9]\d{0,2}(,\d{3})+$/.test(whole) ? whole.replace(/,/g, "") + n.slice(whole.length) : n; }); }
// Between two digits a space can only part thousands: "10 000", but not "2 3"
function spaced(s) { const w = s.trim().split(/\s+/); return w.every((b, i) => { const x = i ? /[\d.]*$/.exec(w[i - 1])[0] : "", y = /^[\d.]*/.exec(b)[0]; return !x || !y || /^\d{1,3}$/.test(x) && /^\d{3}(\.|$)/.test(y); }); }

// "2*(3+4)", "sqrt(2)", "15% of 80" as text, or "" when it is no sum. comma: decimals are written with one here, so "1,500" is one and a half.
function sum(src, comma) {
    let s = src.trim().replace(/=+$/, "");
    s = (comma ? s : ungroup(s)).replace(/,/g, ".").replace(/×/g, "*").replace(/÷/g, "/").replace(/ of /g, "*");
    if (s.length > 200 || !/\d|pi/.test(s) || !isNaN(Number(s.replace(/\s+/g, ""))) || !spaced(s)) return "";
    s = s.replace(/\s+/g, "");
    let i = 0;
    const eat = c => s[i] === c && !!++i, no = () => { throw 0; };
    function all() { let v = product(); for (;;) if (eat("+")) v += product(); else if (eat("-")) v -= product(); else return v; }
    function product() { let v = unary(); for (;;) if (eat("*")) v *= unary(); else if (eat("/")) v /= unary(); else if (s[i] === "(") v *= unary(); else return v; }
    function unary() { let neg = false; while (s[i] === "-" || s[i] === "+") neg = neg !== (s[i++] === "-"); const v = power(); return neg ? -v : v; }
    function power() { let b = atom(); while (eat("%")) b /= 100; return eat("^") ? Math.pow(b, unary()) : b; }
    function inside() { const v = all(); return eat(")") ? v : no(); }
    function atom() {
        if (eat("(")) return inside();
        const n = /^[\d.]+/.exec(s.slice(i));
        if (n) { i += n[0].length; return /^(\d+\.?\d*|\.\d+)$/.test(n[0]) ? Number(n[0]) : no(); }
        const w = (/^[a-z]+/i.exec(s.slice(i)) || [""])[0];
        i += w.length;
        if (w === "pi") return Math.PI;
        if (w === "e") return Math.E;
        return Object.prototype.hasOwnProperty.call(WORDS, w) && eat("(") ? WORDS[w](inside()) : no();
    }
    try {
        const v = all();
        return i === s.length && isFinite(v) ? show(v) : "";
    } catch (e) { return ""; }
}
function show(v) {
    if (Number.isInteger(v) && Math.abs(v) < 1e15) return String(v === 0 ? 0 : v);
    if (Math.abs(v) >= 1e15) return String(v);
    const s = v.toFixed(10).replace(/\.?0+$/, "");
    return s === "-0" ? "0" : s;
}

// How many columns of windows, and how big one is, so that all fit
function grid(n, width, height) {
    n = Math.max(1, n);
    const w = width * 0.86 - 32, h = height * 0.74 - 32, most = c => Math.min(w / c, 330, (h / Math.ceil(n / c) - 32) * 1.6);
    const cols = [...Array(Math.min(n, 9)).keys()].map(c => c + 1), big = Math.max(...cols.map(most));
    const odd = c => { const r = Math.ceil(n / c); return Math.abs(Math.log(c * big / (r * (big / 1.6 + 32)) / 2.2)) + 0.3 * (c * r - n); };
    return { columns: cols.filter(c => most(c) > big - 0.5).sort((a, b) => odd(a) - odd(b))[0], tile: big };
}

function test() {
    const bad = [], same = (what, a, b) => { if (JSON.stringify(a) !== JSON.stringify(b)) bad.push(what + ": " + JSON.stringify(a)); };
    const apps = ["Visual Studio Code", "Discord", "Disk Cleanup", "Microsoft Edge", "Settings", "Źródło", "Paint 3D", "Notepad++", "Steam"];
    const best = q => apps.map(a => [score(q, a), a]).filter(x => x[0]).sort((a, b) => b[0] - a[0]).map(x => x[1])[0] || null;
    for (const [q, a] of [["disc", "Discord"], ["vsc", "Visual Studio Code"], ["code", "Visual Studio Code"], ["zrodlo", "Źródło"], ["edge mic", "Microsoft Edge"], ["dscrd", "Discord"], ["qqq", null], ["", null]]) same(q, best(q), a);
    for (const [s, v] of [["2*(3+4)", "14"], ["2+3*4-1", "13"], ["-2^2", "-4"], ["15% of 80", "12"], ["1,5 * 2", "3"], ["0.1+0.2", "0.3"], ["sqrt(2)*10", "14.1421356237"], ["2(3)", "6"], ["2^3^2", "512"], ["1-0.9-0.1", "0"], ["-sin(pi)", "0"], ["100/4", "25"],
        ["42", ""], ["disc", ""], ["3+", ""], ["1/0", ""], ["c++", ""], ["2026-", ""], ["x64", ""], ["1.2.3+1", ""], ["constructor(1)", ""], ["(".repeat(9999), ""]]) same(s.slice(0, 20), sum(s), v);
    for (const [s, point, comma] of [["5,000+500", "5500", "505"], ["1,234.56*2", "2469.12", ""], ["1,000,000+1", "1000001", ""], ["1,00,000+1", "", ""], ["(2,000+1)*1,000", "2001000", "3"], ["0,500*2", "1", "1"], ["1.234,500*2", "", ""],
        ["10 000 * 2", "20000", "20000"], ["1 000 000.5+1", "1000001.5", "1000001.5"], ["7 11", "", ""], ["10 000", "", ""], ["2 3*4", "", ""], ["4*2 3", "", ""], ["1.5 000+1", "", ""], ["1000 000+1", "", ""]]) same(s, [sum(s), sum(s, true)], [point, comma]);
    same("web", ["example.com:8080/x", "example.com?q=1", "EXAMPLE.com#a", "me@example.com", "example.com:99999", "a:b.com"].map(address), ["https://example.com:8080/x", "https://example.com?q=1", "https://EXAMPLE.com#a", "", "", ""]);
    same("đ", score("dorde", "Đorđe") > 0, true);
    same("address", [address("github.com/x"), address("notes.txt"), address("hello world.com")], ["https://github.com/x", "", ""]);
    same("site", [shortcut("yt lo fi").url, shortcut("constructor x"), shortcut("yt")], ["https://www.youtube.com/results?search_query=lo%20fi", null, null]);
    same("grid", [1, 2, 3, 4, 5, 6, 7, 8, 9].map(n => grid(n, 1920, 1080).columns), [1, 2, 3, 2, 3, 3, 4, 4, 3]);
    return bad;
}
