pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Night light, driven by `gammastep` (Settings > Displays > Night light).
//
// Nothing happens at startup unless `display.nightLight.enabled` is true: a
// disabled night light never runs or kills anything (the user's own gammastep,
// e.g. an `exec-once = gammastep -O 5000` line, is left alone).
//
// When enabled, Yoru stops every other gammastep (`pkill -x gammastep`) and runs
// its own, which has to stay alive to keep the color ramp (Wayland):
//   always   -> gammastep -O <temp>
//   schedule -> same, started/stopped by a clock timer between `from` and `to`
//   sun      -> gammastep -l <lat>:<lon> -t 6500:<temp>   (continuous mode)
// Disabling stops Yoru's process and runs `gammastep -x`.
Singleton {
    id: root

    readonly property string base: "display.nightLight."
    readonly property bool enabled: Settings.get(base + "enabled") === true
    readonly property int temperature: Math.max(1000, Math.min(6500, Number(Settings.get(base + "temperature")) || 4500))
    readonly property string mode: Settings.get(base + "mode") ?? "always"
    readonly property string from: String(Settings.get(base + "from") ?? "")
    readonly property string to: String(Settings.get(base + "to") ?? "")
    readonly property var latitude: Settings.get(base + "latitude")
    readonly property var longitude: Settings.get(base + "longitude")

    readonly property int dayTemperature: 6500
    readonly property bool coordsValid: _coord(latitude, 90) && _coord(longitude, 180)
    readonly property bool scheduleValid: parseTime(from) >= 0 && parseTime(to) >= 0

    // What should be running now: "" (nothing), "fixed" or "sun".
    property string _inRange: ""
    readonly property string wanted: {
        if (!enabled)
            return "";
        if (mode === "sun")
            return coordsValid ? "sun" : "";
        if (mode === "schedule")
            return scheduleValid && _inRange === "yes" ? "fixed" : "";
        return "fixed";
    }
    readonly property string wantedKey: wanted === "fixed" ? "fixed:" + temperature : (wanted === "sun" ? "sun:" + latitude + ":" + longitude + ":" + temperature : "")

    // Status for the page: "off" | "idle" (enabled, outside the schedule or missing data) | "on" | "error"
    readonly property string status: {
        if (!enabled)
            return "off";
        if (error.length > 0)
            return "error";
        return proc.running && proc.key === wantedKey && wanted.length > 0 ? "on" : "idle";
    }
    property string error: ""
    // Probes (run by probe(), never at startup).
    property bool installed: true
    property var hyprlandLines: [] // [{ file, line, text }] of exec lines that start gammastep

    property bool everRan: false

    function parseTime(t) {
        const m = /^([01]?\d|2[0-3]):([0-5]\d)$/.exec(String(t).trim());
        return m ? Number(m[1]) * 60 + Number(m[2]) : -1;
    }

    function _coord(v, lim) {
        return v !== null && v !== undefined && isFinite(Number(v)) && Math.abs(Number(v)) <= lim;
    }

    // Minutes since midnight; overridable for tests.
    function nowMinutes() {
        const d = new Date();
        return d.getHours() * 60 + d.getMinutes();
    }

    function inSchedule(now) {
        const a = parseTime(from), b = parseTime(to);
        if (a < 0 || b < 0 || a === b)
            return false;
        return a < b ? (now >= a && now < b) : (now >= a || now < b);
    }

    function _refreshRange() {
        const v = mode === "schedule" && enabled ? (inSchedule(nowMinutes()) ? "yes" : "no") : "";
        if (v !== _inRange)
            _inRange = v;
    }

    onWantedKeyChanged: {
        error = "";
        sync.restart();
    }
    onEnabledChanged: sync.restart()
    onModeChanged: _refreshRange()
    onFromChanged: _refreshRange()
    onToChanged: _refreshRange()
    Component.onCompleted: _refreshRange()

    // Re-checks the schedule while it is the active mode.
    Timer {
        interval: 20000
        repeat: true
        running: root.enabled && root.mode === "schedule"
        onTriggered: root._refreshRange()
    }

    // Coalesces a burst of changes (typing a time, dragging a slider) into one restart.
    Timer {
        id: sync
        interval: 250
        onTriggered: root._reconcile()
    }

    property string _pendingKey: ""
    property bool _reset: false
    property bool _stopping: false

    // Brings the running processes in line with `wanted`.
    function _reconcile() {
        if (proc.running || killer.running || resetter.running) {
            // Wait for the current process to finish; _next() resumes.
            if (proc.running && proc.key !== wantedKey) {
                _stopping = true;
                proc.running = false;
            }
            return;
        }
        if (wanted.length > 0) {
            if (proc.key === wantedKey && proc.running)
                return;
            if (error.length > 0)
                return; // failed for this exact setup; a changed setting clears the error
            // Only one client can own the gamma ramp: stop every other gammastep first.
            killer.running = true;
        } else if (everRan) {
            everRan = false;
            resetter.running = true;
        }
    }

    function _start() {
        proc.key = wantedKey;
        proc.command = wanted === "sun" ? ["gammastep", "-l", Number(latitude) + ":" + Number(longitude), "-t", dayTemperature + ":" + temperature] : ["gammastep", "-O", String(temperature)];
        everRan = true;
        proc.running = true;
    }

    // Scans hyprland.conf (and what it sources) for lines that start gammastep.
    function probe() {
        whichProc.running = true;
        scanProc.running = true;
    }

    readonly property string home: Quickshell.env("HOME")
    readonly property string hyprConf: (Quickshell.env("XDG_CONFIG_HOME") || (home + "/.config")) + "/hypr/hyprland.conf"

    Process {
        id: proc
        property string key: ""
        onExited: code => {
            const expected = root._stopping;
            root._stopping = false;
            if (!expected && root.wanted.length > 0 && proc.key === root.wantedKey) {
                root.error = "exit " + code;
            }
            proc.key = "";
            sync.restart();
        }
    }

    Process {
        id: killer
        command: ["pkill", "-x", "gammastep"]
        // pkill exits 1 when nothing matched; either way the way is clear.
        onExited: {
            if (root.wanted.length > 0)
                root._start();
        }
    }

    Process {
        id: resetter
        command: ["gammastep", "-x"]
    }

    Process {
        id: whichProc
        command: ["sh", "-c", "command -v gammastep >/dev/null"]
        onExited: code => root.installed = code === 0
    }

    Process {
        id: scanProc
        command: ["sh", "-c", "home=\"$1\"; scan() { f=\"$1\"; d=\"$2\"; [ \"$d\" -gt 3 ] && return; [ -f \"$f\" ] || return; grep -nE '^[[:space:]]*exec(-once)?[[:space:]]*=.*gammastep' \"$f\" | sed \"s|^|HIT\\t$f\\t|\"; grep -E '^[[:space:]]*source[[:space:]]*=' \"$f\" | sed -E 's/^[^=]*=[[:space:]]*//; s/[[:space:]]*#.*$//; s/[[:space:]]+$//' | while read -r p; do case \"$p\" in \"~\"/*) p=\"$home/${p#\"~/\"}\";; esac; case \"$p\" in /*) ;; *) p=\"$(dirname \"$f\")/$p\";; esac; scan \"$p\" $((d+1)); done; }; scan \"$2\" 0", "sh", root.home, root.hyprConf]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                const lines = text.split("\n");
                for (let i = 0; i < lines.length; i++) {
                    const p = lines[i].split("\t");
                    if (p[0] !== "HIT" || p.length < 3)
                        continue;
                    const m = /^(\d+):(.*)$/.exec(p.slice(2).join("\t"));
                    if (!m)
                        continue;
                    const file = p[1].startsWith(root.home + "/") ? "~" + p[1].substring(root.home.length) : p[1];
                    out.push({
                        "file": file,
                        "line": Number(m[1]),
                        "text": m[2].trim()
                    });
                }
                root.hyprlandLines = out;
            }
        }
    }
}
