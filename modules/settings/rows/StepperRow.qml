import QtQuick
import "../controls"
import "../../../services"

SettingsRow {
    id: root

    property int from: 0
    property int to: 100
    property int stepSize: 1

    YStepper {
        value: Number(Settings.get(root.path))
        from: root.from
        to: root.to
        stepSize: root.stepSize
        onChanged: v => Settings.set(root.path, v)
    }
}
