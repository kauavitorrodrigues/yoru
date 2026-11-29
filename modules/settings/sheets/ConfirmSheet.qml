import QtQuick
import "../../common"
import "../../../services"
import "../controls"
import "../state"

// In-window confirmation sheet. Declare it as a sibling above the page content
// (`anchors.fill: parent`), call open(), react to confirmed(). Esc / click outside
// cancel; Enter confirms. `lines` are extra body lines under the message.
//
//   ConfirmSheet { id: sheet; title: ...; message: ...; confirmText: ...; danger: true
//                  onConfirmed: doIt() }
Item {
    id: root

    property string title
    property string message
    property var lines: []
    property string confirmText
    property string cancelText: I18n.tr("common.cancel")
    property bool confirmEnabled: true
    property bool danger: false
    // Text input under the message (rename / name a new item): `inputText` holds
    // the live value, seeded by open(initial).
    property bool input: false
    property string inputText
    property string inputPlaceholder
    property bool opened: false
    readonly property bool isOverlay: true
    signal confirmed
    signal cancelled

    readonly property var cfg: Appearance.sizing.settings

    anchors.fill: parent
    z: 20
    visible: opacity > 0
    opacity: opened ? 1 : 0
    focus: opened

    function open(initial) {
        inputText = initial ?? "";
        opened = true;
        forceActiveFocus();
        if (input)
            Qt.callLater(() => field.forceActiveFocus());
    }
    function close() {
        opened = false;
    }
    function dismiss() {
        if (!opened)
            return;
        close();
        cancelled();
    }
    function confirm() {
        if (!opened || !confirmEnabled)
            return;
        close();
        confirmed();
    }

    onOpenedChanged: SettingsState.setOverlay(root, opened)

    Behavior on opacity {
        NumberAnimation {
            duration: Appearance.animation.normal
            easing.type: Appearance.animationCurves.outCubic
        }
    }

    Keys.onShortcutOverride: event => {
        if (event.key === Qt.Key_Escape && root.opened)
            event.accepted = true;
    }
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            root.dismiss();
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.confirm();
        } else {
            return;
        }
        event.accepted = true;
    }

    Rectangle {
        anchors.fill: parent
        color: Appearance.colors.scrim
        MouseArea {
            anchors.fill: parent
            onPressed: root.dismiss()
        }
    }

    Rectangle {
        id: panel
        readonly property int pad: root.cfg.rowPaddingX + root.cfg.rowPaddingY / 2

        anchors.centerIn: parent
        width: root.cfg.sheetWidth
        height: body.implicitHeight + pad * 2
        radius: root.cfg.cardRadius + root.cfg.tileRadius
        color: Appearance.colors.popoverSurface
        border.width: 1
        border.color: Appearance.colors.inputBorder
        scale: root.opened ? 1 : root.cfg.popupScale
        Behavior on scale {
            NumberAnimation {
                duration: Appearance.animation.normal
                easing.type: Appearance.animationCurves.outCubic
            }
        }

        MouseArea {
            anchors.fill: parent
        }

        Column {
            id: body
            x: panel.pad
            y: panel.pad
            width: panel.width - panel.pad * 2
            spacing: root.cfg.rowGap - 2

            Text {
                width: parent.width
                text: root.title
                color: Appearance.colors.textPrimary
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.sizes.base
                font.weight: Font.DemiBold
                wrapMode: Text.WordWrap
            }
            Text {
                visible: root.message.length > 0
                width: parent.width
                text: root.message
                color: Appearance.colors.textSecondary
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.sizes.md
                wrapMode: Text.WordWrap
            }
            YTextField {
                id: field
                visible: root.input
                width: parent.width
                mono: false
                placeholder: root.inputPlaceholder
                text: root.inputText
                onEdited: t => root.inputText = t
                onAccepted: root.confirm()
            }
            Repeater {
                model: root.lines
                delegate: Text {
                    required property string modelData
                    width: body.width
                    text: modelData
                    color: Appearance.colors.textMuted
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.sizes.sm
                    wrapMode: Text.WordWrap
                }
            }

            Row {
                anchors.right: parent.right
                spacing: root.cfg.rowPaddingY
                YButton {
                    text: root.cancelText
                    onClicked: root.dismiss()
                }
                YButton {
                    text: root.confirmText
                    variant: root.danger ? "outline" : "primary"
                    danger: root.danger
                    enabled: root.confirmEnabled
                    onClicked: root.confirm()
                }
            }
        }
    }
}
