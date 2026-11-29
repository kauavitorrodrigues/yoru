import QtQuick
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
    readonly property bool pollOverridden: Settings.memoryPollMs !== Number(Settings.get("layout.topbar.memoryPollMs"))

    SettingsNote {
        visible: root.islandMode
        text: I18n.tr("topbar.note.islandMode")
    }

    ZoneEditor {}

    SettingsGroup {
        title: I18n.tr("topbar.group.memory")

        SettingsRow {
            path: "layout.topbar.memoryPollMs"
            title: I18n.tr("topbar.memoryPoll.label")
            description: !root.pollOverridden ? I18n.tr("topbar.memoryPoll.description") : I18n.tr("topbar.memoryPoll.overridden")
            enabled: !root.pollOverridden

            YSlider {
                value: root.pollOverridden ? Settings.memoryPollMs : Number(Settings.get("layout.topbar.memoryPollMs"))
                from: 1000
                to: 30000
                stepSize: 1000
                displayScale: 1000
                unit: I18n.tr("common.unit.s")
                onCommitted: v => Settings.set("layout.topbar.memoryPollMs", v)
            }
        }
        NavRow {
            visible: root.pollOverridden
            title: I18n.tr("topbar.performance.label")
            description: I18n.tr("topbar.performance.description")
            target: "performance"
        }
    }

    SettingsGroup {
        SectionNavRow {
            title: I18n.tr("topbar.size.label")
            description: I18n.tr("topbar.size.description")
            target: "topbar/size"
            section: "appearance.sizing.topbar"
        }
    }
}
