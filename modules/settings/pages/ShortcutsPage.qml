import QtQuick
import "../../common"
import "../../../services"
import "../controls"
import "../rows"
import "../state"
import "../scaffold"
import "../sheets"

SettingsPage {
    id: root

    property bool othersOpen: false
    property string otherFilter: ""

    readonly property var otherList: {
        const f = otherFilter.trim().toLowerCase();
        const all = BindsService.others;
        if (f.length === 0)
            return all;
        return all.filter(b => (BindsService.comboText(b) + " " + b.text).toLowerCase().indexOf(f) !== -1);
    }

    // A recorded combo (or a debug hook) lands here.
    function commit(id, combo) {
        BindsService.propose(id, combo);
    }

    Component.onCompleted: BindsService.refresh()
    Component.onDestruction: BindsService.recordingId = ""

    Connections {
        target: BindsService
        function onFailed(message) {
            SettingsState.showToast(message);
        }
        function onSourceAdded(ok) {
            SettingsState.showToast(I18n.tr(ok ? "shortcuts.source.added" : "shortcuts.source.failed"));
        }
    }

    SettingsNote {
        text: I18n.tr("shortcuts.note.grab")
    }

    Repeater {
        model: BindsService.groups

        SettingsGroup {
            id: grp
            required property var modelData
            title: I18n.tr("shortcuts.group." + modelData.id)

            Repeater {
                model: grp.modelData.actions

                SettingsRow {
                    id: row
                    required property var modelData
                    readonly property string actionId: modelData.id
                    readonly property var own: BindsService.assigned[actionId] ?? null
                    readonly property var ext: own ? null : ((BindsService.external[actionId] ?? [])[0] ?? null)
                    readonly property var pending: BindsService.pendingConflict && BindsService.pendingConflict.id === actionId ? BindsService.pendingConflict : null

                    title: I18n.tr("shortcuts.action." + actionId + ".label")
                    description: pending ? I18n.tr("shortcuts.conflict.message", {
                        "combo": BindsService.comboText(pending.combo),
                        "names": pending.names.join(I18n.tr("common.separator"))
                    }) : (ext ? I18n.tr("shortcuts.external.hint") : I18n.tr("shortcuts.action." + actionId + ".description"))

                    Row {
                        spacing: row.cfg.rowPaddingY

                        YButton {
                            visible: !!row.pending
                            text: I18n.tr("common.cancel")
                            onClicked: BindsService.cancelConflict()
                        }
                        YButton {
                            visible: !!row.pending
                            variant: "primary"
                            text: I18n.tr("shortcuts.conflict.useAnyway")
                            onClicked: BindsService.confirmConflict()
                        }
                        Text {
                            visible: !!row.ext
                            anchors.verticalCenter: parent.verticalCenter
                            text: I18n.tr("shortcuts.external.tag")
                            color: Appearance.colors.textMuted
                            font.family: Appearance.fonts.ui
                            font.pixelSize: Appearance.fonts.sizes.sm
                        }
                        YKeyCaps {
                            visible: !!row.ext
                            anchors.verticalCenter: parent.verticalCenter
                            keys: BindsService.caps(row.ext)
                        }
                        YKeyRecorder {
                            visible: !row.pending && !row.ext
                            actionId: row.actionId
                            combo: row.own
                            onRecorded: c => root.commit(row.actionId, c)
                            onCleared: BindsService.clear(row.actionId)
                        }
                    }
                }
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("shortcuts.group.saving")

        SettingsRow {
            title: I18n.tr("shortcuts.source." + BindsService.sourceState + ".title")
            description: I18n.tr("shortcuts.source." + BindsService.sourceState + ".description", {
                "path": BindsService.sourceState === "noconf" ? BindsService.hyprConf : BindsService.displayPath
            })
            visible: BindsService.sourceState !== "unknown"

            YButton {
                visible: BindsService.sourceState === "missing"
                variant: "primary"
                text: I18n.tr("shortcuts.source.add")
                onClicked: sourceSheet.open()
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("shortcuts.group.other")

        SettingsRow {
            id: header
            title: I18n.tr("shortcuts.other.label")
            description: I18n.tr("shortcuts.other.description")

            Row {
                spacing: header.cfg.rowPaddingY

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: BindsService.others.length
                    color: Appearance.colors.textMuted
                    font.family: Appearance.fonts.ui
                    font.features: ({"tnum": 1})
                    font.pixelSize: Appearance.fonts.sizes.md
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.othersOpen ? "" : ""
                    color: Appearance.colors.textMuted
                    font.family: Appearance.fonts.primary
                    font.pixelSize: Appearance.fonts.sizes.sm
                }
            }
            Rectangle {
                anchors.fill: parent
                z: -1
                color: headerArea.containsMouse ? Appearance.colors.hoverSoft : Appearance.colors.transparent
            }
            MouseArea {
                id: headerArea
                anchors.fill: parent
                z: -1
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.othersOpen = !root.othersOpen
            }
        }

        SettingsRow {
            visible: root.othersOpen
            title: I18n.tr("shortcuts.other.search")

            YTextField {
                mono: false
                placeholder: I18n.tr("shortcuts.other.filter")
                text: root.otherFilter
                onEdited: t => root.otherFilter = t
            }
        }

        Text {
            visible: root.othersOpen && root.otherList.length === 0
            width: parent.width
            padding: Appearance.sizing.settings.rowPaddingX
            text: I18n.tr("shortcuts.other.empty")
            color: Appearance.colors.textMuted
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.md
        }

        Repeater {
            model: root.othersOpen ? root.otherList : []

            Item {
                id: orow
                required property var modelData
                readonly property var cfg: Appearance.sizing.settings
                width: parent ? parent.width : 0
                height: cfg.rowMinHeight - 4

                Hairline {}
                YKeyCaps {
                    id: ocaps
                    anchors.left: parent.left
                    anchors.leftMargin: orow.cfg.rowPaddingX
                    anchors.verticalCenter: parent.verticalCenter
                    keys: BindsService.caps(orow.modelData)
                }
                Text {
                    anchors.left: ocaps.right
                    anchors.leftMargin: orow.cfg.rowGap
                    anchors.right: parent.right
                    anchors.rightMargin: orow.cfg.rowPaddingX
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    text: orow.modelData.text
                    color: Appearance.colors.textSecondary
                    font.family: Appearance.fonts.primary
                    font.pixelSize: Appearance.fonts.sizes.sm
                }
            }
        }
    }

    overlays: [
        ConfirmSheet {
            id: sourceSheet
            title: I18n.tr("shortcuts.source.sheet.title")
            message: I18n.tr("shortcuts.source.sheet.message")
            lines: [BindsService.sourceLine, BindsService.hyprConf]
            confirmText: I18n.tr("shortcuts.source.sheet.confirm")
            onConfirmed: BindsService.addSource()
        }
    ]
}
