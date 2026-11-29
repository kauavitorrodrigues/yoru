pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Qt.labs.folderlistmodel

// Themes: named looks (colors, fonts, radii and an optional wallpaper) stored as
// one JSON file each.
//
//   Built-in   <shell>/themes/<id>.json          read-only, shipped with Yoru
//   User       ~/.config/yoru/themes/<id>.json   created and edited from Settings
//
// File format (every field is optional; a missing key uses the factory default):
//
//   {
//     "name": "Display name",
//     "version": 1,
//     "wallpaper": "" | "/absolute/path/to/image.png",
//     "colors": { "<appearance.colors.* key>": "#aarrggbb", ... },
//     "fonts":  { "ui": "Inter", "primary": "JetBrainsMono Nerd Font",
//                 "sizes": { "xs": 8, "sm": 12, "md": 13, "base": 14 } },
//     "radii":  { "<path under appearance.sizing>": px, ... }   e.g. "dock.radius": 18
//   }
//
// Opacity lives in the alpha of the surface colors. The id is the file name
// without ".json" (a slug of the name for themes made in Settings); it is never
// equal to a built-in id.
//
// Edit model: with a user theme active, any change to a covered setting is also
// written to its file (debounced). With a built-in active, the change only marks
// the theme "modified". Nothing is ever applied automatically: the settings stay
// exactly as they are until apply() is called.
//
// The service must be referenced by an always-alive object (ThemeController) so
// it keeps watching the folder while the settings window is closed.
Singleton {
    id: root

    readonly property var builtinIds: ["yoru", "graphite", "midnight", "solid"]
    // Radius-like tokens a theme may set, relative to appearance.sizing.
    readonly property var radiusKeys: ["dock.radius", "dock.previewRadius", "dock.icons.hoverRadius", "topbar.cardRadius", "island.radius", "settings.radius", "settings.sidebarItemRadius", "settings.tileRadius", "settings.controlRadius", "settings.cardRadius", "settings.popupRadius", "wallpaper.overlayRadius", "wallpaper.itemRadius"]

    readonly property string userDir: Settings.configDir + "/yoru/themes"
    readonly property string activeId: Settings.get("appearance.theme")

    // [{ id, name, builtin, wallpaper, sparse, values, colors }]: `values` holds
    // every covered path (theme value or factory default), `colors` the same for
    // appearance.colors keyed by token name.
    property var themes: []
    readonly property var activeTheme: byId(activeId)
    readonly property bool activeIsUser: activeTheme !== null && !activeTheme.builtin
    // The active theme's values differ from the current settings.
    readonly property bool isModified: {
        const t = byId(activeId);
        if (!t)
            return false;
        for (const p of coveredPaths) {
            if (!_same(Settings.get(p), t.values[p]))
                return true;
        }
        return false;
    }
    readonly property bool ready: themes.length > 0

    readonly property var coveredPaths: {
        const out = Settings.leavesOf("appearance.colors").filter(p => p !== "appearance.colors.transparent");
        out.push("appearance.fonts.ui", "appearance.fonts.primary");
        for (const k of ["xs", "sm", "md", "base"])
            out.push("appearance.fonts.sizes." + k);
        for (const k of radiusKeys)
            out.push("appearance.sizing." + k);
        return out;
    }
    readonly property var _covered: {
        const m = {};
        for (const p of coveredPaths)
            m[p] = true;
        return m;
    }

    property var _builtin: ({})
    property var _users: ({})
    property var _written: ({}) // id -> recent texts we wrote (their file events are ours)
    property var _writtenAt: ({})
    property bool _applying: false
    property string _dirtyId: ""
    property string _queryId: ""
    property string _pendingWallpaper: ""
    property var _writes: []

    // ---- Lookup -----------------------------------------------------------------

    function byId(id) {
        for (const t of themes) {
            if (t.id === id)
                return t;
        }
        return null;
    }

    function _same(a, b) {
        return String(a).toLowerCase() === String(b).toLowerCase();
    }

    // Ids, in picker order (built-ins first).
    function ids() {
        return themes.map(t => t.id);
    }

    function slug(name) {
        const s = String(name).toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "");
        return s.length > 0 ? s : "theme";
    }

    function _uniqueId(name) {
        const base = slug(name);
        let id = base;
        for (let n = 2; builtinIds.includes(id) || _users[id] !== undefined; n++)
            id = base + "-" + n;
        return id;
    }

    function filePath(id) {
        const t = byId(id);
        return t && t.builtin ? Quickshell.shellPath("themes/" + id + ".json") : userDir + "/" + id + ".json";
    }

    // ---- Parsing / serialising ----------------------------------------------------

    function _put(sparse, path, v) {
        if (!_covered[path])
            return;
        const def = Settings.defaultValue(path);
        if (typeof def === "number") {
            if (typeof v !== "number" || !isFinite(v))
                return;
            sparse[path] = Math.round(v);
        } else if (typeof v === "string" && v.length > 0) {
            sparse[path] = v;
        }
    }

    function _parse(id, text, builtin) {
        let j;
        try {
            j = JSON.parse(text);
        } catch (e) {
            return null;
        }
        if (j === null || typeof j !== "object" || Array.isArray(j))
            return null;
        const sparse = {};
        const obj = v => v !== null && typeof v === "object" && !Array.isArray(v) ? v : {};
        for (const k in obj(j.colors))
            _put(sparse, "appearance.colors." + k, j.colors[k]);
        const f = obj(j.fonts);
        _put(sparse, "appearance.fonts.ui", f.ui);
        _put(sparse, "appearance.fonts.primary", f.primary);
        for (const k in obj(f.sizes))
            _put(sparse, "appearance.fonts.sizes." + k, f.sizes[k]);
        for (const k in obj(j.radii))
            _put(sparse, "appearance.sizing." + k, j.radii[k]);
        return {
            "id": id,
            "name": typeof j.name === "string" && j.name.trim().length > 0 ? j.name.trim() : id,
            "builtin": builtin,
            "wallpaper": typeof j.wallpaper === "string" ? j.wallpaper : "",
            "sparse": sparse
        };
    }

    function _serialize(e) {
        const out = {
            "name": e.name,
            "version": 1,
            "wallpaper": e.wallpaper
        };
        const colors = {}, fonts = {}, sizes = {}, radii = {};
        for (const p of coveredPaths) {
            const v = e.sparse[p];
            if (v === undefined)
                continue;
            if (p.startsWith("appearance.colors."))
                colors[p.substring(18)] = v;
            else if (p.startsWith("appearance.fonts.sizes."))
                sizes[p.substring(23)] = v;
            else if (p.startsWith("appearance.fonts."))
                fonts[p.substring(17)] = v;
            else
                radii[p.substring(18)] = v;
        }
        if (Object.keys(colors).length > 0)
            out.colors = colors;
        if (Object.keys(sizes).length > 0)
            fonts.sizes = sizes;
        if (Object.keys(fonts).length > 0)
            out.fonts = fonts;
        if (Object.keys(radii).length > 0)
            out.radii = radii;
        return JSON.stringify(out, null, 2) + "\n";
    }

    function _resolve(e) {
        const values = {}, colors = {};
        for (const p of coveredPaths)
            values[p] = e.sparse[p] !== undefined ? e.sparse[p] : Settings.defaultValue(p);
        for (const p of coveredPaths) {
            if (p.startsWith("appearance.colors."))
                colors[p.substring(18)] = values[p];
        }
        return {
            "id": e.id,
            "name": e.name,
            "builtin": e.builtin,
            "wallpaper": e.wallpaper,
            "sparse": e.sparse,
            "values": values,
            "colors": colors
        };
    }

    function _rebuild() {
        const list = [];
        for (const id of builtinIds) {
            if (_builtin[id])
                list.push(_resolve(_builtin[id]));
        }
        const users = Object.values(_users).sort((a, b) => a.name.localeCompare(b.name));
        for (const e of users)
            list.push(_resolve(e));
        themes = list;
    }

    // Current values of every covered setting that differs from the default.
    function _sparseFromSettings() {
        const sparse = {};
        for (const p of coveredPaths) {
            const v = Settings.get(p);
            if (!_same(v, Settings.defaultValue(p)))
                sparse[p] = v;
        }
        return sparse;
    }

    // ---- Applying ---------------------------------------------------------------

    function _applyValues(t) {
        _applying = true;
        for (const p of coveredPaths) {
            if (!_same(Settings.get(p), t.values[p]))
                Settings.set(p, t.values[p]);
        }
        _applying = false;
    }

    // Applies a theme: its values replace the covered settings and its wallpaper
    // (if any) is set. Returns a snapshot of what was replaced (for Undo), or null.
    function apply(id) {
        const t = byId(id);
        if (!t)
            return null;
        _flushSave();
        const snap = Settings.snapshot(["appearance.theme"].concat(coveredPaths));
        Settings.set("appearance.theme", id);
        _applyValues(t);
        _applyWallpaper(t.wallpaper);
        return snap;
    }

    function next() {
        if (themes.length === 0)
            return "";
        let i = 0;
        for (; i < themes.length; i++) {
            if (themes[i].id === activeId)
                break;
        }
        const id = themes[(i + 1) % themes.length].id;
        apply(id);
        return id;
    }

    function _applyWallpaper(path) {
        if (!path || path.length === 0)
            return;
        if (wallpaperProc.running) {
            _pendingWallpaper = path;
            return;
        }
        wallpaperProc.command = ["sh", "-c", "[ -f \"$1\" ] && awww img \"$1\" 2>/dev/null", "sh", path];
        wallpaperProc.running = true;
    }

    // ---- Editing ----------------------------------------------------------------

    function create(name) {
        _flushSave();
        const id = _uniqueId(name);
        const e = {
            "id": id,
            "name": String(name).trim().length > 0 ? String(name).trim() : id,
            "builtin": false,
            "wallpaper": "",
            "sparse": _sparseFromSettings()
        };
        _users[id] = e;
        _rebuild();
        _write(e);
        Settings.set("appearance.theme", id);
        _queryId = id;
        queryProc.running = true;
        return id;
    }

    function duplicate(id) {
        const t = byId(id);
        if (!t)
            return "";
        const name = I18n.tr("themes.copyName", {
            "name": t.name
        });
        const nid = _uniqueId(name);
        const e = {
            "id": nid,
            "name": name,
            "builtin": false,
            "wallpaper": t.wallpaper,
            "sparse": Object.assign({}, t.sparse)
        };
        _users[nid] = e;
        _rebuild();
        _write(e);
        return nid;
    }

    function rename(id, name) {
        const e = _users[id];
        const n = String(name).trim();
        if (!e || n.length === 0)
            return;
        _flushSave();
        e.name = n;
        _rebuild();
        _write(e);
    }

    function remove(id) {
        const e = _users[id];
        if (!e)
            return;
        if (id === activeId)
            apply("yoru");
        if (_dirtyId === id)
            saveTimer.stop();
        delete _users[id];
        delete _written[id];
        _rebuild();
        _enqueue(["rm", "-f", userDir + "/" + id + ".json"]);
    }

    function setWallpaper(id, path, applyNow) {
        const e = _users[id];
        if (!e)
            return;
        _flushSave();
        e.wallpaper = String(path ?? "");
        _rebuild();
        _write(e);
        if (applyNow === true)
            _applyWallpaper(e.wallpaper);
    }

    // Opens the themes folder in the file manager.
    function showFolder() {
        _enqueue(["mkdir", "-p", userDir]);
        _enqueue(["xdg-open", userDir]);
    }

    // ---- Persistence ---------------------------------------------------------------

    function _onSettingChanged(path) {
        if (_applying || !_covered[path])
            return;
        const t = byId(activeId);
        if (!t || t.builtin)
            return;
        _dirtyId = t.id;
        saveTimer.restart();
    }

    function _flushSave() {
        if (!saveTimer.running)
            return;
        saveTimer.stop();
        _saveDirty();
    }

    function _saveDirty() {
        const old = _users[_dirtyId];
        if (!old)
            return;
        const e = {
            "id": old.id,
            "name": old.name,
            "builtin": false,
            "wallpaper": old.wallpaper,
            "sparse": _sparseFromSettings()
        };
        if (_serialize(e) === _serialize(old))
            return;
        _users[e.id] = e;
        _rebuild();
        _write(e);
    }

    function _write(e) {
        const text = _serialize(e);
        const recent = (_written[e.id] ?? []).concat([text]);
        _written[e.id] = recent.slice(-8);
        _writtenAt[e.id] = Date.now();
        _enqueue(["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1.tmp\" && mv -f \"$1.tmp\" \"$1\"", "sh", userDir + "/" + e.id + ".json", text]);
    }

    function _enqueue(cmd) {
        _writes = _writes.concat([cmd]);
        _pump();
    }

    function _pump() {
        if (runner.running || _writes.length === 0)
            return;
        runner.command = _writes[0];
        _writes = _writes.slice(1);
        runner.running = true;
    }

    // A user theme file was loaded or changed on disk.
    function _onUserFile(id, text) {
        if (builtinIds.includes(id))
            return;
        if ((_written[id] ?? []).includes(text))
            return;
        const e = _parse(id, text, false);
        if (!e)
            return;
        const old = _users[id];
        if (old && _serialize(old) === _serialize(e))
            return;
        _users[id] = e;
        _rebuild();
        // Edited outside the app while active: follow the file.
        if (old && id === activeId) {
            _flushSave();
            _applyValues(byId(id));
            if (e.wallpaper !== old.wallpaper)
                _applyWallpaper(e.wallpaper);
        }
    }

    // Drops themes whose file is gone (deleted or renamed outside the app).
    function _purge() {
        const present = {};
        for (let i = 0; i < folder.count; i++)
            present[folder.get(i, "fileBaseName")] = true;
        let changed = false;
        for (const id in _users) {
            if (present[id] || Date.now() - (_writtenAt[id] ?? 0) < 3000)
                continue;
            delete _users[id];
            delete _written[id];
            changed = true;
        }
        if (changed)
            _rebuild();
    }

    // ---- Plumbing ----------------------------------------------------------------

    Connections {
        target: Settings
        function onChanged(path) {
            root._onSettingChanged(path);
        }
    }

    Timer {
        id: saveTimer
        interval: 300
        onTriggered: root._saveDirty()
    }

    Timer {
        id: purgeTimer
        interval: 400
        onTriggered: root._purge()
    }

    Process {
        id: runner
        onRunningChanged: if (!running)
            Qt.callLater(root._pump)
    }

    Process {
        id: wallpaperProc
        onRunningChanged: if (!running && root._pendingWallpaper.length > 0) {
            const p = root._pendingWallpaper;
            root._pendingWallpaper = "";
            root._applyWallpaper(p);
        }
    }

    // Wallpaper currently shown (same query the wallpaper picker uses).
    Process {
        id: queryProc
        command: ["sh", "-c", "awww query -j 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const id = root._queryId;
                root._queryId = "";
                try {
                    const outputs = Object.values(JSON.parse(text))[0] || [];
                    const img = outputs.length > 0 && outputs[0].displaying ? outputs[0].displaying.image : "";
                    if (id.length > 0 && img && root._users[id])
                        root.setWallpaper(id, img, false);
                } catch (e) {}
            }
        }
    }

    Process {
        command: ["mkdir", "-p", root.userDir]
        running: true
        onRunningChanged: if (!running)
            folder.folder = "file://" + root.userDir.split("/").map(encodeURIComponent).join("/")
    }

    FolderListModel {
        id: folder
        nameFilters: ["*.json"]
        showDirs: false
        onCountChanged: purgeTimer.restart()
    }

    Instantiator {
        model: folder
        delegate: FileView {
            id: file
            required property string fileBaseName
            required property string filePath
            path: filePath
            watchChanges: true
            printErrors: false
            onFileChanged: reload()
            onLoaded: root._onUserFile(fileBaseName, text())
        }
    }

    Instantiator {
        model: root.builtinIds
        delegate: FileView {
            required property string modelData
            path: Quickshell.shellPath("themes/" + modelData + ".json")
            blockLoading: true
            printErrors: false
            onLoaded: {
                const e = root._parse(modelData, text(), true);
                if (e) {
                    root._builtin[modelData] = e;
                    root._rebuild();
                }
            }
        }
    }
}
