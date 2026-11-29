import QtQuick
import "modules/topbar"
import "modules/island"
import "modules/dock"
import "modules/wallpaper"
import "modules/wallpaper/state"
import "modules/settings"
import "modules/settings/state"
import "controllers"
import "services"
import Quickshell

ShellRoot {
    // Instantiate the image cache at startup so it warms the profile avatar.
    QtObject {
        Component.onCompleted: ImageCache.warm(Settings.profile.avatar)
    }

    LazyLoader {
        active: Settings.layout.topbar.mode !== "island"
        // albq: one bar per monitor (upstream draws a single bar on the default screen).
        component: Variants {
            model: Quickshell.screens
            TopBar {
                required property var modelData
                screen: modelData
            }
        }
    }

    LazyLoader {
        active: Settings.layout.topbar.mode === "island"
        // albq: one island per monitor, or only modules.island.monitor when it is set.
        component: Variants {
            model: Settings.modules.island.monitor === "" ? Quickshell.screens : Quickshell.screens.filter(s => s.name === Settings.modules.island.monitor)
            Island {
                required property var modelData
                targetScreen: modelData
            }
        }
    }

    Dock {}

    LazyLoader {
        active: Settings.modules.speech.enabled
        component: SpeechController {}
    }

    // Only instantiated while the picker is open (plus its fade-out), so the
    // window, model and carousel are freed when it is closed.
    LazyLoader {
        active: Settings.modules.wallpaper.enabled && WallpaperState.loaded && !(Settings.layout.topbar.mode === "island" && Settings.modules.island.wallpaperInIsland)
        component: WallpaperOverlay {}
    }

    WallpaperSync {}

    LazyLoader {
        active: Settings.modules.wallpaper.enabled
        component: WallpaperController {}
    }

    SettingsController {}

    ThemeController {}

    BluetoothController {}

    DisplayController {}

    LazyLoader {
        active: SettingsState.loaded
        component: SettingsWindow {}
    }
}
