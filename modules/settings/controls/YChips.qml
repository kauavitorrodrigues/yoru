import QtQuick
import "../../common"

// Removable chips plus an "Add" chip that opens a menu of the remaining
// options. options: [{ value, label }]; values: current list of values.
YControl {
    id: root

    property var options: []
    property var values: []
    property string addLabel
    signal changed(var values)

    readonly property var selected: {
        const out = [];
        for (let i = 0; i < values.length; i++) {
            for (let j = 0; j < options.length; j++) {
                if (options[j].value === values[i])
                    out.push(options[j]);
            }
        }
        return out;
    }
    readonly property var remaining: {
        const out = [];
        for (let j = 0; j < options.length; j++) {
            let found = false;
            for (let i = 0; i < values.length; i++)
                found = found || values[i] === options[j].value;
            if (!found)
                out.push(options[j]);
        }
        return out;
    }

    // One-line width of all chips. Measured from the chips themselves, not from
    // the Flow: the Flow's implicit size depends on the width it is given, so
    // feeding it back as our width collapsed the chips into one per line.
    readonly property real naturalWidth: {
        let w = 0;
        let n = 0;
        for (let i = 0; i < flow.children.length; i++) {
            const c = flow.children[i];
            if (c.visible && c.width > 0) {
                w += c.width;
                n++;
            }
        }
        return n > 0 ? w + flow.spacing * (n - 1) : 0;
    }

    implicitWidth: naturalWidth
    implicitHeight: flow.implicitHeight
    ringRadius: cfg.controlHeight / 2
    activeFocusOnTab: remaining.length > 0
    readonly property int chipHeight: cfg.controlHeight - 4

    function remove(value) {
        const out = [];
        for (let i = 0; i < values.length; i++) {
            if (values[i] !== value)
                out.push(values[i]);
        }
        changed(out);
    }

    function add(value) {
        const out = [];
        for (let i = 0; i < values.length; i++)
            out.push(values[i]);
        out.push(value);
        changed(out);
    }

    Flow {
        id: flow
        width: parent.width
        spacing: root.cfg.rowPaddingY - 3
        layoutDirection: Qt.RightToLeft
        // RightToLeft keeps the chips hugging the control side of the row.

        Rectangle {
            id: addChip
            visible: root.remaining.length > 0
            width: addRow.implicitWidth + root.cfg.rowPaddingY * 2
            height: root.chipHeight
            radius: height / 2
            color: addArea.pressed ? Appearance.colors.hoverStrong : (addArea.containsMouse || menu.opened ? Appearance.colors.hoverSoft : Appearance.colors.transparent)
            scale: addArea.pressed ? root.pressScale : 1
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
            border.width: 1
            border.color: Appearance.colors.inputBorder

            Row {
                id: addRow
                anchors.centerIn: parent
                spacing: root.cfg.rowPaddingY - 3
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: ""
                    color: Appearance.colors.textMuted
                    font.family: Appearance.fonts.primary
                    font.pixelSize: Appearance.fonts.sizes.xs
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.addLabel
                    color: Appearance.colors.textSecondary
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.sizes.sm
                }
            }
            MouseArea {
                id: addArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPressed: root.mouseFocus()
                onClicked: menu.opened ? menu.close() : menu.openAt(addChip)
            }
        }

        Repeater {
            model: root.selected.slice().reverse()

            delegate: Rectangle {
                id: chip
                required property var modelData
                width: chipRow.implicitWidth + root.cfg.rowPaddingY * 2
                height: root.chipHeight
                radius: height / 2
                color: Appearance.colors.selection

                Row {
                    id: chipRow
                    anchors.centerIn: parent
                    spacing: root.cfg.rowPaddingY - 3
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: chip.modelData.label
                        color: Appearance.colors.textPrimary
                        font.family: Appearance.fonts.ui
                        font.pixelSize: Appearance.fonts.sizes.sm
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: ""
                        color: removeArea.containsMouse ? Appearance.colors.textPrimary : Appearance.colors.textMuted
                        font.family: Appearance.fonts.primary
                        font.pixelSize: Appearance.fonts.sizes.xs
                        MouseArea {
                            id: removeArea
                            anchors.fill: parent
                            anchors.margins: -root.cfg.rowPaddingY / 2
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.remove(chip.modelData.value)
                        }
                    }
                }
            }
        }
    }

    YMenu {
        id: menu
        options: root.remaining
        showChecks: false
        onChosen: v => root.add(v)
        onClosed: root.forceActiveFocus()
    }

    Keys.onPressed: event => {
        root._byMouse = false;
        if (root.remaining.length > 0 && (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Down)) {
            menu.openAt(addChip);
            event.accepted = true;
        } else {
            event.accepted = false;
        }
    }
}
