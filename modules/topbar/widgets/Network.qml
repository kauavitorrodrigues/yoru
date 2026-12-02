import ".."
import QtQuick
import qs.services
import "../../common"

TopBarWidget {
    id: root

    // State comes from the shared service (the bar exists once per monitor).
    readonly property bool connected: SystemStatusService.connected

    icon: "󰈀"
    iconColor: connected ? Appearance.colors.textPrimary : Appearance.colors.stateDanger
    label: connected ? "Connected" : "Not connected"
}
