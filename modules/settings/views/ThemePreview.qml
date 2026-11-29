import QtQuick
import Quickshell.Widgets
import "../../common"
import "../../../services"
import "../controls"

// Miniature of a theme: its wallpaper (or the preview gradient) behind a small
// window drawn with the theme's colors. Give it a `theme` entry from
// ThemeService.themes, or an `optionValue` (a theme id, as the thumbnail picker
// sets it). The id "__new__" draws a "+" placeholder.
ClippingRectangle {
    id: root

    property var theme: null
    property string optionValue: ""
    property bool showWindow: true
    readonly property var cfg: Appearance.sizing.settings
    readonly property var t: theme ?? ThemeService.byId(optionValue)
    readonly property var c: t ? t.colors : ({})
    readonly property bool isNew: optionValue === "__new__"
    readonly property string wallpaper: t ? t.wallpaper : ""

    radius: cfg.popupRadius - cfg.focusRingWidth
    color: Appearance.colors.transparent

    Rectangle {
        anchors.fill: parent
        visible: !root.isNew
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Appearance.colors.previewTop
            }
            GradientStop {
                position: 1
                color: Appearance.colors.previewBottom
            }
        }
    }

    Image {
        anchors.fill: parent
        visible: root.wallpaper.length > 0 && status === Image.Ready
        source: root.wallpaper.length > 0 ? ImageCache.localUrl(root.wallpaper) : ""
        sourceSize.width: Math.max(root.cfg.heroPreviewWidth, Math.ceil(root.width * 2))
        sourceSize.height: Math.max(root.cfg.heroPreviewHeight, Math.ceil(root.height * 2))
        smooth: true
        mipmap: true
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
    }

    // Mini window: sidebar + two cards
    Rectangle {
        visible: root.showWindow && !root.isNew && root.t !== null
        anchors.fill: parent
        anchors.margins: root.cfg.rowPaddingY
        radius: root.cfg.tileRadius
        color: root.c.windowSurface ?? Appearance.colors.transparent

        Rectangle {
            width: parent.width / 4
            height: parent.height
            radius: root.cfg.tileRadius
            color: root.c.sidebarSurface ?? Appearance.colors.transparent
        }
        Column {
            x: parent.width / 4 + root.cfg.rowPaddingY
            y: root.cfg.rowPaddingY
            width: parent.width * 3 / 4 - root.cfg.rowPaddingY * 2
            spacing: root.cfg.dotSize
            Rectangle {
                width: parent.width
                height: root.cfg.controlHeight / 2
                radius: root.cfg.dotSize
                color: root.c.cardSurface ?? Appearance.colors.transparent
                Rectangle {
                    x: root.cfg.dotSize
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.cfg.dotSize * 2
                    height: root.cfg.dotSize
                    radius: height / 2
                    color: root.c.accent ?? Appearance.colors.accent
                }
            }
            Rectangle {
                width: parent.width
                height: root.cfg.controlHeight / 2
                radius: root.cfg.dotSize
                color: root.c.shellSurfaceElevated ?? Appearance.colors.transparent
            }
        }
    }

    YGlyph {
        visible: root.isNew
        anchors.fill: parent
        text: ""
        color: Appearance.colors.textMuted
        pixelSize: Appearance.fonts.sizes.base * 2
    }
}
