import QtQuick
import "../../common"
import "../../../services"

// Writes happen on release, or throttled while dragging; never per pixel.
// `committed(value)` is the only output. `displayScale` divides the value for
// the label (ms shown as seconds).
YControl {
    id: root

    property real value: 0
    property real from: 0
    property real to: 100
    property real stepSize: 1
    property real displayScale: 1
    property int decimals: 0
    property string unit: ""
    signal committed(real value)

    readonly property real shown: area.pressed ? _drag : value
    property real _drag: value
    property bool _dirty: false
    readonly property real ratio: to > from ? Math.max(0, Math.min(1, (shown - from) / (to - from))) : 0

    implicitWidth: cfg.sliderWidth + gap + labelBox.width
    implicitHeight: cfg.controlHeight
    ringRadius: cfg.sliderThumb / 2

    readonly property int gap: cfg.rowPaddingX - 4
    readonly property real trackWidth: cfg.sliderWidth

    function snap(v) {
        const s = stepSize > 0 ? Math.round((v - from) / stepSize) * stepSize + from : v;
        return Math.max(from, Math.min(to, s));
    }

    function flush() {
        if (_dirty) {
            _dirty = false;
            committed(_drag);
        }
    }

    function setFromX(x) {
        const v = snap(from + (x - cfg.sliderThumb / 2) / (trackWidth - cfg.sliderThumb) * (to - from));
        if (v !== _drag) {
            _drag = v;
            _dirty = true;
        }
    }

    Timer {
        id: throttle
        interval: Appearance.animation.fast + 40
        repeat: true
        running: area.pressed
        onTriggered: root.flush()
    }

    // Track
    Rectangle {
        id: track
        x: root.cfg.sliderThumb / 2
        width: root.trackWidth - root.cfg.sliderThumb
        height: root.cfg.sliderTrack
        anchors.verticalCenter: parent.verticalCenter
        radius: height / 2
        color: Appearance.colors.inputBorder

        Rectangle {
            width: parent.width * root.ratio
            height: parent.height
            radius: parent.radius
            color: Appearance.colors.accent
        }
    }

    // Thumb with shadow
    Rectangle {
        x: root.ratio * (root.trackWidth - root.cfg.sliderThumb)
        anchors.verticalCenter: parent.verticalCenter
        width: root.cfg.sliderThumb
        height: width
        radius: width / 2
        color: Appearance.colors.scrim
        anchors.verticalCenterOffset: 1
        scale: 1.1
    }
    Rectangle {
        id: thumb
        x: root.ratio * (root.trackWidth - root.cfg.sliderThumb)
        anchors.verticalCenter: parent.verticalCenter
        width: root.cfg.sliderThumb
        height: width
        radius: width / 2
        color: Appearance.colors.textPrimary
    }

    MouseArea {
        id: area
        x: 0
        width: root.trackWidth
        height: parent.height
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        onPressed: mouse => {
            root.mouseFocus();
            root._drag = root.value;
            root.setFromX(mouse.x);
        }
        onPositionChanged: mouse => root.setFromX(mouse.x)
        onReleased: root.flush()
        onCanceled: root.flush()
    }

    Item {
        id: labelBox
        x: root.trackWidth + root.gap
        width: valueLabel.implicitWidth > minLabel.implicitWidth ? valueLabel.implicitWidth : minLabel.implicitWidth
        height: parent.height

        Text {
            id: minLabel
            visible: false
            font: valueLabel.font
            text: "00.0 " + root.unit
        }
        Text {
            id: valueLabel
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: I18n.formatNumber(root.shown / root.displayScale, root.decimals) + (root.unit.length ? " " + root.unit : "")
            color: Appearance.colors.textSecondary
            font.family: Appearance.fonts.ui
            font.features: { "tnum": 1 }
            font.pixelSize: Appearance.fonts.sizes.sm
        }
    }

    Keys.onPressed: event => {
        root._byMouse = false;
        let dir = 0;
        if (event.key === Qt.Key_Left || event.key === Qt.Key_Down)
            dir = -1;
        else if (event.key === Qt.Key_Right || event.key === Qt.Key_Up)
            dir = 1;
        if (dir !== 0) {
            const v = root.snap(root.value + dir * root.stepSize);
            if (v !== root.value)
                root.committed(v);
            event.accepted = true;
        } else {
            event.accepted = false;
        }
    }
}
