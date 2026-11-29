import QtQuick
import Quickshell
import "../../common"

// Vertical list that reorders by dragging the handle on the left, or from the
// keyboard: focus a row, Alt+Up / Alt+Down (or Ctrl) moves it, Delete removes
// it, Up / Down moves the focus.
//
// `items` is an array of objects with a unique `key`. `content` is a Component
// whose root declares `property var modelData` and `property int index`; the
// optional `trailing` Component (same contract) is placed before the remove
// button. The list never writes anything itself: it emits `moved(from, to)`
// and `removeRequested(index)` and the owner updates its model.
Item {
    id: root

    property var items: []
    property Component content
    property Component trailing
    property bool removable: true
    property string emptyText
    readonly property var cfg: Appearance.sizing.settings
    readonly property int rowHeight: cfg.rowMinHeight
    readonly property int count: items.length

    // `items` with a unique internal key (`_rk`): a duplicated key (hand-edited file)
    // gets an occurrence suffix, so unique keys keep their identity across reorders.
    readonly property var _keyed: {
        const seen = {};
        const out = [];
        for (let i = 0; i < items.length; i++) {
            const k = String(items[i].key);
            const n = seen[k] ?? 0;
            seen[k] = n + 1;
            out.push(Object.assign({}, items[i], {
                "_rk": k + "#" + n
            }));
        }
        return out;
    }

    signal moved(int from, int to)
    signal removeRequested(int index)

    // Drag state. dragIndex is -1 when idle; dragY is the dragged row's top.
    property int dragIndex: -1
    property real dragY: 0
    readonly property int dragTarget: dragIndex < 0 ? -1 : Math.max(0, Math.min(count - 1, Math.round(dragY / rowHeight)))

    // Index to refocus once the model has been re-ordered (the delegates
    // survive the reorder thanks to ScriptModel, but index values change).
    property int _pendingFocus: -1

    width: parent ? parent.width : 0
    implicitHeight: count > 0 ? count * rowHeight : rowHeight

    // The slot (row position) an item currently occupies.
    function slotOf(index) {
        if (dragIndex < 0 || index === dragIndex)
            return index;
        if (dragIndex < dragTarget && index > dragIndex && index <= dragTarget)
            return index - 1;
        if (dragIndex > dragTarget && index >= dragTarget && index < dragIndex)
            return index + 1;
        return index;
    }

    function move(from, to) {
        if (to < 0 || to >= count || from === to)
            return;
        _pendingFocus = to;
        moved(from, to);
    }

    function focusRow(index) {
        if (index < 0 || index >= count)
            return;
        const it = rows.itemAt(index);
        if (it)
            it.forceActiveFocus();
    }

    onItemsChanged: if (_pendingFocus >= 0) {
        const i = _pendingFocus;
        _pendingFocus = -1;
        Qt.callLater(() => root.focusRow(i));
    }

    function endDrag(commit) {
        const from = dragIndex;
        const to = dragTarget;
        dragIndex = -1;
        if (commit && from >= 0 && to !== from)
            moved(from, to);
    }

    Text {
        visible: root.count === 0
        anchors.verticalCenter: parent.verticalCenter
        x: root.cfg.rowPaddingX
        text: root.emptyText
        color: Appearance.colors.textMuted
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.sizes.md
    }

    Repeater {
        id: rows

        model: ScriptModel {
            values: root._keyed
            objectProp: "_rk"
        }

        delegate: FocusScope {
            id: row

            required property var modelData
            required property int index
            readonly property bool dragging: root.dragIndex === row.index
            property bool _byMouse: false

            width: root.width
            height: root.rowHeight
            y: dragging ? root.dragY : root.slotOf(row.index) * root.rowHeight
            z: dragging ? 2 : 0
            activeFocusOnTab: true

            Behavior on y {
                enabled: !row.dragging
                NumberAnimation {
                    duration: Appearance.animation.fast
                    easing.type: Appearance.animationCurves.outCubic
                }
            }

            onActiveFocusChanged: if (!activeFocus)
                _byMouse = false

            // Background: hover, drag lift, focus.
            Rectangle {
                anchors.fill: parent
                color: row.dragging ? Appearance.colors.popoverSurface : (hover.hovered ? Appearance.colors.hoverSoft : Appearance.colors.transparent)
                border.width: row.dragging ? 1 : 0
                border.color: Appearance.colors.inputBorder
                radius: row.dragging ? root.cfg.controlRadius : 0
            }
            Rectangle {
                visible: row.activeFocus && !row._byMouse
                anchors.fill: parent
                anchors.margins: root.cfg.focusRingWidth
                radius: root.cfg.controlRadius
                color: Appearance.colors.transparent
                border.width: root.cfg.focusRingWidth
                border.color: Appearance.colors.focusRing
            }
            // Hairline above every row but the first.
            Hairline {
                visible: row.index > 0 && !row.dragging
            }

            HoverHandler {
                id: hover
            }

            Keys.onShortcutOverride: event => {
                if ((event.modifiers & (Qt.AltModifier | Qt.ControlModifier)) && (event.key === Qt.Key_Up || event.key === Qt.Key_Down))
                    event.accepted = true;
            }
            Keys.onPressed: event => {
                row._byMouse = false;
                const reorder = (event.modifiers & (Qt.AltModifier | Qt.ControlModifier)) !== 0;
                if (event.key === Qt.Key_Up) {
                    if (reorder)
                        root.move(row.index, row.index - 1);
                    else
                        root.focusRow(row.index - 1);
                } else if (event.key === Qt.Key_Down) {
                    if (reorder)
                        root.move(row.index, row.index + 1);
                    else
                        root.focusRow(row.index + 1);
                } else if ((event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) && root.removable) {
                    const next = Math.min(row.index, root.count - 2);
                    root._pendingFocus = next;
                    root.removeRequested(row.index);
                } else {
                    event.accepted = false;
                    return;
                }
                event.accepted = true;
            }

            // Drag handle
            Item {
                id: handle
                x: root.cfg.rowPaddingX / 2
                width: root.cfg.tileSize
                height: parent.height

                Text {
                    anchors.centerIn: parent
                    text: "⋮⋮"
                    color: handleArea.containsMouse || row.dragging ? Appearance.colors.textSecondary : Appearance.colors.textDisabled
                    font.family: Appearance.fonts.primary
                    font.pixelSize: Appearance.fonts.sizes.sm
                    font.letterSpacing: -2
                }
                MouseArea {
                    id: handleArea
                    anchors.fill: parent
                    hoverEnabled: true
                    preventStealing: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    onPressed: mouse => {
                        row._byMouse = true;
                        row.forceActiveFocus();
                        root.dragY = row.index * root.rowHeight;
                        root.dragIndex = row.index;
                        grab.y0 = mapToItem(root, mouse.x, mouse.y).y - root.dragY;
                    }
                    onPositionChanged: mouse => {
                        if (!pressed)
                            return;
                        const y = mapToItem(root, mouse.x, mouse.y).y - grab.y0;
                        root.dragY = Math.max(0, Math.min((root.count - 1) * root.rowHeight, y));
                    }
                    onReleased: root.endDrag(true)
                    onCanceled: root.endDrag(false)
                    QtObject {
                        id: grab
                        property real y0: 0
                    }
                }
            }

            // Caller content
            Loader {
                id: contentLoader
                anchors.left: handle.right
                anchors.leftMargin: root.cfg.rowPaddingY / 2
                anchors.right: tail.left
                anchors.rightMargin: root.cfg.rowGap / 2
                anchors.verticalCenter: parent.verticalCenter
                sourceComponent: root.content
            }
            Binding {
                target: contentLoader.item
                property: "modelData"
                value: row.modelData
                when: contentLoader.item !== null
            }
            Binding {
                target: contentLoader.item
                property: "index"
                value: row.index
                when: contentLoader.item !== null
            }

            Row {
                id: tail
                anchors.right: parent.right
                anchors.rightMargin: root.cfg.rowPaddingX
                anchors.verticalCenter: parent.verticalCenter
                spacing: root.cfg.rowPaddingY / 2

                Loader {
                    id: trailingLoader
                    anchors.verticalCenter: parent.verticalCenter
                    sourceComponent: root.trailing
                }
                Binding {
                    target: trailingLoader.item
                    property: "modelData"
                    value: row.modelData
                    when: trailingLoader.item !== null
                }
                Binding {
                    target: trailingLoader.item
                    property: "index"
                    value: row.index
                    when: trailingLoader.item !== null
                }

                Item {
                    visible: root.removable
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.cfg.controlHeight
                    height: root.cfg.controlHeight

                    Rectangle {
                        anchors.fill: parent
                        radius: root.cfg.controlRadius
                        color: removeArea.containsMouse ? Appearance.colors.hoverStrong : Appearance.colors.transparent
                    }
                    Text {
                        anchors.centerIn: parent
                        text: ""
                        color: removeArea.containsMouse ? Appearance.colors.stateDanger : Appearance.colors.textMuted
                        font.family: Appearance.fonts.primary
                        font.pixelSize: Appearance.fonts.sizes.sm
                    }
                    MouseArea {
                        id: removeArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.removeRequested(row.index)
                    }
                }
            }
        }
    }
}
