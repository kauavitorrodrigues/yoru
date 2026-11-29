import Quickshell
import QtQuick
import "../../common"
import "../../../services"
import "../state"
import "../controls"
import "../SettingsRegistry.js" as Registry
import "../views"

Rectangle {
    id: root

    readonly property var cfg: Appearance.sizing.settings
    readonly property int gap: cfg.sidebarItemRadius
    readonly property string userName: Settings.profile.name.length > 0 ? Settings.profile.name : (Quickshell.env("USER") ?? "")
    readonly property int avatarSize: cfg.tileSize + cfg.tileRadius + 2

    // Key cap hint (search shortcut, result navigation).
    component Kbd: Rectangle {
        property alias label: kbdText.text
        width: kbdText.implicitWidth + root.gap
        height: kbdText.implicitHeight + 2
        radius: root.cfg.tileRadius / 2
        color: Appearance.colors.transparent
        border.width: 1
        border.color: Appearance.colors.border
        Text {
            id: kbdText
            anchors.centerIn: parent
            font.family: Appearance.fonts.ui
            font.weight: Font.Medium
            font.pixelSize: Appearance.fonts.sizes.xs
            color: Appearance.colors.textMuted
        }
    }

    color: Appearance.colors.sidebarSurface

    // ---- Search state ----
    readonly property string query: searchInput.text
    readonly property bool searching: query.trim().length > 0
    readonly property var results: SettingsSearch.query(query)
    property int selected: 0

    function move(delta) {
        if (results.length === 0)
            return;
        selected = Math.max(0, Math.min(results.length - 1, selected + delta));
        resultList.positionViewAtIndex(selected, ListView.Contain);
    }

    function choose(i) {
        if (i < 0 || i >= results.length)
            return;
        const r = results[i];
        searchInput.text = "";
        searchInput.focus = false;
        SettingsState.openResult(r);
    }

    Connections {
        target: SettingsState
        function onFocusSearchSerialChanged() {
            searchInput.forceActiveFocus();
            searchInput.selectAll();
        }
    }

    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 1
        color: Appearance.colors.border
    }

    Column {
        id: sideColumn
        anchors.fill: parent
        anchors.margins: root.gap + 2
        anchors.topMargin: root.gap * 2 + 2
        anchors.rightMargin: root.gap + 3
        spacing: root.gap + 2

        // Search field. Ctrl+F / Ctrl+K focus it (SettingsWindow); the results replace the page list.
        Rectangle {
            id: searchBox
            width: parent.width
            height: root.cfg.sidebarItemHeight
            radius: root.cfg.sidebarItemRadius
            color: Appearance.colors.hoverSoft
            border.width: searchInput.activeFocus ? root.cfg.focusRingWidth : 1
            border.color: searchInput.activeFocus ? Appearance.colors.focusRing : Appearance.colors.inputBorder

            Text {
                id: searchGlyph
                anchors.left: parent.left
                anchors.leftMargin: root.gap
                anchors.verticalCenter: parent.verticalCenter
                text: ""
                font.family: Appearance.fonts.primary
                font.pixelSize: Appearance.fonts.sizes.sm
                color: searchInput.activeFocus ? Appearance.colors.textPrimary : Appearance.colors.textMuted
            }
            Kbd {
                id: shortcutChip
                visible: searchInput.text.length === 0 && !searchInput.activeFocus
                anchors.right: parent.right
                anchors.rightMargin: root.gap - 2
                anchors.verticalCenter: parent.verticalCenter
                label: I18n.tr("search.shortcut")
            }
            TextInput {
                id: searchInput
                anchors.left: searchGlyph.right
                anchors.leftMargin: root.gap - 1
                anchors.right: shortcutChip.visible ? shortcutChip.left : parent.right
                anchors.rightMargin: root.gap - 2
                anchors.verticalCenter: parent.verticalCenter
                clip: true
                selectByMouse: true
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.sizes.md
                color: Appearance.colors.textPrimary
                selectionColor: Appearance.colors.selection
                selectedTextColor: Appearance.colors.textPrimary
                onTextChanged: root.selected = 0

                // Esc clears the text, then leaves the field; it never closes the window here.
                Keys.onShortcutOverride: event => {
                    if (event.key === Qt.Key_Escape)
                        event.accepted = true;
                }
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        if (text.length > 0)
                            text = "";
                        else
                            focus = false;
                    } else if (event.key === Qt.Key_Down) {
                        root.move(1);
                    } else if (event.key === Qt.Key_Up) {
                        root.move(-1);
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        root.choose(root.selected);
                    } else {
                        return;
                    }
                    event.accepted = true;
                }

                Text {
                    visible: searchInput.text.length === 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: I18n.tr("common.search")
                    color: Appearance.colors.textMuted
                    font: searchInput.font
                }
            }
        }

        // Results (replace the page list while searching)
        Item {
            id: resultsPane
            visible: root.searching
            width: parent.width
            height: root.height - searchBox.height - sideColumn.anchors.topMargin - sideColumn.anchors.bottomMargin - parent.spacing

            Text {
                id: countLabel
                visible: root.results.length > 0
                leftPadding: root.gap - 2
                topPadding: 2
                bottomPadding: 2
                text: I18n.trn("search.results", root.results.length)
                color: Appearance.colors.textMuted
                font.family: Appearance.fonts.ui
                font.pixelSize: root.cfg.groupLabelSize
                font.weight: Font.DemiBold
            }

            Text {
                visible: root.results.length === 0
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.cfg.sidebarItemHeight
                text: I18n.tr("search.empty")
                color: Appearance.colors.textMuted
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.sizes.md
            }

            ListView {
                id: resultList
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: countLabel.bottom
                anchors.bottom: hints.top
                anchors.bottomMargin: root.gap
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: root.results
                currentIndex: root.selected
                highlightMoveDuration: 0

                // Wheel moves contentY directly (no Flickable inertia that would swallow the next click).
                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: event => {
                        const max = Math.max(0, resultList.contentHeight - resultList.height);
                        const dy = event.pixelDelta.y !== 0 ? event.pixelDelta.y : event.angleDelta.y / 120 * root.cfg.sidebarItemHeight * 1.5;
                        resultList.contentY = Math.max(0, Math.min(max, resultList.contentY - dy));
                    }
                }

                delegate: Rectangle {
                    id: res
                    required property int index
                    required property var modelData
                    readonly property bool isSelected: root.selected === index

                    width: ListView.view.width
                    height: resCol.implicitHeight + root.gap
                    radius: root.cfg.sidebarItemRadius
                    color: isSelected ? Appearance.colors.selection : Appearance.colors.transparent

                    Column {
                        id: resCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: root.gap
                        anchors.rightMargin: root.gap
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            textFormat: Text.StyledText
                            text: res.modelData.titleHtml
                            color: Appearance.colors.textPrimary
                            font.family: Appearance.fonts.ui
                            font.pixelSize: Appearance.fonts.sizes.md
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: res.modelData.subtitle
                            color: Appearance.colors.textMuted
                            font.family: Appearance.fonts.ui
                            font.pixelSize: root.cfg.groupLabelSize
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: root.selected = res.index
                        onClicked: root.choose(res.index)
                    }
                }
            }

            // Key hints
            Row {
                id: hints
                anchors.left: parent.left
                anchors.leftMargin: root.gap - 2
                anchors.bottom: parent.bottom
                spacing: root.gap / 2

                component Hint: Text {
                    anchors.verticalCenter: parent.verticalCenter
                    color: Appearance.colors.textMuted
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.sizes.xs
                }

                Kbd {
                    anchors.verticalCenter: parent.verticalCenter
                    label: "↑↓"
                }
                Hint {
                    text: I18n.tr("search.hint.navigate")
                }
                Kbd {
                    anchors.verticalCenter: parent.verticalCenter
                    label: "↵"
                }
                Hint {
                    text: I18n.tr("search.hint.open")
                }
                Kbd {
                    anchors.verticalCenter: parent.verticalCenter
                    label: I18n.tr("search.key.esc")
                }
                Hint {
                    text: I18n.tr("search.hint.clear")
                }
            }
        }

        // Page list. Scrolls when the groups don't fit the window height; the
        // search field above stays put.
        SmoothFlickable {
            id: navFlick
            visible: !root.searching
            showScrollBar: false
            width: parent.width
            height: root.height - searchBox.height - sideColumn.anchors.topMargin - sideColumn.anchors.bottomMargin - parent.spacing
            contentHeight: navColumn.implicitHeight

            Column {
                id: navColumn
                width: navFlick.width
                spacing: sideColumn.spacing

        Repeater {
            model: Registry.groups()

            delegate: Column {
                id: grp
                required property var modelData
                visible: !root.searching
                width: parent.width
                spacing: 0

                Text {
                    leftPadding: root.gap - 2
                    topPadding: 2
                    bottomPadding: root.gap / 2
                    text: I18n.tr(Registry.groupTitleKey(grp.modelData.id))
                    color: Appearance.colors.textMuted
                    font.family: Appearance.fonts.ui
                    font.pixelSize: root.cfg.groupLabelSize
                    font.weight: Font.DemiBold
                }

                Repeater {
                    model: grp.modelData.pages

                    delegate: Rectangle {
                        id: row
                        required property var modelData
                        readonly property bool isProfile: modelData.id === "profile"
                        readonly property bool modified: {
                            const ps = modelData.paths ?? [];
                            for (let i = 0; i < ps.length; i++) {
                                if (!Settings.isSectionDefault(ps[i]))
                                    return true;
                            }
                            return false;
                        }
                        readonly property bool selected: SettingsState.currentTopPage === modelData.id

                        // Keep the selected page in view when it's chosen from search, IPC or history.
                        function reveal() {
                            const y = row.mapToItem(navColumn, 0, 0).y;
                            if (y < navFlick.contentY)
                                navFlick.animateTo(y);
                            else if (y + row.height > navFlick.contentY + navFlick.height)
                                navFlick.animateTo(y + row.height - navFlick.height);
                        }
                        // Wait for the Column to lay out (positions are 0 right after creation).
                        Timer {
                            id: revealTimer
                            interval: 30
                            onTriggered: row.reveal()
                        }
                        onSelectedChanged: if (selected) revealTimer.restart()
                        Component.onCompleted: if (selected) revealTimer.restart()

                        width: grp.width
                        height: isProfile ? root.cfg.sidebarItemHeight + root.cfg.tileRadius : root.cfg.sidebarItemHeight
                        radius: root.cfg.sidebarItemRadius
                        color: selected ? Appearance.colors.selection : (area.containsMouse ? Appearance.colors.hoverSoft : Appearance.colors.transparent)

                        MouseArea {
                            id: area
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: SettingsState.navigate(row.modelData.id)
                        }

                        // Page tile
                        Rectangle {
                            visible: !row.isProfile
                            anchors.left: parent.left
                            anchors.leftMargin: root.cfg.tileRadius
                            anchors.verticalCenter: parent.verticalCenter
                            width: root.cfg.tileSize
                            height: width
                            radius: root.cfg.tileRadius
                            color: row.modelData.tint
                            YGlyph {
                                anchors.fill: parent
                                text: row.modelData.icon
                                // Brand marks may need their own glyph color (Spotify: black on green).
                                color: row.modelData.iconColor ?? Appearance.colors.textPrimary
                                pixelSize: Appearance.fonts.sizes.sm
                            }
                        }

                        // "Changed from default" dot
                        Rectangle {
                            visible: row.modified && !row.isProfile
                            anchors.right: parent.right
                            anchors.rightMargin: root.cfg.tileRadius * 2
                            anchors.verticalCenter: parent.verticalCenter
                            width: root.cfg.dotSize
                            height: width
                            radius: width / 2
                            color: Appearance.colors.modified
                        }

                        Text {
                            visible: !row.isProfile
                            anchors.left: parent.left
                            anchors.leftMargin: root.cfg.tileRadius * 2 + root.cfg.tileSize + 1
                            anchors.right: parent.right
                            anchors.rightMargin: root.cfg.dotSize + root.cfg.tileRadius * 3
                            anchors.verticalCenter: parent.verticalCenter
                            elide: Text.ElideRight
                            text: I18n.tr(Registry.pageTitleKey(row.modelData.id))
                            color: Appearance.colors.textPrimary
                            font.family: Appearance.fonts.ui
                            font.pixelSize: Appearance.fonts.sizes.md
                            font.weight: row.selected ? Font.DemiBold : Font.Normal
                        }

                        // Account row
                        Row {
                            visible: row.isProfile
                            anchors.fill: parent
                            anchors.leftMargin: root.cfg.tileRadius
                            spacing: root.gap + 2

                            YAvatar {
                                id: avatar
                                anchors.verticalCenter: parent.verticalCenter
                                size: root.avatarSize
                                name: root.userName
                                url: Settings.profile.avatar
                            }

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - avatar.width - parent.spacing
                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: root.userName
                                    color: Appearance.colors.textPrimary
                                    font.family: Appearance.fonts.ui
                                    font.pixelSize: Appearance.fonts.sizes.md
                                    font.weight: Font.DemiBold
                                }
                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: I18n.trn("profile.summary", Quickshell.screens.length)
                                    color: Appearance.colors.textMuted
                                    font.family: Appearance.fonts.ui
                                    font.pixelSize: root.cfg.groupLabelSize
                                }
                            }
                        }
                    }
                }
            }
        }
            }
        }
    }
}
