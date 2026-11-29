import QtQuick
import "../../common"
import "../controls"

// Full-width "+ label" row that closes a list card. Keyboard: Tab to focus,
// Enter / Space activates.
FocusScope {
    id: root

    property string text
    property bool _byMouse: false
    signal activated

    readonly property var cfg: Appearance.sizing.settings

    width: parent ? parent.width : 0
    implicitHeight: cfg.rowMinHeight
    activeFocusOnTab: true
    opacity: enabled ? 1 : cfg.disabledOpacity

    onActiveFocusChanged: if (!activeFocus)
        _byMouse = false

    // Inset focus ring (the card clips anything outside it).
    Rectangle {
        visible: root.activeFocus && !root._byMouse
        anchors.fill: parent
        anchors.margins: root.cfg.focusRingWidth
        radius: root.cfg.controlRadius
        color: Appearance.colors.transparent
        border.width: root.cfg.focusRingWidth
        border.color: Appearance.colors.focusRing
    }

    Hairline {}
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: root.cfg.controlRadius
        color: area.pressed ? Appearance.colors.hoverStrong : (area.containsMouse ? Appearance.colors.hoverSoft : Appearance.colors.transparent)
        Behavior on color {
            ColorAnimation {
                duration: Appearance.animation.fast
                easing.type: Appearance.animationCurves.outCubic
            }
        }
    }

    Row {
        anchors.centerIn: parent
        spacing: root.cfg.rowPaddingY

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: ""
            color: Appearance.colors.textSecondary
            font.family: Appearance.fonts.primary
            font.pixelSize: Appearance.fonts.sizes.sm
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: Appearance.colors.textSecondary
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.md
            font.weight: Font.Medium
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: {
            root._byMouse = true;
            root.forceActiveFocus();
        }
        onClicked: root.activated()
    }
    Keys.onPressed: event => {
        root._byMouse = false;
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.activated();
            event.accepted = true;
        } else {
            event.accepted = false;
        }
    }
}
