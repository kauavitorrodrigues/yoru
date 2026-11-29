import QtQuick
import "../controls"
import "../../../services"

SettingsRow {
    id: root
    YSwitch {
        checked: Settings.get(root.path) === true
        onToggled: value => Settings.set(root.path, value)
    }
}
