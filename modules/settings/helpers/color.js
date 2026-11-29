.pragma library

// Color strings are "#RRGGBB" or "#AARRGGBB" (Qt order).

function _lum(hex) {
    var h = String(hex).replace("#", "");
    if (h.length === 8)
        h = h.substring(2);
    var r = parseInt(h.substring(0, 2), 16) / 255, g = parseInt(h.substring(2, 4), 16) / 255, b = parseInt(h.substring(4, 6), 16) / 255;
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

// Readable ink for text drawn on top of `hex`.
function inkFor(hex, dark, light) {
    return _lum(hex) > 0.55 ? dark : light;
}

function same(a, b) {
    return String(a).toLowerCase() === String(b).toLowerCase();
}

function parseHex(text) {
    var t = String(text).trim();
    if (t[0] !== "#")
        t = "#" + t;
    if (/^#[0-9a-fA-F]{3}$/.test(t))
        return "#" + t[1] + t[1] + t[2] + t[2] + t[3] + t[3];
    if (/^#[0-9a-fA-F]{6}$/.test(t) || /^#[0-9a-fA-F]{8}$/.test(t))
        return t.toLowerCase();
    return "";
}
