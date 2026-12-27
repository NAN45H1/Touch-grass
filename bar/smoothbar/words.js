.pragma library
// What people type and what notifications say. Follows Smooth's quickadd.rs and codes.rs (GPL-3.0).

const DAYS = [["sunday", "sun"], ["monday", "mon"], ["tuesday", "tue"], ["wednesday", "wed"], ["thursday", "thu"], ["friday", "fri"], ["saturday", "sat"]];

function day(date, add) { return new Date(date.getFullYear(), date.getMonth(), date.getDate() + (add || 0)); }

function clock(word) {      // "3pm", "15:30", "12.00" in minutes after midnight, or null
    const m = /^(\d{1,2})(?:[:.](\d\d))?(am|pm)?$/.exec(word);
    if (!m || (!m[2] && !m[3])) return null;
    let h = Number(m[1]);
    const min = Number(m[2] || 0);
    if (m[3]) { if (h < 1 || h > 12) return null; h = h % 12 + (m[3] === "pm" ? 12 : 0); }
    return h < 24 && min < 60 ? h * 60 + min : null;
}
// A time that begins at this word: its minutes, how many words it takes, and whether it could be a price
function timeAt(low, i) {
    const next = low[i + 1], split = next === "am" || next === "pm" ? clock(low[i] + next) : null, one = split ?? clock(low[i] ?? "");
    return one === null ? null : { minutes: one, words: split === null ? 1 : 2, price: split === null && /^\d+\.\d\d$/.test(low[i]) };
}

// "Dentist tomorrow 3pm" is a title, a day and maybe a time; without one it is a thing to do. `page` is the day meant when none is named.
function entry(text, today, page) {
    today = day(today);
    const all = text.split(/\s+/).filter(w => w), low = all.map(w => w.replace(/^[,;]+|[,;]+$/g, "").toLowerCase()), joins = i => ["at", "on", "@"].includes(low[i]);
    let on = null, minutes = null, maybe = null, beside = false;
    const words = [];       // Places of those that make the title
    const join = () => { if (words.length && joins(words[words.length - 1])) words.pop(); };
    const dayAt = i => {
        const near = ["today", "tomorrow"].indexOf(low[i]), week = DAYS.findIndex(n => n.includes(low[i]));
        if (near >= 0 || week < 0) return near;
        // "sat" is a day after "on", or behind something when only a time follows; "watch the sun rise" has none
        const time = timeAt(low, i + 1), last = i + 1 + (time?.words ?? 0) === low.length;
        if (low[i] === DAYS[week][1] && !(i && (joins(i - 1) || low[i - 1] !== "the" && last))) return -1;
        return (week - today.getDay() + 7) % 7 || 7;
    };
    for (let i = 0; i < all.length; i++) {
        const time = minutes === null ? timeAt(low, i) : null, near = beside;
        beside = false;
        if (time) {
            // "12.50" may be a price. It is a time next to a day or after "at", and until then a word.
            if (time.price && !near && !["at", "@"].includes(low[i - 1])) { maybe = { at: words.length, minutes: time.minutes }; words.push(i); continue; }
            minutes = time.minutes;
            join();
            i += time.words - 1;
            continue;
        }
        const ahead = on ? -1 : dayAt(i);
        if (ahead < 0) { words.push(i); continue; }
        on = day(today, ahead);
        beside = true;
        if (minutes === null && maybe && maybe.at + 1 === words.length) { minutes = maybe.minutes; words.pop(); }
        join();
    }
    const title = words.map(i => all[i]).join(" ").replace(/^[, ]+|[, ]+$/g, "");
    return title ? { title: title, day: on ?? day(page ?? today), minutes: minutes } : null;
}

// "25", "10m", "1h 30m", "90s", "1:30" in seconds, or 0
function duration(text) {
    const t = text.trim().toLowerCase(), most = 86400;
    if (/^\d+$/.test(t)) return Number(t) >= 1 && Number(t) <= 1440 ? Number(t) * 60 : 0;
    const pair = /^(\d+):(\d+)$/.exec(t);
    let total = 0;
    if (pair) total = Number(pair[1]) * 60 + Number(pair[2]);
    else {
        const part = /\s*(\d+(?:[.,]\d+)?)\s*([a-z]+)/y;
        while (part.lastIndex < t.length) {
            const m = part.exec(t);
            const k = m && (/^(h|hr|hours?)$/.test(m[2]) ? 3600 : /^(m|mins?|minutes?)$/.test(m[2]) ? 60 : /^(s|secs?|seconds?)$/.test(m[2]) ? 1 : 0);
            if (!k) return 0;
            total += Math.round(Number(m[1].replace(",", ".")) * k);
        }
    }
    return total > 0 && total <= most ? total : 0;
}

const HINTS = ["code", "otp", "one-time", "one time", "passcode", "verification", "verify", "login", "log in", "sign in", "sign-in", "2fa"];

// "2024" is most likely a year, but a code right after words that say so: "code is 2024"
function said(before, after) { return !/^([-\/:]|\.\d)/.test(after) && /(code|otp)\s*(:| is| to)\s*$/i.test(before); }

// The login code in a notification, or ""
function code(text) {
    const low = text.toLowerCase(), at = HINTS.map(h => low.indexOf(h)).filter(i => i >= 0);
    if (!at.length) return "";
    const near = Math.min(...at), found = [], word = /[A-Za-z0-9]+/g, all = [];
    for (let m; (m = word.exec(text));) {
        const s = m.index, e = s + m[0].length, before = text[s - 1] || "", after = text[e] || "";
        const odd = "$€£#.,:/+@".includes(before) && before !== "" || ":/%@".includes(after) && after !== "" || (after === "." || after === ",") && /\d/.test(text[e + 1] || "");
        all.push({ at: s, word: m[0], odd: odd && !(before === ":" && !/\d/.test(text[s - 2] || "")) });
    }
    // "800 555 0199" and "800-555-0199" are telephone numbers, and no part of them is a code
    const digits = w => /^\d+$/.test(w.word), sign = (a, b) => digits(a) && digits(b) && b.at === a.at + a.word.length + 1 ? text[b.at - 1] : "";
    for (let i = 2; i < all.length; i++) { const one = sign(all[i - 2], all[i - 1]); if (one && one === sign(all[i - 1], all[i])) for (const w of all.slice(i - 2, i + 1)) w.odd = true; }
    all.forEach((w, i) => {
        const n = all[i + 1];       // "482 913" is one code
        if (n && /^\d{3}$/.test(w.word) && /^\d{3}$/.test(n.word) && n.at === w.at + 4 && !w.odd && !n.odd) found.push([w.at, w.word + n.word]);
    });
    for (const w of all) {
        if (w.odd) continue;
        if (digits(w) ? /^\d{4,8}$/.test(w.word) && (!/^(19|20)\d\d$/.test(w.word) || said(text.slice(0, w.at), text.slice(w.at + 4))) : /^(?=.*\d)[A-Z0-9]{6,8}$/.test(w.word)) found.push([w.at, w.word]);
    }
    found.sort((a, b) => (a[1].length !== 6) - (b[1].length !== 6) || Math.abs(a[0] - near) - Math.abs(b[0] - near));
    return found.length ? found[0][1] : "";
}

function countdown(s) {
    s = Math.max(0, Math.floor(s));
    const two = n => String(n).padStart(2, "0"), h = Math.floor(s / 3600);
    return (h ? h + ":" + two(Math.floor(s / 60) % 60) : Math.floor(s / 60)) + ":" + two(s % 60);
}

function ago(then, now) {
    const s = Math.max(0, (now - then) / 1000), n = Math.floor(s / 86400);
    return s < 60 ? "now" : s < 3600 ? Math.floor(s / 60) + " min" : s < 86400 ? Math.floor(s / 3600) + " h" : n + (n === 1 ? " day" : " days");
}

function test() {
    const t = new Date(2026, 11, 24), bad = [];     // A Thursday
    const same = (what, a, b) => { if (JSON.stringify(a) !== JSON.stringify(b)) bad.push(what + ": " + JSON.stringify(a)); };
    const e = (s, page) => { const x = entry(s, t, page); return x && [x.title, Math.round((x.day - t) / 864e5), x.minutes]; };
    same("3pm", e("Dentist 3pm"), ["Dentist", 0, 900]);
    same("pm apart", e("Dentist at 3 pm tomorrow"), ["Dentist", 1, 900]);
    same("friday", e("Call Sam on Friday"), ["Call Sam", 1, null]);
    same("same weekday", e("Lunch thursday 12.00"), ["Lunch", 7, 720]);
    same("number", e("Buy 2 tickets"), ["Buy 2 tickets", 0, null]);
    same("no title", e("15:00"), null);
    for (const [s, title, ahead, minutes] of [["Dentist at 3 pm, room 5", "Dentist room 5", 0, 900],
        ["Pay 12.50", "Pay 12.50", 0, null], ["Pay 12.50 on Friday", "Pay 12.50", 1, null], ["Pay 12.50 at 15:00", "Pay 12.50", 0, 900], ["Spend it on 12.50", "Spend it on 12.50", 0, null], ["Lunch at 12.30", "Lunch", 0, 750],
        ["Lunch tomorrow at 12.30", "Lunch", 1, 750], ["Lunch tomorrow 12.30", "Lunch", 1, 750], ["Lunch 12.30 tomorrow", "Lunch", 1, 750], ["Lunch 3.30pm", "Lunch", 0, 930], ["Lunch 3.30 pm", "Lunch", 0, 930],
        ["Call Sam on fri", "Call Sam", 1, null], ["Dentist sat 3pm", "Dentist", 2, 900], ["Dentist sat 3 pm", "Dentist", 2, 900], ["Dentist sat", "Dentist", 2, null], ["Watch the sun rise", "Watch the sun rise", 0, null], ["Watch the sun", "Watch the sun", 0, null],
        ["Get wed in Vegas", "Get wed in Vegas", 0, null], ["Sat exam", "Sat exam", 0, null], ["Saturday brunch", "brunch", 2, null], ["Brunch the saturday", "Brunch the", 2, null], ["Today read the Monday report", "read the Monday report", 0, null]]) same(s, e(s), [title, ahead, minutes]);
    const page = new Date(2026, 11, 30);
    same("page", [e("Lunch 13:00", page), e("Lunch today 13:00", page), e("Lunch tomorrow", page)], [["Lunch", 6, 780], ["Lunch", 0, 780], ["Lunch", 1, null]]);
    for (const [s, v] of [["25", 1500], ["10m", 600], ["1h 30m", 5400], ["1h30", 0], ["90s", 90], ["1:30", 90], ["5 min", 300], ["0", 0], ["abc", 0], ["99999999999h", 0], ["1.5h", 5400], ["2,5 min", 150], ["1..5h", 0], ["1.5", 0], ["", 0]]) same(s, duration(s), v);
    for (const [s, v] of [["Your code is 482913", "482913"], ["Verification code: 482 913", "482913"], ["Your order 482913 shipped", ""], ["Code AB12CD expires at 15:30", "AB12CD"], ["Login from 2026, code 7731", "7731"], ["Your code costs $4829.13", ""],
        ["Your code is 2024", "2024"], ["Login code: 2024", "2024"], ["Last login: 2024-12-25", ""], ["Login code: 2024-12-25", ""], ["New login in 2024", ""], ["Your code expires: 2026", ""], ["Your code is 4821, valid until 2026", "4821"],
        ["Your verification code is 48291. Questions? Call 800 555 0199", "48291"], ["Call +1 800-555-0199 if this login was not you", ""], ["Login code 482913 24-12-2026 14:30", "482913"], ["Login code 482 913, valid until 24.12.2026", "482913"]]) same(s, code(s), v);
    same("countdown", [countdown(65), countdown(3725)], ["1:05", "1:02:05"]);
    return bad;
}
