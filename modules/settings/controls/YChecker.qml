import QtQuick
import "../../common"

// Transparency checkerboard drawn behind translucent color swatches.
Item {
    id: root

    property int tile: Appearance.sizing.settings.dotSize / 2
    readonly property int cols: Math.ceil(width / tile)
    readonly property int rowsCount: Math.ceil(height / tile)

    clip: true

    Rectangle {
        anchors.fill: parent
        color: Appearance.colors.popoverSurface
    }
    Repeater {
        model: root.cols * root.rowsCount
        Rectangle {
            required property int index
            readonly property int cx: index % root.cols
            readonly property int cy: Math.floor(index / root.cols)
            visible: (cx + cy) % 2 === 0
            x: cx * root.tile
            y: cy * root.tile
            width: root.tile
            height: root.tile
            color: Appearance.colors.hoverStrong
        }
    }
}
