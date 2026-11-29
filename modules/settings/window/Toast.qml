import QtQuick
import "../../common"
import "../../../services"
import "../state"
import "../controls"

// Bottom-center toast with an Undo action; driven by SettingsState.toastMessage.
Rectangle {
    id: root

    readonly property var cfg: Appearance.sizing.settings
    readonly property bool shown: SettingsState.toastMessage.length > 0

    implicitWidth: row.implicitWidth + cfg.rowPaddingX + cfg.rowPaddingY
    implicitHeight: cfg.controlHeight + cfg.rowPaddingY * 2
    radius: cfg.popupRadius
    color: Appearance.colors.popoverSurface
    border.width: 1
    border.color: Appearance.colors.border
    opacity: shown ? 1 : 0
    visible: opacity > 0
    scale: shown ? 1 : cfg.popupScale
    Behavior on scale {
        NumberAnimation {
            duration: Appearance.animation.normal
            easing.type: Appearance.animationCurves.outCubic
        }
    }
    transform: Translate {
        y: root.shown ? 0 : root.cfg.rowPaddingX
        Behavior on y {
            NumberAnimation {
                duration: Appearance.animation.normal
                easing.type: Appearance.animationCurves.outCubic
            }
        }
    }
    Behavior on opacity {
        NumberAnimation {
            duration: Appearance.animation.normal
            easing.type: Appearance.animationCurves.outCubic
        }
    }

    Timer {
        id: hideTimer
        interval: SettingsState.toastHoldMs > 0 ? SettingsState.toastHoldMs : Appearance.animation.toastHold
        running: root.shown
        onTriggered: SettingsState.dismissToast()
    }
    Connections {
        target: SettingsState
        function onToastSerialChanged() {
            hideTimer.restart();
        }
    }

    // Keep the last text while fading out.
    property string lastText
    onShownChanged: if (shown)
        lastText = SettingsState.toastMessage

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        x: root.cfg.rowPaddingX
        spacing: root.cfg.rowGap

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: SettingsState.toastMessage.length > 0 ? SettingsState.toastMessage : root.lastText
            color: Appearance.colors.textPrimary
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.md
        }
        YButton {
            visible: SettingsState.undoSnapshot !== null
            anchors.verticalCenter: parent.verticalCenter
            variant: "ghost"
            text: I18n.tr("common.undo")
            onClicked: SettingsState.undoRestore()
        }
    }
}
