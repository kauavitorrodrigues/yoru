import QtQuick
import "../../common"
import "../scaffold"

// Featured option at the top of a page: preview, title, description, control.
Rectangle {
    id: root

    property string title
    property string description
    property alias previewContent: previewBox.data
    default property alias control: controlBox.data
    readonly property var cfg: Appearance.sizing.settings

    width: parent ? parent.width : 0
    implicitHeight: Math.max(cfg.heroPreviewHeight, body.implicitHeight) + cfg.rowPaddingX * 2
    radius: cfg.cardRadius
    color: Appearance.colors.cardSurface
    border.width: 1
    border.color: Appearance.colors.border

    RevealMark {
        title: root.title
        radius: root.radius
    }

    Item {
        id: previewBox
        x: root.cfg.rowPaddingX
        anchors.verticalCenter: parent.verticalCenter
        width: root.cfg.heroPreviewWidth
        height: root.cfg.heroPreviewHeight
    }

    Column {
        id: body
        anchors.left: previewBox.right
        anchors.leftMargin: root.cfg.rowGap
        anchors.right: parent.right
        anchors.rightMargin: root.cfg.rowPaddingX
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            text: root.title
            color: Appearance.colors.textPrimary
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.base
            font.weight: Font.DemiBold
        }
        Text {
            width: parent.width
            wrapMode: Text.WordWrap
            text: root.description
            color: Appearance.colors.textMuted
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.sm
        }
        Item {
            width: 1
            height: root.cfg.rowPaddingY / 2
        }
        Item {
            id: controlBox
            width: parent.width
            height: childrenRect.height
        }
    }
}
