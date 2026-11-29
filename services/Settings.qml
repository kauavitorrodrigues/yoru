pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string configDir: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
    property string filePath: configDir + "/yoru/settings.json"
    property bool ready: false

    // Emitted for every leaf written through set() (also by reset / restoreSnapshot).
    signal changed(string path)

    property alias general: settingsJsonAdapter.general
    property alias profile: settingsJsonAdapter.profile
    property alias layout: settingsJsonAdapter.layout
    property alias modules: settingsJsonAdapter.modules
    property alias appearance: settingsJsonAdapter.appearance
    property alias performance: settingsJsonAdapter.performance

    // Preset values per profile. "full" applies none (the individual settings win);
    // "balanced" and "lite" override them, and any explicit `performance.*` value
    // overrides the preset in turn. A key missing from a preset falls back to the
    // regular setting.
    readonly property var performancePresets: ({
            "full": {},
            "balanced": {
                "dockPreview": "static",
                "dockPreviewMaxWindows": 3,
                "thumbWorkers": 2,
                "maxSourcePixels": 80000000
            },
            "lite": {
                "dockPreview": "off",
                "dockPreviewMaxWindows": 3,
                "visualizer": false,
                "animatedPreview": false,
                "thumbWorkers": 1,
                "maxSourcePixels": 40000000,
                "screens": ["primary"],
                "memoryPollMs": 10000
            }
        })
    readonly property var activePreset: performancePresets[performance.profile] ?? ({})

    // explicit performance.* value > profile preset > regular setting
    function perf(override, key, fallback) {
        if (override !== null && override !== undefined)
            return override;
        const preset = activePreset[key];
        return preset !== undefined ? preset : fallback;
    }

    readonly property string dockPreview: perf(performance.dockPreview, "dockPreview", layout.dock.preview)
    readonly property int dockPreviewMaxWindows: perf(performance.dockPreviewMaxWindows, "dockPreviewMaxWindows", layout.dock.previewMaxWindows)
    readonly property bool visualizer: perf(performance.player.visualizer, "visualizer", modules.player.visualizer)
    readonly property bool animatedPreview: perf(performance.wallpaper.animatedPreview, "animatedPreview", true)
    readonly property int thumbWorkers: perf(performance.wallpaper.thumbWorkers, "thumbWorkers", 2)
    readonly property real maxSourcePixels: perf(performance.wallpaper.maxSourcePixels, "maxSourcePixels", 100000000)
    readonly property int memoryPollMs: perf(performance.topbar.memoryPollMs, "memoryPollMs", layout.topbar.memoryPollMs)
    // [] or ["all"] = every monitor; ["primary"] = the first one; otherwise monitor names.
    readonly property var screenFilter: perf(performance.screens, "screens", [])

    // If none of the listed monitors is connected (e.g. the external one is
    // unplugged), fall back to the first screen so the dock is never lost.
    function screenEnabled(screen) {
        const f = screenFilter;
        if (!f || f.length === 0 || f.includes("all"))
            return true;
        const screens = Quickshell.screens;
        const matches = s => (f.includes("primary") && s === screens[0]) || f.includes(s.name);
        if (!screens.some(matches))
            return screen === screens[0];
        return matches(screen);
    }

    // ---- Path API ("modules.island.autoHide") ----------------------------------

    function _isObj(v) {
        return v !== null && typeof v === "object" && v.length === undefined;
    }

    function _isList(v) {
        return v !== null && typeof v === "object" && v.length !== undefined;
    }

    // Walks a dotted path from `base`; returns { ok, parent, key, value }.
    function _walk(base, path) {
        const keys = String(path).split(".");
        let obj = base;
        for (let i = 0; i < keys.length - 1; i++) {
            obj = _isObj(obj) ? obj[keys[i]] : undefined;
            if (!_isObj(obj))
                return {
                    ok: false
                };
        }
        const key = keys[keys.length - 1];
        if (!key || !_isObj(obj) || typeof obj[key] === "function" || key === "objectName")
            return {
                ok: false
            };
        const value = obj[key];
        return {
            ok: value !== undefined,
            parent: obj,
            key: key,
            value: value
        };
    }

    function _equal(a, b) {
        if (_isList(a) !== _isList(b))
            return false;
        if (_isList(a) && _isList(b)) {
            if (a.length !== b.length)
                return false;
            for (let i = 0; i < a.length; i++) {
                if (!_equal(a[i], b[i]))
                    return false;
            }
            return true;
        }
        if (_isObj(a) || _isObj(b))
            return a === b;
        return a === b || (a !== null && b !== null && a !== undefined && b !== undefined && String(a) === String(b));
    }

    function _copy(v) {
        return _isList(v) ? Array.prototype.slice.call(v) : v;
    }

    function _leaves(obj, prefix, out) {
        for (const k in obj) {
            if (k === "objectName" || typeof obj[k] === "function")
                continue;
            const v = obj[k];
            if (_isObj(v))
                _leaves(v, prefix + k + ".", out);
            else
                out.push(prefix + k);
        }
        return out;
    }

    function get(path) {
        const r = _walk(settingsJsonAdapter, path);
        if (!r.ok) {
            console.warn("Settings.get: unknown path '" + path + "'");
            return undefined;
        }
        return r.value;
    }

    // Used by TaskbarApps.togglePin (right-click on a dock icon pins/unpins it).
    function setDockPinnedApps(apps) {
        set("layout.dock.pinnedApps", apps);
    }

    function set(path, value) {
        const r = _walk(settingsJsonAdapter, path);
        if (!r.ok || _isObj(r.value)) {
            console.warn("Settings.set: unknown or non-leaf path '" + path + "'");
            return;
        }
        r.parent[r.key] = _copy(value);
        changed(path);
        if (path === "modules.workspaces.maxCount" || path === "modules.workspaces.defaultCount")
            _settleWorkspaces(path === "modules.workspaces.maxCount");
    }

    // defaultCount never exceeds maxCount: whichever one was just written wins.
    function _settleWorkspaces(changedMax) {
        const ws = settingsJsonAdapter.modules.workspaces;
        if (ws.defaultCount <= ws.maxCount)
            return;
        if (changedMax)
            ws.defaultCount = Math.max(1, ws.maxCount);
        else
            ws.maxCount = ws.defaultCount;
    }

    function defaultValue(path) {
        const r = _walk(SettingsDefaults.tree, path);
        if (!r.ok) {
            console.warn("Settings.defaultValue: unknown path '" + path + "'");
            return undefined;
        }
        return r.value;
    }

    function isDefault(path) {
        const cur = _walk(settingsJsonAdapter, path);
        const def = _walk(SettingsDefaults.tree, path);
        if (!cur.ok || !def.ok)
            return true;
        return _equal(cur.value, def.value);
    }

    function reset(path) {
        const def = _walk(SettingsDefaults.tree, path);
        if (!def.ok || _isObj(def.value)) {
            console.warn("Settings.reset: unknown or non-leaf path '" + path + "'");
            return;
        }
        set(path, def.value);
    }

    // Resets every leaf under `prefix` (a section path, or a single leaf).
    function resetSection(prefix) {
        const def = _walk(SettingsDefaults.tree, prefix);
        if (!def.ok) {
            console.warn("Settings.resetSection: unknown path '" + prefix + "'");
            return;
        }
        const paths = _isObj(def.value) ? _leaves(def.value, prefix + ".", []) : [prefix];
        for (const p of paths)
            reset(p);
    }

    // Every leaf path under `prefix` in the schema (a leaf prefix yields itself).
    function leavesOf(prefix) {
        const def = _walk(SettingsDefaults.tree, prefix);
        if (!def.ok)
            return [];
        return _isObj(def.value) ? _leaves(def.value, prefix + ".", []) : [prefix];
    }

    // True when every leaf under `prefix` is at its default. Reactive in bindings
    // (it reads the live values).
    function isSectionDefault(prefix) {
        const paths = leavesOf(prefix);
        for (let i = 0; i < paths.length; i++) {
            if (!isDefault(paths[i]))
                return false;
        }
        return true;
    }

    // Current values of every leaf under the given prefixes: { path: value }.
    function snapshot(prefixes) {
        const out = {};
        for (const pre of prefixes) {
            for (const p of leavesOf(pre))
                out[p] = _copy(get(p));
        }
        return out;
    }

    // Writes a snapshot() result back.
    function restoreSnapshot(snap) {
        for (const p in snap)
            set(p, snap[p]);
    }

    // Re-reads the file from disk, keeping any edit still waiting to be written.
    function reload() {
        fileReloadTimer.stop();
        if (fileWriteTimer.running) {
            fileWriteTimer.stop();
            settingsFileView.writeAdapter();
        }
        settingsFileView.reload();
    }

    // Time of our own last write: the watcher event it causes must not reload the
    // file over a value set in the meantime.
    property double _lastWrite: 0

    Timer {
        id: fileReloadTimer
        interval: 80
        repeat: false
        onTriggered: {
            // A write is pending: it is newer than the file, so it wins.
            if (fileWriteTimer.running)
                return;
            settingsFileView.reload();
        }
    }

    Timer {
        id: fileWriteTimer
        interval: 80
        repeat: false
        onTriggered: {
            root._lastWrite = Date.now();
            settingsFileView.writeAdapter();
        }
    }

    FileView {
        id: settingsFileView
        path: root.filePath
        watchChanges: true

        onFileChanged: {
            if (fileWriteTimer.running || Date.now() - root._lastWrite < 300)
                return;
            fileReloadTimer.restart();
        }
        onAdapterUpdated: fileWriteTimer.restart()
        onLoaded: root.ready = true
        onLoadFailed: error => {
            if (error == FileViewError.FileNotFound) {
                // Bootstrap settings file with adapter defaults.
                fileWriteTimer.restart();
                root.ready = true;
            }
        }

        adapter: SettingsTree {
            id: settingsJsonAdapter
        }
    }
}
