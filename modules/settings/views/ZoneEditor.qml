import QtQuick
import Quickshell.Widgets
import "../../common"
import "../../../services"
import "../controls"

// Edits layout.topbar.left / center / right: one reorder list per zone, a
// "Move to" menu per widget and an "Add widget" menu for widgets not placed
// anywhere. A widget lives in at most one zone.
Column {
    id: root

    readonly property var cfg: Appearance.sizing.settings
    readonly property var zones: ["left", "center", "right"]
    readonly property var known: ["workspaces", "clock", "player", "memory", "network", "volume", "battery", "bluetooth"]
    readonly property var glyphs: ({
        workspaces: "",
        clock: "",
        player: "",
        memory: "",
        network: "",
        volume: "",
        battery: "",
        bluetooth: ""
    })

    width: parent ? parent.width : 0
    spacing: cfg.pageGap

    function zoneList(zone) {
        const src = Settings.get("layout.topbar." + zone) ?? [];
        const out = [];
        for (let i = 0; i < src.length; i++)
            out.push(src[i]);
        return out;
    }

    function zoneItems(zone) {
        return zoneList(zone).map(n => ({
            key: n
        }));
    }

    function usedNames() {
        let out = [];
        for (const z of zones)
            out = out.concat(zoneList(z));
        return out;
    }

    function availableOptions() {
        const used = usedNames();
        const usedLow = used.map(n => String(n).toLowerCase());
        return known.filter(n => !usedLow.includes(n.toLowerCase())).map(n => ({
            value: n,
            label: label(n)
        }));
    }

    function label(name) {
        return known.includes(name) ? I18n.tr("topbar.widget." + name) : name;
    }

    function write(zone, list) {
        Settings.set("layout.topbar." + zone, list);
    }

    function reorder(zone, from, to) {
        const l = zoneList(zone);
        const [it] = l.splice(from, 1);
        l.splice(to, 0, it);
        write(zone, l);
    }

    function removeAt(zone, index) {
        const l = zoneList(zone);
        l.splice(index, 1);
        write(zone, l);
    }

    function moveToZone(from, name, to) {
        if (from === to)
            return;
        write(from, zoneList(from).filter(n => n !== name));
        write(to, zoneList(to).concat([name]));
    }

    function addTo(zone, name) {
        const low = String(name).toLowerCase();
        if (usedNames().some(n => String(n).toLowerCase() === low))
            return;
        write(zone, zoneList(zone).concat([name]));
    }

    Repeater {
        model: root.zones

        delegate: Column {
            id: group
            required property string modelData
            readonly property string zone: modelData
            readonly property var addOptions: root.availableOptions()

            width: root.width
            spacing: root.cfg.rowPaddingY

            // Zone label on the left, "Add widget" on the right.
            Item {
                width: parent.width
                height: root.cfg.controlHeight

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: root.cfg.rowPaddingY / 2
                    anchors.verticalCenter: parent.verticalCenter
                    text: I18n.tr("topbar.zone." + group.zone)
                    color: Appearance.colors.textPrimary
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.sizes.md
                    font.weight: Font.DemiBold
                }

                YButton {
                    id: addButton
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    variant: "ghost"
                    glyph: ""
                    text: I18n.tr("topbar.addWidget")
                    enabled: group.addOptions.length > 0
                    opacity: enabled ? 1 : root.cfg.disabledOpacity
                    onClicked: addMenu.opened ? addMenu.close() : addMenu.openAt(addButton)

                    // Own focus scope: the menu's panel must not steal the button's focus.
                    FocusScope {
                        width: 0
                        height: 0
                        YMenu {
                            id: addMenu
                            showChecks: false
                            options: group.addOptions
                            onChosen: name => root.addTo(group.zone, name)
                            onClosed: addButton.forceActiveFocus()
                        }
                    }
                }
            }

            // Card: only the widgets of this zone. Clipped so row hover follows the rounded corners.
            ClippingRectangle {
                width: parent.width
                height: zoneList.implicitHeight + 2
                radius: root.cfg.cardRadius
                color: Appearance.colors.cardSurface
                border.width: 1
                border.color: Appearance.colors.border

                YReorderList {
                    id: zoneList
                    y: 1
                        items: root.zoneItems(group.zone)
                        emptyText: I18n.tr("topbar.zone.empty")
                        onMoved: (from, to) => root.reorder(group.zone, from, to)
                        onRemoveRequested: index => root.removeAt(group.zone, index)

                        content: Component {
                            Row {
                                id: chip
                                property var modelData
                                property int index
                                spacing: root.cfg.rowPaddingY + 2

                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: root.cfg.tileSize
                                    height: width
                                    radius: root.cfg.tileRadius
                                    color: Appearance.colors.hoverSoft

                                    YGlyph {
                                        anchors.fill: parent
                                        text: root.glyphs[chip.modelData?.key] ?? ""
                                        color: Appearance.colors.textSecondary
                                        pixelSize: Appearance.fonts.sizes.sm
                                    }
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: root.label(chip.modelData?.key ?? "")
                                    color: Appearance.colors.textPrimary
                                    font.family: Appearance.fonts.ui
                                    font.pixelSize: Appearance.fonts.sizes.md
                                }
                            }
                        }

                        trailing: Component {
                            Item {
                                id: mover
                                property var modelData
                                property int index

                                width: root.cfg.controlHeight
                                height: root.cfg.controlHeight
                                activeFocusOnTab: true

                                Keys.onPressed: event => {
                                    if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                        moveMenu.openAt(mover);
                                        event.accepted = true;
                                    }
                                }
                                Rectangle {
                                    visible: mover.activeFocus
                                    anchors.fill: parent
                                    radius: root.cfg.controlRadius
                                    color: Appearance.colors.transparent
                                    border.width: root.cfg.focusRingWidth
                                    border.color: Appearance.colors.focusRing
                                }
                                Rectangle {
                                    anchors.fill: parent
                                    radius: root.cfg.controlRadius
                                    color: moveArea.containsMouse || moveMenu.opened ? Appearance.colors.hoverStrong : Appearance.colors.transparent
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: ""
                                    color: moveArea.containsMouse ? Appearance.colors.textPrimary : Appearance.colors.textMuted
                                    font.family: Appearance.fonts.primary
                                    font.pixelSize: Appearance.fonts.sizes.sm
                                }
                                MouseArea {
                                    id: moveArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: moveMenu.opened ? moveMenu.close() : moveMenu.openAt(mover)
                                }
                                FocusScope {
                                    width: 0
                                    height: 0
                                    YMenu {
                                        id: moveMenu
                                        showChecks: false
                                        minWidth: root.cfg.menuMinWidth
                                        options: root.zones.filter(z => z !== group.zone).map(z => ({
                                            value: z,
                                            label: I18n.tr("topbar.moveTo." + z)
                                        }))
                                        onChosen: z => root.moveToZone(group.zone, mover.modelData.key, z)
                                        onClosed: mover.forceActiveFocus()
                                    }
                                }
                            }
                        }
                }
            }
        }
    }
}
