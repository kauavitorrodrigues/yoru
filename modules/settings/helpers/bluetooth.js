.pragma library

function isKnown(d) {
    return d.paired || d.bonded || d.connected;
}

function hasRealName(d) {
    const n = d.name || "";
    return n.length > 0 && !/^([0-9a-f]{2}[-:]){5}[0-9a-f]{2}$/i.test(n);
}

function byName(a, b) {
    return (a.name || "").toLowerCase().localeCompare((b.name || "").toLowerCase());
}

function glyphFor(icon) {
    const i = icon || "";
    if (i.indexOf("headset") >= 0 || i.indexOf("headphone") >= 0)
        return "󰋋";
    if (i.indexOf("speaker") >= 0 || i.indexOf("audio") >= 0)
        return "󰓃";
    if (i.indexOf("keyboard") >= 0)
        return "󰌌";
    if (i.indexOf("mouse") >= 0 || i.indexOf("tablet") >= 0)
        return "󰍽";
    if (i.indexOf("gaming") >= 0)
        return "󰊴";
    if (i.indexOf("phone") >= 0)
        return "󰏲";
    if (i.indexOf("computer") >= 0)
        return "󰟀";
    return "󰂯";
}
