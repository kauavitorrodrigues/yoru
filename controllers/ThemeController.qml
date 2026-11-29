import Quickshell
import Quickshell.Io
import "../services"

// IPC for themes: `qs ipc call theme apply <id> | next | list`.
// Referencing ThemeService here keeps it alive (watching the themes folder)
// while the settings window is closed.
Scope {
    id: root

    readonly property bool alive: ThemeService.ready

    IpcHandler {
        target: "theme"

        function apply(id: string): string {
            if (!ThemeService.byId(id))
                return "unknown theme: " + id;
            ThemeService.apply(id);
            return "ok";
        }

        function next(): string {
            return ThemeService.next();
        }

        function list(): string {
            return ThemeService.themes.map(t => t.id + (t.id === ThemeService.activeId ? " *" : "")).join("\n");
        }
    }
}
