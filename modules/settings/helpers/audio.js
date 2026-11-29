.pragma library
.import "../consts/audio.js" as AudioConsts

function isInternal(n) {
    const name = n.name || "";
    return name === AudioConsts.INTERNAL_SINK || name.indexOf(AudioConsts.INTERNAL_STREAM_PREFIX) >= 0;
}

function label(n) {
    return n.nickname || n.description || n.name || "";
}

function findByName(list, name) {
    for (let i = 0; i < list.length; i++) {
        if (list[i].name === name)
            return list[i];
    }
    return null;
}

function optionsFor(list, current) {
    const opts = list.map(n => ({
        value: n.name,
        label: label(n)
    }));
    if (current && !opts.some(o => o.value === current.name))
        opts.push({
            value: current.name,
            label: label(current)
        });
    return opts;
}

function speakerGlyph(audio) {
    if (!audio || audio.muted || audio.volume <= 0)
        return "";
    return audio.volume < 0.5 ? "" : "";
}

function appName(n) {
    const p = n.properties || {};
    return p["application.name"] || n.nickname || n.description || n.name || "";
}
