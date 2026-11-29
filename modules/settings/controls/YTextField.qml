import QtQuick
import "../../common"

// Single-line text input; `committed(text)` fires on Enter or focus loss.
YControl {
    id: root

    property string text
    property string placeholder
    // Mono only for command snippets / code.
    property bool mono: false
    property bool password: false // masks the text (echoMode Password)
    signal committed(string text)
    signal edited(string text) // on every keystroke
    signal accepted // Enter

    // Same width as selects and color wells; set `width` for paths and long text.
    implicitWidth: cfg.sliderWidth
    implicitHeight: cfg.controlHeight

    Rectangle {
        anchors.fill: parent
        radius: root.cfg.controlRadius
        color: input.activeFocus ? Appearance.colors.hoverSoft : Appearance.colors.transparent
        border.width: input.activeFocus ? root.cfg.focusRingWidth : 1
        border.color: input.activeFocus ? Appearance.colors.focusRing : (hoverArea.containsMouse ? Appearance.colors.textMuted : Appearance.colors.inputBorder)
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
        HoverHandler {
            id: hoverArea
        }
    }

    // Tab lands on the control; hand the focus to the text input so typing (and Esc) work.
    onActiveFocusChanged: if (activeFocus)
        input.forceActiveFocus()

    TextInput {
        id: input
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: root.cfg.rowPaddingY + 2
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        selectByMouse: true
        echoMode: root.password ? TextInput.Password : TextInput.Normal
        text: root.text
        color: Appearance.colors.textPrimary
        selectionColor: Appearance.colors.selection
        selectedTextColor: Appearance.colors.textPrimary
        font.family: root.mono ? Appearance.fonts.primary : Appearance.fonts.ui
        font.features: root.mono ? ({}) : ({ "tnum": 1 })
        font.pixelSize: Appearance.fonts.sizes.sm
        onEditingFinished: if (text !== root.text)
            root.committed(text)
        onTextEdited: root.edited(text)
        onAccepted: root.accepted()
        // Esc inside a field only leaves the field (reverting an uncommitted edit);
        // claiming the shortcut keeps it from closing the window or a sheet.
        Keys.onShortcutOverride: event => {
            if (event.key === Qt.Key_Escape)
                event.accepted = true;
        }
        Keys.onEscapePressed: event => {
            text = root.text;
            focus = false;
            event.accepted = true;
        }

        Text {
            visible: input.text.length === 0 && !input.activeFocus
            anchors.fill: parent
            elide: Text.ElideMiddle
            verticalAlignment: Text.AlignVCenter
            text: root.placeholder
            color: Appearance.colors.textMuted
            font: input.font
        }
    }

    // Keep the field in sync when the setting changes elsewhere (restore).
    onTextChanged: if (!input.activeFocus)
        input.text = text
}
