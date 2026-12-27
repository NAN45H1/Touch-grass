.pragma library
// Reads what the web pages send

// GitHub's public calendar of contributions: { "2026-12-24": { level: 3, count: 13 } }
function contributions(html) {
    const attr = (tag, k) => (tag.split(k + '="')[1] || "").split('"')[0], counts = {}, days = {};
    for (const t of html.split("<tool-tip").slice(1)) counts[attr(t.split(">")[0], "for")] = parseInt((t.split(">")[1] || "").trim().replace(/,/g, "")) || 0;
    for (const t of html.split("<td").slice(1)) {
        const tag = t.split(">")[0], day = attr(tag, "data-date");
        if (/^\d{4}-\d\d-\d\d$/.test(day)) days[day] = { level: Math.max(0, Math.min(4, parseInt(attr(tag, "data-level")) || 0)), count: counts[attr(tag, "id")] || 0 };
    }
    return days;
}
function sky(code) {
    return code <= 1 ? "Clear" : code === 2 ? "Partly cloudy" : code === 45 || code === 48 ? "Fog" : (code >= 51 && code <= 67) || (code >= 80 && code <= 82) ? "Rain"
        : (code >= 71 && code <= 77) || code === 85 || code === 86 ? "Snow" : code >= 95 ? "Storm" : "Cloudy";
}
// Open-Meteo's forecast, or null
function weather(text) {
    try {
        const j = JSON.parse(text), c = j.current, from = Math.max(0, j.hourly.time.findIndex(t => t.slice(0, 13) === c.time.slice(0, 13)));
        return { temp: c.temperature_2m, feels: c.apparent_temperature, wind: c.wind_speed_10m, humidity: c.relative_humidity_2m, sky: sky(c.weather_code), day: c.is_day === 1,
            hours: [0, 1, 2, 3, 4, 5, 6].map(n => from + n * 2).filter(i => i < j.hourly.time.length).map(i => ({ hour: parseInt(j.hourly.time[i].slice(11, 13)), temp: j.hourly.temperature_2m[i], sky: sky(j.hourly.weather_code[i]), rain: j.hourly.precipitation_probability[i] || 0 })),
            days: j.daily.time.slice(0, 5).map((d, i) => ({ date: d, low: j.daily.temperature_2m_min[i], high: j.daily.temperature_2m_max[i], sky: sky(j.daily.weather_code[i]) })) };
    } catch (e) { return null; }
}
// Open-Meteo's answer to the name of a town
function towns(text) {
    try { return (JSON.parse(text).results || []).slice(0, 6).map(t => ({ name: String(t.name), region: [t.admin1, t.country].filter(x => x).join(", "), lat: Number(t.latitude), lon: Number(t.longitude) })); } catch (e) { return []; }
}
// A limit now: after its reset nothing is used. `gone` is the part of its time that has passed, `out` the seconds until it is used up at this pace, or null.
function limit(w, now) {
    const left = w.resets - now, over = w.resets > 0 && left <= 0, gone = w.length - left, known = left > 0 && gone >= 0 && w.length > 0, empty = (100 - w.used) * gone / w.used;
    return { label: w.label || "", length: w.length, used: over ? 0 : w.used, resets: w.resets, gone: known ? gone / w.length : null, out: known && gone > w.length / 20 && w.used > 1 && empty < left ? Math.max(0, empty) : null };
}
function limitName(w) { const days = Math.floor(w.length / 86400); return w.label || (!w.length ? "Limit" : days <= 1 ? "Session" : days <= 10 ? "Week" : "Month"); }
// The one limit that stands for an account; one on everything says more than one on a single model
function main(limits, which) {
    const whole = limits.filter(w => !w.label), least = f => (whole.length ? whole : limits).reduce((a, b) => !a || f(b) < f(a) ? b : a, null);
    return least(which === "session" ? w => w.length : which === "week" ? w => Math.abs(w.length - 604800) : w => -w.used);
}
// Unless told otherwise, the first account of each of the first three services is on the bar
function seats(plans, chosen) {
    const makers = [];
    return plans.map(p => { const first = !makers.includes(p.maker); if (first) makers.push(p.maker); return chosen[p.id] || (first && makers.length <= 3 ? "bar" : "panel"); });
}
function bytes(n) {
    const [v, u] = n >= 1e12 ? [n / 1099511627776, "TB"] : n >= 1e9 ? [n / 1073741824, "GB"] : n >= 1e6 ? [n / 1048576, "MB"] : [n / 1024, "KB"];
    return (v >= 100 || u === "KB" ? v.toFixed(0) : v.toFixed(1)) + " " + u;
}
function span(secs) {
    if (secs >= 1 && secs < 60) return Math.floor(secs) + "s";
    const m = Math.floor((Math.max(secs, 0) + 30) / 60);
    return m >= 1440 ? Math.floor(m / 1440) + "d " + Math.floor(m / 60) % 24 + "h" : m >= 60 ? Math.floor(m / 60) + "h " + m % 60 + "m" : m + "m";
}
