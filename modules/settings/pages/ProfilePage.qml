import Quickshell
import QtQuick
import "../../common"
import "../../../services"
import "../controls"
import "../rows"
import "../state"
import "../scaffold"
import "../views"
import "../consts/profile.js" as ProfileConsts
import "../consts/dialogs.js" as DialogConsts

Item {
    id: root

    readonly property var cfg: Appearance.sizing.settings
    readonly property string sysUser: Quickshell.env("USER") ?? ""
    readonly property string displayName: Settings.profile.name.length > 0 ? Settings.profile.name : sysUser
    readonly property string avatarValue: Settings.profile.avatar
    readonly property bool hasAvatar: avatarValue.length > 0
    readonly property int heroAvatarSize: cfg.tileSize * 3 + cfg.tileRadius * 2 + 2

    function failureReason(value) {
        return ImageCache.isLocal(value) ? I18n.tr("profile.photo.fileMissing") : I18n.tr("profile.photo.linkFailed");
    }

    SettingsPage {
        anchors.fill: parent

        // Hero
        Rectangle {
            width: parent.width
            implicitHeight: heroCol.implicitHeight + root.cfg.rowPaddingX * 2 + root.cfg.rowPaddingY
            radius: root.cfg.cardRadius
            color: Appearance.colors.cardSurface
            border.width: 1
            border.color: Appearance.colors.border

            Column {
                id: heroCol
                anchors.centerIn: parent
                spacing: root.cfg.rowPaddingY

                YAvatar {
                    id: heroAvatar
                    anchors.horizontalCenter: parent.horizontalCenter
                    size: root.heroAvatarSize
                    name: root.displayName
                    url: root.avatarValue

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: parent.height * 0.32
                        color: Appearance.colors.scrim
                        opacity: heroArea.containsMouse ? 1 : 0
                        Behavior on opacity {
                            NumberAnimation {
                                duration: Appearance.animation.fast
                                easing.type: Appearance.animationCurves.outCubic
                            }
                        }
                        Text {
                            anchors.centerIn: parent
                            text: I18n.tr("profile.edit")
                            color: Appearance.colors.textPrimary
                            font.family: Appearance.fonts.ui
                            font.pixelSize: Appearance.fonts.sizes.xs
                            font.weight: Font.DemiBold
                        }
                    }

                    MouseArea {
                        id: heroArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: sheet.show()
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.displayName
                    color: Appearance.colors.textPrimary
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.sizes.base
                    font.weight: Font.DemiBold
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: I18n.trn("profile.summary", Quickshell.screens.length)
                    color: Appearance.colors.textMuted
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.sizes.sm
                }
            }
        }

        SettingsGroup {
            title: I18n.tr("profile.group.profile")

            TextRow {
                path: "profile.name"
                title: I18n.tr("profile.name.label")
                description: I18n.tr("profile.name.description")
                placeholder: root.sysUser
                mono: false
            }
        }

        SettingsGroup {
            title: I18n.tr("profile.group.photo")

            SettingsRow {
                path: "profile.avatar"
                title: I18n.tr("profile.photo.label")
                description: root.hasAvatar && heroAvatar.status === Image.Error ? root.failureReason(root.avatarValue) : ""

                Row {
                    spacing: root.cfg.rowPaddingY

                    // GitHub avatar links get the GitHub mark next to the link.
                    Text {
                        visible: root.hasAvatar && heroAvatar.isGithub
                        anchors.verticalCenter: parent.verticalCenter
                        text: ""
                        color: Appearance.colors.textSecondary
                        font.family: Appearance.fonts.primary
                        font.pixelSize: Appearance.fonts.sizes.base
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, root.cfg.sliderWidth + root.cfg.menuMinWidth)
                        elide: Text.ElideMiddle
                        text: root.hasAvatar ? root.avatarValue : I18n.tr("profile.photo.none")
                        color: root.hasAvatar ? Appearance.colors.textSecondary : Appearance.colors.textMuted
                        font.family: root.hasAvatar ? Appearance.fonts.primary : Appearance.fonts.ui
                        font.pixelSize: Appearance.fonts.sizes.sm
                    }
                    YButton {
                        text: I18n.tr("profile.photo.change")
                        onClicked: sheet.show()
                    }
                }
            }

            Item {
                visible: root.hasAvatar
                width: parent.width
                height: visible ? root.cfg.rowMinHeight : 0

                Hairline {}
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 1
                    radius: root.cfg.cardRadius - 1
                    color: removeArea.containsMouse ? Appearance.colors.hoverSoft : Appearance.colors.transparent
                }
                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: root.cfg.rowPaddingX
                    anchors.verticalCenter: parent.verticalCenter
                    text: I18n.tr("profile.photo.remove")
                    color: Appearance.colors.stateDanger
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.sizes.md
                }
                MouseArea {
                    id: removeArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Settings.set("profile.avatar", "")
                }
            }
        }
    }

    // Photo sheet
    Item {
        id: sheet
        anchors.fill: parent
        z: 20
        visible: opacity > 0
        opacity: 0
        focus: opened

        property bool opened: false
        readonly property bool isOverlay: true
        property string tab: ProfileConsts.AvatarSource.LINK
        property string linkDraft: ""
        property string fileDraft: ""

        readonly property bool linkTab: tab === ProfileConsts.AvatarSource.LINK
        readonly property string draft: linkTab ? linkDraft : fileDraft
        readonly property bool draftValid: draft.length > 0 && (!linkTab || draft.startsWith("https://"))
        readonly property string previewUrl: draftValid ? draft : ""
        readonly property int previewStatus: preview.status
        readonly property bool canSave: draftValid && previewStatus === Image.Ready && draft !== root.avatarValue
        readonly property string statusText: {
            if (draft.length === 0)
                return linkTab ? I18n.tr("profile.sheet.hint") : I18n.tr("profile.sheet.hintFile");
            if (!draftValid)
                return I18n.tr("profile.sheet.invalidUrl");
            if (previewStatus === Image.Ready)
                return "✓ " + I18n.tr("profile.sheet.loaded", {
                    "width": preview.naturalSize.width,
                    "height": preview.naturalSize.height
                });
            if (previewStatus === Image.Error)
                return root.failureReason(draft);
            return "";
        }
        readonly property bool statusBad: draft.length > 0 && (!draftValid || previewStatus === Image.Error)

        function show() {
            const cur = root.avatarValue;
            const local = cur.length > 0 && ImageCache.isLocal(cur);
            tab = local ? ProfileConsts.AvatarSource.FILE : ProfileConsts.AvatarSource.LINK;
            linkDraft = local ? "" : cur;
            fileDraft = local ? cur : "";
            opened = true;
            opacity = 1;
            forceActiveFocus();
        }
        function hide() {
            opened = false;
            opacity = 0;
        }
        // Esc (also after a field inside the sheet gave up focus) closes just the sheet.
        function dismiss() {
            hide();
        }
        onOpenedChanged: SettingsState.setOverlay(sheet, opened)
        function save() {
            if (!canSave)
                return;
            Settings.set("profile.avatar", draft);
            hide();
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Appearance.animation.fast
                easing.type: Appearance.animationCurves.outCubic
            }
        }

        // Escape closes only the sheet, not the whole window.
        Keys.onShortcutOverride: event => {
            if (event.key === Qt.Key_Escape && sheet.opened)
                event.accepted = true;
        }
        Keys.onEscapePressed: event => {
            sheet.hide();
            event.accepted = true;
        }

        Rectangle {
            anchors.fill: parent
            color: Appearance.colors.scrim
            MouseArea {
                anchors.fill: parent
                onClicked: sheet.hide()
            }
        }

        Rectangle {
            id: panel
            anchors.centerIn: parent
            width: root.cfg.sheetWidth + root.cfg.menuMinWidth / 2
            height: body.implicitHeight + pad * 2
            readonly property int pad: root.cfg.rowPaddingX + root.cfg.rowPaddingY / 2
            radius: root.cfg.cardRadius + root.cfg.tileRadius
            color: Appearance.colors.popoverSurface
            border.width: 1
            border.color: Appearance.colors.inputBorder
            scale: sheet.opened ? 1 : root.cfg.popupScale
            Behavior on scale {
                NumberAnimation {
                    duration: Appearance.animation.fast
                    easing.type: Appearance.animationCurves.outCubic
                }
            }

            MouseArea {
                anchors.fill: parent
            }

            Column {
                id: body
                x: panel.pad
                y: panel.pad
                width: panel.width - panel.pad * 2
                spacing: root.cfg.rowGap - 2

                Text {
                    text: I18n.tr("profile.sheet.title")
                    color: Appearance.colors.textPrimary
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.sizes.base
                    font.weight: Font.DemiBold
                }

                YSegmented {
                    options: [
                        {
                            value: ProfileConsts.AvatarSource.FILE,
                            label: I18n.tr("profile.sheet.file")
                        },
                        {
                            value: ProfileConsts.AvatarSource.LINK,
                            label: I18n.tr("profile.sheet.link")
                        }
                    ]
                    value: sheet.tab
                    onPicked: v => sheet.tab = v
                }

                Row {
                    spacing: root.cfg.rowGap - 2

                    YAvatar {
                        id: preview
                        anchors.verticalCenter: parent.verticalCenter
                        size: root.cfg.tileSize * 2 + root.cfg.tileRadius * 2
                        full: true
                        name: root.displayName
                        url: sheet.previewUrl
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: body.width - preview.width - parent.spacing
                        wrapMode: Text.WordWrap
                        text: sheet.statusText
                        color: sheet.statusBad ? Appearance.colors.stateDanger : Appearance.colors.textSecondary
                        font.family: Appearance.fonts.ui
                        font.pixelSize: Appearance.fonts.sizes.sm
                        font.weight: Font.Medium
                    }
                }

                Column {
                    width: parent.width
                    spacing: root.cfg.rowPaddingY / 2

                    Text {
                        text: sheet.linkTab ? I18n.tr("profile.sheet.imageUrl") : I18n.tr("profile.sheet.imageFile")
                        color: Appearance.colors.textMuted
                        font.family: Appearance.fonts.ui
                        font.pixelSize: Appearance.fonts.sizes.sm
                    }

                    YTextField {
                        visible: sheet.linkTab
                        width: parent.width
                        text: sheet.linkDraft
                        placeholder: I18n.tr("profile.sheet.urlPlaceholder")
                        onCommitted: t => sheet.linkDraft = t.trim()
                    }

                    YPathPicker {
                        visible: !sheet.linkTab
                        mode: DialogConsts.PathPickerMode.FILE
                        value: sheet.fileDraft
                        placeholder: I18n.tr("profile.sheet.filePlaceholder")
                        nameFilters: [I18n.tr("profile.sheet.filterImages") + " (*.png *.jpg *.jpeg *.webp *.gif *.bmp *.svg)"]
                        onPicked: p => sheet.fileDraft = p
                    }
                }

                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: sheet.linkTab ? I18n.tr("profile.sheet.noteLink") : I18n.tr("profile.sheet.noteFile")
                    color: Appearance.colors.textMuted
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.sizes.sm
                }

                // Callout: GitHub avatar tip
                Rectangle {
                    visible: sheet.linkTab
                    width: parent.width
                    height: tipRow.implicitHeight + root.cfg.rowPaddingY * 2
                    radius: root.cfg.controlRadius + root.cfg.tileRadius / 2
                    color: Appearance.colors.selection
                    border.width: 1
                    border.color: Appearance.colors.inputBorder

                    Row {
                        id: tipRow
                        x: root.cfg.rowPaddingX - root.cfg.rowPaddingY / 2
                        width: parent.width - x * 2
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: root.cfg.rowPaddingY

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: root.cfg.tileSize
                            height: width
                            radius: width / 2
                            color: Appearance.colors.hoverStrong
                            antialiasing: true
                            YGlyph {
                                anchors.fill: parent
                                text: ""
                                pixelSize: Appearance.fonts.sizes.base
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - root.cfg.tileSize - parent.spacing
                            wrapMode: Text.WordWrap
                            text: I18n.tr("profile.sheet.tipGithub")
                            color: Appearance.colors.textPrimary
                            font.family: Appearance.fonts.ui
                            font.pixelSize: Appearance.fonts.sizes.sm
                        }
                    }
                }

                Row {
                    x: parent.width - width
                    spacing: root.cfg.rowPaddingY

                    YButton {
                        text: I18n.tr("common.cancel")
                        onClicked: sheet.hide()
                    }
                    YButton {
                        text: I18n.tr("common.save")
                        variant: "primary"
                        enabled: sheet.canSave
                        onClicked: sheet.save()
                    }
                }
            }
        }
    }
}
