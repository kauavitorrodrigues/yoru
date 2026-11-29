import QtQuick
import Quickshell
import "../../common"
import "../../../services"
import "../controls"
import "../rows"
import "../state"
import "../scaffold"
import "../sheets"
import "../views"
import "../consts/displays.js" as DisplaysConsts

SettingsPage {
    id: root

    readonly property var screens: Quickshell.screens
    readonly property var filter: Settings.screenFilter
    readonly property string islandName: {
        const want = Settings.get("modules.island.monitor");
        if (want && screens.some(s => s.name === want))
            return want;
        return screens.length > 0 ? screens[0].name : "";
    }

    // A DisplaysConsts.DockMode value, derived from the effective filter.
    readonly property string dockMode: {
        const f = filter;
        if (!f || f.length === 0 || f.includes(DisplaysConsts.ScreenFilter.ALL))
            return DisplaysConsts.DockMode.ALL;
        if (f.length === 1 && f[0] === DisplaysConsts.ScreenFilter.PRIMARY)
            return DisplaysConsts.DockMode.PRIMARY;
        return DisplaysConsts.DockMode.CHOOSE;
    }

    function dockOn(screen) {
        return Settings.screenEnabled(screen);
    }

    // Connected monitors first, then configured names that are not connected.
    readonly property var dockNames: {
        const out = [];
        for (let i = 0; i < screens.length; i++)
            out.push(screens[i].name);
        const f = filter;
        for (let j = 0; f && j < f.length; j++) {
            if (f[j] !== DisplaysConsts.ScreenFilter.ALL && f[j] !== DisplaysConsts.ScreenFilter.PRIMARY && !out.includes(f[j]))
                out.push(f[j]);
        }
        return out;
    }

    function nameOn(name) {
        const f = filter;
        if (f.includes(name))
            return true;
        return f.includes(DisplaysConsts.ScreenFilter.PRIMARY) && screens.length > 0 && screens[0].name === name;
    }

    function connected(name) {
        return screens.some(s => s.name === name);
    }

    function setDockMode(mode) {
        if (mode === DisplaysConsts.DockMode.ALL) {
            Settings.set("performance.screens", [DisplaysConsts.ScreenFilter.ALL]);
        } else if (mode === DisplaysConsts.DockMode.PRIMARY) {
            Settings.set("performance.screens", [DisplaysConsts.ScreenFilter.PRIMARY]);
        } else {
            const on = [];
            for (let i = 0; i < screens.length; i++) {
                if (dockOn(screens[i]))
                    on.push(screens[i].name);
            }
            Settings.set("performance.screens", on);
        }
    }

    function toggleDock(name, enable) {
        const next = [];
        for (let i = 0; i < dockNames.length; i++) {
            const n = dockNames[i];
            if (n === name ? enable : nameOn(n))
                next.push(n);
        }
        // An empty list would mean "every display"; keep at least one.
        if (next.length > 0)
            Settings.set("performance.screens", next);
    }

    readonly property int onCount: {
        let c = 0;
        for (let i = 0; i < dockNames.length; i++) {
            if (nameOn(dockNames[i]))
                c++;
        }
        return c;
    }

    readonly property var monitorOptions: {
        const out = [
            {
                value: "",
                label: I18n.tr("island.monitor.firstScreen")
            }
        ];
        for (let i = 0; i < screens.length; i++)
            out.push({
                value: screens[i].name,
                label: screens[i].name
            });
        const cur = Settings.get("modules.island.monitor");
        if (cur && !out.some(o => o.value === cur))
            out.push({
                value: cur,
                label: cur
            });
        return out;
    }

    // ---- Display editing (MonitorService) ---------------------------------------
    property string selectedName: ""
    readonly property var mons: MonitorService.monitors
    readonly property string selName: {
        for (let i = 0; i < mons.length; i++) {
            if (mons[i].name === selectedName)
                return selectedName;
        }
        if (screens.length > 0 && mons.some(m => m.name === screens[0].name))
            return screens[0].name;
        return mons.length > 0 ? mons[0].name : "";
    }
    readonly property var selBase: selName.length > 0 ? MonitorService.base(selName) : null
    readonly property var sel: selName.length > 0 ? MonitorService.eff(selName) : null
    readonly property var selLogical: sel ? MonitorService.logicalSize(sel) : null
    readonly property string problem: MonitorService.validationError || MonitorService.error

    readonly property var resOptions: {
        const out = [];
        if (!selBase)
            return out;
        const list = MonitorService.uniqueResolutions(selBase);
        for (let i = 0; i < list.length; i++)
            out.push({
                value: list[i].w + "x" + list[i].h,
                label: list[i].w + " × " + list[i].h
            });
        return out;
    }

    readonly property var rateOptions: {
        const out = [];
        if (!selBase || !sel)
            return out;
        const rates = MonitorService.ratesFor(selBase, sel.w, sel.h);
        const count = {};
        rates.forEach(r => count[Math.round(r)] = (count[Math.round(r)] || 0) + 1);
        for (let i = 0; i < rates.length; i++) {
            const dup = count[Math.round(rates[i])] > 1;
            out.push({
                value: rates[i],
                label: I18n.tr("displays.refresh.hz", {
                    "n": dup ? rates[i].toFixed(2) : Math.round(rates[i])
                })
            });
        }
        return out;
    }

    readonly property var scaleOptions: {
        const out = [];
        if (!sel)
            return out;
        const list = MonitorService.validScales(sel);
        for (let i = 0; i < list.length; i++)
            out.push({
                value: list[i],
                label: Math.round(list[i] * 100) + "%"
            });
        return out;
    }
    readonly property var scaleValue: {
        if (!sel)
            return 1;
        for (let i = 0; i < scaleOptions.length; i++) {
            if (Math.abs(scaleOptions[i].value - sel.scale) < 0.0005)
                return scaleOptions[i].value;
        }
        return sel.scale;
    }

    readonly property var rotationOptions: [
        {
            value: 0,
            label: I18n.tr("displays.rotation.normal")
        },
        {
            value: 1,
            label: I18n.tr("displays.rotation.r90")
        },
        {
            value: 2,
            label: I18n.tr("displays.rotation.r180")
        },
        {
            value: 3,
            label: I18n.tr("displays.rotation.r270")
        },
        {
            value: 4,
            label: I18n.tr("displays.rotation.flipped")
        },
        {
            value: 5,
            label: I18n.tr("displays.rotation.flipped90")
        },
        {
            value: 6,
            label: I18n.tr("displays.rotation.flipped180")
        },
        {
            value: 7,
            label: I18n.tr("displays.rotation.flipped270")
        }
    ]

    readonly property var vrrOptions: [
        {
            value: 0,
            label: I18n.tr("displays.vrr.off")
        },
        {
            value: 1,
            label: I18n.tr("displays.vrr.on")
        },
        {
            value: 2,
            label: I18n.tr("displays.vrr.fullscreen")
        }
    ]

    readonly property var mirrorOptions: {
        const out = [
            {
                value: "",
                label: I18n.tr("displays.mirror.none")
            }
        ];
        for (let i = 0; i < mons.length; i++) {
            if (mons[i].name !== selName)
                out.push({
                    value: mons[i].name,
                    label: mons[i].name
                });
        }
        return out;
    }

    // ---- Night light & brightness ------------------------------------------------
    readonly property string nlMode: Settings.get("display.nightLight.mode") ?? DisplaysConsts.NightLightMode.ALWAYS
    readonly property bool nlEnabled: Settings.get("display.nightLight.enabled") === true
    property bool fromBad: false
    property bool toBad: false
    property bool latBad: false
    property bool lonBad: false
    readonly property var brightDev: BrightnessService.forMonitor(selName)

    readonly property string nlStatus: {
        if (!NightLightService.installed)
            return I18n.tr("displays.nightLight.status.missing");
        const st = NightLightService.status;
        if (st === "error")
            return I18n.tr("displays.nightLight.status.error", {
                "error": NightLightService.error
            });
        if (st === "on")
            return I18n.tr("displays.nightLight.status.on", {
                "n": NightLightService.temperature
            });
        if (nlMode === DisplaysConsts.NightLightMode.SUN && !NightLightService.coordsValid)
            return I18n.tr("displays.nightLight.status.needsLocation");
        if (nlMode === DisplaysConsts.NightLightMode.SCHEDULE && !NightLightService.scheduleValid)
            return I18n.tr("displays.nightLight.status.badSchedule");
        if (nlMode === DisplaysConsts.NightLightMode.SCHEDULE)
            return I18n.tr("displays.nightLight.status.waiting", {
                "from": NightLightService.from
            });
        return I18n.tr("displays.nightLight.status.starting");
    }

    function commitTime(sub, text) {
        const ok = NightLightService.parseTime(text) >= 0;
        if (sub === "from")
            fromBad = !ok;
        else
            toBad = !ok;
        if (ok) {
            const m = /^(\d+):(\d+)$/.exec(text.trim());
            Settings.set("display.nightLight." + sub, m[1].padStart(2, "0") + ":" + m[2]);
        }
    }

    function commitCoord(sub, text, limit) {
        const t = text.trim().replace(",", ".");
        const bad = t.length > 0 && !(isFinite(Number(t)) && Math.abs(Number(t)) <= limit);
        if (sub === "latitude")
            latBad = bad;
        else
            lonBad = bad;
        if (!bad)
            Settings.set("display.nightLight." + sub, t.length === 0 ? null : Number(t));
    }

    function coordText(v) {
        return v === null || v === undefined ? "" : String(v);
    }

    function pickMode(value) {
        const p = String(value).split("x");
        MonitorService.setResolution(selName, Number(p[0]), Number(p[1]));
    }

    function pickCustomScale(text) {
        const v = Number(String(text).trim().replace(",", "."));
        if (isFinite(v) && v > 0)
            MonitorService.stage(selName, {
                "scale": v
            });
    }

    function tileAt(x, y) {
        const l = MonitorService.layout;
        for (let i = l.length - 1; i >= 0; i--) {
            const px = card.offX + (l[i].x - card.box.x) * card.scale;
            const py = card.offY + (l[i].y - card.box.y) * card.scale;
            if (x >= px && x <= px + l[i].w * card.scale && y >= py && y <= py + l[i].h * card.scale)
                return l[i];
        }
        return null;
    }

    component CommandRow: Item {
        id: cmdRow
        property string label
        property string command

        width: parent ? parent.width : 0
        implicitHeight: cmdCol.implicitHeight + root.cfg.rowPaddingY * 2

        Hairline {}

        Column {
            id: cmdCol
            anchors.left: parent.left
            anchors.leftMargin: root.cfg.rowPaddingX
            anchors.right: parent.right
            anchors.rightMargin: root.cfg.rowPaddingX
            anchors.verticalCenter: parent.verticalCenter
            spacing: root.cfg.rowPaddingY / 2

            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: cmdRow.label
                color: Appearance.colors.textSecondary
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.sizes.sm
            }

            CommandBox {
                text: cmdRow.command
                fill: Appearance.colors.hoverSoft
                stroke: Appearance.colors.inputBorder
                insetX: root.cfg.rowPaddingY
            }
        }
    }

    Connections {
        target: MonitorService
        function onSaved() {
            SettingsState.showToast(I18n.tr("displays.saved"));
        }
        function onReverted() {
            SettingsState.showToast(I18n.tr("displays.reverted"));
        }
        function onSourceAdded(ok) {
            SettingsState.showToast(I18n.tr(ok ? "displays.source.added" : "displays.source.failed"));
        }
        function onConfirmingChanged() {
            if (MonitorService.confirming)
                keepSheet.open();
            else
                keepSheet.close();
        }
    }
    Component.onCompleted: {
        NightLightService.probe();
        BrightnessService.refresh();
        if (MonitorService.confirming)
            keepSheet.open();
    }

    // ---- Arrangement diagram ----------------------------------------------------
    Rectangle {
        id: card
        width: parent.width
        height: root.cfg.heroPreviewHeight * 2.4
        radius: root.cfg.cardRadius
        color: Appearance.colors.cardSurface
        border.width: activeFocus ? root.cfg.focusRingWidth : 1
        border.color: activeFocus ? Appearance.colors.focusRing : Appearance.colors.border
        clip: true
        activeFocusOnTab: root.mons.length > 0

        readonly property real pad: root.cfg.contentPadding
        // Frozen while dragging so the diagram does not rescale under the pointer.
        property var frozenBox: null
        readonly property var liveBox: {
            const list = MonitorService.layout;
            let x0 = Infinity, y0 = Infinity, x1 = -Infinity, y1 = -Infinity;
            for (let i = 0; i < list.length; i++) {
                x0 = Math.min(x0, list[i].x);
                y0 = Math.min(y0, list[i].y);
                x1 = Math.max(x1, list[i].x + list[i].w);
                y1 = Math.max(y1, list[i].y + list[i].h);
            }
            if (list.length === 0)
                return {
                    x: 0,
                    y: 0,
                    w: 1,
                    h: 1
                };
            // Room around the layout so a display can be dragged to any side.
            const room = list.length > 1 ? Math.max(x1 - x0, y1 - y0) / 6 : 0;
            return {
                x: x0 - room,
                y: y0 - room,
                w: x1 - x0 + room * 2,
                h: y1 - y0 + room * 2
            };
        }
        readonly property var box: frozenBox ? frozenBox : liveBox
        readonly property real scale: Math.min((width - pad * 2) / box.w, (height - pad * 2) / box.h)
        readonly property real offX: (width - box.w * scale) / 2
        readonly property real offY: (height - box.h * scale) / 2

        Keys.onPressed: event => {
            const step = MonitorService.nudgeStep;
            const d = {
                [Qt.Key_Left]: [-step, 0],
                [Qt.Key_Right]: [step, 0],
                [Qt.Key_Up]: [0, -step],
                [Qt.Key_Down]: [0, step]
            }[event.key];
            if (d && root.selName.length > 0 && MonitorService.layout.length > 1) {
                MonitorService.nudge(root.selName, d[0], d[1]);
                event.accepted = true;
            }
        }

        Repeater {
            model: MonitorService.layout

            delegate: Rectangle {
                id: mon
                required property var modelData
                readonly property bool isSelected: modelData.name === root.selName
                readonly property bool isPrimary: root.screens.length > 0 && root.screens[0].name === modelData.name
                readonly property bool hasDock: root.nameOn(modelData.name)
                readonly property bool hasIsland: root.islandName === modelData.name
                readonly property bool changed: MonitorService.pending[modelData.name] !== undefined

                x: card.offX + (modelData.x - card.box.x) * card.scale
                y: card.offY + (modelData.y - card.box.y) * card.scale
                width: modelData.w * card.scale - 2
                height: modelData.h * card.scale - 2
                radius: root.cfg.tileRadius
                border.width: isSelected ? root.cfg.focusRingWidth : 1
                border.color: isSelected ? Appearance.colors.accent : Appearance.colors.inputBorder
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: Appearance.colors.previewTop
                    }
                    GradientStop {
                        position: 1
                        color: Appearance.colors.previewBottom
                    }
                }
                clip: true

                Column {
                    anchors.centerIn: parent
                    width: parent.width - root.cfg.rowPaddingY * 2
                    spacing: 2

                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: mon.modelData.name
                        color: Appearance.colors.textPrimary
                        font.family: Appearance.fonts.ui
                        font.features: ({"tnum": 1})
                        font.pixelSize: Appearance.fonts.sizes.md
                        font.weight: Font.DemiBold
                    }
                    Text {
                        visible: mon.height > root.cfg.controlHeight * 1.6
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: mon.modelData.e.w + " × " + mon.modelData.e.h + " @ " + Math.round(mon.modelData.e.rate)
                        color: Appearance.colors.textSecondary
                        font.family: Appearance.fonts.ui
                        font.features: ({"tnum": 1})
                        font.pixelSize: Appearance.fonts.sizes.sm
                    }
                    Text {
                        visible: mon.height > root.cfg.controlHeight * 2.2
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: {
                            const t = [];
                            if (mon.isPrimary)
                                t.push(I18n.tr("displays.tag.primary"));
                            if (mon.hasDock)
                                t.push(I18n.tr("displays.tag.dock"));
                            if (mon.hasIsland)
                                t.push(I18n.tr("displays.tag.island"));
                            return t.join(I18n.tr("common.separator"));
                        }
                        color: Appearance.colors.textMuted
                        font.family: Appearance.fonts.ui
                        font.pixelSize: Appearance.fonts.sizes.xs
                    }
                }
            }
        }

        MouseArea {
            id: dragArea
            anchors.fill: parent
            property var hit: null
            property real startX
            property real startY
            property real originX
            property real originY

            onPressed: mouse => {
                card.forceActiveFocus();
                hit = root.tileAt(mouse.x, mouse.y);
                if (!hit)
                    return;
                root.selectedName = hit.name;
                startX = mouse.x;
                startY = mouse.y;
                originX = hit.x;
                originY = hit.y;
                if (MonitorService.layout.length > 1)
                    card.frozenBox = card.liveBox;
            }
            onPositionChanged: mouse => {
                if (!hit || !pressed || MonitorService.layout.length < 2)
                    return;
                const s = card.scale;
                MonitorService.moveTo(hit.name, Math.round(originX + (mouse.x - startX) / s), Math.round(originY + (mouse.y - startY) / s), root.cfg.rowPaddingX / s);
            }
            onReleased: {
                hit = null;
                card.frozenBox = null;
            }
        }

        Text {
            visible: root.mons.length === 0
            anchors.centerIn: parent
            text: I18n.tr(MonitorService.loaded ? "displays.none" : "displays.unavailable")
            color: Appearance.colors.textMuted
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.md
        }
    }

    SettingsNote {
        text: I18n.tr("displays.note.hyprland")
    }

    SettingsGroup {
        visible: root.sel !== null
        title: I18n.tr("displays.group.display")

        SettingsRow {
            title: root.selName
            description: root.selBase ? (root.selBase.make + " " + root.selBase.model).trim() || root.selBase.description : ""
        }

        SettingsRow {
            title: I18n.tr("displays.resolution.label")
            description: I18n.tr("displays.resolution.description")
            YSelect {
                options: root.resOptions
                value: root.sel ? root.sel.w + "x" + root.sel.h : ""
                onPicked: v => root.pickMode(v)
            }
        }

        SettingsRow {
            title: I18n.tr("displays.refresh.label")
            description: I18n.tr("displays.refresh.description")
            YSelect {
                options: root.rateOptions
                value: root.sel ? root.sel.rate : 0
                onPicked: v => MonitorService.stage(root.selName, {
                    "rate": v
                })
            }
        }

        SettingsRow {
            title: I18n.tr("displays.scale.label")
            description: I18n.tr("displays.scale.description", {
                "size": root.selLogical ? root.selLogical.w + "×" + root.selLogical.h : ""
            })
            YSelect {
                options: root.scaleOptions
                value: root.scaleValue
                onPicked: v => MonitorService.stage(root.selName, {
                    "scale": v
                })
            }
        }

        SettingsRow {
            title: I18n.tr("displays.scale.custom.label")
            description: I18n.tr("displays.scale.custom.description")
            YTextField {
                text: root.sel ? String(Number(root.sel.scale.toFixed(6))) : ""
                placeholder: I18n.tr("displays.scale.custom.placeholder")
                onCommitted: t => root.pickCustomScale(t)
            }
        }

        SettingsRow {
            title: I18n.tr("displays.rotation.label")
            description: I18n.tr("displays.rotation.description")
            YSelect {
                options: root.rotationOptions
                value: root.sel ? root.sel.transform : 0
                onPicked: v => MonitorService.stage(root.selName, {
                    "transform": v
                })
            }
        }

        SettingsRow {
            title: I18n.tr("displays.vrr.label")
            description: I18n.tr("displays.vrr.description")
            YSelect {
                options: root.vrrOptions
                value: root.sel ? root.sel.vrr : 0
                onPicked: v => MonitorService.stage(root.selName, {
                    "vrr": v
                })
            }
        }

        SettingsRow {
            visible: root.brightDev !== null || BrightnessService.ddcState === "checking"
            title: I18n.tr("displays.brightness.label")
            description: root.brightDev ? I18n.tr("displays.brightness.description", {
                "kind": I18n.tr(root.brightDev.kind === "ddc" ? "displays.brightness.kind.ddc" : "displays.brightness.kind.backlight")
            }) : I18n.tr("displays.brightness.detecting")

            YSlider {
                visible: root.brightDev !== null
                value: root.brightDev ? root.brightDev.value : 0
                from: 0
                to: 100
                stepSize: 1
                unit: "%"
                onCommitted: v => BrightnessService.setPercent(root.brightDev.key, v)
            }
        }
    }

    SettingsGroup {
        visible: BrightnessService.needsSetup
        title: I18n.tr("displays.brightness.setup.group")

        SettingsRow {
            title: I18n.tr("displays.brightness.setup.title")
            description: I18n.tr("displays.brightness.setup." + BrightnessService.ddcState)

            YButton {
                text: I18n.tr("displays.brightness.setup.check")
                onClicked: BrightnessService.refresh()
            }
        }

        CommandRow {
            label: I18n.tr("displays.brightness.setup.step1")
            command: "sudo pacman -S ddcutil"
        }
        CommandRow {
            label: I18n.tr("displays.brightness.setup.step2")
            command: "echo i2c-dev | sudo tee /etc/modules-load.d/i2c-dev.conf && sudo modprobe i2c-dev"
        }
        CommandRow {
            label: I18n.tr("displays.brightness.setup.step3")
            command: "sudo usermod -aG i2c $USER"
        }
    }

    SettingsGroup {
        title: I18n.tr("displays.nightLight.group")

        SwitchRow {
            path: "display.nightLight.enabled"
            title: I18n.tr("displays.nightLight.enabled.label")
            description: I18n.tr("displays.nightLight.enabled.description")
        }

        SettingsRow {
            visible: root.nlEnabled
            title: I18n.tr("displays.nightLight.status.label")
            description: root.nlStatus
        }

        SliderRow {
            path: "display.nightLight.temperature"
            title: I18n.tr("displays.nightLight.temperature.label")
            description: I18n.tr("displays.nightLight.temperature.description")
            from: 1000
            to: 6500
            stepSize: 100
            unit: "K"
        }

        SegmentedRow {
            path: "display.nightLight.mode"
            title: I18n.tr("displays.nightLight.mode.label")
            description: I18n.tr("displays.nightLight.mode.description")
            options: [
                {
                    value: DisplaysConsts.NightLightMode.ALWAYS,
                    label: I18n.tr("displays.nightLight.mode.always")
                },
                {
                    value: DisplaysConsts.NightLightMode.SCHEDULE,
                    label: I18n.tr("displays.nightLight.mode.schedule")
                },
                {
                    value: DisplaysConsts.NightLightMode.SUN,
                    label: I18n.tr("displays.nightLight.mode.sun")
                }
            ]
        }

        SettingsRow {
            visible: root.nlMode === DisplaysConsts.NightLightMode.SCHEDULE
            path: "display.nightLight.from"
            title: I18n.tr("displays.nightLight.from.label")
            description: I18n.tr(root.fromBad ? "displays.nightLight.time.invalid" : "displays.nightLight.from.description")
            YTextField {
                text: String(Settings.get("display.nightLight.from") ?? "")
                placeholder: I18n.tr("displays.nightLight.time.placeholder")
                onCommitted: t => root.commitTime("from", t)
            }
        }

        SettingsRow {
            visible: root.nlMode === DisplaysConsts.NightLightMode.SCHEDULE
            path: "display.nightLight.to"
            title: I18n.tr("displays.nightLight.to.label")
            description: I18n.tr(root.toBad ? "displays.nightLight.time.invalid" : "displays.nightLight.to.description")
            YTextField {
                text: String(Settings.get("display.nightLight.to") ?? "")
                placeholder: I18n.tr("displays.nightLight.time.placeholder")
                onCommitted: t => root.commitTime("to", t)
            }
        }

        SettingsRow {
            visible: root.nlMode === DisplaysConsts.NightLightMode.SUN
            path: "display.nightLight.latitude"
            title: I18n.tr("displays.nightLight.latitude.label")
            description: I18n.tr(root.latBad ? "displays.nightLight.latitude.invalid" : "displays.nightLight.latitude.description")
            YTextField {
                text: root.coordText(Settings.get("display.nightLight.latitude"))
                placeholder: I18n.tr("displays.nightLight.latitude.placeholder")
                onCommitted: t => root.commitCoord("latitude", t, 90)
            }
        }

        SettingsRow {
            visible: root.nlMode === DisplaysConsts.NightLightMode.SUN
            path: "display.nightLight.longitude"
            title: I18n.tr("displays.nightLight.longitude.label")
            description: I18n.tr(root.lonBad ? "displays.nightLight.longitude.invalid" : "displays.nightLight.longitude.description")
            YTextField {
                text: root.coordText(Settings.get("display.nightLight.longitude"))
                placeholder: I18n.tr("displays.nightLight.longitude.placeholder")
                onCommitted: t => root.commitCoord("longitude", t, 180)
            }
        }
    }

    Repeater {
        model: NightLightService.hyprlandLines

        delegate: SettingsNote {
            required property var modelData
            text: I18n.tr("displays.nightLight.conflict", {
                "file": modelData.file,
                "line": modelData.line,
                "text": modelData.text
            })
        }
    }

    SettingsGroup {
        visible: root.sel !== null && root.mons.length > 1
        title: I18n.tr("displays.group.arrangement")

        SettingsRow {
            title: I18n.tr("displays.mirror.label")
            description: I18n.tr("displays.mirror.description")
            YSelect {
                options: root.mirrorOptions
                value: root.sel ? root.sel.mirror : ""
                onPicked: v => MonitorService.stage(root.selName, {
                    "mirror": v
                })
            }
        }
    }

    SettingsNote {
        visible: root.mons.length > 1
        text: I18n.tr("displays.arrange.hint")
    }

    SettingsGroup {
        title: I18n.tr("displays.group.saving")

        SettingsRow {
            title: I18n.tr("displays.source." + MonitorService.sourceState + ".title")
            description: I18n.tr("displays.source." + MonitorService.sourceState + ".description", {
                "path": MonitorService.sourceState === "noconf" ? MonitorService.hyprConf : MonitorService.displayPath
            })
            visible: MonitorService.sourceState !== "unknown"

            YButton {
                visible: MonitorService.sourceState === "missing"
                variant: "primary"
                text: I18n.tr("displays.source.add")
                onClicked: sourceSheet.open()
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("displays.group.dock")

        SettingsRow {
            path: "performance.screens"
            title: I18n.tr("displays.dock.label")
            description: I18n.tr("displays.dock.description")

            YSegmented {
                value: root.dockMode
                options: [
                    {
                        value: DisplaysConsts.DockMode.ALL,
                        label: I18n.tr("displays.dock.all")
                    },
                    {
                        value: DisplaysConsts.DockMode.PRIMARY,
                        label: I18n.tr("displays.dock.primary")
                    },
                    {
                        value: DisplaysConsts.DockMode.CHOOSE,
                        label: I18n.tr("displays.dock.choose")
                    }
                ]
                onPicked: v => root.setDockMode(v)
            }
        }

        Repeater {
            model: root.dockMode === DisplaysConsts.DockMode.CHOOSE ? root.dockNames : []

            delegate: SettingsRow {
                id: dockRow
                required property string modelData
                readonly property bool isOn: root.nameOn(modelData)
                readonly property var screen: {
                    for (let i = 0; i < root.screens.length; i++) {
                        if (root.screens[i].name === modelData)
                            return root.screens[i];
                    }
                    return null;
                }

                title: modelData
                description: screen ? (screen.width + " × " + screen.height) : I18n.tr("displays.notConnected")

                YSwitch {
                    checked: dockRow.isOn
                    enabled: !(dockRow.isOn && root.onCount <= 1)
                    onToggled: value => root.toggleDock(dockRow.modelData, value)
                }
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("displays.group.island")

        SelectRow {
            path: "modules.island.monitor"
            title: I18n.tr("island.monitor.label")
            description: I18n.tr("displays.island.description")
            options: root.monitorOptions
        }
    }

    // Keeps the last rows clear of the sticky Apply bar.
    Item {
        width: parent.width
        height: footer.visible ? footer.height : 0
    }

    overlays: [
        Rectangle {
            id: footer
            readonly property int pad: root.cfg.rowPaddingX
            visible: MonitorService.hasPending && !MonitorService.confirming
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.cfg.contentPadding
            width: Math.min(root.cfg.pageMaxWidth, parent.width - root.cfg.contentPadding * 2)
            height: Math.max(message.implicitHeight, root.cfg.controlHeight) + pad * 2
            radius: root.cfg.cardRadius
            color: Appearance.colors.popoverSurface
            border.width: 1
            border.color: Appearance.colors.inputBorder

            Text {
                id: message
                anchors.left: parent.left
                anchors.leftMargin: footer.pad
                anchors.right: buttons.left
                anchors.rightMargin: footer.pad
                anchors.verticalCenter: parent.verticalCenter
                wrapMode: Text.WordWrap
                text: root.problem.length > 0 ? root.problem : I18n.tr("displays.pending.message")
                color: root.problem.length > 0 ? Appearance.colors.stateDanger : Appearance.colors.textSecondary
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.sizes.md
            }
            Row {
                id: buttons
                anchors.right: parent.right
                anchors.rightMargin: footer.pad
                anchors.verticalCenter: parent.verticalCenter
                spacing: root.cfg.rowPaddingY
                YButton {
                    text: I18n.tr("displays.pending.revert")
                    onClicked: MonitorService.discard()
                }
                YButton {
                    variant: "primary"
                    text: I18n.tr("displays.pending.apply")
                    enabled: MonitorService.validationError.length === 0 && !MonitorService.busy
                    opacity: enabled ? 1 : root.cfg.disabledOpacity
                    onClicked: MonitorService.apply()
                }
            }
        },
        ConfirmSheet {
            id: keepSheet
            title: I18n.tr("displays.keep.title")
            message: I18n.tr("displays.keep.message", {
                "n": MonitorService.countdown
            })
            confirmText: I18n.tr("displays.keep.confirm")
            cancelText: I18n.tr("displays.keep.revert")
            onConfirmed: MonitorService.keep()
            onCancelled: MonitorService.revert()
        },
        ConfirmSheet {
            id: sourceSheet
            title: I18n.tr("displays.source.sheet.title")
            message: I18n.tr("displays.source.sheet.message")
            lines: [MonitorService.sourceLine, MonitorService.hyprConf]
            confirmText: I18n.tr("displays.source.sheet.confirm")
            onConfirmed: MonitorService.addSource()
        }
    ]
}
