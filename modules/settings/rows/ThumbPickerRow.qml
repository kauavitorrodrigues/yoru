import QtQuick
import "../../common"
import "../../../services"
import "../controls"
import "../views"

// Card with a title, description and a thumbnail picker bound to `path`.
// `badge` shows a small tinted tag next to the title when not empty.
Rectangle {
    id: root

    property string path
    property string title
    property string description
    property string badge
    property var options: []
    property Component preview
    property bool autoWrite: true // false: only emit activated(), the handler writes the value
    property int columns: 0 // > 0 sizes the cards to fit this many per row
    signal activated(var value) // after the value was written to `path`
    readonly property var cfg: Appearance.sizing.settings

    width: parent ? parent.width : 0
    implicitHeight: col.implicitHeight + cfg.rowPaddingX * 2
    radius: cfg.cardRadius
    color: Appearance.colors.cardSurface
    border.width: 1
    border.color: Appearance.colors.border

    Column {
        id: col
        x: root.cfg.rowPaddingX
        y: root.cfg.rowPaddingX
        width: parent.width - root.cfg.rowPaddingX * 2
        spacing: root.cfg.rowPaddingY

        Row {
            spacing: root.cfg.rowPaddingY

            Text {
                text: root.title
                color: Appearance.colors.textPrimary
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.sizes.base
                font.weight: Font.DemiBold
            }
            Tag {
                visible: root.badge.length > 0
                anchors.verticalCenter: parent.verticalCenter
                label: root.badge
                tone: Appearance.colors.modified
            }
        }
        Text {
            width: parent.width
            visible: root.description.length > 0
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
        YThumbPicker {
            options: root.options
            cardWidth: root.columns > 0 ? (col.width - (root.columns - 1) * root.cfg.rowGap) / root.columns : root.cfg.heroPreviewWidth
            preview: root.preview
            wrapWidth: col.width
            value: Settings.get(root.path)
            onPicked: v => {
                if (root.autoWrite)
                    Settings.set(root.path, v);
                root.activated(v);
            }
        }
    }
}
