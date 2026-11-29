import QtQuick
import "../controls"

// Read-only row showing a keyboard shortcut as key caps.
SettingsRow {
    id: root

    property var keys: []

    YKeyCaps {
        keys: root.keys
        capHeight: root.cfg.controlHeight
        capRadius: root.cfg.controlRadius
    }
}
