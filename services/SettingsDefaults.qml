pragma Singleton

import QtQuick
import Quickshell

// Pristine, never-written instance of the settings tree: the factory defaults.
Singleton {
    readonly property SettingsTree tree: SettingsTree {}
}
