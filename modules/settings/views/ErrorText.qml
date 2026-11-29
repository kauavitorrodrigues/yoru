import QtQuick
import "../../common"

// Inline error message under a field or a row; hidden while empty.
Text {
    visible: text.length > 0
    wrapMode: Text.WordWrap
    color: Appearance.colors.stateDanger
    font.family: Appearance.fonts.ui
    font.pixelSize: Appearance.fonts.sizes.sm
}
