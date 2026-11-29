import QtQuick
import "../../common"
import "../../../services"
import "../rows"
import "../scaffold"

SettingsPage {
    id: root

    readonly property int maxCount: Number(Settings.get("modules.workspaces.maxCount"))
    readonly property int defaultCount: Number(Settings.get("modules.workspaces.defaultCount"))

    SettingsGroup {
        title: I18n.tr("workspaces.group.count")

        StepperRow {
            path: "modules.workspaces.defaultCount"
            title: I18n.tr("workspaces.defaultCount.label")
            description: I18n.tr("workspaces.defaultCount.description")
            from: 1
            to: Math.max(1, root.maxCount, root.defaultCount)
        }
        StepperRow {
            path: "modules.workspaces.maxCount"
            title: I18n.tr("workspaces.maxCount.label")
            description: I18n.tr("workspaces.maxCount.description")
            from: 1
            to: 20
        }
    }

    SettingsNote {
        text: I18n.tr("workspaces.note.limit")
    }
}
