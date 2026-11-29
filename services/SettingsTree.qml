import QtQuick
import Quickshell.Io

// The settings schema: every key and its factory default. Instantiated twice,
// as the file-backed adapter in Settings and pristine in SettingsDefaults.
JsonAdapter {
    property JsonObject general: JsonObject {
        property string language: "en"
    }

    property JsonObject profile: JsonObject {
        property string name: ""
        property string avatar: "" // local path or https URL
    }

    property JsonObject layout: JsonObject {
        property JsonObject dock: JsonObject {
            property string position: "bottom"
            property list<string> items: ["apps"]
            property list<string> pinnedApps: []
            property bool autoHide: false
            property string preview: "live" // "live" | "static" | "off"
            property int previewMaxWindows: 3
        }
        property JsonObject topbar: JsonObject {
            property list<string> left: ["workspaces"]
            property list<string> center: ["clock"]
            property list<string> right: ["player", "memory", "network", "bluetooth", "volume"]
            property int memoryPollMs: 5000
            property string mode: "bar" // "bar" | "island"
        }
    }

    property JsonObject modules: JsonObject {
        property JsonObject player: JsonObject {
            property string variant: "full"
            property bool visualizer: true
        }
        property JsonObject speech: JsonObject {
            property bool enabled: false
            property string socketPath: ""
        }
        property JsonObject wallpaper: JsonObject {
            property bool enabled: false
            property string directory: ""
            property string cacheDir: ""
            // false = square cards, which avoids the offscreen layers + mask
            // used for rounded corners (cheaper on low-memory machines).
            property bool roundedCards: true
        }
        property JsonObject island: JsonObject {
            property int autoCollapseMs: 2500
            property bool expandOnHover: false // hover also opens it (click always does)
            property bool closeOnLeave: false // close shortly after the cursor leaves
            property bool autoHide: false // hide until the cursor reaches the top-center of the screen
            property string monitor: "" // "" = first screen
            property bool reserveSpace: false // keep windows below the idle pill (ignored with autoHide)
            property list<string> events: ["player", "volume", "network"]
            property bool showTranscript: true // live speech-to-text next to the waveform while dictating
            property bool showWorkspace: true // workspace number badge in the collapsed island
            property bool wallpaperInIsland: false // open the wallpaper picker inside the island instead of the overlay
        }
        property JsonObject workspaces: JsonObject {
            property int defaultCount: 5
            property int maxCount: 10
        }
    }

    // One-switch memory/CPU presets. Every field besides `profile` is an optional
    // override (null = use the profile preset, or the regular setting for "full").
    property JsonObject performance: JsonObject {
        property string profile: "full" // "full" | "balanced" | "lite"
        property var dockPreview: null // "live" | "static" | "off"
        property var dockPreviewMaxWindows: null
        property var screens: null // list: ["all"] | ["primary"] | monitor names (dock only)
        property JsonObject player: JsonObject {
            property var visualizer: null
        }
        property JsonObject wallpaper: JsonObject {
            property var animatedPreview: null
            property var thumbWorkers: null
            property var maxSourcePixels: null
        }
        property JsonObject topbar: JsonObject {
            property var memoryPollMs: null
        }
    }

    // Display tools (night light, see services/NightLightService.qml). Off by default:
    // Yoru touches gammastep only after the user enables it.
    property JsonObject display: JsonObject {
        property JsonObject nightLight: JsonObject {
            property bool enabled: false
            property int temperature: 4500 // Kelvin, 1000..6500
            property string mode: "always" // "always" | "schedule" | "sun"
            property string from: "20:00" // schedule start (HH:MM)
            property string to: "07:00" // schedule end (HH:MM), may be earlier than `from` (overnight)
            property var latitude: null // "sun" mode: degrees, -90..90
            property var longitude: null // "sun" mode: degrees, -180..180
        }
    }

    property JsonObject appearance: JsonObject {
        property string theme: "yoru" // id of the active theme (see services/ThemeService.qml)
        // Global motion controls; Appearance scales every animation.* duration with these.
        property JsonObject motion: JsonObject {
            property real speed: 1.0 // 0.5 (slower) .. 2 (faster)
            property bool reduceMotion: false // every animation becomes instant
        }
        property JsonObject animation: JsonObject {
            property int instant: 80
            property int fast: 120
            property int normal: 200
            property int medium: 300
            property int slow: 800
            property int playerProgress: 900
            property int marqueePause: 1500
        }
        property JsonObject animationCurves: JsonObject {
            property int linear: Easing.Linear
            property int inOutQuad: Easing.InOutQuad
            property int inCubic: Easing.InCubic
            property int outCubic: Easing.OutCubic
        }
        property JsonObject fonts: JsonObject {
            property string primary: "JetBrainsMono Nerd Font"
            property string ui: "Inter" // UI text font (settings window); primary stays for data/numbers
            property JsonObject sizes: JsonObject {
                property int xs: 8
                property int sm: 12
                property int md: 13
                property int base: 14
            }
        }
        property JsonObject colors: JsonObject {
            property string transparent: "transparent"

            property string shellSurface: "#9e141212"
            property string shellSurfaceElevated: "#b8141212"

            property string textPrimary: "#ffffff"
            property string textSecondary: "#c4c4c4"
            property string textMuted: "#a0a0a0"
            property string textDisabled: "#4cffffff"
            property string textOnLight: "#505050"

            property string stateDanger: "#FF8080"

            property string hoverSoft: "#1fffffff"
            property string hoverStrong: "#29ffffff"

            property string indicatorActive: "#e6ffffff"
            property string indicatorInactive: "#73ffffff"

            property string cardPlaceholder: "#14ffffff"
            property string scrim: "#66000000"

            property string accent: "#ededed"
            property string accentInk: "#141212"
            property string selection: "#1affffff"
            property string border: "#14ffffff"
            property string inputBorder: "#26ffffff"
            property string focusRing: "#73ffffff"
            property string modified: "#f3c27a"
            property string windowSurface: "#eb141212"
            property string sidebarSurface: "#09ffffff"
            property string cardSurface: "#0dffffff"
            property string popoverSurface: "#262222" // menus and toasts
            property string previewTop: "#2c3f5a" // mock wallpaper in settings previews
            property string previewBottom: "#1b1726"
            property string notch: "#050505" // mock island in previews
        }
        property JsonObject sizing: JsonObject {
            property JsonObject dock: JsonObject {
                property int panelHeight: 84
                property int bottomMargin: 14
                property int radius: 18
                property JsonObject padding: JsonObject {
                    property int top: 1
                    property int bottom: 4
                    property int left: 14
                    property int right: 14
                }
                property int previewRadius: 14
                property JsonObject icons: JsonObject {
                    property int size: 46
                    property int spacing: 12
                    property int hoverPadding: 5
                    property int hoverRadius: 13
                }
            }
            property JsonObject topbar: JsonObject {
                property int cardRadius: 15
                property int workspaceButtonFocusedSize: 13
                property int workspaceButtonIdleSize: 8
            }
            property JsonObject island: JsonObject {
                property int idleHeight: 34
                property int idleWidth: 120
                property int hiddenHeight: 4
                property int hotspotWidth: 360
                property int radius: 20
                property int padding: 18
                property int maxWidth: 440
                property int openMargin: 10
                property int flare: 12 // concave "wave" where the island meets the top edge
            }
            property JsonObject settings: JsonObject {
                property int width: 960
                property int height: 640
                property int sidebarWidth: 232
                property int radius: 18
                property int sidebarItemHeight: 30
                property int sidebarItemRadius: 8
                property int tileSize: 22
                property int tileRadius: 6
                property int toolbarHeight: 50
                property int contentPadding: 20
                property int groupLabelSize: 11
                property int rowMinHeight: 44
                property int rowPaddingX: 14
                property int rowPaddingY: 8
                property int rowGap: 16
                property int controlHeight: 28
                property int controlRadius: 8
                property int cardRadius: 12
                property int switchWidth: 36
                property int switchHeight: 20
                property int switchThumb: 16
                property int sliderWidth: 150
                property int sliderTrack: 4
                property int sliderThumb: 16
                property int pageMaxWidth: 640
                property int pageGap: 22
                property int heroPreviewWidth: 150
                property int heroPreviewHeight: 74
                property int dotSize: 6
                property int focusRingWidth: 2
                property int menuItemHeight: 28
                property int menuMinWidth: 128
                property int popupRadius: 10
                property int toastBottomMargin: 16
                property real disabledOpacity: 0.5
                property real popupScale: 0.95
                property int shapePreviewHeight: 96
                property int sheetWidth: 380
                property int sheetListHeight: 288
                property int colorAreaHeight: 150 // saturation/value square in the color popover
                property int colorBarHeight: 14 // hue and alpha sliders
                property int colorPopoverWidth: 232
                property int accentSwatch: 24 // accent color circles
                property int fontListHeight: 260
            }
            property JsonObject wallpaper: JsonObject {
                property int overlayWidth: 1000
                property int overlayHeight: 550
                property int overlayRadius: 15
                property int itemWidth: 200
                property int itemHeight: 500
                property int itemRadius: 12
            }
        }
    }
}
