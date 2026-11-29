.pragma library
.import "../consts/settingsImport.js" as ImportConsts

// Validation of one imported settings.json value against its setting.

function isStringList(v) {
    return Array.isArray(v) && v.every(x => typeof x === "string");
}

function isHexColor(v) {
    return /^#([0-9a-fA-F]{3,4}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(v);
}

function clampNumber(path, def, v) {
    let lo = 0;
    let hi = ImportConsts.MAX_NUMBER;
    const isInt = Number.isInteger(def);
    if (path === "appearance.motion.speed") {
        lo = ImportConsts.MOTION_SPEED_RANGE[0];
        hi = ImportConsts.MOTION_SPEED_RANGE[1];
    } else if (path.startsWith("appearance.animationCurves.")) {
        hi = ImportConsts.CURVE_MAX;
    } else if (!isInt && def <= 1) {
        hi = 1;
    } else if (def > 0) {
        lo = isInt ? 1 : ImportConsts.MIN_POSITIVE_FRACTION;
    }
    const n = Math.min(hi, Math.max(lo, v));
    return isInt ? Math.round(n) : n;
}

function validLanguage(code, languages) {
    const l = languages;
    for (let i = 0; i < l.length; i++) {
        if (l[i].code === code)
            return true;
    }
    return false;
}

// Checks one imported value against its setting: { ok, value } (value is the
// clamped / rounded one). Not ok = counted as skipped.
function validate(path, def, v, languages) {
    const bad = {
        "ok": false
    };
    const good = x => ({
        "ok": true,
        "value": x
    });
    if (def === null) {
        if (v === null)
            return good(v);
        if (path === "performance.screens")
            return isStringList(v) ? good(v) : bad;
        if (path === "performance.dockPreview")
            return ImportConsts.enums[path].includes(v) ? good(v) : bad;
        if (ImportConsts.perfBooleans.includes(path))
            return typeof v === "boolean" ? good(v) : bad;
        const nb = ImportConsts.perfNumbers[path];
        if (nb)
            return typeof v === "number" && isFinite(v) ? good(Math.round(Math.min(nb[1], Math.max(nb[0], v)))) : bad;
        return bad;
    }
    if (typeof def === "object" && def.length !== undefined)
        return isStringList(v) ? good(v) : bad;
    if (typeof def === "number") {
        if (typeof v !== "number" || !isFinite(v))
            return bad;
        return good(clampNumber(path, def, v));
    }
    if (typeof v !== typeof def)
        return bad;
    if (typeof v === "string") {
        if (ImportConsts.enums[path])
            return ImportConsts.enums[path].includes(v) ? good(v) : bad;
        if (path === "general.language")
            return validLanguage(v, languages) ? good(v) : bad;
        if (path === "appearance.theme")
            return /^[a-z0-9][a-z0-9-]*$/.test(v) ? good(v) : bad;
        if (path.startsWith("appearance.colors."))
            return v === "transparent" || isHexColor(v) ? good(v) : bad;
    }
    return good(v);
}
