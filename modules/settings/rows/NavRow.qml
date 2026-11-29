import QtQuick
import "../../common"
import "../state"

// Opens a subpage: `target` is a navigation id such as "island/shape".
// A roomy, fully clickable row: hover/press background that follows the card
// corners, summary + chevron with breathing room, chevron nudges on hover.
SettingsRow {
    id: root

    property string target
    property string summary

    interactive: true
    rowHovered: navArea.containsMouse
    rowPressed: navArea.pressed
    padY: cfg.rowPaddingY * 1.5
    minHeight: cfg.rowMinHeight + cfg.rowPaddingY

    Row {
        spacing: root.cfg.rowGap / 2

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.summary.length > 0
            text: root.summary
            color: Appearance.colors.textMuted
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.md
        }
        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: chevron.implicitWidth + root.cfg.rowPaddingY
            height: chevron.implicitHeight
            Text {
                id: chevron
                x: navArea.pressed ? root.cfg.dotSize : (navArea.containsMouse ? root.cfg.dotSize / 2 : 0)
                anchors.verticalCenter: parent.verticalCenter
                text: ""
                color: navArea.containsMouse ? Appearance.colors.textSecondary : Appearance.colors.textMuted
                font.family: Appearance.fonts.primary
                font.pixelSize: Appearance.fonts.sizes.base
                Behavior on x {
                    NumberAnimation {
                        duration: Appearance.animation.fast
                        easing.type: Appearance.animationCurves.outCubic
                    }
                }
                Behavior on color {
                    ColorAnimation {
                        duration: Appearance.animation.fast
                    }
                }
            }
        }
    }

    MouseArea {
        id: navArea
        anchors.fill: parent
        z: -1
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: SettingsState.navigate(root.target)
    }
}
