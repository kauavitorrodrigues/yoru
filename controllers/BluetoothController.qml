import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth

// IPC for Bluetooth, meant for Hyprland binds:
//   qs ipc call bluetooth power on|off|toggle
//   qs ipc call bluetooth connect <name-or-address>
//   qs ipc call bluetooth disconnect <name-or-address>
//   qs ipc call bluetooth list
Scope {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property string missing: "no Bluetooth adapter: the bluetooth service (BlueZ) is not running or no adapter was found"

    function devices() {
        return adapter && adapter.devices ? adapter.devices.values : [];
    }

    // Exact address or name first, then a unique name substring.
    function find(query) {
        const q = (query || "").trim().toLowerCase();
        if (q.length === 0)
            return null;
        const all = devices();
        const exact = all.filter(d => (d.address || "").toLowerCase() === q || (d.name || "").toLowerCase() === q);
        if (exact.length > 0)
            return exact[0];
        const part = all.filter(d => (d.name || "").toLowerCase().indexOf(q) >= 0);
        return part.length === 1 ? part[0] : null;
    }

    IpcHandler {
        target: "bluetooth"

        function power(state: string): string {
            if (!root.adapter)
                return root.missing;
            if (root.adapter.state === BluetoothAdapterState.Blocked)
                return "adapter is blocked (try: rfkill unblock bluetooth)";
            const s = state.trim().toLowerCase();
            let on;
            if (s === "on")
                on = true;
            else if (s === "off")
                on = false;
            else if (s === "toggle")
                on = !root.adapter.enabled;
            else
                return "usage: power on|off|toggle";
            root.adapter.enabled = on;
            return on ? "on" : "off";
        }

        function connect(device: string): string {
            if (!root.adapter)
                return root.missing;
            const d = root.find(device);
            if (!d)
                return "device not found: " + device;
            if (!root.adapter.enabled)
                return "Bluetooth is off";
            d.connect();
            return "connecting: " + d.name;
        }

        function disconnect(device: string): string {
            if (!root.adapter)
                return root.missing;
            const d = root.find(device);
            if (!d)
                return "device not found: " + device;
            d.disconnect();
            return "disconnecting: " + d.name;
        }

        function list(): string {
            if (!root.adapter)
                return root.missing;
            const all = root.devices().filter(d => d.paired || d.bonded || d.connected);
            if (all.length === 0)
                return "no paired devices";
            return all.map(d => d.name + "\t" + d.address + "\t" + (d.connected ? "connected" : "disconnected") + "\t" + (d.paired || d.bonded ? "paired" : "unpaired")).join("\n");
        }
    }
}
