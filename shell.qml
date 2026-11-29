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
        component: TopBar {}
    }

    LazyLoader {
        active: Settings.layout.topbar.mode === "island"
        component: Island {}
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
