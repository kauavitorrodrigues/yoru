import QtQuick
import "../controls"
import "../../../services"

// `displayScale` divides the stored value for display (ms -> s with 1000).
SettingsRow {
    id: root

    property real from: 0
    property real to: 100
    property real stepSize: 1
    property real displayScale: 1
    property int decimals: 0
    property string unit: ""

    YSlider {
        value: Number(Settings.get(root.path))
        from: root.from
        to: root.to
        stepSize: root.stepSize
        displayScale: root.displayScale
        decimals: root.decimals
        unit: root.unit
        onCommitted: v => Settings.set(root.path, v)
    }
}
