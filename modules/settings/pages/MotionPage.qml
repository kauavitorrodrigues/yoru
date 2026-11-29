import QtQuick
import "../../common"
import "../../../services"
import "../rows"
import "../scaffold"

SettingsPage {
    id: root

    SettingsGroup {
        title: I18n.tr("motion.group.global")

        SliderRow {
            path: "appearance.motion.speed"
            title: I18n.tr("motion.speed.label")
            description: I18n.tr("motion.speed.description")
            from: 0.5
            to: 2
            stepSize: 0.25
            decimals: 2
            unit: I18n.tr("common.unit.times")
            enabled: !Settings.get("appearance.motion.reduceMotion")
        }
        SwitchRow {
            path: "appearance.motion.reduceMotion"
            title: I18n.tr("motion.reduce.label")
            description: I18n.tr("motion.reduce.description")
        }
    }

    SettingsGroup {
        NavRow {
            title: I18n.tr("motion.timing.title")
            description: I18n.tr("motion.timing.description")
            target: "motion/timing"
        }
    }
}
