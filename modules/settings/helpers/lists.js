.pragma library

// Same length and the same items in the same order (strict equality). Pages use it
// to keep a list property stable, so delegates are not rebuilt on unrelated changes.
function sameItems(a, b) {
    if (a.length !== b.length)
        return false;
    for (let i = 0; i < a.length; i++) {
        if (a[i] !== b[i])
            return false;
    }
    return true;
}
