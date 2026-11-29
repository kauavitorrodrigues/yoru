import QtQuick
import "../../common"
import "../../../services"
import "../controls"
import "../rows"
import "../state"
import "../scaffold"
import "../sheets"
import "../views"
import "../helpers/paths.js" as Paths
import "../consts/dialogs.js" as DialogConsts

SettingsPage {
    id: root

    // Theme the open sheet or menu acts on.
    property string target: ""
    readonly property var targetTheme: ThemeService.byId(target)
    readonly property var active: ThemeService.activeTheme
    readonly property bool activeIsUser: ThemeService.activeIsUser
    readonly property string activeWallpaper: active ? active.wallpaper : ""

    function applyTheme(id) {
        const t = ThemeService.byId(id);
        if (!t)
            return;
        const snap = ThemeService.apply(id);
        SettingsState.showToast(I18n.tr("themes.applied", {
            "name": t.name
        }), snap);
    }

    function onMenu(action) {
        const t = root.targetTheme;
        if (!t)
            return;
        if (action === "duplicate") {
            ThemeService.duplicate(t.id);
            SettingsState.showToast(I18n.tr("themes.duplicated", {
                "name": t.name
            }));
        } else if (action === "rename") {
            renameSheet.open(t.name);
        } else if (action === "delete") {
            deleteSheet.open();
        } else if (action === "show") {
            ThemeService.showFolder();
        }
    }

    SettingsGroup {
        SettingsRow {
            title: I18n.tr("themes.fromCurrent.label")
            description: I18n.tr("themes.fromCurrent.description")
            YButton {
                variant: "primary"
                glyph: ""
                text: I18n.tr("themes.fromCurrent.action")
                onClicked: {
                    root.target = "";
                    createSheet.open("");
                }
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("themes.group.all")

        Repeater {
            model: ThemeService.themes

            SettingsRow {
                id: row
                required property var modelData
                readonly property bool isActive: modelData.id === ThemeService.activeId

                title: modelData.name
                description: modelData.wallpaper.length > 0 ? Paths.baseName(modelData.wallpaper) : I18n.tr("themes.noWallpaper")

                Row {
                    spacing: root.cfg.rowPaddingY

                    Tag {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: row.modelData.builtin
                        label: I18n.tr("themes.tag.builtin")
                    }
                    Tag {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: row.isActive
                        label: I18n.tr("themes.tag.active")
                        tone: Appearance.colors.accent
                    }
                    ThemePreview {
                        anchors.verticalCenter: parent.verticalCenter
                        width: root.cfg.heroPreviewWidth / 2
                        height: root.cfg.heroPreviewHeight / 2
                        theme: row.modelData
                    }
                    YButton {
                        opacity: row.isActive ? 0 : 1
                        enabled: !row.isActive
                        text: I18n.tr("themes.apply")
                        onClicked: root.applyTheme(row.modelData.id)
                    }
                    YButton {
                        id: more
                        glyph: ""
                        onClicked: {
                            root.target = row.modelData.id;
                            menu.options = row.modelData.builtin ? [
                                {
                                    value: "duplicate",
                                    label: I18n.tr("themes.menu.duplicate")
                                },
                                {
                                    value: "show",
                                    label: I18n.tr("themes.menu.show")
                                }
                            ] : [
                                {
                                    value: "duplicate",
                                    label: I18n.tr("themes.menu.duplicate")
                                },
                                {
                                    value: "rename",
                                    label: I18n.tr("themes.menu.rename")
                                },
                                {
                                    value: "show",
                                    label: I18n.tr("themes.menu.show")
                                },
                                {
                                    value: "delete",
                                    label: I18n.tr("themes.menu.delete")
                                }
                            ];
                            menu.openAt(more);
                        }
                    }
                }
            }
        }
    }

    SettingsGroup {
        visible: root.activeIsUser
        title: I18n.tr("themes.group.wallpaper")

        SettingsRow {
            title: I18n.tr("themes.wallpaper.label")
            description: I18n.tr("themes.wallpaper.description", {
                "name": root.active ? root.active.name : ""
            })
            YPathPicker {
                value: root.activeWallpaper
                mode: DialogConsts.PathPickerMode.FILE
                placeholder: I18n.tr("themes.wallpaper.placeholder")
                nameFilters: [I18n.tr("profile.sheet.filterImages") + " (*.png *.jpg *.jpeg *.webp *.gif *.bmp)"]
                onPicked: p => ThemeService.setWallpaper(ThemeService.activeId, p, true)
            }
        }
        SettingsRow {
            visible: root.activeWallpaper.length > 0
            title: I18n.tr("themes.wallpaper.current")
            description: Paths.baseName(root.activeWallpaper)
            Row {
                spacing: root.cfg.rowPaddingY
                ThemePreview {
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.cfg.heroPreviewWidth / 2
                    height: root.cfg.heroPreviewHeight / 2
                    theme: ({
                        "wallpaper": root.activeWallpaper,
                        "colors": ({})
                    })
                    showWindow: false
                }
                YButton {
                    glyph: ""
                    text: I18n.tr("themes.wallpaper.remove")
                    danger: true
                    onClicked: ThemeService.setWallpaper(ThemeService.activeId, "", false)
                }
            }
        }
    }

    YMenu {
        id: menu
        showChecks: false
        onChosen: v => root.onMenu(v)
    }

    overlays: [
        CreateThemeSheet {
            id: createSheet
        },
        ConfirmSheet {
            id: renameSheet
            input: true
            title: I18n.tr("themes.rename.title")
            inputPlaceholder: I18n.tr("themes.name.placeholder")
            confirmText: I18n.tr("themes.rename.confirm")
            confirmEnabled: inputText.trim().length > 0
            onConfirmed: ThemeService.rename(root.target, inputText)
        },
        ConfirmSheet {
            id: deleteSheet
            danger: true
            title: I18n.tr("themes.delete.title", {
                "name": root.targetTheme ? root.targetTheme.name : ""
            })
            message: root.target === ThemeService.activeId ? I18n.tr("themes.delete.messageActive") : I18n.tr("themes.delete.message")
            confirmText: I18n.tr("themes.delete.confirm")
            onConfirmed: {
                const n = root.targetTheme ? root.targetTheme.name : "";
                ThemeService.remove(root.target);
                SettingsState.showToast(I18n.tr("themes.deleted", {
                    "name": n
                }));
            }
        }
    ]
}
