import QtQuick
import "../../common"
import "../controls"

// Card shown when a page cannot work (service missing, no adapter...): a large
// glyph, a title, the reason, an optional hint, setup commands and one action.
Rectangle {
    id: root

    property string glyph
    property string title
    property string reason
    property string hint
    property var commands: []
    property string actionText
    signal action

    readonly property var cfg: Appearance.sizing.settings

    width: parent ? parent.width : 0
    implicitHeight: body.implicitHeight + cfg.contentPadding * 2
    radius: cfg.cardRadius
    color: Appearance.colors.cardSurface
    border.width: 1
    border.color: Appearance.colors.border

    Column {
        id: body
        anchors.centerIn: parent
        width: Math.min(parent.width - root.cfg.contentPadding * 2, root.cfg.pageMaxWidth * 0.75)
        spacing: root.cfg.rowPaddingY

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.glyph
            color: Appearance.colors.textMuted
            font.family: Appearance.fonts.primary
            font.pixelSize: Appearance.fonts.sizes.base * 2
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: root.title
            color: Appearance.colors.textPrimary
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.base
            font.weight: Font.DemiBold
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: root.reason
            color: Appearance.colors.textMuted
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.md
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            visible: root.hint.length > 0
            text: root.hint
            color: Appearance.colors.textSecondary
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.md
        }
        Repeater {
            model: root.commands
            delegate: CommandBox {
                required property string modelData
                text: modelData
            }
        }
        YButton {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.actionText.length > 0
            text: root.actionText
            onClicked: root.action()
        }
    }
}
