import QtQuick
import "../../common"
import "../controls"

// List row: circle glyph tile, title, subtitle, inline error and trailing
// controls (children go to the right side). Used for networks and devices.
Item {
    id: root

    property string glyph
    property string title
    property string subtitle
    property bool subtitleVisible: subtitle.length > 0
    property string error
    property bool active: false
    property bool mono: false
    default property alias trailing: controls.data

    readonly property var cfg: Appearance.sizing.settings

    width: parent ? parent.width : 0
    implicitHeight: Math.max(cfg.rowMinHeight, texts.implicitHeight + cfg.rowPaddingY * 2)
    height: implicitHeight

    Hairline {
        visible: root.y > 0
    }

    Rectangle {
        id: tile
        anchors.left: parent.left
        anchors.leftMargin: root.cfg.rowPaddingX
        anchors.verticalCenter: parent.verticalCenter
        width: root.cfg.tileSize + root.cfg.rowPaddingY
        height: width
        radius: width / 2
        color: root.active ? Appearance.colors.accent : Appearance.colors.selection

        Text {
            anchors.centerIn: parent
            text: root.glyph
            color: root.active ? Appearance.colors.accentInk : Appearance.colors.textSecondary
            font.family: Appearance.fonts.primary
            font.pixelSize: Appearance.fonts.sizes.base
        }
    }

    Column {
        id: texts
        anchors.left: tile.right
        anchors.leftMargin: root.cfg.rowPaddingY + 2
        anchors.right: controls.left
        anchors.rightMargin: root.cfg.rowGap
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.title
            color: Appearance.colors.textPrimary
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.md
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            visible: root.subtitleVisible
            text: root.subtitle
            color: Appearance.colors.textMuted
            font.family: root.mono ? Appearance.fonts.primary : Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.sm
        }
        ErrorText {
            width: parent.width
            text: root.error
        }
    }

    Row {
        id: controls
        anchors.right: parent.right
        anchors.rightMargin: root.cfg.rowPaddingX
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.cfg.rowPaddingY / 2
    }
}
