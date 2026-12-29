.pragma library
// When the sun is up: local hours of its highest point, and half the length of
// the day. Good to a few minutes, which is plenty for a picture.
function day(date, place) {
    const n = (date - new Date(date.getFullYear(), 0, 0)) / 864e5;
    const b = 2 * Math.PI * (n - 81) / 364;
    const zone = -date.getTimezoneOffset() / 60;
    const lat = (place ? place.latitude : 45) * Math.PI / 180;
    const lon = place ? place.longitude : zone * 15;
    const eot = (9.87 * Math.sin(2 * b) - 7.53 * Math.cos(b) - 1.5 * Math.sin(b)) / 60;
    const dec = -0.409 * Math.cos(2 * Math.PI * (n + 10) / 365);
    const c = Math.max(-0.99, Math.min(0.99, -Math.tan(lat) * Math.tan(dec)));
    return { noon: 12 - lon / 15 + zone - eot, half: Math.acos(c) * 12 / Math.PI };
}
// { day, along }: which of the two lights is up, and how far along its way (0..1)
function now(date, place) {
    const d = day(date, place), h = date.getHours() + date.getMinutes() / 60;
    const since = ((h - d.noon + d.half) % 24 + 24) % 24;
    return since < 2 * d.half ? { day: true, along: since / (2 * d.half) }
        : { day: false, along: (since - 2 * d.half) / (24 - 2 * d.half) };
}
