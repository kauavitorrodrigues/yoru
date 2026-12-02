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
import Quickshell.Hyprland
import Quickshell.Io

ShellRoot {
    // Instantiate the image cache at startup so it warms the profile avatar.
    QtObject {
        Component.onCompleted: ImageCache.warm(Settings.profile.avatar)
    }

    LazyLoader {
        active: Settings.layout.topbar.mode !== "island"
        // One bar per monitor.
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
        // One island per monitor, or only modules.island.monitor when it is set.
        component: Scope {
            id: islandScope

            // Falls back to every screen when the configured monitor is not connected.
            readonly property var screens: {
                const name = Settings.modules.island.monitor;
                const match = name === "" ? Quickshell.screens : Quickshell.screens.filter(s => s.name === name);
                return match.length > 0 ? match : Quickshell.screens;
            }

            Variants {
                id: islandVariants
                model: islandScope.screens
                Island {
                    required property var modelData
                    targetScreen: modelData
                }
            }

            // Single handler: acts on the island of the focused monitor, and
            // collapse closes every island so none is left open elsewhere.
            IpcHandler {
                target: "island"

                function focusedIsland() {
                    const all = islandVariants.instances;
                    const name = Hyprland.focusedMonitor?.name;
                    return all.find(i => i.targetScreen?.name === name) ?? all[0];
                }
                function toggle(): void {
                    const i = focusedIsland();
                    if (i)
                        i.open = !i.open;
                }
                function expand(): void {
                    const i = focusedIsland();
                    if (i)
                        i.open = true;
                }
                function collapse(): void {
                    for (const i of islandVariants.instances)
                        i.open = false;
                }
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
