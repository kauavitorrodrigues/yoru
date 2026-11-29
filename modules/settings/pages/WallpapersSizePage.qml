import QtQuick
import "../../common"
import "../../../services"
import "../rows"
import "../scaffold"

SettingsPage {
    SettingsGroup {
        title: I18n.tr("wallpapers.sizePage.overlay")

        SliderRow {
            path: "appearance.sizing.wallpaper.overlayWidth"
            title: I18n.tr("wallpapers.sizePage.width")
            from: 600
            to: 1600
            stepSize: 10
            unit: I18n.tr("common.unit.px")
        }
        SliderRow {
            path: "appearance.sizing.wallpaper.overlayHeight"
            title: I18n.tr("wallpapers.sizePage.height")
            from: 300
            to: 900
            stepSize: 10
            unit: I18n.tr("common.unit.px")
        }
        SliderRow {
            path: "appearance.sizing.wallpaper.overlayRadius"
            title: I18n.tr("wallpapers.sizePage.radius")
            from: 0
            to: 40
            unit: I18n.tr("common.unit.px")
        }
    }

    SettingsGroup {
        title: I18n.tr("wallpapers.sizePage.cards")

        SliderRow {
            path: "appearance.sizing.wallpaper.itemWidth"
            title: I18n.tr("wallpapers.sizePage.width")
            description: I18n.tr("wallpapers.sizePage.cardsDescription")
            from: 100
            to: 400
            stepSize: 10
            unit: I18n.tr("common.unit.px")
        }
        SliderRow {
            path: "appearance.sizing.wallpaper.itemHeight"
            title: I18n.tr("wallpapers.sizePage.height")
            from: 200
            to: 700
            stepSize: 10
            unit: I18n.tr("common.unit.px")
        }
        SliderRow {
            path: "appearance.sizing.wallpaper.itemRadius"
            title: I18n.tr("wallpapers.sizePage.radius")
            from: 0
            to: 40
            unit: I18n.tr("common.unit.px")
        }
    }
}
