import QtQuick
import "../../common"
import "../helpers/options.js" as Options

// A row of selectable thumbnail cards: [{ value, label }]. `preview` is a
// Component drawn inside each card; it may declare `property var optionValue`
// to know which option it is drawing. Emits picked(value). Left/Right move the
// selection.
YControl {
    id: root

    property var options: []
    property var value
    property Component preview
    property real cardWidth: cfg.heroPreviewWidth // shrink to fit more than three cards
    property real wrapWidth: 0 // > 0: cards wrap onto more rows inside this width
    signal picked(var value)

    readonly property int currentIndex: Options.indexOfValue(options, value)

    ringRadius: cfg.cardRadius
    implicitWidth: wrapWidth > 0 ? wrapWidth : options.length * cardWidth + Math.max(0, options.length - 1) * cfg.rowGap
    implicitHeight: row.implicitHeight

    Flow {
        id: row
        width: root.width
        spacing: root.cfg.rowGap

        Repeater {
            model: root.options

            delegate: Item {
                id: card
                required property int index
                required property var modelData
                readonly property bool active: index === root.currentIndex

                width: root.cardWidth
                height: frame.height + caption.implicitHeight + root.cfg.rowPaddingY

                Rectangle {
                    id: frame
                    width: parent.width
                    height: root.cfg.heroPreviewHeight * root.cardWidth / root.cfg.heroPreviewWidth
                    radius: root.cfg.popupRadius
                    color: Appearance.colors.transparent
                    border.width: card.active ? root.cfg.focusRingWidth : 1
                    border.color: card.active ? Appearance.colors.accent : (area.containsMouse ? Appearance.colors.inputBorder : Appearance.colors.border)

                    Item {
                        id: slot
                        anchors.fill: parent
                        anchors.margins: root.cfg.focusRingWidth
                        clip: true

                        Loader {
                            anchors.fill: parent
                            sourceComponent: root.preview
                            onLoaded: if (item && item.optionValue !== undefined)
                                item.optionValue = card.modelData.value
                        }
                    }
                }

                Text {
                    id: caption
                    anchors.top: frame.bottom
                    anchors.topMargin: root.cfg.rowPaddingY
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: card.modelData.label
                    color: card.active ? Appearance.colors.textPrimary : Appearance.colors.textSecondary
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.sizes.md
                    font.weight: card.active ? Font.Medium : Font.Normal
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: root.mouseFocus()
                    onClicked: root.picked(card.modelData.value)
                }
            }
        }
    }

    Keys.onPressed: event => {
        root._byMouse = false;
        const n = root.options.length;
        if (n > 0 && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) {
            const step = event.key === Qt.Key_Left ? -1 : 1;
            const i = Math.max(0, Math.min(n - 1, (root.currentIndex < 0 ? 0 : root.currentIndex) + step));
            root.picked(root.options[i].value);
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            if (root.currentIndex >= 0)
                root.picked(root.options[root.currentIndex].value);
            event.accepted = true;
        } else {
            event.accepted = false;
        }
    }
}
