pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Disk cache for remote images (profile avatar, album art).
//
//   ImageCache.source(url)  -> a URL for Image.source. Local paths ("/", "~", file://)
//                              come back as file URLs. For https links: the cached copy
//                              when there is one, otherwise the link itself while a
//                              background download starts. Reading it inside a binding
//                              keeps the binding fresh when a new copy lands.
//   ImageCache.warm(url)    -> pre-fetch (no-op for local paths or cached, fresh links).
//
// Copies live in $XDG_CACHE_HOME/yoru/images/<md5(url)>; <hash>.etag and <hash>.meta
// (its mtime = last check) sit beside them. A cached link is revalidated at most once
// per 24h with a conditional request; a failed download keeps the previous copy.
//
// Housekeeping: shortly after startup the folder is pruned (low priority): images not
// used for 30 days go, then the least recently used ones until it is under ~100 MB.
// "Used" = the .meta mtime (touched on every download or revalidation, at most daily
// while the image is being shown). The current avatar's files are never pruned.
// ImageCache.clearAll() empties the folder; usageBytes / refreshUsage() feed the
// Advanced page.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME") ?? ""
    readonly property string cacheHome: {
        const x = Quickshell.env("XDG_CACHE_HOME") ?? "";
        return x.length > 0 ? x : home + "/.cache";
    }
    readonly property string dir: cacheHome + "/yoru/images"
    readonly property int maxConcurrent: 2
    readonly property real recheckMs: 24 * 60 * 60 * 1000
    readonly property real retryMs: 5 * 60 * 1000
    readonly property real maxAgeMs: 30 * 24 * 60 * 60 * 1000
    readonly property real maxBytes: 100 * 1024 * 1024
    readonly property int pruneDelayMs: 20000

    // Bytes used on disk (set by refreshUsage()), -1 until measured.
    property real usageBytes: -1

    // True once the cache folder has been listed; before that nothing is downloaded.
    property bool ready: false
    // hash -> true for files that exist; hash -> ms of the last check.
    property var _have: ({})
    property var _checked: ({})
    // hash -> { size, mtime } of the image file itself (for pruning).
    property var _files: ({})
    // hash -> counter, bumped when a new copy lands (cache-buster for Qt's pixmap cache).
    property var _rev: ({})
    // hash -> ms of the last failed attempt (in memory only).
    property var _failed: ({})
    property var _queue: []
    property var _queued: ({})
    property int _active: 0

    readonly property string avatar: Settings.profile.avatar
    onAvatarChanged: warm(avatar)
    onReadyChanged: warm(avatar)

    function isLocal(url) {
        return url.startsWith("/") || url.startsWith("~") || url.startsWith("file://");
    }

    function localUrl(path) {
        if (path.startsWith("file://"))
            return path;
        if (path === "~" || path.startsWith("~/"))
            path = home + path.substring(1);
        return "file://" + path;
    }

    function isRemote(url) {
        return url.startsWith("https://");
    }

    function hashOf(url) {
        return Qt.md5(url);
    }

    function source(url) {
        try {
            url = String(url ?? "").trim();
            if (url.length === 0)
                return "";
            if (isLocal(url))
                return localUrl(url);
            if (!isRemote(url))
                return "";
            const h = hashOf(url);
            if (ready) {
                if (_have[h] === true) {
                    if (Date.now() - (_checked[h] ?? 0) > recheckMs)
                        Qt.callLater(() => root._enqueue(url));
                    return "file://" + dir.split("/").map(encodeURIComponent).join("/") + "/" + h + "?r=" + (_rev[h] ?? 0);
                }
                Qt.callLater(() => root._enqueue(url));
            }
            return url;
        } catch (e) {
            return "";
        }
    }

    function warm(url) {
        url = String(url ?? "").trim();
        if (!ready || !isRemote(url))
            return;
        const h = hashOf(url);
        if (_have[h] === true && Date.now() - (_checked[h] ?? 0) <= recheckMs)
            return;
        _enqueue(url);
    }

    // Re-measures the folder into usageBytes.
    function refreshUsage() {
        if (!usageProc.running)
            usageProc.running = true;
    }

    // Deletes every cached image (and its bookkeeping) and re-fetches the avatar.
    function clearAll() {
        if (clearProc.running)
            return;
        _queue = [];
        _queued = ({});
        _have = ({});
        _checked = ({});
        _files = ({});
        _rev = ({});
        usageBytes = 0;
        clearProc.running = true;
    }

    // Decides what to delete from the listing data; see the header comment.
    function _prune() {
        const now = Date.now();
        const keep = hashOf(String(avatar ?? "").trim());
        const rows = [];
        let total = 0;
        for (const h in _files) {
            const f = _files[h];
            total += f.size;
            if (h === keep || _queued[h] === true)
                continue;
            rows.push({
                "h": h,
                "size": f.size,
                "used": Math.max(_checked[h] ?? 0, f.mtime)
            });
        }
        rows.sort((a, b) => a.used - b.used);
        const doomed = [];
        for (const r of rows) {
            if (now - r.used > maxAgeMs || total > maxBytes) {
                doomed.push(r.h);
                total -= r.size;
            }
        }
        if (doomed.length === 0)
            return;
        const have = Object.assign({}, _have);
        const files = Object.assign({}, _files);
        const checked = Object.assign({}, _checked);
        for (const h of doomed) {
            delete have[h];
            delete files[h];
            delete checked[h];
        }
        _have = have;
        _files = files;
        _checked = checked;
        pruneProc.command = ["nice", "-n", "19", "sh", "-c", "cd \"$1\" || exit 0; shift; for h; do rm -f -- \"$h\" \"$h.meta\" \"$h.etag\" \"$h.tmp\"; done", "sh", dir].concat(doomed);
        pruneProc.running = true;
    }

    function _enqueue(url) {
        const h = hashOf(url);
        if (_queued[h] === true)
            return;
        if (Date.now() - (_failed[h] ?? 0) < retryMs)
            return;
        if (_have[h] === true && Date.now() - (_checked[h] ?? 0) <= recheckMs)
            return;
        _queued[h] = true;
        _queue.push(url);
        _pump();
    }

    function _pump() {
        while (_active < maxConcurrent && _queue.length > 0) {
            const url = _queue.shift();
            _active++;
            fetchComp.createObject(root, {
                url: url
            });
        }
    }

    function _done(url, outcome) {
        const h = hashOf(url);
        delete _queued[h];
        _active = Math.max(0, _active - 1);
        const now = Date.now();
        if (outcome === "failed") {
            _failed[h] = now;
        } else {
            const c = Object.assign({}, _checked);
            c[h] = now;
            _checked = c;
            if (outcome === "updated") {
                const hv = Object.assign({}, _have);
                hv[h] = true;
                const r = Object.assign({}, _rev);
                r[h] = (r[h] ?? 0) + 1;
                _have = hv;
                _rev = r;
            }
        }
        _pump();
    }

    // Lists the cache folder: "<name> <mtime-seconds> <bytes>" per entry.
    Process {
        command: ["sh", "-c", "mkdir -p \"$1\" && cd \"$1\" && for f in *; do [ -e \"$f\" ] && stat -c '%n %Y %s' -- \"$f\"; done; exit 0", "sh", root.dir]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const have = {};
                const checked = {};
                const files = {};
                const lines = text.split("\n");
                for (let i = 0; i < lines.length; i++) {
                    const m = /^([0-9a-f]{32})(\.meta)? (\d+) (\d+)$/.exec(lines[i]);
                    if (!m)
                        continue;
                    if (m[2])
                        checked[m[1]] = Number(m[3]) * 1000;
                    else {
                        have[m[1]] = true;
                        files[m[1]] = {
                            "mtime": Number(m[3]) * 1000,
                            "size": Number(m[4])
                        };
                    }
                }
                root._have = have;
                root._checked = checked;
                root._files = files;
                root.ready = true;
                pruneTimer.start();
            }
        }
    }

    // Pruning waits a little after startup so it never competes with the shell coming up.
    Timer {
        id: pruneTimer
        interval: root.pruneDelayMs
        onTriggered: root._prune()
    }

    Process {
        id: pruneProc
    }

    Process {
        id: clearProc
        command: ["sh", "-c", "cd \"$1\" && find . -mindepth 1 -maxdepth 1 -delete; exit 0", "sh", root.dir]
        onExited: {
            root.refreshUsage();
            root.warm(root.avatar);
        }
    }

    Process {
        id: usageProc
        command: ["sh", "-c", "find \"$1\" -type f -printf '%s\\n' 2>/dev/null; exit 0", "sh", root.dir]
        stdout: StdioCollector {
            onStreamFinished: {
                let sum = 0;
                const lines = text.split("\n");
                for (let i = 0; i < lines.length; i++)
                    sum += Number(lines[i]) || 0;
                root.usageBytes = sum;
            }
        }
    }

    Component {
        id: fetchComp

        Process {
            id: job

            required property string url
            readonly property string h: root.hashOf(url)

            // $1 dir, $2 hash, $3 url. Prints "updated" or "unchanged"; exit != 0 = failed.
            command: ["sh", "-c", `
                cd "$1" || exit 1
                h=$2
                rm -f "$h.tmp" "$h.etag.new"
                if [ -f "$h" ] && [ -f "$h.etag" ]; then
                    curl -fsSL --max-time 10 --max-filesize 5242880 --proto =https --proto-redir =https -o "$h.tmp" --etag-save "$h.etag.new" --etag-compare "$h.etag" -- "$3" || { rm -f "$h.tmp" "$h.etag.new"; exit 1; }
                else
                    curl -fsSL --max-time 10 --max-filesize 5242880 --proto =https --proto-redir =https -o "$h.tmp" --etag-save "$h.etag.new" -- "$3" || { rm -f "$h.tmp" "$h.etag.new"; exit 1; }
                fi
                if [ ! -s "$h.tmp" ]; then
                    # 304 (nothing new) or an empty body: keep the current copy.
                    rm -f "$h.tmp" "$h.etag.new"
                    [ -f "$h" ] || exit 1
                    touch "$h.meta"
                    echo unchanged
                    exit 0
                fi
                case "$(file --mime-type -b "$h.tmp")" in
                    image/*) ;;
                    *) rm -f "$h.tmp" "$h.etag.new"; exit 1 ;;
                esac
                mv -f "$h.tmp" "$h"
                if [ -s "$h.etag.new" ]; then mv -f "$h.etag.new" "$h.etag"; else rm -f "$h.etag.new" "$h.etag"; fi
                touch "$h.meta"
                echo updated
            `, "sh", root.dir, h, url]
            running: true
            stdout: StdioCollector {
                id: out
            }
            onExited: code => {
                const o = code === 0 ? out.text.trim() : "failed";
                root._done(job.url, o === "updated" || o === "unchanged" ? o : "failed");
                job.destroy();
            }
        }
    }
}
