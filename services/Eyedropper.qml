pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Screen color picker backed by `hyprpicker` (optional dependency).
// `available` is probed once at startup; pick() runs the picker and emits
// picked("#rrggbb") when the user selects a pixel (nothing on cancel).
Singleton {
    id: root

    property bool available: false
    readonly property bool picking: grab.running
    signal picked(string color)

    function pick() {
        if (available && !grab.running)
            grab.running = true;
    }

    Process {
        command: ["sh", "-c", "command -v hyprpicker"]
        running: true
        onExited: code => root.available = code === 0
    }

    Process {
        id: grab
        command: ["hyprpicker", "--format=hex", "--no-fancy"]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = text.trim().split("\n").pop().trim();
                if (/^#[0-9a-fA-F]{6}$/.test(t))
                    root.picked(t.toLowerCase());
            }
        }
    }
}
