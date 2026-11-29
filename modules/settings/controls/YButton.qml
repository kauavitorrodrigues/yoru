import QtQuick
import "../../common"

// variant: "ghost" | "outline" | "primary"
YControl {
    id: root

    property string text
    property string glyph
    property string variant: "outline"
    // Destructive action: danger-colored label (outline / ghost variants).
    property bool danger: false
    signal clicked

    readonly property bool primary: variant === "primary"
    readonly property bool outline: variant === "outline"

    scale: area.pressed ? pressScale : 1
    Behavior on scale {
        NumberAnimation {
            duration: Appearance.animation.instant
            easing.type: Appearance.animationCurves.outCubic
        }
    }

    implicitHeight: cfg.controlHeight
    implicitWidth: content.implicitWidth + (cfg.rowPaddingY + 2) * 2

    Rectangle {
        anchors.fill: parent
        radius: root.cfg.controlRadius
        color: root.primary ? Appearance.colors.accent : (area.pressed ? Appearance.colors.selection : (area.containsMouse ? Appearance.colors.hoverStrong : Appearance.colors.transparent))
        border.width: root.outline ? 1 : 0
        border.color: Appearance.colors.inputBorder
        opacity: root.primary ? (area.pressed ? 0.7 : (area.containsMouse ? 0.85 : 1)) : 1
        Behavior on color {
            ColorAnimation {
                duration: Appearance.animation.fast
                easing.type: Appearance.animationCurves.outCubic
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: Appearance.animation.fast
                easing.type: Appearance.animationCurves.outCubic
            }
        }
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: root.cfg.rowPaddingY - 2

        Text {
            visible: root.glyph.length > 0
            anchors.verticalCenter: parent.verticalCenter
            text: root.glyph
            color: root.primary ? Appearance.colors.accentInk : (root.danger ? Appearance.colors.stateDanger : Appearance.colors.textSecondary)
            font.family: Appearance.fonts.primary
            font.pixelSize: Appearance.fonts.sizes.sm
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: root.primary ? Appearance.colors.accentInk : (root.danger ? Appearance.colors.stateDanger : (root.variant === "ghost" ? Appearance.colors.textSecondary : Appearance.colors.textPrimary))
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.sm
            font.weight: Font.Medium
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: root.mouseFocus()
        onClicked: root.clicked()
    }

    Keys.onPressed: event => {
        root._byMouse = false;
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.clicked();
            event.accepted = true;
        } else {
            event.accepted = false;
        }
    }
}
