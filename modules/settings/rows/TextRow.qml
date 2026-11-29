import QtQuick
import "../controls"
import "../../../services"

// Text setting. `placeholder` explains what an empty value means.
SettingsRow {
    id: root

    property string placeholder
    property bool mono: false
    default property alias extra: trail.data

    Row {
        spacing: root.cfg.rowPaddingY

        YTextField {
            text: String(Settings.get(root.path) ?? "")
            placeholder: root.placeholder
            mono: root.mono
            onCommitted: t => Settings.set(root.path, t.trim())
        }
        // Room for a trailing button (e.g. a folder picker).
        Row {
            id: trail
        }
    }
}
