import QtQuick
import "../../common"

YControl {
    id: root

    property bool checked: false
    signal toggled(bool value)

    implicitWidth: cfg.switchWidth
    implicitHeight: cfg.switchHeight
    ringRadius: height / 2

    readonly property real inset: (height - cfg.switchThumb) / 2

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Appearance.colors.accent : Appearance.colors.inputBorder
        Behavior on color {
            ColorAnimation {
                duration: Appearance.animation.fast
                easing.type: Appearance.animationCurves.outCubic
            }
        }
    }

    Rectangle {
        width: root.cfg.switchThumb + (area.pressed ? root.inset : 0)
        height: root.cfg.switchThumb
        radius: height / 2
        y: root.inset
        x: root.checked ? root.width - width - root.inset : root.inset
        Behavior on width {
            NumberAnimation {
                duration: Appearance.animation.fast
                easing.type: Appearance.animationCurves.outCubic
            }
        }
        color: root.checked ? Appearance.colors.accentInk : Appearance.colors.textPrimary
        Behavior on x {
            NumberAnimation {
                duration: Appearance.animation.fast
                easing.type: Appearance.animationCurves.outCubic
            }
        }
        Behavior on color {
            ColorAnimation {
                duration: Appearance.animation.fast
                easing.type: Appearance.animationCurves.outCubic
            }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: root.mouseFocus()
        onClicked: root.toggled(!root.checked)
    }

    Keys.onPressed: event => {
        root._byMouse = false;
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.toggled(!root.checked);
            event.accepted = true;
        } else {
            event.accepted = false;
        }
    }
}
