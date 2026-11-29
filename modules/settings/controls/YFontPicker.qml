import QtQuick
import "../../common"

// Font family picker: a button showing the current family in its own face; opens
// a searchable list (each entry drawn in its own font) in a window-level overlay.
// Emits picked(family).
YControl {
    id: root

    property string value
    property string placeholder
    signal picked(string family)

    readonly property Item overlay: Window.window ? Window.window.contentItem : null
    property bool opened: false
    property var families: []
    property int highlighted: -1
    readonly property var filtered: {
        const q = search.text.trim().toLowerCase();
        return q.length === 0 ? families : families.filter(f => f.toLowerCase().includes(q));
    }

    implicitWidth: cfg.sliderWidth + cfg.menuMinWidth
    implicitHeight: cfg.controlHeight

    function open() {
        if (!overlay)
            return;
        families = Qt.fontFamilies();
        search.text = "";
        const p = root.mapToItem(overlay, 0, 0);
        const w = Math.max(root.width, cfg.colorPopoverWidth);
        const h = searchBox.height + cfg.fontListHeight + cfg.rowPaddingY * 3;
        const below = p.y + root.height + 4;
        layer.parent = overlay;
        layer.width = overlay.width;
        layer.height = overlay.height;
        panel.width = w;
        panel.height = h;
        panel.y = below + h > overlay.height ? Math.max(0, p.y - 4 - h) : below;
        panel.x = Math.max(0, Math.min(overlay.width - w, p.x + root.width - w));
        highlighted = Math.max(0, filtered.indexOf(value));
        opened = true;
        search.forceActiveFocus();
        list.positionViewAtIndex(Math.max(0, highlighted), ListView.Center);
    }

    function close() {
        if (!opened)
            return;
        opened = false;
        root.forceActiveFocus();
    }

    function choose(i) {
        if (i < 0 || i >= filtered.length)
            return;
        const f = filtered[i];
        close();
        picked(f);
    }

    Rectangle {
        anchors.fill: parent
        radius: root.cfg.controlRadius
        color: area.containsMouse || root.opened ? Appearance.colors.hoverSoft : Appearance.colors.transparent
        border.width: 1
        border.color: Appearance.colors.inputBorder
    }
    Text {
        anchors.left: parent.left
        anchors.leftMargin: root.cfg.rowPaddingY + 2
        anchors.right: chevron.left
        anchors.rightMargin: root.cfg.rowPaddingY
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        text: root.value
        color: Appearance.colors.textPrimary
        font.family: root.value
        font.pixelSize: Appearance.fonts.sizes.md
    }
    Text {
        id: chevron
        anchors.right: parent.right
        anchors.rightMargin: root.cfg.rowPaddingY
        anchors.verticalCenter: parent.verticalCenter
        text: ""
        color: Appearance.colors.textMuted
        font.family: Appearance.fonts.primary
        font.pixelSize: Appearance.fonts.sizes.xs
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: root.mouseFocus()
        onClicked: root.opened ? root.close() : root.open()
    }

    Keys.onPressed: event => {
        root._byMouse = false;
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Down) {
            root.open();
            event.accepted = true;
        } else {
            event.accepted = false;
        }
    }

    Item {
        id: layer
        visible: root.opened || panel.opacity > 0
        z: 1000

        MouseArea {
            anchors.fill: parent
            onPressed: root.close()
        }

        Rectangle {
            id: panel
            radius: root.cfg.popupRadius
            color: Appearance.colors.popoverSurface
            border.width: 1
            border.color: Appearance.colors.border

            opacity: root.opened ? 1 : 0
            scale: root.opened ? 1 : root.cfg.popupScale
            transformOrigin: Item.Top
            enabled: root.opened
            Behavior on opacity {
                NumberAnimation {
                    duration: Appearance.animation.fast
                    easing.type: Appearance.animationCurves.outCubic
                }
            }
            Behavior on scale {
                NumberAnimation {
                    duration: Appearance.animation.fast
                    easing.type: Appearance.animationCurves.outCubic
                }
            }

            MouseArea {
                anchors.fill: parent
            }

            Rectangle {
                id: searchBox
                x: root.cfg.rowPaddingY
                y: root.cfg.rowPaddingY
                width: parent.width - root.cfg.rowPaddingY * 2
                height: root.cfg.controlHeight
                radius: root.cfg.controlRadius
                color: Appearance.colors.transparent
                border.width: 1
                border.color: Appearance.colors.inputBorder

                TextInput {
                    id: search
                    anchors.fill: parent
                    anchors.margins: root.cfg.rowPaddingY + 2
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    selectByMouse: true
                    color: Appearance.colors.textPrimary
                    selectionColor: Appearance.colors.selection
                    selectedTextColor: Appearance.colors.textPrimary
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.sizes.md
                    onTextChanged: root.highlighted = 0

                    Text {
                        visible: search.text.length === 0
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: root.placeholder
                        color: Appearance.colors.textMuted
                        font: search.font
                    }

                    Keys.onShortcutOverride: event => {
                        if (event.key === Qt.Key_Escape)
                            event.accepted = true;
                    }
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Escape) {
                            root.close();
                        } else if (event.key === Qt.Key_Down) {
                            root.highlighted = Math.min(root.filtered.length - 1, root.highlighted + 1);
                            list.positionViewAtIndex(root.highlighted, ListView.Contain);
                        } else if (event.key === Qt.Key_Up) {
                            root.highlighted = Math.max(0, root.highlighted - 1);
                            list.positionViewAtIndex(root.highlighted, ListView.Contain);
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            root.choose(root.highlighted);
                        } else {
                            return;
                        }
                        event.accepted = true;
                    }
                }
            }

            ListView {
                id: list
                x: root.cfg.rowPaddingY / 2
                y: searchBox.y + searchBox.height + root.cfg.rowPaddingY
                width: parent.width - root.cfg.rowPaddingY
                height: root.cfg.fontListHeight
                clip: true
                model: root.filtered
                boundsBehavior: Flickable.StopAtBounds

                delegate: Rectangle {
                    id: item
                    required property int index
                    required property string modelData
                    width: list.width
                    height: root.cfg.menuItemHeight
                    radius: root.cfg.controlRadius - 2
                    color: root.highlighted === index ? Appearance.colors.selection : Appearance.colors.transparent

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: root.cfg.rowPaddingY
                        anchors.right: check.left
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        text: item.modelData
                        color: Appearance.colors.textPrimary
                        font.family: item.modelData
                        font.pixelSize: Appearance.fonts.sizes.base
                    }
                    Text {
                        id: check
                        visible: item.modelData === root.value
                        anchors.right: parent.right
                        anchors.rightMargin: root.cfg.rowPaddingY
                        anchors.verticalCenter: parent.verticalCenter
                        text: ""
                        color: Appearance.colors.textSecondary
                        font.family: Appearance.fonts.primary
                        font.pixelSize: Appearance.fonts.sizes.sm
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: root.highlighted = item.index
                        onClicked: root.choose(item.index)
                    }
                }
            }
        }
    }
}
