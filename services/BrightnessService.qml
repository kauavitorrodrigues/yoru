pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Monitor brightness for Settings > Displays and the `display brightness` IPC.
//
// Backends:
//   backlight  brightnessctl, for /sys/class/backlight devices (laptop panels)
//   ddc        ddcutil (DDC/CI VCP 0x10), for external monitors
// Nothing runs until refresh() is called (the Displays page or the IPC); DDC is
// slow, so ddcutil calls never overlap and writes are throttled to one per 300 ms
// with the latest value always winning.
Singleton {
    id: root

    readonly property int writeIntervalMs: 300

    // [{ key, kind: "backlight"|"ddc", id, label, monitor, value (0..100) }]
    property var devices: []
    // "unknown" | "checking" | "ok" | "missing" (no ddcutil) | "noi2c" (ddcutil finds no usable display)
    property string ddcState: "unknown"
    property bool backlightChecked: false
    property bool busy: false
    readonly property bool hasBacklight: devices.some(d => d.kind === "backlight")
    readonly property bool needsSetup: ddcState !== "ok" && ddcState !== "unknown" && ddcState !== "checking" && !hasBacklight

    property var _ddcFound: [] // [{ n, mfg, model, serial }]
    property var _targets: ({}) // key -> latest wanted percent not yet written
    property var _queue: [] // ddcutil jobs: { argv, onDone(text, code) }
    property bool _ddcRunning: false
    property double _lastWrite: 0
    property var _written: ({}) // key -> last percent known on the device

    function refresh() {
        if (ddcState === "checking")
            return;
        ddcState = "checking";
        backlightProc.running = true;
        whichProc.running = true;
    }

    function forMonitor(name) {
        for (let i = 0; i < devices.length; i++) {
            if (devices[i].monitor === name)
                return devices[i];
        }
        return null;
    }

    // ---- Backlight (brightnessctl) -------------------------------------------
    function _internalMonitor() {
        const mons = _monitorNames();
        for (let i = 0; i < mons.length; i++) {
            if (/^(eDP|LVDS|DSI)/i.test(mons[i]))
                return mons[i];
        }
        return "";
    }

    function _monitorNames() {
        const out = [];
        const s = Quickshell.screens;
        for (let i = 0; i < s.length; i++)
            out.push(s[i].name);
        return out;
    }

    function _withKind(kind, list) {
        return devices.filter(d => d.kind !== kind).concat(list);
    }

    // ---- Public control ------------------------------------------------------
    // percent 0..100 for the device `key`; coalesced and throttled.
    function setPercent(key, percent) {
        const v = Math.max(0, Math.min(100, Math.round(percent)));
        const list = devices.slice();
        const i = list.findIndex(d => d.key === key);
        if (i < 0)
            return;
        list[i] = Object.assign({}, list[i], {
            "value": v
        });
        devices = list;
        const t = Object.assign({}, _targets);
        t[key] = v;
        _targets = t;
        _pump();
    }

    // "+5" / "-5" (relative) or "40" (absolute) for a monitor; returns a status string.
    function adjust(monitorName, spec) {
        const d = forMonitor(monitorName);
        if (!d)
            return "no adjustable brightness for " + monitorName;
        const s = String(spec).trim();
        const m = /^([+-])?(\d+)$/.exec(s);
        if (!m)
            return "usage: brightness +N | -N | N";
        const n = Number(m[2]);
        const next = m[1] === "+" ? d.value + n : (m[1] === "-" ? d.value - n : n);
        setPercent(d.key, next);
        return monitorName + ": " + Math.max(0, Math.min(100, next)) + "%";
    }

    // ---- Write pump ----------------------------------------------------------
    function _pump() {
        if (writeTimer.running || Object.keys(_targets).length === 0)
            return;
        const wait = writeIntervalMs - (Date.now() - _lastWrite);
        if (wait > 0) {
            writeTimer.interval = wait;
            writeTimer.start();
            return;
        }
        _writeNext();
    }

    function _writeNext() {
        const keys = Object.keys(_targets);
        if (keys.length === 0)
            return;
        if (_ddcRunning || backlightWrite.running) {
            writeTimer.interval = 50;
            writeTimer.start();
            return;
        }
        const key = keys[0];
        const v = _targets[key];
        const t = Object.assign({}, _targets);
        delete t[key];
        _targets = t;
        const d = devices.find(x => x.key === key);
        if (!d || _written[key] === v)
            return _pump();
        const w = Object.assign({}, _written);
        w[key] = v;
        _written = w;
        _lastWrite = Date.now();
        if (d.kind === "backlight") {
            backlightWrite.command = ["brightnessctl", "-d", d.id, "set", v + "%"];
            backlightWrite.running = true;
        } else {
            _ddc(["-d", String(d.id), "setvcp", "10", String(Math.round(v * (d.max || 100) / 100))], () => {});
        }
        if (Object.keys(_targets).length > 0) {
            writeTimer.interval = writeIntervalMs;
            writeTimer.start();
        }
    }

    Timer {
        id: writeTimer
        onTriggered: root._writeNext()
    }

    Process {
        id: backlightWrite
    }

    // ---- ddcutil job queue (one process at a time) ---------------------------
    function _ddc(args, done) {
        _queue = _queue.concat([
            {
                "argv": ["ddcutil"].concat(args),
                "done": done
            }
        ]);
        _runNext();
    }

    function _runNext() {
        if (_ddcRunning || _queue.length === 0)
            return;
        const job = _queue[0];
        _queue = _queue.slice(1);
        _ddcRunning = true;
        ddcProc.job = job;
        ddcProc.command = job.argv;
        ddcProc.running = true;
    }

    Process {
        id: ddcProc
        property var job: null
        stdout: StdioCollector {
            id: ddcOut
        }
        onExited: code => {
            const j = ddcProc.job;
            ddcProc.job = null;
            root._ddcRunning = false;
            if (j)
                j.done(ddcOut.text, code);
            root._runNext();
        }
    }

    // ---- Detection -----------------------------------------------------------
    Process {
        id: backlightProc
        command: ["brightnessctl", "-l", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const list = [];
                const lines = text.split("\n");
                for (let i = 0; i < lines.length; i++) {
                    // name,class,current,percent%,max
                    const p = lines[i].split(",");
                    if (p.length < 5 || p[1] !== "backlight")
                        continue;
                    list.push({
                        "key": "bl:" + p[0],
                        "kind": "backlight",
                        "id": p[0],
                        "label": p[0],
                        "monitor": list.length === 0 ? root._internalMonitor() : "",
                        "value": parseInt(p[3])
                    });
                }
                root.devices = root._withKind("backlight", list);
                root.backlightChecked = true;
            }
        }
    }

    Process {
        id: whichProc
        command: ["sh", "-c", "command -v ddcutil >/dev/null"]
        onExited: code => {
            if (code !== 0) {
                root.ddcState = "missing";
                root.devices = root._withKind("ddc", []);
            } else {
                root._ddc(["detect", "--brief"], root._onDetect);
            }
        }
    }

    function _onDetect(text, code) {
        // Display 1 / I2C bus: /dev/i2c-5 / Monitor: GSM:LG ULTRAGEAR:507AZBZRE605
        const found = [];
        const blocks = text.split(/^Display\s+/m);
        for (let i = 1; i < blocks.length; i++) {
            const n = /^(\d+)/.exec(blocks[i]);
            const mon = /Monitor:\s*([^:\n]*):([^:\n]*):([^\n]*)/.exec(blocks[i]);
            if (!n || !mon)
                continue;
            found.push({
                "n": Number(n[1]),
                "mfg": mon[1].trim(),
                "model": mon[2].trim(),
                "serial": mon[3].trim()
            });
        }
        if (found.length === 0) {
            ddcState = "noi2c";
            devices = _withKind("ddc", []);
            return;
        }
        _ddcFound = found;
        ddcState = "ok";
        const list = found.map(f => ({
                    "key": "ddc:" + f.n,
                    "kind": "ddc",
                    "id": f.n,
                    "label": (f.model || f.mfg) + (f.serial ? " " + f.serial : ""),
                    "monitor": "",
                    "max": 100,
                    "value": 0
                }));
        _mapMonitors(list, found);
        devices = _withKind("ddc", list);
        for (let i = 0; i < found.length; i++) {
            const key = "ddc:" + found[i].n;
            _ddc(["-d", String(found[i].n), "getvcp", "10", "--brief"], (out, c) => root._onRead(key, out, c));
        }
    }

    // Pairs ddcutil displays with Hyprland monitors by serial, then model; a lone
    // leftover pair is matched by elimination.
    function _mapMonitors(list, found) {
        const mons = MonitorService.monitors;
        const used = {};
        const unmatched = [];
        for (let i = 0; i < list.length; i++) {
            const f = found[i];
            let hit = null;
            for (let j = 0; j < mons.length && !hit; j++) {
                const desc = (mons[j].description + " " + mons[j].model).toLowerCase();
                if (!used[mons[j].name] && f.serial.length > 0 && desc.indexOf(f.serial.toLowerCase()) >= 0)
                    hit = mons[j];
            }
            for (let j = 0; j < mons.length && !hit; j++) {
                if (!used[mons[j].name] && f.model.length > 0 && String(mons[j].model).toLowerCase() === f.model.toLowerCase())
                    hit = mons[j];
            }
            if (hit) {
                used[hit.name] = true;
                list[i].monitor = hit.name;
            } else {
                unmatched.push(i);
            }
        }
        const free = mons.filter(m => !used[m.name] && !/^(eDP|LVDS|DSI)/i.test(m.name));
        if (unmatched.length === 1 && free.length === 1)
            list[unmatched[0]].monitor = free[0].name;
    }

    // Monitors may finish loading after detection: pair again when they change.
    Connections {
        target: MonitorService
        function onMonitorsChanged() {
            if (root._ddcFound.length === 0)
                return;
            const list = root.devices.filter(d => d.kind === "ddc").map(d => Object.assign({}, d, {
                    "monitor": ""
                }));
            root._mapMonitors(list, root._ddcFound);
            root.devices = root.devices.filter(d => d.kind !== "ddc").concat(list);
        }
    }

    function _onRead(key, out, code) {
        // VCP 10 C 40 100  (current, max)
        const m = /VCP\s+10\s+C\s+(\d+)\s+(\d+)/.exec(out);
        if (!m)
            return;
        const max = Number(m[2]) || 100;
        const list = devices.slice();
        const i = list.findIndex(d => d.key === key);
        if (i < 0)
            return;
        list[i] = Object.assign({}, list[i], {
            "max": max,
            "value": Math.round(Number(m[1]) * 100 / max)
        });
        devices = list;
        const w = Object.assign({}, _written);
        w[key] = list[i].value;
        _written = w;
    }
}
