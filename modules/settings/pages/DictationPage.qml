import QtQuick
import "../../common"
import "../../../services"
import "../rows"
import "../scaffold"
import "../consts/layout.js" as LayoutConsts

SettingsPage {
    id: root

    readonly property bool on: Settings.get("modules.speech.enabled") === true
    readonly property bool islandMode: Settings.get("layout.topbar.mode") === LayoutConsts.TopbarMode.ISLAND

    SettingsGroup {
        SwitchRow {
            path: "modules.speech.enabled"
            title: I18n.tr("dictation.enabled.label")
            description: I18n.tr("dictation.enabled.description")
        }
    }

    SettingsGroup {
        title: I18n.tr("dictation.group.options")

        TextRow {
            path: "modules.speech.socketPath"
            title: I18n.tr("dictation.socketPath.label")
            description: root.on ? I18n.tr("dictation.socketPath.description") : I18n.tr("dictation.disabled")
            placeholder: I18n.tr("dictation.socketPath.placeholder")
            enabled: root.on
        }
        SwitchRow {
            path: "modules.island.showTranscript"
            title: I18n.tr("island.showTranscript.label")
            description: !root.on ? I18n.tr("dictation.disabled") : (root.islandMode ? I18n.tr("island.showTranscript.description") : I18n.tr("dictation.islandOnly"))
            enabled: root.on && root.islandMode
        }
    }
}
