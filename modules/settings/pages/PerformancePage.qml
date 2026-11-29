import QtQuick
import "../../common"
import "../../../services"
import "../controls"
import "../rows"
import "../scaffold"
import "../views"

SettingsPage {
    id: root

    readonly property var overridePaths: ["performance.dockPreview", "performance.dockPreviewMaxWindows", "performance.screens", "performance.player.visualizer", "performance.wallpaper.animatedPreview", "performance.wallpaper.thumbWorkers", "performance.wallpaper.maxSourcePixels", "performance.topbar.memoryPollMs"]
    readonly property bool hasOverrides: overridePaths.some(p => !Settings.isDefault(p))

    function isCustom(path) {
        return !Settings.isDefault(path);
    }

    function mp(pixels) {
        return I18n.formatNumber(pixels / 1000000) + " " + I18n.tr("performance.maxSourcePixels.unit");
    }

    readonly property var pixelOptions: {
        const vals = [40000000, 80000000, 100000000, 200000000];
        const cur = Settings.maxSourcePixels;
        if (!vals.includes(cur))
            vals.push(cur);
        vals.sort((a, b) => a - b);
        return vals.map(v => ({
            value: v,
            label: mp(v)
        }));
    }

    readonly property string screensSummary: {
        const f = Settings.screenFilter;
        if (!f || f.length === 0 || f.includes("all"))
            return I18n.tr("performance.screens.all");
        const names = [];
        for (let i = 0; i < f.length; i++)
            names.push(f[i] === "primary" ? I18n.tr("performance.screens.primary") : f[i]);
        return names.join(I18n.tr("common.separator"));
    }

    ThumbPickerRow {
        path: "performance.profile"
        title: I18n.tr("performance.profile.title")
        description: I18n.tr("performance.profile.description")
        badge: root.hasOverrides ? I18n.tr("common.custom") : ""
        options: [
            {
                value: "full",
                label: I18n.tr("performance.profile.full")
            },
            {
                value: "balanced",
                label: I18n.tr("performance.profile.balanced")
            },
            {
                value: "lite",
                label: I18n.tr("performance.profile.lite")
            }
        ]
        preview: Component {
            Rectangle {
                id: pv
                property string optionValue: ""
                readonly property var cfg: Appearance.sizing.settings
                readonly property var heights: optionValue === "full" ? [1, 0.9, 0.95] : (optionValue === "balanced" ? [0.7, 0.55, 0.65] : [0.35, 0.25, 0.3])

                radius: cfg.popupRadius - cfg.focusRingWidth
                color: Appearance.colors.previewTop

                Row {
                    anchors.fill: parent
                    anchors.margins: pv.cfg.rowPaddingX
                    spacing: pv.cfg.rowPaddingX

                    Repeater {
                        model: pv.heights
                        Item {
                            required property real modelData
                            width: (parent.width - pv.cfg.rowPaddingX * 2) / 3
                            height: parent.height

                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: parent.height * parent.modelData
                                radius: pv.cfg.dotSize / 2
                                color: Appearance.colors.accent
                            }
                        }
                    }
                }
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("performance.group.tweaks")

        SettingsRow {
            path: "performance.dockPreview"
            title: I18n.tr("performance.dockPreview.label")
            description: I18n.tr("performance.dockPreview.description")
            Row {
                spacing: root.cfg.rowPaddingY
                SourceTag {
                    anchors.verticalCenter: parent.verticalCenter
                    custom: root.isCustom("performance.dockPreview")
                }
                YSelect {
                    options: [
                        {
                            value: "live",
                            label: I18n.tr("performance.dockPreview.live")
                        },
                        {
                            value: "static",
                            label: I18n.tr("performance.dockPreview.static")
                        },
                        {
                            value: "off",
                            label: I18n.tr("performance.dockPreview.off")
                        }
                    ]
                    value: Settings.dockPreview
                    onPicked: v => Settings.set("performance.dockPreview", v)
                }
            }
        }

        SettingsRow {
            path: "performance.dockPreviewMaxWindows"
            title: I18n.tr("performance.dockPreviewMaxWindows.label")
            description: I18n.tr("performance.dockPreviewMaxWindows.description")
            Row {
                spacing: root.cfg.rowPaddingY
                SourceTag {
                    anchors.verticalCenter: parent.verticalCenter
                    custom: root.isCustom("performance.dockPreviewMaxWindows")
                }
                YStepper {
                    from: 1
                    to: 8
                    value: Settings.dockPreviewMaxWindows
                    onChanged: v => Settings.set("performance.dockPreviewMaxWindows", v)
                }
            }
        }

        SettingsRow {
            path: "performance.player.visualizer"
            title: I18n.tr("performance.visualizer.label")
            description: I18n.tr("performance.visualizer.description")
            Row {
                spacing: root.cfg.rowPaddingY
                SourceTag {
                    anchors.verticalCenter: parent.verticalCenter
                    custom: root.isCustom("performance.player.visualizer")
                }
                YSwitch {
                    anchors.verticalCenter: parent.verticalCenter
                    checked: Settings.visualizer
                    onToggled: value => Settings.set("performance.player.visualizer", value)
                }
            }
        }

        SettingsRow {
            path: "performance.wallpaper.animatedPreview"
            title: I18n.tr("performance.animatedPreview.label")
            description: I18n.tr("performance.animatedPreview.description")
            Row {
                spacing: root.cfg.rowPaddingY
                SourceTag {
                    anchors.verticalCenter: parent.verticalCenter
                    custom: root.isCustom("performance.wallpaper.animatedPreview")
                }
                YSwitch {
                    anchors.verticalCenter: parent.verticalCenter
                    checked: Settings.animatedPreview
                    onToggled: value => Settings.set("performance.wallpaper.animatedPreview", value)
                }
            }
        }

        SettingsRow {
            path: "performance.wallpaper.thumbWorkers"
            title: I18n.tr("performance.thumbWorkers.label")
            description: I18n.tr("performance.thumbWorkers.description")
            Row {
                spacing: root.cfg.rowPaddingY
                SourceTag {
                    anchors.verticalCenter: parent.verticalCenter
                    custom: root.isCustom("performance.wallpaper.thumbWorkers")
                }
                YStepper {
                    from: 1
                    to: 8
                    value: Settings.thumbWorkers
                    onChanged: v => Settings.set("performance.wallpaper.thumbWorkers", v)
                }
            }
        }

        SettingsRow {
            path: "performance.wallpaper.maxSourcePixels"
            title: I18n.tr("performance.maxSourcePixels.label")
            description: I18n.tr("performance.maxSourcePixels.description")
            Row {
                spacing: root.cfg.rowPaddingY
                SourceTag {
                    anchors.verticalCenter: parent.verticalCenter
                    custom: root.isCustom("performance.wallpaper.maxSourcePixels")
                }
                YSelect {
                    options: root.pixelOptions
                    value: Settings.maxSourcePixels
                    onPicked: v => Settings.set("performance.wallpaper.maxSourcePixels", v)
                }
            }
        }

        SettingsRow {
            path: "performance.topbar.memoryPollMs"
            title: I18n.tr("performance.memoryPoll.label")
            description: I18n.tr("performance.memoryPoll.description")
            Row {
                spacing: root.cfg.rowPaddingY
                SourceTag {
                    anchors.verticalCenter: parent.verticalCenter
                    custom: root.isCustom("performance.topbar.memoryPollMs")
                }
                YSlider {
                    anchors.verticalCenter: parent.verticalCenter
                    from: 1000
                    to: 30000
                    stepSize: 1000
                    displayScale: 1000
                    decimals: 0
                    unit: I18n.tr("common.unit.s")
                    value: Settings.memoryPollMs
                    onCommitted: v => Settings.set("performance.topbar.memoryPollMs", v)
                }
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("performance.group.displays")

        NavRow {
            title: I18n.tr("performance.screens.label")
            description: I18n.tr("performance.screens.description")
            target: "displays"
            summary: root.screensSummary
        }
    }
}
