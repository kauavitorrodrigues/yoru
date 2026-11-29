import QtQuick
import "../../common"

// Short informational banner.
Rectangle {
    id: root

    property string text
    readonly property var cfg: Appearance.sizing.settings

    width: parent ? parent.width : 0
    implicitHeight: label.implicitHeight + cfg.rowPaddingY * 2
    radius: cfg.cardRadius
    color: Appearance.colors.selection
    border.width: 1
    border.color: Appearance.colors.border

    Text {
        id: label
        anchors.fill: parent
        anchors.margins: root.cfg.rowPaddingX
        anchors.topMargin: root.cfg.rowPaddingY
        anchors.bottomMargin: root.cfg.rowPaddingY
        wrapMode: Text.WordWrap
        verticalAlignment: Text.AlignVCenter
        text: root.text
        color: Appearance.colors.textSecondary
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.sizes.sm
    }
}
