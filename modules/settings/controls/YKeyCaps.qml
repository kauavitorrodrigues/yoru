import QtQuick
import "../../common"

// Key caps for a shortcut: `keys` is a list of display strings ("Super", "Shift", ",").
Row {
    id: root

    property var keys: []
    property bool accent: false
    readonly property var cfg: Appearance.sizing.settings
    property real capHeight: cfg.controlHeight - 4
    property real capRadius: cfg.controlRadius - 2

    spacing: cfg.rowPaddingY / 2

    Repeater {
        model: root.keys

        Rectangle {
            required property var modelData
            width: Math.max(root.capHeight, cap.implicitWidth + root.cfg.rowPaddingY * 2)
            height: root.capHeight
            radius: root.capRadius
            color: root.accent ? Appearance.colors.accent : Appearance.colors.selection
            border.width: 1
            border.color: root.accent ? Appearance.colors.accent : Appearance.colors.inputBorder

            Text {
                id: cap
                anchors.centerIn: parent
                text: parent.modelData
                color: root.accent ? Appearance.colors.accentInk : Appearance.colors.textPrimary
                font.family: Appearance.fonts.ui
                font.features: { "tnum": 1 }
                font.pixelSize: Appearance.fonts.sizes.sm
            }
        }
    }
}
