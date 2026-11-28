import "../common"
import "../wallpaper"
import "../wallpaper/state"
import qs.services
import QtQuick
import Quickshell

// Wallpaper picker rendered inside the island: a row of small previews, keyboard
// driven (left/right to move, Enter to apply, Esc to close). Reuses the
// overlay's scan/thumbnail/apply pipeline (WallpaperModel).
Item {
    id: root

    readonly property int cardWidth: 168
    readonly property int cardHeight: 96
    readonly property int cardGap: 12

    implicitWidth: 540
    implicitHeight: header.height + 10 + cardHeight + 6

    readonly property string resolvedDirectory: Settings.modules.wallpaper.directory !== "" ? Settings.modules.wallpaper.directory : (Quickshell.env("HOME") + "/Pictures/Wallpapers")
    readonly property string resolvedCacheDir: Settings.modules.wallpaper.cacheDir !== "" ? Settings.modules.wallpaper.cacheDir : ((Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/yoru/wallpaper-thumbnails")

    WallpaperModel {
        id: model
        directory: root.resolvedDirectory
        cacheDir: root.resolvedCacheDir
        onWallpaperApplied: WallpaperState.visible = false
        onReadyForSelection: index => {
            if (index >= 0)
                list.selectInitial(index);
        }
    }

    Component.onCompleted: {
        model.startScan();
        list.forceActiveFocus();
    }

    Row {
        id: header

        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            leftMargin: 4
            rightMargin: 4
        }
        height: 22

        Text {
            width: parent.width - counter.width
            anchors.verticalCenter: parent.verticalCenter
            text: "Wallpapers"
            font.family: Appearance.fonts.primary
            font.pixelSize: Appearance.fonts.sizes.sm
            color: Appearance.colors.textMuted
        }

        Text {
            id: counter

            anchors.verticalCenter: parent.verticalCenter
            visible: list.count > 0
            text: (list.currentIndex + 1) + "/" + list.count
            font.family: Appearance.fonts.primary
            font.pixelSize: Appearance.fonts.sizes.sm
            color: Appearance.colors.textMuted
        }
    }

    Text {
        anchors.centerIn: parent
        visible: list.count === 0
        text: "No wallpapers found"
        font.family: Appearance.fonts.primary
        font.pixelSize: Appearance.fonts.sizes.base
        color: Appearance.colors.textMuted
    }

    ListView {
        id: list

        function selectInitial(index) {
            currentIndex = index;
            positionViewAtIndex(index, ListView.Center);
        }

        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        height: root.cardHeight + 6
        orientation: ListView.Horizontal
        model: model.wallpapers
        spacing: root.cardGap
        clip: true
        focus: true
        cacheBuffer: root.cardWidth * 4

        preferredHighlightBegin: Math.floor((width - root.cardWidth) / 2)
        preferredHighlightEnd: Math.floor((width + root.cardWidth) / 2)
        highlightRangeMode: ListView.StrictlyEnforceRange
        highlightMoveDuration: 220
        highlightMoveVelocity: -1

        Keys.onEscapePressed: WallpaperState.visible = false
        Keys.onRightPressed: if (count > 0)
            currentIndex = Math.min(count - 1, currentIndex + 1)
        Keys.onLeftPressed: if (count > 0)
            currentIndex = Math.max(0, currentIndex - 1)
        Keys.onTabPressed: if (count > 0)
            currentIndex = (currentIndex + 1) % count
        Keys.onBacktabPressed: if (count > 0)
            currentIndex = (currentIndex - 1 + count) % count
        Keys.onReturnPressed: model.applyWallpaper(currentIndex)
        Keys.onEnterPressed: model.applyWallpaper(currentIndex)

        delegate: Item {
            id: card

            required property int index
            required property string thumbnailPath
            required property string fileName

            readonly property bool current: ListView.isCurrentItem

            width: root.cardWidth
            height: root.cardHeight
            y: 3
            opacity: current ? 1.0 : 0.6
            scale: current ? 1.0 : 0.94

            Behavior on opacity {
                NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
            }
            Behavior on scale {
                NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
            }

            Rectangle {
                id: frame

                anchors.fill: parent
                radius: 12
                color: Appearance.colors.cardPlaceholder
                clip: true

                Image {
                    anchors.fill: parent
                    source: card.thumbnailPath || ""
                    sourceSize: Qt.size(root.cardWidth * 2, root.cardHeight * 2)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    opacity: status === Image.Ready ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation { duration: 180 }
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: 12
                color: "transparent"
                border.width: 2
                border.color: card.current ? Appearance.colors.textPrimary : "transparent"

                Behavior on border.color {
                    ColorAnimation { duration: 160 }
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    if (card.current)
                        model.applyWallpaper(card.index);
                    else
                        list.currentIndex = card.index;
                }
            }
        }
    }
}
