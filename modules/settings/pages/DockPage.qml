import QtQuick
import Quickshell
import "../../common"
import "../../../services"
import "../controls"
import "../rows"
import "../scaffold"
import "../sheets"
import "../views"

SettingsPage {
    id: root

    readonly property var cfg: Appearance.sizing.settings
    readonly property bool autoHide: Settings.get("layout.dock.autoHide") === true
    readonly property var pinned: {
        const src = Settings.get("layout.dock.pinnedApps") ?? [];
        const out = [];
        for (let i = 0; i < src.length; i++)
            out.push(src[i]);
        return out;
    }
    readonly property bool previewOverridden: Settings.dockPreview !== Settings.get("layout.dock.preview")
    readonly property bool maxOverridden: Settings.dockPreviewMaxWindows !== Number(Settings.get("layout.dock.previewMaxWindows"))

    function writePinned(list) {
        Settings.set("layout.dock.pinnedApps", list);
    }

    HeroCard {
        title: I18n.tr("dock.autoHide.title")
        description: I18n.tr("dock.autoHide.description")

        previewContent: [
            Rectangle {
                anchors.fill: parent
                radius: root.cfg.popupRadius
                clip: true
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: Appearance.colors.previewTop
                    }
                    GradientStop {
                        position: 1
                        color: Appearance.colors.previewBottom
                    }
                }

                // Mock dock: faded and lowered when it hides itself.
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: root.autoHide ? -height / 2 : root.cfg.rowPaddingY - 1
                    width: dockIcons.width + root.cfg.rowPaddingY * 1.5
                    height: dockIcons.height + root.cfg.rowPaddingY
                    radius: root.cfg.controlRadius
                    color: Appearance.colors.notch
                    opacity: root.autoHide ? 0.5 : 1

                    Behavior on anchors.bottomMargin {
                        NumberAnimation {
                            duration: Appearance.animation.normal
                            easing.type: Appearance.animationCurves.outCubic
                        }
                    }
                    Behavior on opacity {
                        NumberAnimation {
                            duration: Appearance.animation.normal
                            easing.type: Appearance.animationCurves.outCubic
                        }
                    }

                    Row {
                        id: dockIcons
                        anchors.centerIn: parent
                        spacing: root.cfg.dotSize - 2

                        Repeater {
                            model: 5
                            delegate: Rectangle {
                                required property int index
                                width: root.cfg.dotSize * 2
                                height: width
                                radius: root.cfg.dotSize / 2
                                color: index === 2 ? Appearance.colors.accent : Appearance.colors.textMuted
                            }
                        }
                    }
                }
            }
        ]

        YSwitch {
            checked: root.autoHide
            onToggled: value => Settings.set("layout.dock.autoHide", value)
        }
    }

    SettingsGroup {
        title: I18n.tr("dock.pinned.title")

        YReorderList {
            items: root.pinned.map(id => ({
                key: id
            }))
            emptyText: I18n.tr("dock.pinned.empty")
            onMoved: (from, to) => {
                const l = root.pinned.slice();
                const [it] = l.splice(from, 1);
                l.splice(to, 0, it);
                root.writePinned(l);
            }
            onRemoveRequested: index => {
                const l = root.pinned.slice();
                l.splice(index, 1);
                root.writePinned(l);
            }

            content: Component {
                Row {
                    id: app
                    property var modelData
                    property int index
                    readonly property string appId: modelData?.key ?? ""
                    readonly property string icon: AppSearch.guessIcon(appId)
                    readonly property var entry: appId.length > 0 ? DesktopEntries.heuristicLookup(appId) : null
                    spacing: root.cfg.rowPaddingY + 2

                    Image {
                        anchors.verticalCenter: parent.verticalCenter
                        width: root.cfg.tileSize
                        height: width
                        sourceSize: Qt.size(width, width)
                        asynchronous: true
                        source: app.icon.startsWith("/") ? "file://" + app.icon : Quickshell.iconPath(app.icon, "image-missing")
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            text: app.entry ? app.entry.name : app.appId
                            color: Appearance.colors.textPrimary
                            font.family: Appearance.fonts.ui
                            font.pixelSize: Appearance.fonts.sizes.md
                        }
                        Text {
                            text: app.appId
                            color: Appearance.colors.textMuted
                            font.family: Appearance.fonts.ui
                            font.features: ({"tnum": 1})
                            font.pixelSize: Appearance.fonts.sizes.xs
                        }
                    }
                }
            }
        }

        AddRow {
            id: addApp
            text: I18n.tr("dock.pinned.add")
            onActivated: sheet.open()
        }
    }

    SettingsGroup {
        title: I18n.tr("dock.preview.title")

        SettingsRow {
            path: "layout.dock.preview"
            title: I18n.tr("dock.preview.mode.label")
            description: root.previewOverridden ? I18n.tr("dock.preview.mode.overridden") : I18n.tr("dock.preview.mode.description")
            enabled: !root.previewOverridden

            YSegmented {
                options: [
                    {
                        value: "live",
                        label: I18n.tr("dock.preview.live")
                    },
                    {
                        value: "static",
                        label: I18n.tr("dock.preview.static")
                    },
                    {
                        value: "off",
                        label: I18n.tr("dock.preview.off")
                    }
                ]
                value: Settings.dockPreview
                onPicked: v => Settings.set("layout.dock.preview", v)
            }
        }
        SettingsRow {
            path: "layout.dock.previewMaxWindows"
            title: I18n.tr("dock.preview.max.label")
            description: root.maxOverridden ? I18n.tr("dock.preview.max.overridden") : I18n.tr("dock.preview.max.description")
            enabled: !root.maxOverridden

            YStepper {
                from: 1
                to: 8
                value: Settings.dockPreviewMaxWindows
                onChanged: v => Settings.set("layout.dock.previewMaxWindows", v)
            }
        }
        NavRow {
            visible: root.previewOverridden || root.maxOverridden
            title: I18n.tr("dock.performance.label")
            description: I18n.tr("dock.performance.description")
            target: "performance"
        }
    }

    SettingsGroup {
        SectionNavRow {
            title: I18n.tr("dock.size.label")
            description: I18n.tr("dock.size.description")
            target: "dock/size"
            section: "appearance.sizing.dock"
        }
    }

    AppPickerSheet {
        id: sheet
        parent: root
        anchors.fill: parent
        exclude: root.pinned
        onClosed: addApp.forceActiveFocus()
        onPicked: appId => {
            const low = String(appId).toLowerCase();
            if (!root.pinned.some(p => String(p).toLowerCase() === low))
                root.writePinned(root.pinned.concat([appId]));
        }
    }
}
