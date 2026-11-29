import QtQuick
import Quickshell.Io
import "../../common"
import "../../../services"
import "../controls"
import "../rows"
import "../state"
import "../scaffold"
import "../views"
import "../helpers/nmcli.js" as Nmcli
import "../helpers/network.js" as NetworkHelpers
import "../consts/network.js" as NetworkConsts

// Network through NetworkManager's `nmcli` (terse, escaped output; every command is
// an argv list, never a shell string; passwords are never logged or shown).
//  States: NetworkManager not running / no Wi-Fi adapter / Wi-Fi off / normal.
//  Rescans on open and on demand; refreshes every ~10 s while the page is visible.
SettingsPage {
    id: root

    readonly property bool onPage: SettingsState.visible && SettingsState.currentPage === "network"
    readonly property int pollInterval: 10000
    readonly property int actTimeoutSec: 30

    // ---- model -----------------------------------------------------------------
    property bool loaded: false
    property bool nmUp: true
    property string wifiDevice: ""
    property bool wifiOn: false
    property bool wifiHwOn: true
    property var networks: []   // [{ ssid, signal, security, secured, inUse, known }]
    property var wired: []      // [{ dev, state, connection, ip, speed }]
    property bool scanning: false
    readonly property var current: networks.find(n => n.inUse) ?? null

    readonly property var hiddenDevice: /^(veth|docker|br-|virbr|vnet|tap|tun|lo$)/

    // ---- refresh pipeline ---------------------------------------------------------
    // check -> status -> (radio -> wifi list -> known) -> wired details, one at a time.
    property bool busy: false
    property bool queued: false
    property bool queuedRescan: false
    property bool rescanNext: false
    property var wiredQueue: []
    property var wiredAcc: []
    property var devs: []
    property var knownSet: ({})

    function refresh(rescan) {
        if (busy) {
            queued = true;
            queuedRescan = queuedRescan || rescan;
            return;
        }
        busy = true;
        rescanNext = rescan;
        scanning = rescan;
        watchdog.restart();
        checkProc.running = true;
    }

    function done() {
        busy = false;
        scanning = false;
        watchdog.stop();
        loaded = true;
        if (queued) {
            queued = false;
            const r = queuedRescan;
            queuedRescan = false;
            refresh(r);
        }
    }

    Timer {
        id: watchdog
        interval: 20000
        onTriggered: {
            checkProc.running = false;
            statusProc.running = false;
            radioProc.running = false;
            listProc.running = false;
            knownProc.running = false;
            showProc.running = false;
            root.done();
        }
    }

    Process {
        id: checkProc
        command: ["nmcli", "-t", "-f", "RUNNING", "general"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.nmUp = text.trim() === "running";
                if (root.nmUp)
                    statusProc.running = true;
                else
                    root.done();
            }
        }
    }

    Process {
        id: statusProc
        command: ["nmcli", "-t", "-e", "yes", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = Nmcli.lines(text).map(l => Nmcli.splitTerse(l)).filter(f => f.length >= 4).map(f => ({
                    dev: f[0],
                    type: f[1],
                    state: f[2],
                    connection: f[3]
                })).filter(d => !root.hiddenDevice.test(d.dev));
                root.devs = all;
                const w = all.find(d => d.type === "wifi");
                root.wifiDevice = w ? w.dev : "";
                root.wiredQueue = all.filter(d => d.type === "ethernet" && !d.state.startsWith("unmanaged")).map(d => d.dev);
                root.wiredAcc = [];
                if (root.wifiDevice.length > 0)
                    radioProc.running = true;
                else
                    root.nextWired();
            }
        }
    }

    Process {
        id: radioProc
        command: ["nmcli", "-t", "-f", "WIFI,WIFI-HW", "radio"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = Nmcli.splitTerse(text.trim());
                root.wifiOn = f[0] === "enabled";
                root.wifiHwOn = f.length < 2 || f[1] === "enabled";
                if (root.wifiOn)
                    knownProc.running = true;
                else {
                    root.networks = [];
                    root.nextWired();
                }
            }
        }
    }

    Process {
        id: knownProc
        command: ["nmcli", "-t", "-e", "yes", "-f", "NAME,TYPE", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                const set = {};
                Nmcli.lines(text).map(l => Nmcli.splitTerse(l)).filter(f => f[1] === "802-11-wireless").forEach(f => set[f[0]] = true);
                root.knownSet = set;
                listProc.command = ["nmcli", "-t", "-e", "yes", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list", "ifname", root.wifiDevice, "--rescan", root.rescanNext ? "yes" : "auto"];
                listProc.running = true;
            }
        }
    }

    Process {
        id: listProc
        stdout: StdioCollector {
            onStreamFinished: {
                const best = {};
                Nmcli.lines(text).map(l => Nmcli.splitTerse(l)).filter(f => f.length >= 4 && f[1].length > 0).forEach(f => {
                    const sec = f[3] === "--" ? "" : f[3];
                    const n = {
                        ssid: f[1],
                        signal: parseInt(f[2]) || 0,
                        security: sec,
                        secured: sec.length > 0 && !sec.startsWith("OWE"),
                        inUse: f[0] === "*",
                        known: root.knownSet[f[1]] === true
                    };
                    const old = best[n.ssid];
                    if (!old || (n.inUse && !old.inUse) || (n.inUse === old.inUse && n.signal > old.signal))
                        best[n.ssid] = n;
                });
                const list = Object.keys(best).map(k => best[k]);
                list.sort((a, b) => (b.inUse - a.inUse) || (b.signal - a.signal) || a.ssid.localeCompare(b.ssid));
                root.networks = list;
                root.nextWired();
            }
        }
    }

    function nextWired() {
        if (wiredQueue.length === 0) {
            wired = wiredAcc;
            done();
            return;
        }
        const d = wiredQueue[0];
        wiredQueue = wiredQueue.slice(1);
        showProc.dev = d;
        showProc.command = ["nmcli", "-t", "-e", "yes", "-f", "GENERAL.STATE,GENERAL.CONNECTION,CAPABILITIES.SPEED,IP4.ADDRESS", "device", "show", d];
        showProc.running = true;
    }

    Process {
        id: showProc
        property string dev
        stdout: StdioCollector {
            onStreamFinished: {
                const v = {};
                Nmcli.lines(text).forEach(l => {
                    const i = l.indexOf(":");
                    if (i > 0) {
                        const k = l.substring(0, i).replace(/\[\d+\]$/, "");
                        if (v[k] === undefined)
                            v[k] = Nmcli.splitTerse(l.substring(i + 1)).join(":");
                    }
                });
                const state = v["GENERAL.STATE"] ?? "";
                const speed = v["CAPABILITIES.SPEED"] ?? "";
                const acc = root.wiredAcc.slice();
                acc.push({
                    dev: showProc.dev,
                    connected: state.startsWith("100"),
                    unplugged: state.indexOf("unavailable") >= 0,
                    connection: v["GENERAL.CONNECTION"] ?? "",
                    ip: (v["IP4.ADDRESS"] ?? "").split("/")[0],
                    speed: speed.startsWith("unknown") ? "" : speed
                });
                root.wiredAcc = acc;
                root.nextWired();
            }
        }
    }

    // Poll only while the page is visible.
    Timer {
        interval: root.pollInterval
        repeat: true
        running: root.onPage && root.nmUp
        onTriggered: root.refresh(false)
    }
    onOnPageChanged: if (onPage)
        refresh(true)
    Component.onCompleted: if (onPage)
        refresh(true)

    // ---- actions (connect, radio, forget): one at a time -----------------------------
    property string actKind: ""
    property string actSsid: ""
    property int actCode: -1
    property string actErr: ""
    property bool actExited: false
    property bool actErrDone: false
    readonly property bool acting: actKind.length > 0
    property var rowErrors: ({})

    function setRowError(ssid, key) {
        const e = Object.assign({}, rowErrors);
        if (key.length > 0)
            e[ssid] = I18n.tr(key);
        else
            delete e[ssid];
        rowErrors = e;
    }

    function runAct(kind, ssid, cmd) {
        if (acting)
            return;
        actKind = kind;
        actSsid = ssid;
        actCode = -1;
        actErr = "";
        actExited = false;
        actErrDone = false;
        actProc.command = cmd;
        actProc.running = true;
    }

    function actTry() {
        if (!actExited || !actErrDone)
            return;
        const kind = actKind;
        const ssid = actSsid;
        const ok = actCode === 0;
        const wrongPw = actErr.indexOf("Secrets were required") >= 0 || actErr.indexOf("password") >= 0;
        actErr = "";
        actKind = "";
        actSsid = "";
        if (NetworkHelpers.isConnectAction(kind)) {
            if (ok) {
                setRowError(ssid, "");
                sheet.finish(true);
            } else {
                const key = wrongPw ? "network.error.wrongPassword" : "network.error.connect";
                if (kind === NetworkConsts.Action.CONNECT)
                    setRowError(ssid, key);
                else
                    sheet.finish(false, key);
            }
        } else if (!ok) {
            setRowError(ssid, kind === NetworkConsts.Action.FORGET ? "network.error.forget" : (kind === NetworkConsts.Action.RADIO ? "network.error.radio" : "network.error.disconnect"));
            if (kind === NetworkConsts.Action.RADIO)
                radioError = I18n.tr("network.error.radio");
        } else if (kind === NetworkConsts.Action.RADIO) {
            radioError = "";
        }
        refresh(NetworkHelpers.isConnectAction(kind) || kind === NetworkConsts.Action.RADIO);
    }
    property string radioError: ""

    Process {
        id: actProc
        onExited: code => {
            root.actCode = code;
            root.actExited = true;
            root.actTry();
        }
        stderr: StdioCollector {
            onStreamFinished: {
                root.actErr = text;
                root.actErrDone = true;
                root.actTry();
            }
        }
    }

    function ifname() {
        return wifiDevice.length > 0 ? ["ifname", wifiDevice] : [];
    }

    function connectNet(n) {
        setRowError(n.ssid, "");
        if (n.known)
            runAct(NetworkConsts.Action.CONNECT, n.ssid, ["nmcli", "-w", String(actTimeoutSec), "connection", "up", "id", n.ssid]);
        else if (!n.secured)
            runAct(NetworkConsts.Action.CONNECT, n.ssid, ["nmcli", "-w", String(actTimeoutSec), "device", "wifi", "connect", n.ssid].concat(ifname()));
        else
            sheet.openFor(n.ssid, false);
    }

    function submitSheet() {
        const hidden = sheet.hidden;
        const ssid = hidden ? sheet.ssidText.trim() : sheet.ssid;
        if (ssid.length === 0 || acting)
            return;
        sheet.busy = true;
        sheet.error = "";
        let cmd = ["nmcli", "-w", String(actTimeoutSec), "device", "wifi", "connect", ssid];
        if (sheet.password.length > 0)
            cmd = cmd.concat(["password", sheet.password]);
        if (hidden)
            cmd = cmd.concat(["hidden", "yes"]);
        runAct(hidden ? NetworkConsts.Action.JOIN : NetworkConsts.Action.CONNECT_PSK, ssid, cmd.concat(ifname()));
    }

    function setRadio(on) {
        runAct(NetworkConsts.Action.RADIO, "", ["nmcli", "radio", "wifi", on ? "on" : "off"]);
    }

    // ---- list rows ------------------------------------------------------------------------
    component WifiRow: TileRow {
        id: wr
        required property var net
        readonly property bool working: root.acting && root.actSsid === net.ssid
        glyph: NetworkHelpers.signalGlyph(net.signal)
        active: net.inUse
        title: net.ssid
        error: root.rowErrors[net.ssid] ?? ""
        subtitle: {
            const parts = [];
            if (wr.working)
                parts.push(I18n.tr("network.status.connecting"));
            else if (net.inUse)
                parts.push(I18n.tr("network.status.connected"));
            else if (net.known)
                parts.push(I18n.tr("network.status.saved"));
            parts.push(net.secured || net.security.length > 0 ? net.security : I18n.tr("network.security.open"));
            parts.push(I18n.tr("network.signal", {
                percent: net.signal
            }));
            return parts.join(" · ");
        }

        Text {
            visible: wr.net.secured
            anchors.verticalCenter: parent.verticalCenter
            text: "󰌾"
            color: Appearance.colors.textMuted
            font.family: Appearance.fonts.primary
            font.pixelSize: Appearance.fonts.sizes.sm
        }
        YButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: !wr.net.inUse
            enabled: !root.acting
            variant: "primary"
            text: I18n.tr("network.action.connect")
            onClicked: root.connectNet(wr.net)
        }
        YButton {
            id: more
            anchors.verticalCenter: parent.verticalCenter
            visible: wr.net.known || wr.net.inUse
            variant: "ghost"
            glyph: "󰇘"
            enabled: !root.acting
            onClicked: menu.openAt(more)
        }
        YMenu {
            id: menu
            showChecks: false
            options: {
                const o = [];
                if (wr.net.inUse)
                    o.push({
                        value: NetworkConsts.Action.DISCONNECT,
                        label: I18n.tr("network.action.disconnect")
                    });
                if (wr.net.known)
                    o.push({
                        value: NetworkConsts.Action.FORGET,
                        label: I18n.tr("network.action.forget")
                    });
                return o;
            }
            onChosen: v => {
                root.setRowError(wr.net.ssid, "");
                if (v === NetworkConsts.Action.FORGET)
                    root.runAct(NetworkConsts.Action.FORGET, wr.net.ssid, ["nmcli", "connection", "delete", "id", wr.net.ssid]);
                else
                    root.runAct(NetworkConsts.Action.DISCONNECT, wr.net.ssid, ["nmcli", "device", "disconnect", root.wifiDevice]);
            }
        }
    }

    // ---- states ------------------------------------------------------------------------------
    EmptyState {
        visible: root.loaded && !root.nmUp
        glyph: "󰖪"
        title: I18n.tr("network.unavailable.title")
        reason: I18n.tr("network.unavailable.reason")
        hint: I18n.tr("network.unavailable.hint")
        commands: ["sudo systemctl enable --now NetworkManager"]
        actionText: I18n.tr("network.unavailable.recheck")
        onAction: root.refresh(false)
    }

    Hint {
        visible: !root.loaded
        text: I18n.tr("network.loading")
    }

    // ---- Wi-Fi ----------------------------------------------------------------------------------
    EmptyState {
        visible: root.loaded && root.nmUp && root.wifiDevice.length === 0
        glyph: "󰖪"
        title: I18n.tr("network.noAdapter.title")
        reason: I18n.tr("network.noAdapter.reason")
        hint: I18n.tr("network.noAdapter.hint")
    }

    SettingsGroup {
        visible: root.loaded && root.nmUp && root.wifiDevice.length > 0
        title: I18n.tr("network.wifi.title")

        SettingsRow {
            title: I18n.tr("network.wifi.power.title")
            description: !root.wifiHwOn ? I18n.tr("network.wifi.hwOff") : (!root.wifiOn ? I18n.tr("network.wifi.off") : (root.current ? I18n.tr("network.wifi.connectedTo", {
                name: root.current.ssid
            }) : I18n.tr("network.wifi.notConnected")))

            Row {
                spacing: root.cfg.rowPaddingY / 2

                YButton {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.wifiOn
                    variant: "ghost"
                    glyph: "󰑐"
                    enabled: !root.busy
                    onClicked: root.refresh(true)
                }
                YSwitch {
                    anchors.verticalCenter: parent.verticalCenter
                    checked: root.wifiOn
                    enabled: root.wifiHwOn && !root.acting
                    onToggled: value => root.setRadio(value)
                }
            }
        }
        Hint {
            visible: root.radioError.length > 0
            danger: true
            text: root.radioError
        }
    }

    SettingsGroup {
        visible: root.loaded && root.nmUp && root.wifiDevice.length > 0 && root.wifiOn
        title: I18n.tr("network.networks.title")

        Hint {
            visible: root.networks.length === 0
            text: root.scanning ? I18n.tr("network.networks.scanning") : I18n.tr("network.networks.empty")
        }
        Repeater {
            model: root.networks
            delegate: WifiRow {
                required property var modelData
                net: modelData
            }
        }
        SettingsRow {
            title: I18n.tr("network.other.title")
            description: I18n.tr("network.other.description")

            YButton {
                text: I18n.tr("network.other.join")
                enabled: !root.acting
                onClicked: sheet.openFor("", true)
            }
        }
    }

    // ---- Wired ------------------------------------------------------------------------------------
    SettingsGroup {
        visible: root.loaded && root.nmUp
        title: I18n.tr("network.wired.title")

        Hint {
            visible: root.wired.length === 0
            text: I18n.tr("network.wired.empty")
        }
        Repeater {
            model: root.wired
            delegate: TileRow {
                id: wrow
                required property var modelData
                glyph: "󰈀"
                active: modelData.connected
                title: modelData.connection.length > 0 ? modelData.connection : modelData.dev
                subtitle: {
                    const parts = [];
                    if (modelData.connected)
                        parts.push(I18n.tr("network.status.connected"));
                    else
                        parts.push(modelData.unplugged ? I18n.tr("network.wired.unplugged") : I18n.tr("network.status.disconnected"));
                    if (modelData.ip.length > 0)
                        parts.push(modelData.ip);
                    if (modelData.connected && modelData.speed.length > 0)
                        parts.push(modelData.speed);
                    return parts.join(" · ");
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: wrow.modelData.dev
                    color: Appearance.colors.textMuted
                    font.family: Appearance.fonts.ui
                    font.features: ({"tnum": 1})
                    font.pixelSize: Appearance.fonts.sizes.sm
                }
            }
        }
    }

    // ---- password / hidden network sheet -------------------------------------------------------------
    overlays: [
        Item {
            id: sheet

            property string ssid: ""
            property bool hidden: false
            property string ssidText: ""
            property string password: ""
            property bool reveal: false
            property bool busy: false
            property string error: ""
            property bool opened: false
            readonly property bool isOverlay: true
            readonly property bool canSubmit: !busy && (hidden ? ssidText.trim().length > 0 : true) && (hidden || password.length > 0)

            anchors.fill: parent
            z: 20
            visible: opacity > 0
            opacity: opened ? 1 : 0
            focus: opened

            function openFor(name, isHidden) {
                ssid = name;
                hidden = isHidden;
                ssidText = "";
                password = "";
                reveal = false;
                busy = false;
                error = "";
                opened = true;
                forceActiveFocus();
                Qt.callLater(() => (isHidden ? ssidField : pwField).forceActiveFocus());
            }
            function dismiss() {
                if (!opened)
                    return;
                if (busy)
                    actProc.running = false;
                opened = false;
                password = "";
                busy = false;
            }
            function finish(ok, key) {
                busy = false;
                if (ok) {
                    opened = false;
                    password = "";
                } else {
                    error = I18n.tr(key);
                }
            }
            function submit() {
                if (canSubmit)
                    root.submitSheet();
            }

            onOpenedChanged: SettingsState.setOverlay(sheet, opened)

            Behavior on opacity {
                NumberAnimation {
                    duration: Appearance.animation.fast
                    easing.type: Appearance.animationCurves.outCubic
                }
            }

            Keys.onShortcutOverride: event => {
                if (event.key === Qt.Key_Escape && sheet.opened)
                    event.accepted = true;
            }
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape)
                    sheet.dismiss();
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                    sheet.submit();
                else
                    return;
                event.accepted = true;
            }

            Rectangle {
                anchors.fill: parent
                color: Appearance.colors.scrim
                MouseArea {
                    anchors.fill: parent
                    onPressed: sheet.dismiss()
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
                scale: sheet.opened ? 1 : root.cfg.popupScale
                Behavior on scale {
                    NumberAnimation {
                        duration: Appearance.animation.fast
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
                        wrapMode: Text.WordWrap
                        text: sheet.hidden ? I18n.tr("network.sheet.hiddenTitle") : I18n.tr("network.sheet.title", {
                            name: sheet.ssid
                        })
                        color: Appearance.colors.textPrimary
                        font.family: Appearance.fonts.ui
                        font.pixelSize: Appearance.fonts.sizes.base
                        font.weight: Font.DemiBold
                    }
                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        text: sheet.hidden ? I18n.tr("network.sheet.hiddenMessage") : I18n.tr("network.sheet.message")
                        color: Appearance.colors.textSecondary
                        font.family: Appearance.fonts.ui
                        font.pixelSize: Appearance.fonts.sizes.md
                    }
                    YTextField {
                        id: ssidField
                        visible: sheet.hidden
                        width: parent.width
                        mono: false
                        enabled: !sheet.busy
                        placeholder: I18n.tr("network.sheet.ssid")
                        text: sheet.ssidText
                        onEdited: t => sheet.ssidText = t
                        onAccepted: pwField.forceActiveFocus()
                    }
                    Row {
                        width: parent.width
                        spacing: root.cfg.rowPaddingY / 2

                        YTextField {
                            id: pwField
                            width: parent.width - eye.width - parent.spacing
                            mono: false
                            password: !sheet.reveal
                            enabled: !sheet.busy
                            placeholder: I18n.tr("network.sheet.password")
                            text: sheet.password
                            onEdited: t => {
                                sheet.password = t;
                                sheet.error = "";
                            }
                            onAccepted: sheet.submit()
                        }
                        YButton {
                            id: eye
                            variant: "ghost"
                            glyph: sheet.reveal ? "󰈈" : "󰈉"
                            onClicked: sheet.reveal = !sheet.reveal
                        }
                    }
                    ErrorText {
                        width: parent.width
                        text: sheet.error
                    }
                    Row {
                        anchors.right: parent.right
                        spacing: root.cfg.rowPaddingY

                        YButton {
                            text: I18n.tr("common.cancel")
                            onClicked: sheet.dismiss()
                        }
                        YButton {
                            variant: "primary"
                            enabled: sheet.canSubmit
                            text: sheet.busy ? I18n.tr("network.status.connecting") : I18n.tr("network.action.connect")
                            onClicked: sheet.submit()
                        }
                    }
                }
            }
        }
    ]
}
