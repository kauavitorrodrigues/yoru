import QtQuick
import "../../common"
import "../helpers/options.js" as Options

// Popup list rendered in a window-level overlay so cards and scroll areas never
// clip it. options: [{ value, label }]. `current` shows a check mark.
// Usage: menu.openAt(anchorItem); emits chosen(value).
Item {
    id: root

    property var options: []
    property var current
    property bool showChecks: true
    property int minWidth: 0
    property bool opened: false
    property int highlighted: -1
    signal chosen(var value)
    signal closed

    readonly property var cfg: Appearance.sizing.settings
    readonly property Item overlay: Window.window ? Window.window.contentItem : null

    // Stays visible while the close fade runs.
    visible: opened || panel.opacity > 0
    z: 1000

    function openAt(anchor) {
        if (!overlay || options.length === 0)
            return;
        const home = parent;
        root.parent = overlay;
        root.x = 0;
        root.y = 0;
        root.width = overlay.width;
        root.height = overlay.height;
        const p = anchor.mapToItem(overlay, 0, 0);
        panel.height = list.implicitHeight + cfg.rowPaddingY;
        panel.width = Math.max(anchor.width, root.minWidth, _labelWidth + cfg.menuItemHeight + cfg.rowPaddingY * 3);
        const h = panel.height;
        const below = p.y + anchor.height + 4;
        panel.y = below + h > overlay.height ? Math.max(0, p.y - 4 - h) : below;
        panel.x = Math.max(0, Math.min(overlay.width - panel.width, p.x + anchor.width - panel.width));
        highlighted = Math.max(0, Options.indexOfValue(options, current));
        opened = true;
        panel.forceActiveFocus();
    }

    function close() {
        if (!opened)
            return;
        opened = false;
        closed();
    }

    function choose(i) {
        if (i < 0 || i >= options.length)
            return;
        const v = options[i].value;
        close();
        chosen(v);
    }

    // Click outside closes.
    MouseArea {
        anchors.fill: parent
        enabled: root.opened
        onPressed: root.close()
    }

    Rectangle {
        id: panel

        height: list.implicitHeight + root.cfg.rowPaddingY
        radius: root.cfg.popupRadius
        color: Appearance.colors.popoverSurface
        border.width: 1
        border.color: Appearance.colors.border
        focus: true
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

        // Soft shadow
        Rectangle {
            z: -1
            anchors.fill: parent
            anchors.topMargin: root.cfg.rowPaddingY
            anchors.margins: -1
            radius: parent.radius
            color: Appearance.colors.scrim
        }

        // Esc must close the menu, not the settings window.
        Keys.onShortcutOverride: event => {
            if (event.key === Qt.Key_Escape)
                event.accepted = true;
        }
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                root.close();
            } else if (event.key === Qt.Key_Down) {
                root.highlighted = Math.min(root.options.length - 1, root.highlighted + 1);
            } else if (event.key === Qt.Key_Up) {
                root.highlighted = Math.max(0, root.highlighted - 1);
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                root.choose(root.highlighted);
            } else {
                return;
            }
            event.accepted = true;
        }

        Column {
            id: list
            x: root.cfg.rowPaddingY / 2
            y: root.cfg.rowPaddingY / 2
            width: panel.width - root.cfg.rowPaddingY

            Repeater {
                model: root.options

                delegate: Rectangle {
                    id: item
                    required property int index
                    required property var modelData
                    readonly property bool isCurrent: modelData.value === root.current

                    width: list.width
                    height: root.cfg.menuItemHeight
                    radius: root.cfg.controlRadius - 2
                    color: root.highlighted === index ? Appearance.colors.selection : Appearance.colors.transparent
                    Behavior on color {
                        ColorAnimation {
                            duration: Appearance.animation.instant
                        }
                    }

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: root.cfg.rowPaddingY
                        anchors.verticalCenter: parent.verticalCenter
                        text: item.modelData.label
                        onImplicitWidthChanged: root._labelWidth = Math.max(root._labelWidth, implicitWidth)
                        Component.onCompleted: root._labelWidth = Math.max(root._labelWidth, implicitWidth)
                        color: Appearance.colors.textPrimary
                        font.family: Appearance.fonts.ui
                        font.pixelSize: Appearance.fonts.sizes.md
                    }
                    Text {
                        visible: root.showChecks && item.isCurrent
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

    // Widest label reported by the delegates (see the label Text below).
    property real _labelWidth: 0
    onOptionsChanged: _labelWidth = 0
}
