import QtQuick
import "../../common"

// Flickable with macOS-style scrolling.
//
// Why: the stock Flickable turns wheel / touchpad events into a velocity and
// coasts with inertia. While it coasts, `moving` is true and the next mouse
// press is spent stopping the flick instead of reaching the control under the
// cursor, so clicks right after scrolling were swallowed. Here the wheel moves
// contentY with a short eased animation instead (never `flicking`), so presses
// always reach the controls. Touch drags still flick.
//
// Also draws a slim scroll bar that fades in while scrolling.
Flickable {
    id: root

    readonly property var cfg: Appearance.sizing.settings
    // Pixels per wheel notch (120 angle units).
    property real wheelStep: cfg.rowMinHeight * 1.5

    property real _target: 0
    readonly property real maxY: Math.max(0, contentHeight - height)

    boundsBehavior: Flickable.StopAtBounds
    pressDelay: 0
    clip: true
    // Keep the scroll bar visible a moment after any movement.
    property bool scrolling: false
    // Lists that scroll without a visible bar (the sidebar) turn this off.
    property bool showScrollBar: true

    // Animated scroll (keyboard focus, search results).
    function animateTo(y) {
        _target = Math.max(0, Math.min(maxY, y));
        _go();
    }

    function _go() {
        anim.stop();
        anim.to = _target;
        anim.start();
    }

    function _wheel(delta) {
        if (!anim.running)
            _target = contentY;
        _target = Math.max(0, Math.min(maxY, _target - delta));
        _go();
    }

    NumberAnimation {
        id: anim
        target: root
        property: "contentY"
        duration: Appearance.animation.normal
        easing.type: Appearance.animationCurves.outCubic
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            if (root.maxY <= 0)
                return;
            const d = event.pixelDelta.y !== 0 ? event.pixelDelta.y : event.angleDelta.y / 120 * root.wheelStep;
            root._wheel(d);
        }
    }

    onContentYChanged: {
        scrolling = true;
        hideTimer.restart();
    }
    onMovingChanged: if (moving) {
        anim.stop();
    }

    Timer {
        id: hideTimer
        interval: Appearance.animation.hideDelay * 2
        onTriggered: root.scrolling = false
    }

    // Scroll bar (lives outside the content so it doesn't scroll).
    Rectangle {
        parent: root
        z: 5
        visible: root.showScrollBar && opacity > 0 && root.maxY > 0
        opacity: root.scrolling ? 1 : 0
        width: root.cfg.dotSize / 2
        radius: width / 2
        x: root.width - width - width
        y: root.visibleArea.yPosition * root.height
        height: Math.max(root.cfg.controlHeight, root.visibleArea.heightRatio * root.height)
        color: Appearance.colors.inputBorder
        Behavior on opacity {
            NumberAnimation {
                duration: Appearance.animation.normal
                easing.type: Appearance.animationCurves.outCubic
            }
        }
    }
}
