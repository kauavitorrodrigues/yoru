import QtQuick
import "../../common"
import "../state"

// Base for keyboard-focusable controls. The focus ring only shows for keyboard
// focus (Tab / arrows), never after a mouse click.
Item {
    id: root

    readonly property var cfg: Appearance.sizing.settings
    property real ringRadius: cfg.controlRadius
    property bool _byMouse: false
    // Scale while pressed (about 0.98): subtle press feedback for buttons, chips, swatches.
    readonly property real pressScale: 1 - (1 - cfg.popupScale) * 0.4
    readonly property bool showRing: activeFocus && !_byMouse

    // While a sheet is open, Tab only visits controls inside it (a sheet marks
    // itself with `readonly property bool isOverlay: true`).
    property bool _inOverlay: false
    activeFocusOnTab: !SettingsState.hasOverlay || _inOverlay
    Component.onCompleted: {
        for (let p = parent; p; p = p.parent) {
            if (p.isOverlay === true) {
                _inOverlay = true;
                return;
            }
        }
    }
    opacity: enabled ? 1 : cfg.disabledOpacity

    // Call from the control's MouseArea.onPressed.
    function mouseFocus() {
        _byMouse = true;
        forceActiveFocus();
    }

    onActiveFocusChanged: if (!activeFocus)
        _byMouse = false

    Rectangle {
        visible: root.showRing
        anchors.fill: parent
        anchors.margins: -root.cfg.focusRingWidth
        radius: root.ringRadius + root.cfg.focusRingWidth
        color: Appearance.colors.transparent
        border.width: root.cfg.focusRingWidth
        border.color: Appearance.colors.focusRing
    }
}
