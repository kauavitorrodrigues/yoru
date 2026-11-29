import QtQuick
import "../../common"

// A color button: swatch, hex (read-only, secondary) and a chevron; clicking
// anywhere on it (or Enter/Space) opens the color popover.
// `value` is "#aarrggbb" / "#rrggbb"; emits picked(value).
YControl {
    id: root

    property string value
    signal picked(string value)

    implicitWidth: cfg.sliderWidth
    implicitHeight: cfg.controlHeight

    readonly property bool hot: area.containsMouse || popover.opened

    // Button frame
    Rectangle {
        anchors.fill: parent
        radius: root.cfg.controlRadius
        color: area.pressed ? Appearance.colors.hoverStrong : (root.hot ? Appearance.colors.hoverSoft : Appearance.colors.transparent)
        border.width: 1
        border.color: popover.opened ? Appearance.colors.textSecondary : Appearance.colors.inputBorder
        Behavior on color {
            ColorAnimation {
                duration: Appearance.animation.fast
                easing.type: Appearance.animationCurves.outCubic
            }
        }
        Behavior on border.color {
            ColorAnimation {
                duration: Appearance.animation.fast
                easing.type: Appearance.animationCurves.outCubic
            }
        }
    }

    // Swatch over a checkerboard so translucent colors stay visible.
    Item {
        id: swatch
        x: root.cfg.dotSize
        anchors.verticalCenter: parent.verticalCenter
        width: root.cfg.controlHeight + root.cfg.dotSize * 2
        height: root.cfg.controlHeight - root.cfg.dotSize
        YChecker {
            anchors.fill: parent
        }
        Rectangle {
            anchors.fill: parent
            radius: root.cfg.controlRadius / 2
            color: root.value
            border.width: 1
            border.color: Appearance.colors.inputBorder
        }
    }
    Text {
        anchors.left: swatch.right
        anchors.leftMargin: root.cfg.rowPaddingY
        anchors.right: chevron.left
        anchors.rightMargin: root.cfg.rowPaddingY
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        text: root.value
        color: Appearance.colors.textSecondary
        font.family: Appearance.fonts.ui
        font.features: { "tnum": 1 }
        font.pixelSize: Appearance.fonts.sizes.xs
    }
    Text {
        id: chevron
        anchors.right: parent.right
        anchors.rightMargin: root.cfg.rowPaddingY
        anchors.verticalCenter: parent.verticalCenter
        text: ""
        color: root.hot ? Appearance.colors.textPrimary : Appearance.colors.textMuted
        font.family: Appearance.fonts.primary
        font.pixelSize: Appearance.fonts.sizes.xs
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: root.mouseFocus()
        onClicked: popover.opened ? popover.close() : popover.openAt(root, root.value)
    }

    YColorPopover {
        id: popover
        onEdited: c => root.picked(c)
        onClosed: root.forceActiveFocus()
    }

    Keys.onPressed: event => {
        root._byMouse = false;
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            popover.openAt(root, root.value);
            event.accepted = true;
        } else {
            event.accepted = false;
        }
    }
}
