import QtQuick
import "../../common"
import "../state"

// Makes its card a search-result target: registers with SettingsState while it
// exists and draws the pulse ring (focus-ring style) when the page reveals it.
// Put it inside a row, hero or group card; `title` is what the search matches.
Rectangle {
    id: root

    property string title
    readonly property var cfg: Appearance.sizing.settings

    function pulse() {
        pulseAnim.restart();
    }

    anchors.fill: parent
    z: 100
    radius: cfg.controlRadius
    color: Appearance.colors.transparent
    border.width: cfg.focusRingWidth
    border.color: Appearance.colors.focusRing
    opacity: 0
    visible: opacity > 0
    enabled: false

    SequentialAnimation {
        id: pulseAnim
        NumberAnimation {
            target: root
            property: "opacity"
            to: 1
            duration: Appearance.animation.fast
            easing.type: Appearance.animationCurves.outCubic
        }
        PauseAnimation {
            duration: Appearance.animation.hideDelay * 4
        }
        NumberAnimation {
            target: root
            property: "opacity"
            to: 0
            duration: Appearance.animation.slow / 2
            easing.type: Appearance.animationCurves.outCubic
        }
    }

    Component.onCompleted: SettingsState.registerTarget(root)
    Component.onDestruction: SettingsState.unregisterTarget(root)
}
