import QtQuick
import "../../common"
import "../../../services"
import "../rows"
import "../scaffold"

SettingsPage {
    SettingsGroup {
        title: I18n.tr("dock.sizePage.icons")

        SliderRow {
            path: "appearance.sizing.dock.icons.size"
            title: I18n.tr("dock.sizePage.iconSize")
            from: 24
            to: 96
            unit: I18n.tr("common.unit.px")
        }
        SliderRow {
            path: "appearance.sizing.dock.icons.spacing"
            title: I18n.tr("dock.sizePage.iconSpacing")
            from: 0
            to: 32
            unit: I18n.tr("common.unit.px")
        }
        SliderRow {
            path: "appearance.sizing.dock.icons.hoverPadding"
            title: I18n.tr("dock.sizePage.hoverPadding")
            description: I18n.tr("dock.sizePage.hoverDescription")
            from: 0
            to: 16
            unit: I18n.tr("common.unit.px")
        }
        SliderRow {
            path: "appearance.sizing.dock.icons.hoverRadius"
            title: I18n.tr("dock.sizePage.hoverRadius")
            from: 0
            to: 30
            unit: I18n.tr("common.unit.px")
        }
    }

    SettingsGroup {
        title: I18n.tr("dock.sizePage.panel")

        SliderRow {
            path: "appearance.sizing.dock.panelHeight"
            title: I18n.tr("dock.sizePage.panelHeight")
            from: 48
            to: 140
            unit: I18n.tr("common.unit.px")
        }
        SliderRow {
            path: "appearance.sizing.dock.bottomMargin"
            title: I18n.tr("dock.sizePage.bottomMargin")
            description: I18n.tr("dock.sizePage.bottomMarginDescription")
            from: 0
            to: 40
            unit: I18n.tr("common.unit.px")
        }
        SliderRow {
            path: "appearance.sizing.dock.radius"
            title: I18n.tr("dock.sizePage.radius")
            from: 0
            to: 40
            unit: I18n.tr("common.unit.px")
        }
        SliderRow {
            path: "appearance.sizing.dock.previewRadius"
            title: I18n.tr("dock.sizePage.previewRadius")
            from: 0
            to: 30
            unit: I18n.tr("common.unit.px")
        }
    }

    SettingsGroup {
        title: I18n.tr("dock.sizePage.padding")

        SliderRow {
            path: "appearance.sizing.dock.padding.top"
            title: I18n.tr("dock.sizePage.paddingTop")
            from: 0
            to: 40
            unit: I18n.tr("common.unit.px")
        }
        SliderRow {
            path: "appearance.sizing.dock.padding.bottom"
            title: I18n.tr("dock.sizePage.paddingBottom")
            from: 0
            to: 40
            unit: I18n.tr("common.unit.px")
        }
        SliderRow {
            path: "appearance.sizing.dock.padding.left"
            title: I18n.tr("dock.sizePage.paddingLeft")
            from: 0
            to: 40
            unit: I18n.tr("common.unit.px")
        }
        SliderRow {
            path: "appearance.sizing.dock.padding.right"
            title: I18n.tr("dock.sizePage.paddingRight")
            from: 0
            to: 40
            unit: I18n.tr("common.unit.px")
        }
    }
}
