import QtQuick
import "../../common"

// Small pill label. Filled: tinted with `tone`. Outlined: transparent with a border.
// The text always uses `tone`.
Rectangle {
    id: root

    property alias label: tagText.text
    property color tone: Appearance.colors.textMuted
    property bool filled: true
    readonly property real fillAlpha: 0.18
    readonly property var cfg: Appearance.sizing.settings

    implicitWidth: tagText.implicitWidth + cfg.rowPaddingY * 2
    implicitHeight: tagText.implicitHeight + cfg.dotSize
    width: implicitWidth
    height: implicitHeight
    radius: height / 2
    color: filled ? Qt.alpha(tone, fillAlpha) : Appearance.colors.transparent
    border.width: filled ? 0 : 1
    border.color: Appearance.colors.border

    Text {
        id: tagText
        anchors.centerIn: parent
        color: root.tone
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.sizes.sm
    }
}
