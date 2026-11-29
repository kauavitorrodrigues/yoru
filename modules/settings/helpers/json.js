.pragma library

function isObject(v) {
    return v !== null && typeof v === "object" && !Array.isArray(v);
}

function lookup(obj, path) {
    let cur = obj;
    for (const k of path.split(".")) {
        if (!isObject(cur) || !(k in cur))
            return undefined;
        cur = cur[k];
    }
    return cur;
}

function leavesOfJson(obj, prefix, out) {
    for (const k in obj) {
        if (isObject(obj[k]))
            leavesOfJson(obj[k], prefix + k + ".", out);
        else
            out.push(prefix + k);
    }
    return out;
}
