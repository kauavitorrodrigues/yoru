import QtQuick
import "../controls"
import "../../../services"

SettingsRow {
    id: root

    property var options: []

    YSegmented {
        options: root.options
        value: Settings.get(root.path)
        onPicked: v => Settings.set(root.path, v)
    }
}
