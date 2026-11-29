pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "../../common"
import "../../../services"
import "../SettingsRegistry.js" as Registry

Singleton {
    id: root

    property bool visible: false

    // True from the moment the window is requested until its close fade has
    // finished; shell.qml drives the window's LazyLoader from this.
    property bool loaded: false

    property string currentPage: "general"

    // Navigation history (page ids) and the cursor into it.
    property var history: ["general"]
    property int historyIndex: 0

    readonly property bool canGoBack: historyIndex > 0
    readonly property bool canGoForward: historyIndex < history.length - 1

    // Top-level page of the current navigation id ("island/shape" -> "island").
    readonly property string currentTopPage: Registry.pageOf(currentPage)

    // Toast shown at the bottom of the window (see Toast.qml). `undoSnapshot`
    // holds the values replaced by the last restore.
    property string toastMessage: ""
    property var undoSnapshot: null
    property int toastSerial: 0
    // Hold for the toasts of big changes (import, restore all): 0 = the normal hold.
    property int toastHoldMs: 0
    readonly property int longToastMs: Appearance.animation.toastHold * 5 / 2

    // Shows a toast; with a snapshot (values that were replaced) it offers an Undo.
    function showToast(message, snapshot, holdMs) {
        root.undoSnapshot = snapshot ?? null;
        root.toastHoldMs = holdMs ?? 0;
        root.toastMessage = message;
        root.toastSerial += 1;
    }

    // Resets every leaf under `prefixes` and offers an undo.
    function restoreDefaults(prefixes, long) {
        const snap = Settings.snapshot(prefixes);
        for (const pre of prefixes)
            Settings.resetSection(pre);
        root.showToast(I18n.tr("common.restoredDefaults"), snap, long === true ? root.longToastMs : 0);
    }

    function undoRestore() {
        if (root.undoSnapshot)
            Settings.restoreSnapshot(root.undoSnapshot);
        root.undoSnapshot = null;
        root.toastMessage = "";
    }

    function dismissToast() {
        root.toastMessage = "";
        root.undoSnapshot = null;
    }

    function open(page) {
        if (page && page.length > 0)
            root.navigate(page);
        root.visible = true;
    }

    function close() {
        root.visible = false;
    }

    function toggle() {
        root.visible = !root.visible;
    }

    // ---- Search ------------------------------------------------------------
    // Bumped to focus the sidebar search field (Ctrl+F / Ctrl+K).
    property int focusSearchSerial: 0

    function focusSearch() {
        root.focusSearchSerial += 1;
    }

    // Items a search result can point at (see scaffold/RevealMark.qml): rows, heroes and
    // section groups register themselves while they exist.
    property var _targets: []
    // Title of the row to scroll to and pulse once its page is showing.
    property string revealTitle: ""
    property int revealSerial: 0

    function registerTarget(t) {
        root._targets = root._targets.concat([t]);
    }

    function unregisterTarget(t) {
        root._targets = root._targets.filter(x => x !== t);
    }

    // Opens a SettingsSearch result: its page, then its row.
    function openResult(result) {
        root.revealTitle = result.kind === "row" ? result.title : "";
        root.navigate(result.nav);
        root.revealSerial += 1;
    }

    // ---- Keyboard navigation --------------------------------------------------
    // Stamped by the window on Tab / arrow key presses; pages only auto-scroll to
    // the focused control when focus moved right after one of those keys.
    property double lastNavKeyMs: 0

    function keyNavRecent() {
        return Date.now() - root.lastNavKeyMs < 300;
    }

    // ---- Overlays (sheets, pickers) -----------------------------------------
    // An open overlay registers itself and must expose dismiss(). Esc closes the top
    // one before it would close the window (see SettingsWindow).
    property var _overlays: []
    readonly property bool hasOverlay: _overlays.length > 0

    // Applied on the next tick so the sheet has already taken the focus (the control
    // that opened it stops being a tab stop only after that).
    function setOverlay(item, on) {
        Qt.callLater(() => {
            const rest = root._overlays.filter(x => x && x !== item);
            root._overlays = on ? rest.concat([item]) : rest;
        });
    }

    // True when an overlay was open and got dismissed.
    function dismissTopOverlay() {
        const live = root._overlays.filter(x => x);
        root._overlays = live;
        if (live.length === 0)
            return false;
        live[live.length - 1].dismiss();
        return true;
    }

    // ---- Last viewed page ----------------------------------------------------
    // Remembered across window opens by this singleton and across shell restarts in
    // $XDG_STATE_HOME/yoru/settings-ui.json (UI state, not part of settings.json).
    readonly property string stateDir: {
        const x = Quickshell.env("XDG_STATE_HOME") ?? "";
        return (x.length > 0 ? x : (Quickshell.env("HOME") ?? "") + "/.local/state") + "/yoru";
    }
    property bool _restored: false

    function _validPage(id) {
        const r = Registry.resolve(id);
        return r.page !== null && (id === r.page.id || r.sub !== null);
    }

    function _applySaved(text) {
        try {
            const page = JSON.parse(text).page;
            if (typeof page === "string" && root._validPage(page) && root.historyIndex === 0 && root.history.length === 1) {
                root.currentPage = page;
                root.history = [page];
            }
        } catch (e) {}
        root._restored = true;
    }

    onCurrentPageChanged: if (root._restored)
        saveTimer.restart()

    FileView {
        path: root.stateDir + "/settings-ui.json"
        blockLoading: true
        printErrors: false
        onLoaded: root._applySaved(text())
        onLoadFailed: root._restored = true
    }

    Timer {
        id: saveTimer
        interval: Appearance.animation.hideDelay
        onTriggered: {
            if (!saver.running)
                saver.running = true;
        }
    }

    Process {
        id: saver
        command: ["sh", "-c", "mkdir -p \"$1\" && printf '%s\\n' \"$2\" > \"$1/settings-ui.json\"", "sh", root.stateDir, JSON.stringify({
            "page": root.currentPage
        })]
    }

    function navigate(page) {
        if (!page || page === root.currentPage)
            return;
        const h = root.history.slice(0, root.historyIndex + 1);
        h.push(page);
        root.history = h;
        root.historyIndex = h.length - 1;
        root.currentPage = page;
    }

    function back() {
        if (!root.canGoBack)
            return;
        root.historyIndex -= 1;
        root.currentPage = root.history[root.historyIndex];
    }

    function forward() {
        if (!root.canGoForward)
            return;
        root.historyIndex += 1;
        root.currentPage = root.history[root.historyIndex];
    }

    onVisibleChanged: {
        if (root.visible) {
            unloadTimer.stop();
            root.loaded = true;
        } else {
            unloadTimer.restart();
        }
    }

    Timer {
        id: unloadTimer
        interval: Appearance.animation.fast + 100
        onTriggered: root.loaded = false
    }
}
