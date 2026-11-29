import QtQuick
import "../../common"

// Nerd Font icon centred by its ink (tight bounding box) instead of its advance box,
// so glyphs with uneven bearings sit exactly in the middle of the given size.
Item {
    id: root

    property string text
    property color color: Appearance.colors.textPrimary
    property int pixelSize: Appearance.fonts.sizes.sm
    property real boxSize: pixelSize * 2

    readonly property rect ink: fm.tightBoundingRect(text)

    implicitWidth: boxSize
    implicitHeight: boxSize

    FontMetrics {
        id: fm
        font.family: Appearance.fonts.primary
        font.pixelSize: root.pixelSize
    }

    Text {
        x: Math.round(root.width / 2 - (root.ink.x + root.ink.width / 2))
        y: Math.round(root.height / 2 - (root.ink.y + root.ink.height / 2) - fm.ascent)
        text: root.text
        color: root.color
        font.family: Appearance.fonts.primary
        font.pixelSize: root.pixelSize
    }
}
