import QtQuick
import Quickshell
import "../../common"
import "../../../services"
import "../state"

// In-window sheet with a search field and a list of installed apps. Open with
// open(); type to filter, Up / Down + Enter to choose, Esc or a click outside
// closes. Emits picked(appId) where appId is the id the dock pins (the window
// class, which is the desktop entry's StartupWMClass or else its id).
// `exclude`: ids that are already pinned and so left out of the list.
Item {
    id: root

    property var exclude: []
    property bool opened: false
    readonly property bool isOverlay: true
    property string query: ""
    property int highlighted: 0
    signal picked(string appId)
    signal closed

    readonly property var cfg: Appearance.sizing.settings
    readonly property int maxResults: 80

    visible: opened || panel.opacity > 0
    z: 10

    function appIdOf(entry) {
        return entry.startupClass && entry.startupClass.length > 0 ? entry.startupClass : entry.id;
    }

    readonly property var results: {
        if (!opened)
            return [];
        const taken = new Set((exclude || []).map(id => String(id).toLowerCase()));
        const out = [];
        const all = AppSearch.fuzzyQuery(query);
        if (query.trim().length === 0)
            all.sort((a, b) => a.name.localeCompare(b.name));
        for (let i = 0; i < all.length && out.length < maxResults; i++) {
            const id = appIdOf(all[i]);
            if (taken.has(String(id).toLowerCase()))
                continue;
            out.push({
                appId: id,
                name: all[i].name,
                icon: all[i].icon
            });
        }
        return out;
    }

    onResultsChanged: highlighted = 0

    // The sheet fills the page pane (declare it with `parent: page` and
    // `anchors.fill: parent` so the page's scroll area does not clip it).
    function open() {
        query = "";
        input.text = "";
        highlighted = 0;
        opened = true;
        input.forceActiveFocus();
    }

    function close() {
        if (!opened)
            return;
        opened = false;
        closed();
    }

    // Esc (also after the search field gave up focus) closes just the sheet.
    function dismiss() {
        close();
    }
    onOpenedChanged: SettingsState.setOverlay(root, opened)

    function choose(i) {
        if (i < 0 || i >= results.length)
            return;
        const id = results[i].appId;
        close();
        picked(id);
    }

    function move(delta) {
        if (results.length === 0)
            return;
        highlighted = Math.max(0, Math.min(results.length - 1, highlighted + delta));
        list.positionViewAtIndex(highlighted, ListView.Contain);
    }

    Rectangle {
        anchors.fill: parent
        color: Appearance.colors.scrim
        opacity: root.opened ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: Appearance.animation.normal
                easing.type: Appearance.animationCurves.outCubic
            }
        }
        MouseArea {
            anchors.fill: parent
            enabled: root.opened
            onPressed: root.close()
        }
    }

    Rectangle {
        id: panel
        anchors.centerIn: parent
        width: root.cfg.sheetWidth
        height: list.y + list.height + hint.implicitHeight + root.cfg.rowPaddingY * 2
        radius: root.cfg.cardRadius + root.cfg.focusRingWidth
        color: Appearance.colors.popoverSurface
        border.width: 1
        border.color: Appearance.colors.inputBorder
        opacity: root.opened ? 1 : 0
        scale: root.opened ? 1 : root.cfg.popupScale

        Behavior on opacity {
            NumberAnimation {
                duration: Appearance.animation.normal
                easing.type: Appearance.animationCurves.outCubic
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Appearance.animation.normal
                easing.type: Appearance.animationCurves.outCubic
            }
        }

        // Swallow clicks inside the panel.
        MouseArea {
            anchors.fill: parent
        }

        Text {
            id: heading
            x: root.cfg.rowGap
            y: root.cfg.rowGap
            text: I18n.tr("dock.sheet.title")
            color: Appearance.colors.textPrimary
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.base
            font.weight: Font.DemiBold
        }

        Rectangle {
            id: searchBox
            x: root.cfg.rowGap
            y: heading.y + heading.height + root.cfg.rowPaddingY
            width: parent.width - root.cfg.rowGap * 2
            height: root.cfg.controlHeight + 4
            radius: root.cfg.controlRadius
            color: Appearance.colors.transparent
            border.width: 1
            border.color: input.activeFocus ? Appearance.colors.focusRing : Appearance.colors.inputBorder

            Text {
                id: searchGlyph
                anchors.left: parent.left
                anchors.leftMargin: root.cfg.rowPaddingY + 2
                anchors.verticalCenter: parent.verticalCenter
                text: ""
                color: Appearance.colors.textMuted
                font.family: Appearance.fonts.primary
                font.pixelSize: Appearance.fonts.sizes.sm
            }
            TextInput {
                id: input
                anchors.left: searchGlyph.right
                anchors.leftMargin: root.cfg.rowPaddingY
                anchors.right: parent.right
                anchors.rightMargin: root.cfg.rowPaddingY
                anchors.verticalCenter: parent.verticalCenter
                clip: true
                selectByMouse: true
                color: Appearance.colors.textPrimary
                selectionColor: Appearance.colors.selection
                selectedTextColor: Appearance.colors.textPrimary
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.sizes.md
                onTextChanged: root.query = text

                // Esc must close the sheet, not the settings window.
                Keys.onShortcutOverride: event => {
                    if (event.key === Qt.Key_Escape)
                        event.accepted = true;
                }
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        root.close();
                    } else if (event.key === Qt.Key_Down) {
                        root.move(1);
                    } else if (event.key === Qt.Key_Up) {
                        root.move(-1);
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        root.choose(root.highlighted);
                    } else {
                        return;
                    }
                    event.accepted = true;
                }

                Text {
                    visible: input.text.length === 0
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    text: I18n.tr("dock.sheet.search")
                    color: Appearance.colors.textMuted
                    font: input.font
                }
            }
        }

        ListView {
            id: list
            x: root.cfg.rowGap / 2
            y: searchBox.y + searchBox.height + root.cfg.rowPaddingY
            width: parent.width - root.cfg.rowGap
            height: root.cfg.sheetListHeight
            clip: true
            model: root.results
            boundsBehavior: Flickable.StopAtBounds
            currentIndex: root.highlighted

            delegate: Rectangle {
                id: item
                required property var modelData
                required property int index

                width: list.width
                height: root.cfg.rowMinHeight
                radius: root.cfg.controlRadius
                color: root.highlighted === index ? Appearance.colors.selection : Appearance.colors.transparent

                Image {
                    id: icon
                    anchors.left: parent.left
                    anchors.leftMargin: root.cfg.rowPaddingY
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.cfg.tileSize
                    height: width
                    sourceSize: Qt.size(width, width)
                    asynchronous: true
                    source: item.modelData.icon.startsWith("/") ? "file://" + item.modelData.icon : Quickshell.iconPath(item.modelData.icon, "image-missing")
                }
                Text {
                    anchors.left: icon.right
                    anchors.leftMargin: root.cfg.rowPaddingY + 2
                    anchors.right: parent.right
                    anchors.rightMargin: root.cfg.rowPaddingY
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    text: item.modelData.name
                    color: Appearance.colors.textPrimary
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.sizes.md
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: root.highlighted = item.index
                    onClicked: root.choose(item.index)
                }
            }

            Text {
                visible: root.results.length === 0
                anchors.centerIn: parent
                text: I18n.tr("dock.sheet.empty")
                color: Appearance.colors.textMuted
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.sizes.md
            }
        }

        Text {
            id: hint
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.cfg.rowPaddingY
            text: I18n.tr("dock.sheet.hint")
            color: Appearance.colors.textMuted
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.xs
        }
    }
}
