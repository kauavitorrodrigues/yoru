import QtQuick
import "../../common"
import "../../../services"
import "../rows"
import "../scaffold"

SettingsPage {
    SettingsGroup {
        title: I18n.tr("topbar.sizePage.shape")

        SliderRow {
            path: "appearance.sizing.topbar.cardRadius"
            title: I18n.tr("topbar.sizePage.cardRadius")
            description: I18n.tr("topbar.sizePage.cardRadiusDescription")
            from: 0
            to: 30
            unit: I18n.tr("common.unit.px")
        }
    }

    SettingsGroup {
        title: I18n.tr("topbar.sizePage.workspaces")

        SliderRow {
            path: "appearance.sizing.topbar.workspaceButtonFocusedSize"
            title: I18n.tr("topbar.sizePage.focusedSize")
            description: I18n.tr("topbar.sizePage.focusedSizeDescription")
            from: 6
            to: 24
            unit: I18n.tr("common.unit.px")
        }
        SliderRow {
            path: "appearance.sizing.topbar.workspaceButtonIdleSize"
            title: I18n.tr("topbar.sizePage.idleSize")
            description: I18n.tr("topbar.sizePage.idleSizeDescription")
            from: 4
            to: 16
            unit: I18n.tr("common.unit.px")
        }
    }
}
