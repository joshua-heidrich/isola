// Number formatting shared by the Activity sheet, its rails and the
// process table.
.pragma library

function bytes(b, digits) {
    const d = digits === undefined ? 1 : digits;
    if (b >= 1073741824) return (b / 1073741824).toFixed(d) + " GB";
    if (b >= 1048576) return (b / 1048576).toFixed(d) + " MB";
    if (b >= 1024) return (b / 1024).toFixed(0) + " KB";
    return Math.round(b) + " B";
}

function rate(b) {
    if (b >= 1048576) return (b / 1048576).toFixed(1) + " MB/s";
    if (b >= 1024) return (b / 1024).toFixed(0) + " KB/s";
    return Math.round(b) + " B/s";
}

function uptime(sec) {
    const d = Math.floor(sec / 86400), h = Math.floor(sec % 86400 / 3600), m = Math.floor(sec % 3600 / 60);
    return d > 0 ? d + "d " + h + "h" : h > 0 ? h + "h " + m + "m" : m + "m";
}

function pct(v) { return Math.round(v) + "%"; }
