import QtQuick
import "../../common"
import "../../../services"

// Shortcut recorder: shows the current combo as key caps; click or Enter starts
// recording ("Press keys..."), the next combo is reported with recorded(combo),
// Esc cancels and Backspace clears. The recording state lives in
// BindsService.recordingId so only one recorder listens at a time.
YControl {
    id: root

    property string actionId
    property var combo: null
    // Set when the combo is read-only (defined elsewhere).
    property bool locked: false

    readonly property bool recording: BindsService.recordingId === actionId && actionId.length > 0
    property int liveMods: 0
    signal recorded(var combo)
    signal cleared

    implicitHeight: cfg.controlHeight
    implicitWidth: Math.max(cfg.controlHeight * 3, face.implicitWidth + cfg.rowPaddingY * 2 + (clearBtn.visible ? clearBtn.width : 0))
    width: implicitWidth
    height: implicitHeight

    function liveModNames() {
        const out = [];
        if (liveMods & Qt.MetaModifier)
            out.push("SUPER");
        if (liveMods & Qt.ControlModifier)
            out.push("CTRL");
        if (liveMods & Qt.AltModifier)
            out.push("ALT");
        if (liveMods & Qt.ShiftModifier)
            out.push("SHIFT");
        return out;
    }

    function start() {
        if (locked)
            return;
        liveMods = 0;
        BindsService.recordingId = actionId;
        forceActiveFocus();
    }

    function stop() {
        if (recording)
            BindsService.recordingId = "";
    }

    // Shared with the keyboard handler; returns true when the event was consumed.
    function handleKey(key, modifiers, scan) {
        if (!recording)
            return false;
        if (key === Qt.Key_Escape && !(modifiers & ~Qt.KeypadModifier)) {
            stop();
            return true;
        }
        if ((key === Qt.Key_Backspace || key === Qt.Key_Delete) && !(modifiers & ~Qt.KeypadModifier)) {
            stop();
            root.cleared();
            return true;
        }
        if (BindsService.isModifierKey(key)) {
            liveMods = modifiers;
            return true;
        }
        const c = BindsService.comboFromKey(key, modifiers, scan);
        if (c)
            root.recorded(c);
        stop();
        return true;
    }

    ringRadius: cfg.controlRadius
    onActiveFocusChanged: if (!activeFocus)
        stop()

    Keys.onShortcutOverride: event => {
        if (root.recording)
            event.accepted = true;
    }
    Keys.onPressed: event => {
        if (root.recording) {
            event.accepted = root.handleKey(event.key, event.modifiers, event.nativeScanCode);
        } else if (!root.locked && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)) {
            root.start();
            event.accepted = true;
        }
    }
    Keys.onReleased: event => {
        if (root.recording && BindsService.isModifierKey(event.key))
            root.liveMods = event.modifiers;
    }

    Rectangle {
        anchors.fill: parent
        radius: root.cfg.controlRadius
        color: root.recording ? Appearance.colors.selection : (area.containsMouse && !root.locked ? Appearance.colors.hoverSoft : Appearance.colors.transparent)
        border.width: 1
        border.color: root.recording ? Appearance.colors.accent : Appearance.colors.inputBorder
    }

    Item {
        id: face
        anchors.verticalCenter: parent.verticalCenter
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: clearBtn.visible ? -clearBtn.width / 2 : 0
        implicitWidth: Math.max(caps.width, prompt.implicitWidth)
        implicitHeight: root.cfg.controlHeight

        YKeyCaps {
            id: caps
            anchors.centerIn: parent
            visible: keys.length > 0
            keys: root.recording ? BindsService.caps({
                "mods": root.liveModNames(),
                "key": ""
            }) : BindsService.caps(root.combo)
        }
        Text {
            id: prompt
            anchors.centerIn: parent
            visible: root.recording ? caps.keys.length === 0 : !root.combo
            text: root.recording ? I18n.tr("shortcuts.recorder.press") : I18n.tr("shortcuts.recorder.notSet")
            color: root.recording ? Appearance.colors.textPrimary : Appearance.colors.textMuted
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.md
        }
    }

    // Clear button (also reachable with Backspace while recording).
    Item {
        id: clearBtn
        visible: !root.locked && !!root.combo && !root.recording && (area.containsMouse || clearArea.containsMouse)
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: root.cfg.controlHeight
        height: root.cfg.controlHeight
        Text {
            anchors.centerIn: parent
            text: ""
            color: clearArea.containsMouse ? Appearance.colors.textPrimary : Appearance.colors.textMuted
            font.family: Appearance.fonts.primary
            font.pixelSize: Appearance.fonts.sizes.sm
        }
        MouseArea {
            id: clearArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.cleared()
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        z: -1
        hoverEnabled: true
        cursorShape: root.locked ? Qt.ArrowCursor : Qt.PointingHandCursor
        onPressed: root.mouseFocus()
        onClicked: root.recording ? root.stop() : root.start()
    }
}
