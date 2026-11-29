import QtQuick
import "../../common"
import "../../../services"
import "../scaffold"
import "../controls"

// One setting: title, optional description, and a control slot on the right.
// With a `path`, shows the "changed" dot and a restore button on hover.
Item {
    id: root

    property string title
    property string description
    property string path
    property var extraPaths: [] // more paths this row writes; the dot and restore cover them too
    property bool inset: true
    // Whole-row hover/press background (NavRow and other clickable rows).
    property bool interactive: false
    property bool rowHovered: false
    property bool rowPressed: false
    property real padY: cfg.rowPaddingY
    property real minHeight: cfg.rowMinHeight
    default property alias control: slot.data

    readonly property var cfg: Appearance.sizing.settings
    readonly property bool modified: path.length > 0 && (!Settings.isDefault(path) || extraPaths.some(p => !Settings.isDefault(p)))

    width: parent ? parent.width : 0
    // Tall controls (e.g. wrapped chips) grow the row instead of spilling out of the card.
    implicitHeight: Math.max(minHeight, texts.implicitHeight + padY * 2, slot.height + padY * 2)

    // First / last row of a card: the hover background follows the card's rounded corners.
    readonly property bool isFirst: y <= 0.5
    readonly property bool isLast: !!parent && y + height >= parent.height - 0.5

    Rectangle {
        z: -1
        visible: root.interactive
        anchors.fill: parent
        topLeftRadius: root.isFirst ? root.cfg.cardRadius - 1 : 0
        topRightRadius: topLeftRadius
        bottomLeftRadius: root.isLast ? root.cfg.cardRadius - 1 : 0
        bottomRightRadius: bottomLeftRadius
        color: root.rowPressed ? Appearance.colors.hoverStrong : (root.rowHovered ? Appearance.colors.hoverSoft : Appearance.colors.transparent)
        Behavior on color {
            ColorAnimation {
                duration: Appearance.animation.fast
                easing.type: Appearance.animationCurves.outCubic
            }
        }
    }

    // Hairline between rows (not above the first one).
    Hairline {
        visible: root.y > 0
    }

    HoverHandler {
        id: hover
    }

    RevealMark {
        title: root.title
    }

    Column {
        id: texts
        anchors.left: parent.left
        anchors.leftMargin: root.cfg.rowPaddingX
        anchors.right: slot.left
        anchors.rightMargin: root.cfg.rowGap
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1
        opacity: root.enabled ? 1 : root.cfg.disabledOpacity

        Row {
            spacing: root.cfg.rowPaddingY - 2

            Text {
                text: root.title
                color: Appearance.colors.textPrimary
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.sizes.md
            }
            Rectangle {
                visible: root.modified
                anchors.verticalCenter: parent.verticalCenter
                width: root.cfg.dotSize
                height: width
                radius: width / 2
                color: Appearance.colors.modified
            }
            Item {
                id: restore
                visible: root.modified
                anchors.verticalCenter: parent.verticalCenter
                width: root.cfg.controlHeight - 8
                height: width
                opacity: hover.hovered || restoreArea.containsMouse ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: Appearance.animation.fast
                        easing.type: Appearance.animationCurves.outCubic
                    }
                }
                Text {
                    anchors.centerIn: parent
                    text: ""
                    color: restoreArea.containsMouse ? Appearance.colors.textPrimary : Appearance.colors.textMuted
                    Behavior on color {
                        ColorAnimation {
                            duration: Appearance.animation.fast
                        }
                    }
                    font.family: Appearance.fonts.primary
                    font.pixelSize: Appearance.fonts.sizes.sm
                }
                MouseArea {
                    id: restoreArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Settings.reset(root.path);
                        root.extraPaths.forEach(p => Settings.reset(p));
                    }
                }
            }
        }

        Text {
            visible: root.description.length > 0
            width: parent.width
            wrapMode: Text.WordWrap
            text: root.description
            color: Appearance.colors.textMuted
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.sm
        }
    }

    Item {
        id: slot
        anchors.right: parent.right
        anchors.rightMargin: root.cfg.rowPaddingX
        anchors.verticalCenter: parent.verticalCenter
        width: childrenRect.width
        height: childrenRect.height
    }
}
