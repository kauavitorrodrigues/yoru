pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Shared state for the top bar widgets. The bar exists once per monitor, so
// the route monitor and the /proc/meminfo poll live here instead of in each
// widget instance.
Singleton {
    id: root

    // --- Network -----------------------------------------------------------
    property bool connected: false

    // One-shot check of the default route (runs at start and on each route change).
    Process {
        id: checkProc
        command: ["ip", "route", "show", "default"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.connected = text.trim().length > 0
        }
    }

    // Debounce bursts of route events into a single check.
    Timer {
        id: debounce
        interval: 300
        repeat: false
        onTriggered: {
            if (!checkProc.running) checkProc.running = true;
            else debounce.restart();
        }
    }

    // Single long-lived monitor; restarted if it ever exits.
    Process {
        id: monitor
        command: ["ip", "monitor", "route"]
        running: true
        stdout: SplitParser {
            onRead: debounce.restart()
        }
        onExited: restartTimer.restart()
    }

    Timer {
        id: restartTimer
        interval: 5000
        repeat: false
        onTriggered: monitor.running = true
    }

    // --- Memory ------------------------------------------------------------
    property real usedGb: 0
    property real totalGb: 0

    function parseMeminfo(text) {
        const total = /^MemTotal:\s+(\d+)/m.exec(text);
        const avail = /^MemAvailable:\s+(\d+)/m.exec(text);
        if (!total || !avail) return;
        root.totalGb = parseInt(total[1]) / 1048576;
        root.usedGb = (parseInt(total[1]) - parseInt(avail[1])) / 1048576;
    }

    FileView {
        id: meminfo
        path: "/proc/meminfo"
        onLoaded: root.parseMeminfo(text())
    }

    Timer {
        interval: Math.max(1000, Settings.memoryPollMs)
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: meminfo.reload()
    }
}
