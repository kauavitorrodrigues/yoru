import QtQuick
import "../../common"
import "../../../services"
import "../rows"
import "../scaffold"

SettingsPage {
    id: root

    readonly property var curveOptions: [
        {
            value: Easing.Linear,
            key: "linear"
        },
        {
            value: Easing.InQuad,
            key: "inQuad"
        },
        {
            value: Easing.OutQuad,
            key: "outQuad"
        },
        {
            value: Easing.InOutQuad,
            key: "inOutQuad"
        },
        {
            value: Easing.InCubic,
            key: "inCubic"
        },
        {
            value: Easing.OutCubic,
            key: "outCubic"
        },
        {
            value: Easing.InOutCubic,
            key: "inOutCubic"
        },
        {
            value: Easing.InOutSine,
            key: "inOutSine"
        },
        {
            value: Easing.OutBack,
            key: "outBack"
        }
    ].map(o => ({
        value: o.value,
        label: I18n.tr("motion.curve." + o.key)
    }))

    SettingsGroup {
        title: I18n.tr("motion.timing.durations")

        Repeater {
            model: [
                {
                    key: "instant",
                    max: 300
                },
                {
                    key: "fast",
                    max: 500
                },
                {
                    key: "normal",
                    max: 800
                },
                {
                    key: "medium",
                    max: 1000
                },
                {
                    key: "slow",
                    max: 3000
                },
                {
                    key: "playerProgress",
                    max: 3000
                },
                {
                    key: "marqueePause",
                    max: 5000
                }
            ]

            SliderRow {
                required property var modelData
                path: "appearance.animation." + modelData.key
                title: I18n.tr("motion.duration." + modelData.key + ".label")
                description: I18n.tr("motion.duration." + modelData.key + ".description")
                from: 0
                to: modelData.max
                stepSize: 10
                unit: I18n.tr("common.unit.ms")
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("motion.timing.curves")

        Repeater {
            model: ["linear", "inOutQuad", "inCubic", "outCubic"]

            SelectRow {
                required property string modelData
                path: "appearance.animationCurves." + modelData
                title: I18n.tr("motion.curveSlot." + modelData + ".label")
                description: I18n.tr("motion.curveSlot." + modelData + ".description")
                options: root.curveOptions
            }
        }
    }
}
