import QtQuick
import "../../common"

YControl {
    id: root

    property int value: 0
    property int from: 0
    property int to: 100
    property int stepSize: 1
    signal changed(int value)

    implicitWidth: cfg.controlHeight * 2 + valueLabel.implicitWidth + cfg.rowPaddingX * 2
    implicitHeight: cfg.controlHeight

    function bump(dir) {
        const v = Math.max(from, Math.min(to, value + dir * stepSize));
        if (v !== value)
            changed(v);
    }

    Rectangle {
        anchors.fill: parent
        radius: root.cfg.controlRadius
        color: Appearance.colors.transparent
        border.width: 1
        border.color: Appearance.colors.inputBorder
    }

    component StepButton: Item {
        id: btn
        property string glyph
        property bool atLimit
        signal clicked
        width: root.cfg.controlHeight
        height: root.height

        scale: area.pressed && !btn.atLimit ? root.pressScale : 1
        Behavior on scale {
            NumberAnimation {
                duration: Appearance.animation.instant
                easing.type: Appearance.animationCurves.outCubic
            }
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: 2
            radius: root.cfg.controlRadius - 2
            color: area.containsMouse && !btn.atLimit ? Appearance.colors.hoverSoft : Appearance.colors.transparent
            Behavior on color {
                ColorAnimation {
                    duration: Appearance.animation.fast
                }
            }
        }
        Text {
            anchors.centerIn: parent
            text: btn.glyph
            color: btn.atLimit ? Appearance.colors.textDisabled : (area.containsMouse ? Appearance.colors.textPrimary : Appearance.colors.textSecondary)
            font.family: Appearance.fonts.primary
            font.pixelSize: Appearance.fonts.sizes.sm
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: root.mouseFocus()
            onClicked: btn.clicked()
        }
    }

    StepButton {
        id: minus
        glyph: ""
        atLimit: root.value <= root.from
        onClicked: root.bump(-1)
    }
    Text {
        id: valueLabel
        anchors.centerIn: parent
        text: root.value
        color: Appearance.colors.textPrimary
        font.family: Appearance.fonts.ui
        font.features: { "tnum": 1 }
        font.pixelSize: Appearance.fonts.sizes.md
        font.weight: Font.Medium
    }
    StepButton {
        anchors.right: parent.right
        glyph: ""
        atLimit: root.value >= root.to
        onClicked: root.bump(1)
    }

    Keys.onPressed: event => {
        root._byMouse = false;
        if (event.key === Qt.Key_Left || event.key === Qt.Key_Down) {
            root.bump(-1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Up) {
            root.bump(1);
            event.accepted = true;
        } else {
            event.accepted = false;
        }
    }
}
