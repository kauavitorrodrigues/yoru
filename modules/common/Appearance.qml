pragma Singleton
import QtQuick
import Quickshell
import qs.services

Singleton {
    id: root

    property QtObject animation
    property QtObject animationCurves
    property QtObject colors
    property QtObject fonts
    property QtObject sizing

    // Global motion: every animation duration is the base value from
    // appearance.animation.* divided by the speed (>1 = faster), or 0 when
    // reduce motion is on. Durations that are really delays (hover debounce,
    // toast lifetime, marquee pause) are NOT scaled: use hideDelay / toastHold /
    // marqueePause for those so timers never collapse to zero.
    readonly property real motionScale: Settings.appearance.motion.reduceMotion ? 0 : 1 / Math.max(0.25, Settings.appearance.motion.speed)

    animation: QtObject {
        property int instant: Math.round(Settings.appearance.animation.instant * root.motionScale)
        property int fast: Math.round(Settings.appearance.animation.fast * root.motionScale)
        property int normal: Math.round(Settings.appearance.animation.normal * root.motionScale)
        property int medium: Math.round(Settings.appearance.animation.medium * root.motionScale)
        property int slow: Math.round(Settings.appearance.animation.slow * root.motionScale)
        property int playerProgress: Math.round(Settings.appearance.animation.playerProgress * root.motionScale)
        property int marqueePause: Settings.appearance.animation.marqueePause
        // Unscaled delays derived from the base durations.
        property int hideDelay: Settings.appearance.animation.medium
        property int toastHold: Settings.appearance.animation.slow * 5
    }

    animationCurves: QtObject {
        property int linear: Settings.appearance.animationCurves.linear
        property int inOutQuad: Settings.appearance.animationCurves.inOutQuad
        property int inCubic: Settings.appearance.animationCurves.inCubic
        property int outCubic: Settings.appearance.animationCurves.outCubic
    }

    fonts: QtObject {
        property string primary: Settings.appearance.fonts.primary
        property string ui: Settings.appearance.fonts.ui
        property QtObject sizes: QtObject {
            property int xs: Settings.appearance.fonts.sizes.xs
            property int sm: Settings.appearance.fonts.sizes.sm
            property int md: Settings.appearance.fonts.sizes.md
            property int base: Settings.appearance.fonts.sizes.base
        }
    }

    colors: QtObject {
        property color transparent: Settings.appearance.colors.transparent

        property color shellSurface: Settings.appearance.colors.shellSurface
        property color shellSurfaceElevated: Settings.appearance.colors.shellSurfaceElevated

        property color textPrimary: Settings.appearance.colors.textPrimary
        property color textSecondary: Settings.appearance.colors.textSecondary
        property color textMuted: Settings.appearance.colors.textMuted
        property color textDisabled: Settings.appearance.colors.textDisabled
        property color textOnLight: Settings.appearance.colors.textOnLight

        property color stateDanger: Settings.appearance.colors.stateDanger

        property color hoverSoft: Settings.appearance.colors.hoverSoft
        property color hoverStrong: Settings.appearance.colors.hoverStrong

        property color indicatorActive: Settings.appearance.colors.indicatorActive
        property color indicatorInactive: Settings.appearance.colors.indicatorInactive

        property color cardPlaceholder: Settings.appearance.colors.cardPlaceholder
        property color scrim: Settings.appearance.colors.scrim

        property color accent: Settings.appearance.colors.accent
        property color accentInk: Settings.appearance.colors.accentInk
        property color selection: Settings.appearance.colors.selection
        property color border: Settings.appearance.colors.border
        property color inputBorder: Settings.appearance.colors.inputBorder
        property color focusRing: Settings.appearance.colors.focusRing
        property color modified: Settings.appearance.colors.modified
        property color windowSurface: Settings.appearance.colors.windowSurface
        property color sidebarSurface: Settings.appearance.colors.sidebarSurface
        property color cardSurface: Settings.appearance.colors.cardSurface
        property color popoverSurface: Settings.appearance.colors.popoverSurface
        property color previewTop: Settings.appearance.colors.previewTop
        property color previewBottom: Settings.appearance.colors.previewBottom
        property color notch: Settings.appearance.colors.notch
    }

    sizing: QtObject {
        property QtObject dock: QtObject {
            property int panelHeight: Settings.appearance.sizing.dock.panelHeight
            property int bottomMargin: Settings.appearance.sizing.dock.bottomMargin
            property int radius: Settings.appearance.sizing.dock.radius
            property QtObject padding: QtObject {
                property int top: Settings.appearance.sizing.dock.padding.top
                property int bottom: Settings.appearance.sizing.dock.padding.bottom
                property int left: Settings.appearance.sizing.dock.padding.left
                property int right: Settings.appearance.sizing.dock.padding.right
            }
            property int previewRadius: Settings.appearance.sizing.dock.previewRadius
            property QtObject icons: QtObject {
                property int size: Settings.appearance.sizing.dock.icons.size
                property int spacing: Settings.appearance.sizing.dock.icons.spacing
                property int hoverPadding: Settings.appearance.sizing.dock.icons.hoverPadding
                property int hoverRadius: Settings.appearance.sizing.dock.icons.hoverRadius
            }
        }
        property QtObject topbar: QtObject {
            property int cardRadius: Settings.appearance.sizing.topbar.cardRadius
            property int workspaceButtonFocusedSize: Settings.appearance.sizing.topbar.workspaceButtonFocusedSize
            property int workspaceButtonIdleSize: Settings.appearance.sizing.topbar.workspaceButtonIdleSize
        }
        property QtObject island: QtObject {
            property int idleHeight: Settings.appearance.sizing.island.idleHeight
            property int idleWidth: Settings.appearance.sizing.island.idleWidth
            property int hiddenHeight: Settings.appearance.sizing.island.hiddenHeight
            property int hotspotWidth: Settings.appearance.sizing.island.hotspotWidth
            property int radius: Settings.appearance.sizing.island.radius
            property int padding: Settings.appearance.sizing.island.padding
            property int maxWidth: Settings.appearance.sizing.island.maxWidth
            property int openMargin: Settings.appearance.sizing.island.openMargin
            property int flare: Settings.appearance.sizing.island.flare
        }
        property QtObject settings: QtObject {
            property int width: Settings.appearance.sizing.settings.width
            property int height: Settings.appearance.sizing.settings.height
            property int sidebarWidth: Settings.appearance.sizing.settings.sidebarWidth
            property int radius: Settings.appearance.sizing.settings.radius
            property int sidebarItemHeight: Settings.appearance.sizing.settings.sidebarItemHeight
            property int sidebarItemRadius: Settings.appearance.sizing.settings.sidebarItemRadius
            property int tileSize: Settings.appearance.sizing.settings.tileSize
            property int tileRadius: Settings.appearance.sizing.settings.tileRadius
            property int toolbarHeight: Settings.appearance.sizing.settings.toolbarHeight
            property int contentPadding: Settings.appearance.sizing.settings.contentPadding
            property int groupLabelSize: Settings.appearance.sizing.settings.groupLabelSize
            property int rowMinHeight: Settings.appearance.sizing.settings.rowMinHeight
            property int rowPaddingX: Settings.appearance.sizing.settings.rowPaddingX
            property int rowPaddingY: Settings.appearance.sizing.settings.rowPaddingY
            property int rowGap: Settings.appearance.sizing.settings.rowGap
            property int controlHeight: Settings.appearance.sizing.settings.controlHeight
            property int controlRadius: Settings.appearance.sizing.settings.controlRadius
            property int cardRadius: Settings.appearance.sizing.settings.cardRadius
            property int switchWidth: Settings.appearance.sizing.settings.switchWidth
            property int switchHeight: Settings.appearance.sizing.settings.switchHeight
            property int switchThumb: Settings.appearance.sizing.settings.switchThumb
            property int sliderWidth: Settings.appearance.sizing.settings.sliderWidth
            property int sliderTrack: Settings.appearance.sizing.settings.sliderTrack
            property int sliderThumb: Settings.appearance.sizing.settings.sliderThumb
            property int pageMaxWidth: Settings.appearance.sizing.settings.pageMaxWidth
            property int pageGap: Settings.appearance.sizing.settings.pageGap
            property int heroPreviewWidth: Settings.appearance.sizing.settings.heroPreviewWidth
            property int heroPreviewHeight: Settings.appearance.sizing.settings.heroPreviewHeight
            property int dotSize: Settings.appearance.sizing.settings.dotSize
            property int focusRingWidth: Settings.appearance.sizing.settings.focusRingWidth
            property int menuItemHeight: Settings.appearance.sizing.settings.menuItemHeight
            property int menuMinWidth: Settings.appearance.sizing.settings.menuMinWidth
            property int popupRadius: Settings.appearance.sizing.settings.popupRadius
            property int toastBottomMargin: Settings.appearance.sizing.settings.toastBottomMargin
            property real disabledOpacity: Settings.appearance.sizing.settings.disabledOpacity
            property real popupScale: Settings.appearance.sizing.settings.popupScale
            property int shapePreviewHeight: Settings.appearance.sizing.settings.shapePreviewHeight
            property int sheetWidth: Settings.appearance.sizing.settings.sheetWidth
            property int sheetListHeight: Settings.appearance.sizing.settings.sheetListHeight
            property int colorAreaHeight: Settings.appearance.sizing.settings.colorAreaHeight
            property int colorBarHeight: Settings.appearance.sizing.settings.colorBarHeight
            property int colorPopoverWidth: Settings.appearance.sizing.settings.colorPopoverWidth
            property int accentSwatch: Settings.appearance.sizing.settings.accentSwatch
            property int fontListHeight: Settings.appearance.sizing.settings.fontListHeight
        }
        property QtObject wallpaper: QtObject {
            property int overlayWidth: Settings.appearance.sizing.wallpaper.overlayWidth
            property int overlayHeight: Settings.appearance.sizing.wallpaper.overlayHeight
            property int overlayRadius: Settings.appearance.sizing.wallpaper.overlayRadius
            property int itemWidth: Settings.appearance.sizing.wallpaper.itemWidth
            property int itemHeight: Settings.appearance.sizing.wallpaper.itemHeight
            property int itemRadius: Settings.appearance.sizing.wallpaper.itemRadius
        }
    }
}
