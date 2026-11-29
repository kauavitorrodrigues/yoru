import QtQuick
import "../controls"
import "../../../services"

SettingsRow {
    id: root

    property var options: []
    property string addLabel
    property int maxControlWidth: 320

    YChips {
        width: Math.min(implicitWidth, root.maxControlWidth)
        options: root.options
        values: Settings.get(root.path) ?? []
        addLabel: root.addLabel
        onChanged: v => Settings.set(root.path, v)
    }
}
