import QtQuick
import Quickshell
import "../../common"
import "../../../services"
import "../controls"
import "../rows"
import "../scaffold"
import "../views"
import "../consts/layout.js" as LayoutConsts

SettingsPage {
    id: root

    readonly property bool islandMode: Settings.get("layout.topbar.mode") === LayoutConsts.TopbarMode.ISLAND
    readonly property bool autoHide: Settings.get("modules.island.autoHide") === true

    readonly property var monitorOptions: {
        const out = [
            {
                value: "",
                label: I18n.tr("island.monitor.firstScreen")
            }
        ];
        const screens = Quickshell.screens;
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

    readonly property var eventOptions: [
        {
            value: "player",
            label: I18n.tr("island.events.player")
        },
        {
            value: "volume",
            label: I18n.tr("island.events.volume")
        },
        {
            value: "network",
            label: I18n.tr("island.events.network")
        }
    ]

    SettingsNote {
        visible: !root.islandMode
        text: I18n.tr("island.note.barMode")
    }

    TopbarModeHero {}

    SettingsGroup {
        title: I18n.tr("island.group.behavior")

        SwitchRow {
            path: "modules.island.expandOnHover"
            title: I18n.tr("island.expandOnHover.label")
            description: I18n.tr("island.expandOnHover.description")
        }
        SwitchRow {
            path: "modules.island.closeOnLeave"
            title: I18n.tr("island.closeOnLeave.label")
            description: I18n.tr("island.closeOnLeave.description")
        }
        SwitchRow {
            path: "modules.island.autoHide"
            title: I18n.tr("island.autoHide.label")
            description: I18n.tr("island.autoHide.description")
        }
        SwitchRow {
            path: "modules.island.reserveSpace"
            title: I18n.tr("island.reserveSpace.label")
            description: root.autoHide ? I18n.tr("island.reserveSpace.disabled") : I18n.tr("island.reserveSpace.description")
            enabled: !root.autoHide
        }
        SliderRow {
            path: "modules.island.autoCollapseMs"
            title: I18n.tr("island.autoCollapse.label")
            description: I18n.tr("island.autoCollapse.description")
            from: 500
            to: 10000
            stepSize: 500
            displayScale: 1000
            decimals: 1
            unit: I18n.tr("common.unit.s")
        }
        SelectRow {
            path: "modules.island.monitor"
            title: I18n.tr("island.monitor.label")
            description: I18n.tr("island.monitor.description")
            options: root.monitorOptions
        }
    }

    SettingsGroup {
        title: I18n.tr("island.group.content")

        SwitchRow {
            path: "modules.island.showWorkspace"
            title: I18n.tr("island.showWorkspace.label")
            description: I18n.tr("island.showWorkspace.description")
        }
        SwitchRow {
            path: "modules.island.showTranscript"
            title: I18n.tr("island.showTranscript.label")
            description: I18n.tr("island.showTranscript.description")
        }
        SwitchRow {
            path: "modules.island.wallpaperInIsland"
            title: I18n.tr("island.wallpaperInIsland.label")
            description: I18n.tr("island.wallpaperInIsland.description")
        }
    }

    SettingsGroup {
        title: I18n.tr("island.group.events")

        ChipsRow {
            path: "modules.island.events"
            title: I18n.tr("island.events.label")
            description: I18n.tr("island.events.description")
            options: root.eventOptions
            addLabel: I18n.tr("common.add")
        }
    }

    SettingsGroup {
        SectionNavRow {
            title: I18n.tr("island.shape.label")
            description: I18n.tr("island.shape.description")
            target: "island/shape"
            section: "appearance.sizing.island"
        }
    }
}
