import QtQuick
import "../../common"

// Legend label above a card; children are rows separated by inset hairlines.
Column {
    id: root

    property string title
    default property alias rows: col.data
    readonly property var cfg: Appearance.sizing.settings

    width: parent ? parent.width : 0
    spacing: cfg.rowPaddingY

    Text {
        id: legend
        visible: root.title.length > 0
        leftPadding: root.cfg.rowPaddingY / 2
        text: root.title
        color: Appearance.colors.textPrimary
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.sizes.md
        font.weight: Font.DemiBold
    }

    Rectangle {
        width: parent.width
        height: col.implicitHeight + 2
        radius: root.cfg.cardRadius
        color: Appearance.colors.cardSurface
        border.width: 1
        border.color: Appearance.colors.border

        RevealMark {
            title: root.title
            radius: root.cfg.cardRadius
            anchors.topMargin: legend.visible ? -(legend.height + root.spacing) : 0
        }

        Column {
            id: col
            y: 1
            width: parent.width
        }
    }
}
