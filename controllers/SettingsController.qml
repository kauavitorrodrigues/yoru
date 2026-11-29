import Quickshell.Io
import "../modules/settings/state"

IpcHandler {
    target: "settings"

    function open(page: string): void {
        SettingsState.open(page);
    }

    function close(): void {
        SettingsState.close();
    }

    function toggle(): void {
        SettingsState.toggle();
    }
}
