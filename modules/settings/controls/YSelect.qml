import QtQuick
import "../../common"
import "../helpers/options.js" as Options

// options: [{ value, label }]. Emits picked(value).
YControl {
    id: root

    property var options: []
    property var value
    signal picked(var value)

    readonly property string currentLabel: Options.labelOf(options, value)

    implicitWidth: Math.max(cfg.sliderWidth, label.implicitWidth + cfg.rowPaddingX * 2 + cfg.controlHeight / 2)
    implicitHeight: cfg.controlHeight

    Rectangle {
        anchors.fill: parent
        radius: root.cfg.controlRadius
        color: area.pressed ? Appearance.colors.hoverStrong : (area.containsMouse || menu.opened ? Appearance.colors.hoverSoft : Appearance.colors.transparent)
        Behavior on color {
            ColorAnimation {
                duration: Appearance.animation.fast
                easing.type: Appearance.animationCurves.outCubic
            }
        }
        border.width: 1
        border.color: Appearance.colors.inputBorder
    }

    Text {
        id: label
        anchors.left: parent.left
        anchors.leftMargin: root.cfg.rowPaddingY + 2
        anchors.right: chevron.left
        anchors.rightMargin: root.cfg.rowPaddingY
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        text: root.currentLabel
        color: Appearance.colors.textPrimary
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.sizes.md
    }
    Text {
        id: chevron
        anchors.right: parent.right
        anchors.rightMargin: root.cfg.rowPaddingY
        anchors.verticalCenter: parent.verticalCenter
        text: ""
        color: Appearance.colors.textMuted
        font.family: Appearance.fonts.primary
        font.pixelSize: Appearance.fonts.sizes.xs
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: root.mouseFocus()
        onClicked: menu.opened ? menu.close() : menu.openAt(root)
    }

    YMenu {
        id: menu
        options: root.options
        current: root.value
        onChosen: v => root.picked(v)
        onClosed: root.forceActiveFocus()
    }

    Keys.onPressed: event => {
        root._byMouse = false;
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Down) {
            menu.openAt(root);
            event.accepted = true;
        } else {
            event.accepted = false;
        }
    }
}
