import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../services"

// Always-alive owner of the display tools, and their IPC for Hyprland binds:
//   qs ipc call display nightlight on|off|toggle
//   qs ipc call display brightness +5 | -5 | 40     (focused monitor, percent)
Scope {
    id: root

    // Referencing the service instantiates it; it stays idle unless night light is enabled.
    readonly property string nightLightStatus: NightLightService.status

    IpcHandler {
        target: "display"

        function nightlight(state: string): string {
            const s = state.trim().toLowerCase();
            let on;
            if (s === "on")
                on = true;
            else if (s === "off")
                on = false;
            else if (s === "toggle")
                on = !NightLightService.enabled;
            else
                return "usage: nightlight on|off|toggle";
            Settings.set("display.nightLight.enabled", on);
            return on ? "on" : "off";
        }

        function brightness(value: string): string {
            const m = Hyprland.focusedMonitor;
            if (!m)
                return "no focused monitor";
            if (BrightnessService.devices.length === 0 && BrightnessService.ddcState === "unknown") {
                BrightnessService.refresh();
                return "detecting displays, try again in a few seconds";
            }
            return BrightnessService.adjust(m.name, value);
        }
    }
}
