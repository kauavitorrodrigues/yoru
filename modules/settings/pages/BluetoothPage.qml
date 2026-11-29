import QtQuick
import Quickshell.Bluetooth
import Quickshell.Io
import "../../common"
import "../../../services"
import "../controls"
import "../rows"
import "../state"
import "../scaffold"
import "../views"
import "../helpers/lists.js" as Lists
import "../helpers/bluetooth.js" as BluetoothHelpers
import "../consts/bluetooth.js" as BluetoothConsts

// Bluetooth through Quickshell's native BlueZ module.
//  States: BlueZ missing / no adapter / adapter blocked / adapter off / normal.
//  Discovery only runs while this page is visible and the adapter is on.
SettingsPage {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool hasAdapter: adapter !== null && adapter !== undefined
    readonly property bool blocked: hasAdapter && adapter.state === BluetoothAdapterState.Blocked
    readonly property bool powered: hasAdapter && adapter.state === BluetoothAdapterState.Enabled
    readonly property bool busyPower: hasAdapter && (adapter.state === BluetoothAdapterState.Enabling || adapter.state === BluetoothAdapterState.Disabling)
    readonly property bool onPage: SettingsState.visible && SettingsState.currentPage === "bluetooth"

    // org.bluez present on the system bus (checked once, and on demand).
    property bool serviceUp: false

    Process {
        id: busCheck
        command: ["busctl", "--system", "--no-pager", "status", "org.bluez"]
        onExited: code => root.serviceUp = code === 0
    }

    function recheck() {
        if (!busCheck.running)
            busCheck.running = true;
    }

    onHasAdapterChanged: if (!hasAdapter)
        recheck()

    // ---- discovery lifecycle -------------------------------------------------
    readonly property bool wantDiscovery: onPage && powered
    property bool startedDiscovery: false

    function syncDiscovery() {
        if (!hasAdapter)
            return;
        if (wantDiscovery && !adapter.discovering) {
            adapter.discovering = true;
            startedDiscovery = true;
        } else if (!wantDiscovery && startedDiscovery) {
            adapter.discovering = false;
            startedDiscovery = false;
        }
    }
    onWantDiscoveryChanged: syncDiscovery()
    onAdapterChanged: syncDiscovery()
    Component.onDestruction: {
        if (startedDiscovery && hasAdapter)
            adapter.discovering = false;
    }

    // ---- device lists ----------------------------------------------------------
    readonly property var allDevices: hasAdapter && adapter.devices ? adapter.devices.values : []

    readonly property var _mineRaw: allDevices.filter(d => BluetoothHelpers.isKnown(d)).sort((a, b) => (b.connected - a.connected) || BluetoothHelpers.byName(a, b))
    readonly property var _nearbyRaw: allDevices.filter(d => !BluetoothHelpers.isKnown(d) && BluetoothHelpers.hasRealName(d)).sort(BluetoothHelpers.byName)
    property var mine: []
    property var nearby: []

    on_MineRawChanged: if (!Lists.sameItems(mine, _mineRaw))
        mine = _mineRaw
    on_NearbyRawChanged: if (!Lists.sameItems(nearby, _nearbyRaw))
        nearby = _nearbyRaw
    Component.onCompleted: {
        mine = _mineRaw;
        nearby = _nearbyRaw;
        if (!hasAdapter)
            recheck();
    }

    // ---- empty states -----------------------------------------------------------
    EmptyState {
        visible: !root.hasAdapter && !root.serviceUp
        glyph: "󰂲"
        title: I18n.tr("bluetooth.unavailable.title")
        reason: I18n.tr("bluetooth.unavailable.reason")
        hint: I18n.tr("bluetooth.unavailable.hint")
        commands: ["sudo pacman -S bluez bluez-utils", "sudo systemctl enable --now bluetooth"]
        actionText: I18n.tr("bluetooth.unavailable.recheck")
        onAction: root.recheck()
    }

    EmptyState {
        visible: !root.hasAdapter && root.serviceUp
        glyph: "󰂲"
        title: I18n.tr("bluetooth.noAdapter.title")
        reason: I18n.tr("bluetooth.noAdapter.reason")
        hint: I18n.tr("bluetooth.noAdapter.hint")
        actionText: I18n.tr("bluetooth.unavailable.recheck")
        onAction: root.recheck()
    }

    // ---- adapter ---------------------------------------------------------------
    SettingsGroup {
        visible: root.hasAdapter

        SettingsRow {
            title: root.hasAdapter ? (root.adapter.name || I18n.tr("bluetooth.power.title")) : ""
            description: root.hasAdapter ? I18n.tr("bluetooth.power.discoverable", {
                name: root.adapter.name
            }) : ""

            YSwitch {
                checked: root.hasAdapter && (root.adapter.enabled || root.adapter.state === BluetoothAdapterState.Enabling)
                enabled: !root.blocked && !root.busyPower
                onToggled: value => {
                    if (root.hasAdapter)
                        root.adapter.enabled = value;
                }
            }
        }
    }

    EmptyState {
        visible: root.blocked
        glyph: "󰂲"
        title: I18n.tr("bluetooth.blocked.title")
        reason: I18n.tr("bluetooth.blocked.reason")
        hint: I18n.tr("bluetooth.blocked.hint")
        commands: ["rfkill unblock bluetooth"]
    }

    // ---- device row ---------------------------------------------------------------
    component DeviceRow: TileRow {
        id: row
        required property var device
        required property bool known

        readonly property bool connecting: device.state === BluetoothDeviceState.Connecting
        readonly property bool disconnecting: device.state === BluetoothDeviceState.Disconnecting
        readonly property bool working: pending || connecting || disconnecting || device.pairing
        property bool pending: false
        property bool wantConnect: false

        glyph: BluetoothHelpers.glyphFor(device.icon)
        active: device.connected
        title: device.name || device.address
        subtitleVisible: known || working
        subtitle: {
            if (row.device.pairing)
                return I18n.tr("bluetooth.status.pairing");
            if (row.connecting || (row.pending && !row.device.connected && row.device.paired))
                return I18n.tr("bluetooth.status.connecting");
            if (row.disconnecting)
                return I18n.tr("bluetooth.status.disconnecting");
            if (row.device.connected) {
                const s = I18n.tr("bluetooth.status.connected");
                return row.device.batteryAvailable ? s + " · " + I18n.tr("bluetooth.status.battery", {
                    percent: Math.round(row.device.battery * 100)
                }) : s;
            }
            return I18n.tr("bluetooth.status.notConnected");
        }

        function begin() {
            error = "";
            pending = true;
            timeout.restart();
        }
        function finish() {
            pending = false;
            timeout.stop();
        }
        function failWith(key) {
            finish();
            wantConnect = false;
            error = I18n.tr(key);
        }

        function doConnect() {
            begin();
            device.connect();
        }
        function doPair() {
            begin();
            wantConnect = true;
            device.pair();
        }

        Timer {
            id: timeout
            interval: BluetoothConsts.ATTEMPT_TIMEOUT_MS
            onTriggered: row.failWith(row.device.paired ? "bluetooth.error.connect" : "bluetooth.error.pair")
        }

        Connections {
            target: row.device
            function onPairedChanged() {
                if (row.device.paired && row.wantConnect) {
                    row.wantConnect = false;
                    row.device.trusted = true;
                    row.device.connect();
                } else if (!row.device.paired && row.pending && row.wantConnect && !row.device.pairing) {
                    row.failWith("bluetooth.error.pair");
                }
            }
            function onConnectedChanged() {
                if (row.device.connected)
                    row.finish();
            }
            function onPairingChanged() {
                if (!row.device.pairing && row.pending && row.wantConnect && !row.device.paired)
                    row.failWith("bluetooth.error.pair");
            }
            function onStateChanged() {
                // Connection attempt ended without a connection.
                if (row.device.state === BluetoothDeviceState.Disconnected && row.pending && row.device.paired && !row.wantConnect)
                    row.failWith("bluetooth.error.connect");
            }
        }

        YButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: row.device.pairing
            text: I18n.tr("bluetooth.action.cancel")
            onClicked: {
                row.device.cancelPair();
                row.finish();
                row.wantConnect = false;
            }
        }
        YButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: !row.device.pairing
            enabled: !row.working
            variant: row.known && row.device.connected ? "outline" : "primary"
            text: {
                if (!row.known)
                    return I18n.tr("bluetooth.action.pair");
                return row.device.connected ? I18n.tr("bluetooth.action.disconnect") : I18n.tr("bluetooth.action.connect");
            }
            onClicked: {
                if (!row.known)
                    row.doPair();
                else if (row.device.connected)
                    row.device.disconnect();
                else
                    row.doConnect();
            }
        }
        YButton {
            id: more
            anchors.verticalCenter: parent.verticalCenter
            visible: row.known
            variant: "ghost"
            glyph: "󰇘"
            onClicked: menu.openAt(more)
        }

        YMenu {
            id: menu
            showChecks: false
            options: [
                {
                    value: row.device.trusted ? BluetoothConsts.DeviceAction.UNTRUST : BluetoothConsts.DeviceAction.TRUST,
                    label: row.device.trusted ? I18n.tr("bluetooth.action.untrust") : I18n.tr("bluetooth.action.trust")
                },
                {
                    value: BluetoothConsts.DeviceAction.FORGET,
                    label: I18n.tr("bluetooth.action.forget")
                }
            ]
            onChosen: v => {
                if (v === BluetoothConsts.DeviceAction.FORGET)
                    row.device.forget();
                else
                    row.device.trusted = v === BluetoothConsts.DeviceAction.TRUST;
            }
        }
    }

    SettingsGroup {
        visible: root.hasAdapter && !root.blocked
        title: I18n.tr("bluetooth.mine.title")

        Hint {
            visible: root.mine.length === 0
            text: I18n.tr("bluetooth.mine.empty")
        }
        Repeater {
            model: root.mine
            delegate: DeviceRow {
                required property var modelData
                device: modelData
                known: true
            }
        }
    }

    SettingsGroup {
        visible: root.hasAdapter && !root.blocked
        title: I18n.tr("bluetooth.nearby.title")

        Hint {
            visible: root.nearby.length === 0
            text: !root.powered ? I18n.tr("bluetooth.nearby.off") : (root.hasAdapter && root.adapter.discovering ? I18n.tr("bluetooth.nearby.searching") : I18n.tr("bluetooth.nearby.empty"))
        }
        Repeater {
            model: root.nearby
            delegate: DeviceRow {
                required property var modelData
                device: modelData
                known: false
            }
        }
    }
}
