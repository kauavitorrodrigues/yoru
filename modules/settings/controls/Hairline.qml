import QtQuick
import "../../common"

// Inset 1px divider at the top of a row. Rows hide it on the first row of a card
// (`visible: row.y > 0`).
Rectangle {
    readonly property var cfg: Appearance.sizing.settings

    anchors.top: parent.top
    anchors.left: parent.left
    anchors.leftMargin: cfg.rowPaddingX
    anchors.right: parent.right
    height: 1
    color: Appearance.colors.border
}
