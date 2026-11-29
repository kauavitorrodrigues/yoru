import QtQuick
import "../../common"

// Explanatory line inside a card (empty list, scanning...); `danger` for errors.
Item {
    id: root

    property string text
    property bool danger: false
    readonly property var cfg: Appearance.sizing.settings

    width: parent ? parent.width : 0
    implicitHeight: Math.max(cfg.rowMinHeight, hintText.implicitHeight + cfg.rowPaddingY * 2)
    height: implicitHeight

    Text {
        id: hintText
        anchors.left: parent.left
        anchors.leftMargin: root.cfg.rowPaddingX
        anchors.right: parent.right
        anchors.rightMargin: root.cfg.rowPaddingX
        anchors.verticalCenter: parent.verticalCenter
        wrapMode: Text.WordWrap
        text: root.text
        color: root.danger ? Appearance.colors.stateDanger : Appearance.colors.textMuted
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.sizes.md
    }
}
