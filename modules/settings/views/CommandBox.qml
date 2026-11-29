import QtQuick
import "../../common"

// Selectable, read-only shell command in a monospace box.
Rectangle {
    id: root

    property string text
    property color fill: Appearance.colors.shellSurface
    property color stroke: Appearance.colors.border
    property real insetX: cfg.rowPaddingX
    readonly property var cfg: Appearance.sizing.settings

    width: parent ? parent.width : 0
    implicitHeight: commandText.implicitHeight + cfg.rowPaddingY * 2
    radius: cfg.controlRadius
    color: root.fill
    border.width: 1
    border.color: root.stroke

    TextEdit {
        id: commandText
        anchors.fill: parent
        anchors.margins: root.cfg.rowPaddingY
        anchors.leftMargin: root.insetX
        readOnly: true
        selectByMouse: true
        wrapMode: TextEdit.WrapAnywhere
        text: root.text
        color: Appearance.colors.textPrimary
        selectionColor: Appearance.colors.selection
        selectedTextColor: Appearance.colors.textPrimary
        font.family: Appearance.fonts.primary
        font.pixelSize: Appearance.fonts.sizes.sm
    }
}
