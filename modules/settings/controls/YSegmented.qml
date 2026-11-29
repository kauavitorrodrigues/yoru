import QtQuick
import "../../common"
import "../helpers/options.js" as Options

// 2-4 options: [{ value, label }]. Emits picked(value).
YControl {
    id: root

    property var options: []
    property var value
    signal picked(var value)

    readonly property int pad: 2
    readonly property int currentIndex: Options.indexOfValue(options, value)

    implicitWidth: row.implicitWidth + pad * 2
    implicitHeight: cfg.controlHeight

    Rectangle {
        anchors.fill: parent
        radius: root.cfg.controlRadius
        color: Appearance.colors.border
    }

    Row {
        id: row
        x: root.pad
        y: root.pad
        spacing: root.pad

        Repeater {
            model: root.options

            delegate: Rectangle {
                id: seg
                required property int index
                required property var modelData
                readonly property bool active: index === root.currentIndex

                width: label.implicitWidth + root.cfg.rowPaddingX * 1.5
                height: root.height - root.pad * 2
                radius: root.cfg.controlRadius - root.pad
                color: active ? Appearance.colors.inputBorder : (area.containsMouse ? Appearance.colors.hoverSoft : Appearance.colors.transparent)
                scale: area.pressed ? root.pressScale : 1
                Behavior on scale {
                    NumberAnimation {
                        duration: Appearance.animation.instant
                        easing.type: Appearance.animationCurves.outCubic
                    }
                }
                Behavior on color {
                    ColorAnimation {
                        duration: Appearance.animation.fast
                        easing.type: Appearance.animationCurves.outCubic
                    }
                }

                Text {
                    id: label
                    anchors.centerIn: parent
                    text: seg.modelData.label
                    color: seg.active ? Appearance.colors.textPrimary : Appearance.colors.textSecondary
                    Behavior on color {
                        ColorAnimation {
                            duration: Appearance.animation.fast
                        }
                    }
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.sizes.md
                    font.weight: seg.active ? Font.Medium : Font.Normal
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: root.mouseFocus()
                    onClicked: root.picked(seg.modelData.value)
                }
            }
        }
    }

    Keys.onPressed: event => {
        root._byMouse = false;
        const n = root.options.length;
        if (n > 0 && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) {
            const step = event.key === Qt.Key_Left ? -1 : 1;
            const i = Math.max(0, Math.min(n - 1, (root.currentIndex < 0 ? 0 : root.currentIndex) + step));
            root.picked(root.options[i].value);
            event.accepted = true;
        } else {
            event.accepted = false;
        }
    }
}
