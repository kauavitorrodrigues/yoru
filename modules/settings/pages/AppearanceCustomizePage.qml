import QtQuick
import "../../common"
import "../../../services"
import "../controls"
import "../rows"
import "../scaffold"

SettingsPage {
    id: root

    readonly property var groups: [
        {
            id: "surfaces",
            keys: ["shellSurface", "shellSurfaceElevated", "windowSurface", "sidebarSurface", "cardSurface", "popoverSurface", "cardPlaceholder", "scrim"]
        },
        {
            id: "text",
            keys: ["textPrimary", "textSecondary", "textMuted", "textDisabled", "textOnLight", "stateDanger"]
        },
        {
            id: "interaction",
            keys: ["accent", "accentInk", "selection", "hoverSoft", "hoverStrong", "border", "inputBorder", "focusRing", "modified", "indicatorActive", "indicatorInactive"]
        },
        {
            id: "previews",
            keys: ["previewTop", "previewBottom", "notch"]
        }
    ]

    Repeater {
        model: root.groups

        SettingsGroup {
            id: grp
            required property var modelData
            title: I18n.tr("appearance.customize.group." + modelData.id)

            Repeater {
                model: grp.modelData.keys

                SettingsRow {
                    id: row
                    required property string modelData
                    path: "appearance.colors." + modelData
                    title: I18n.tr("appearance.token." + modelData)
                    YColorWell {
                        value: Settings.get(row.path)
                        onPicked: c => Settings.set(row.path, c)
                    }
                }
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("appearance.customize.group.fontSizes")

        Repeater {
            model: ["xs", "sm", "md", "base"]

            StepperRow {
                required property string modelData
                path: "appearance.fonts.sizes." + modelData
                title: I18n.tr("appearance.fontSize." + modelData)
                from: 6
                to: 32
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("appearance.customize.group.sizes")

        NavRow {
            title: I18n.tr("nav.topbar")
            description: I18n.tr("appearance.customize.sizes.topbar")
            target: "topbar/size"
        }
        NavRow {
            title: I18n.tr("nav.island")
            description: I18n.tr("appearance.customize.sizes.island")
            target: "island/shape"
        }
        NavRow {
            title: I18n.tr("nav.dock")
            description: I18n.tr("appearance.customize.sizes.dock")
            target: "dock/size"
        }
        NavRow {
            title: I18n.tr("nav.wallpapers")
            description: I18n.tr("appearance.customize.sizes.wallpapers")
            target: "wallpapers/size"
        }
        NavRow {
            title: I18n.tr("nav.advanced")
            description: I18n.tr("appearance.customize.sizes.settings")
            target: "advanced"
        }
    }
}
