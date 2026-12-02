import ".."
import QtQuick
import qs.services

TopBarWidget {
    id: root

    // State comes from the shared service (the bar exists once per monitor).
    readonly property real usedGb: SystemStatusService.usedGb
    readonly property real totalGb: SystemStatusService.totalGb

    icon: ""
    label: usedGb.toFixed(1) + " GB"
}
