import QtQuick
import Quickshell
import Quickshell.Widgets
import "../controls"
import "../../common"
import "../../../services"

// Spotify-flavoured "now playing" card for the Player page (read-only).
Rectangle {
    id: root

    // Spotify brand green: brand data, not a theme token.
    readonly property color spotifyGreen: "#1DB954"
    readonly property string spotifyGlyph: ""

    readonly property var cfg: Appearance.sizing.settings
    readonly property var player: PlayerService.activePlayer
    readonly property bool active: player !== null && player !== undefined
    readonly property bool web: active && PlayerService._isSpotifyWeb(player) && !PlayerService.supportedPlayersIds.includes(String(player.identity).toLowerCase())
    readonly property string art: ImageCache.source(PlayerService.artUrl) || PlayerService.artUrl
    readonly property real artSize: cfg.heroPreviewHeight * 1.3
    readonly property bool hasProgress: active && player.lengthSupported && player.positionSupported && player.length > 0
    property real position: 0
    readonly property real progress: hasProgress ? Math.max(0, Math.min(1, position / player.length)) : 0

    function _syncPosition() {
        if (active && player.positionSupported)
            position = player.position;
        else
            position = 0;
    }

    width: parent ? parent.width : 0
    implicitHeight: artSize + cfg.rowPaddingX * 2
    radius: cfg.cardRadius
    color: Appearance.colors.cardSurface
    border.width: 1
    border.color: Appearance.colors.border

    onPlayerChanged: _syncPosition()
    Component.onCompleted: _syncPosition()

    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: root.visible && root.hasProgress && PlayerService.isPlaying
        onTriggered: root._syncPosition()
    }
    Connections {
        target: PlayerService
        function onTitleChanged() { root._syncPosition(); }
        function onIsPlayingChanged() { root._syncPosition(); }
    }

    // Album art
    ClippingRectangle {
        id: artBox
        x: root.cfg.rowPaddingX
        anchors.verticalCenter: parent.verticalCenter
        width: root.artSize
        height: width
        radius: root.cfg.controlRadius
        color: root.spotifyGreen

        YGlyph {
            anchors.fill: parent
            text: root.spotifyGlyph
            color: Appearance.colors.accentInk
            pixelSize: root.artSize / 2
        }

        Image {
            id: imgA
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            smooth: true
            mipmap: true
            sourceSize: Qt.size(root.artSize * 2, root.artSize * 2)
            cache: false
            asynchronous: true
            source: root.active ? root.art : ""
            visible: status === Image.Ready
        }
        Image {
            id: imgB
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            smooth: true
            mipmap: true
            sourceSize: Qt.size(root.artSize * 2, root.artSize * 2)
            cache: false
            asynchronous: true
            opacity: 0
        }

        Connections {
            target: root
            function onArtChanged() {
                imgB.source = root.active ? root.art : "";
            }
        }
        Connections {
            target: imgB
            function onStatusChanged() {
                if (imgB.status === Image.Ready)
                    fadeAnim.start();
            }
        }
        SequentialAnimation {
            id: fadeAnim
            NumberAnimation {
                target: imgB
                property: "opacity"
                to: 1
                duration: Appearance.animation.medium
                easing.type: Appearance.animationCurves.inOutQuad
            }
            ScriptAction {
                script: {
                    imgA.source = imgB.source;
                    imgB.opacity = 0;
                }
            }
        }
    }

    Column {
        anchors.left: artBox.right
        anchors.leftMargin: root.cfg.rowGap
        anchors.right: parent.right
        anchors.rightMargin: root.cfg.rowPaddingX
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.cfg.rowPaddingY / 2

        // Source line + state chip
        Row {
            spacing: root.cfg.rowPaddingY
            YGlyph {
                anchors.verticalCenter: parent.verticalCenter
                boxSize: Appearance.fonts.sizes.base * 1.4
                text: root.spotifyGlyph
                color: root.spotifyGreen
                pixelSize: Appearance.fonts.sizes.base
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.web ? I18n.tr("player.nowPlaying.sourceWeb") : I18n.tr("player.nowPlaying.source")
                color: Appearance.colors.textSecondary
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.sizes.sm
                font.weight: Font.DemiBold
            }
            Tag {
                visible: root.active
                anchors.verticalCenter: parent.verticalCenter
                filled: PlayerService.isPlaying
                tone: PlayerService.isPlaying ? root.spotifyGreen : Appearance.colors.textMuted
                label: PlayerService.isPlaying ? I18n.tr("player.nowPlaying.playing") : I18n.tr("player.nowPlaying.paused")
            }
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.active ? (PlayerService.title || I18n.tr("player.nowPlaying.unknownTrack")) : I18n.tr("player.nowPlaying.nothing")
            color: Appearance.colors.textPrimary
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.base * 1.25
            font.weight: Font.DemiBold
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            wrapMode: root.active ? Text.NoWrap : Text.WordWrap
            maximumLineCount: 2
            text: root.active ? PlayerService.artist : I18n.tr("player.nowPlaying.hint")
            color: Appearance.colors.textMuted
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.md
        }

        // Progress (read-only)
        Rectangle {
            visible: root.hasProgress
            width: parent.width
            height: root.cfg.sliderTrack
            radius: height / 2
            color: Appearance.colors.border
            Rectangle {
                width: parent.width * root.progress
                height: parent.height
                radius: parent.radius
                color: root.spotifyGreen
                Behavior on width {
                    NumberAnimation {
                        duration: Appearance.animation.playerProgress
                        easing.type: Appearance.animationCurves.linear
                    }
                }
            }
        }

        // Launch Spotify when it isn't running
        Rectangle {
            id: openBtn
            readonly property var entry: DesktopEntries.byId("spotify")
            visible: !root.active && entry !== null && entry !== undefined
            implicitWidth: openText.implicitWidth + root.cfg.rowGap
            width: implicitWidth
            height: root.cfg.controlHeight
            radius: root.cfg.controlRadius
            color: openArea.containsMouse ? Appearance.colors.hoverStrong : Appearance.colors.hoverSoft
            border.width: 1
            border.color: Appearance.colors.inputBorder
            Text {
                id: openText
                anchors.centerIn: parent
                text: I18n.tr("player.nowPlaying.open")
                color: Appearance.colors.textPrimary
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.sizes.md
            }
            MouseArea {
                id: openArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: openBtn.entry.execute()
            }
        }
    }
}
