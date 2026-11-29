.pragma library

// Plain filesystem path from a file dialog's URL ("file:///a%20b" -> "/a b").
function fromFileUrl(url) {
    let p = String(url);
    if (p.startsWith("file://"))
        p = decodeURIComponent(p.substring(7));
    return p;
}

// Last segment of a path ("/a/b/c.png" -> "c.png").
function baseName(path) {
    const i = path.lastIndexOf("/");
    return i >= 0 ? path.substring(i + 1) : path;
}
