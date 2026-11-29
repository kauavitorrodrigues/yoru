import QtQuick
import "../../common"
import "../state"
import "../controls"

// Scrollable page body: a centered column with a readable max width.
// Also scrolls to search results (SettingsState.revealTitle) and keeps the
// keyboard-focused control in view.
Item {
    id: root

    readonly property var cfg: Appearance.sizing.settings
    default property alias content: column.data
    // Sheets and other window-level overlays (ConfirmSheet): they fill the page area.
    property alias overlays: overlayLayer.data

    // Scrolls so `item` (inside this page) is visible; `center` puts it in the
    // upper third instead of just scrolling it into view.
    function reveal(item, center) {
        const top = item.mapToItem(flick.contentItem, 0, 0).y;
        const pad = root.cfg.contentPadding;
        const maxY = Math.max(0, flick.contentHeight - flick.height);
        let target = flick.contentY;
        if (center)
            target = top - flick.height / 3;
        else if (top - pad < flick.contentY)
            target = top - pad;
        else if (top + item.height + pad > flick.contentY + flick.height)
            target = top + item.height + pad - flick.height;
        else
            return;
        flick.animateTo(Math.max(0, Math.min(maxY, target)));
    }

    function _contains(item) {
        for (let p = item; p; p = p.parent) {
            if (p === column)
                return true;
        }
        return false;
    }

    // Search result: scroll to the row whose title matches and pulse it.
    function revealPending() {
        const title = SettingsState.revealTitle;
        if (title.length === 0)
            return;
        SettingsState.revealTitle = "";
        const all = SettingsState._targets;
        for (let i = 0; i < all.length; i++) {
            const t = all[i];
            if (t && t.title === title && root._contains(t)) {
                root.reveal(t, true);
                t.pulse();
                return;
            }
        }
    }

    // Waits two ticks so the new page is laid out (not an animation duration: it
    // is 0 with reduce motion).
    Timer {
        id: revealTimer
        interval: 1
        onTriggered: Qt.callLater(() => Qt.callLater(() => root.revealPending()))
    }

    Connections {
        target: SettingsState
        function onRevealSerialChanged() {
            revealTimer.restart();
        }
    }

    Component.onCompleted: if (SettingsState.revealTitle.length > 0)
        revealTimer.restart()

    // Keyboard focus moved to a control hidden by the scroll position. Only for
    // focus changes caused by Tab / arrows (SettingsState.keyNavRecent), never on
    // page load or mouse clicks, so pages always open at the top.
    readonly property Item focusedItem: Window.window ? Window.window.activeFocusItem : null
    onFocusedItemChanged: {
        const f = focusedItem;
        if (f && SettingsState.keyNavRecent() && root._contains(f))
            Qt.callLater(() => root.reveal(f, false));
    }

    SmoothFlickable {
        id: flick
        anchors.fill: parent
        contentWidth: width
        contentHeight: column.implicitHeight + root.cfg.contentPadding * 2

        Column {
            id: column
            x: (flick.width - width) / 2
            y: root.cfg.contentPadding
            width: Math.min(root.cfg.pageMaxWidth, flick.width - root.cfg.contentPadding * 2)
            spacing: root.cfg.pageGap
        }
    }

    Item {
        id: overlayLayer
        anchors.fill: parent
        z: 10
    }
}
