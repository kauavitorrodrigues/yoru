import QtQuick
import "../../common"
import "../../../services"
import "../rows"
import "../scaffold"
import "../consts/layout.js" as LayoutConsts

SettingsPage {
    id: root

    readonly property bool on: Settings.get("modules.wallpaper.enabled") === true
    readonly property bool islandMode: Settings.get("layout.topbar.mode") === LayoutConsts.TopbarMode.ISLAND

    SettingsGroup {
        SwitchRow {
            path: "modules.wallpaper.enabled"
            title: I18n.tr("wallpapers.enabled.label")
            description: I18n.tr("wallpapers.enabled.description")
        }
    }

    SettingsGroup {
        title: I18n.tr("wallpapers.group.library")

        PathRow {
            path: "modules.wallpaper.directory"
            title: I18n.tr("wallpapers.directory.label")
            description: root.on ? I18n.tr("wallpapers.directory.description") : I18n.tr("wallpapers.disabled")
            placeholder: I18n.tr("wallpapers.directory.placeholder")
            enabled: root.on
        }
        PathRow {
            path: "modules.wallpaper.cacheDir"
            title: I18n.tr("wallpapers.cacheDir.label")
            description: root.on ? I18n.tr("wallpapers.cacheDir.description") : I18n.tr("wallpapers.disabled")
            placeholder: I18n.tr("wallpapers.cacheDir.placeholder")
            enabled: root.on
        }
    }

    SettingsGroup {
        title: I18n.tr("wallpapers.group.picker")

        SwitchRow {
            path: "modules.wallpaper.roundedCards"
            title: I18n.tr("wallpapers.roundedCards.label")
            description: root.on ? I18n.tr("wallpapers.roundedCards.description") : I18n.tr("wallpapers.disabled")
            enabled: root.on
        }
        SwitchRow {
            path: "modules.island.wallpaperInIsland"
            title: I18n.tr("island.wallpaperInIsland.label")
            description: !root.on ? I18n.tr("wallpapers.disabled") : (root.islandMode ? I18n.tr("island.wallpaperInIsland.description") : I18n.tr("wallpapers.islandOnly"))
            enabled: root.on && root.islandMode
        }
        SectionNavRow {
            title: I18n.tr("wallpapers.size.label")
            description: I18n.tr("wallpapers.size.description")
            target: "wallpapers/size"
            section: "appearance.sizing.wallpaper"
            enabled: root.on
        }
    }
}
