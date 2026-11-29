import QtQuick
import "../../common"
import "../../../services"
import "../consts/appearance.js" as AppearanceConsts
import "../helpers/color.js" as ColorHelpers

// Color picker popover drawn in a window-level overlay (like YMenu): a
// saturation/value square, hue and alpha bars and a hex field.
// Usage: popover.openAt(anchorItem, "#aarrggbb"); emits edited("#aarrggbb")
// (throttled while dragging, final value on release).
Item {
    id: root

    property bool opened: false
    signal edited(string color)
    signal closed

    readonly property var cfg: Appearance.sizing.settings
    readonly property Item overlay: Window.window ? Window.window.contentItem : null

    property real hue: 0
    property real sat: 0
    property real val: 1
    property real alpha: 1
    property bool _dirty: false
    property string before: ""
    readonly property color current: Qt.hsva(hue, sat, val, alpha)
    readonly property int innerWidth: cfg.colorPopoverWidth - cfg.rowPaddingX * 2

    visible: opened || panel.opacity > 0
    z: 1000

    function load(str) {
        const c = Qt.color(str);
        if (c.hsvHue >= 0)
            hue = c.hsvHue;
        sat = c.hsvSaturation;
        val = c.hsvValue;
        alpha = c.a;
        hexInput.text = String(current);
    }

    // Quick picks: opaque presets keep the current alpha.
    function apply(c, keepAlpha) {
        const a = alpha;
        load(String(c));
        if (keepAlpha && Qt.color(c).a >= 1)
            alpha = a;
        hexInput.text = String(current);
        _dirty = true;
        flush();
    }

    function openAt(anchor, str) {
        if (!overlay)
            return;
        before = String(Qt.color(str));
        load(str);
        root.parent = overlay;
        root.x = 0;
        root.y = 0;
        root.width = overlay.width;
        root.height = overlay.height;
        const p = anchor.mapToItem(overlay, 0, 0);
        panel.width = cfg.colorPopoverWidth;
        const below = p.y + anchor.height + 4;
        panel.y = below + panel.height > overlay.height ? Math.max(0, p.y - 4 - panel.height) : below;
        panel.x = Math.max(0, Math.min(overlay.width - panel.width, p.x + anchor.width - panel.width));
        opened = true;
        panel.forceActiveFocus();
    }

    function close() {
        if (!opened)
            return;
        flush();
        opened = false;
        closed();
    }

    function flush() {
        if (_dirty) {
            _dirty = false;
            hexInput.text = String(current);
            edited(String(current));
        }
    }

    function touch() {
        _dirty = true;
        if (!throttle.running)
            throttle.start();
    }

    Connections {
        target: Eyedropper
        enabled: root.opened
        function onPicked(color) {
            root.apply(color, true);
        }
    }

    // Quick swatches: the accent palette plus the current theme's main colors.
    readonly property var quick: {
        const list = [];
        for (const a of AppearanceConsts.accents)
            list.push(a.color);
        const c = Appearance.colors;
        for (const t of [c.accent, c.textPrimary, c.windowSurface, c.cardSurface, c.shellSurface])
            list.push(String(t));
        return list;
    }

    Timer {
        id: throttle
        interval: Appearance.animation.hideDelay / 4
        repeat: true
        onTriggered: {
            if (root._dirty)
                root.flush();
            else
                stop();
        }
    }

    MouseArea {
        anchors.fill: parent
        onPressed: root.close()
    }

    Rectangle {
        id: panel

        height: body.implicitHeight + root.cfg.rowPaddingX * 2
        radius: root.cfg.popupRadius
        color: Appearance.colors.popoverSurface
        border.width: 1
        border.color: Appearance.colors.border
        focus: true

        opacity: root.opened ? 1 : 0
        scale: root.opened ? 1 : root.cfg.popupScale
        transformOrigin: Item.Top
        enabled: root.opened
        Behavior on opacity {
            NumberAnimation {
                duration: Appearance.animation.fast
                easing.type: Appearance.animationCurves.outCubic
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Appearance.animation.fast
                easing.type: Appearance.animationCurves.outCubic
            }
        }

        Keys.onShortcutOverride: event => {
            if (event.key === Qt.Key_Escape)
                event.accepted = true;
        }
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                root.close();
                event.accepted = true;
            }
        }

        // Absorb clicks so they do not reach the dismiss area.
        MouseArea {
            anchors.fill: parent
        }

        Column {
            id: body
            x: root.cfg.rowPaddingX
            y: root.cfg.rowPaddingX
            width: root.innerWidth
            spacing: root.cfg.rowPaddingY + 2

            // Saturation (x) / value (y) square
            Rectangle {
                id: sv
                width: parent.width
                height: root.cfg.colorAreaHeight
                radius: root.cfg.controlRadius - 2
                color: Qt.hsva(root.hue, 1, 1, 1)
                clip: true

                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop {
                            position: 0
                            color: Qt.hsva(0, 0, 1, 1)
                        }
                        GradientStop {
                            position: 1
                            color: Qt.hsva(0, 0, 1, 0)
                        }
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop {
                            position: 0
                            color: Qt.hsva(0, 0, 0, 0)
                        }
                        GradientStop {
                            position: 1
                            color: Qt.hsva(0, 0, 0, 1)
                        }
                    }
                }
                Rectangle {
                    x: root.sat * sv.width - width / 2
                    y: (1 - root.val) * sv.height - height / 2
                    width: root.cfg.sliderThumb
                    height: width
                    radius: width / 2
                    color: Appearance.colors.transparent
                    border.width: root.cfg.focusRingWidth
                    border.color: Qt.hsva(0, 0, 1, 1)
                }
                MouseArea {
                    anchors.fill: parent
                    function pick(m) {
                        root.sat = Math.max(0, Math.min(1, m.x / width));
                        root.val = 1 - Math.max(0, Math.min(1, m.y / height));
                        root.touch();
                    }
                    onPressed: m => pick(m)
                    onPositionChanged: m => pick(m)
                    onReleased: root.flush()
                }
            }

            // Hue
            Rectangle {
                id: hueBar
                width: parent.width
                height: root.cfg.colorBarHeight
                radius: height / 2
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop {
                        position: 0 / 6
                        color: Qt.hsva(0 / 6, 1, 1, 1)
                    }
                    GradientStop {
                        position: 1 / 6
                        color: Qt.hsva(1 / 6, 1, 1, 1)
                    }
                    GradientStop {
                        position: 2 / 6
                        color: Qt.hsva(2 / 6, 1, 1, 1)
                    }
                    GradientStop {
                        position: 3 / 6
                        color: Qt.hsva(3 / 6, 1, 1, 1)
                    }
                    GradientStop {
                        position: 4 / 6
                        color: Qt.hsva(4 / 6, 1, 1, 1)
                    }
                    GradientStop {
                        position: 5 / 6
                        color: Qt.hsva(5 / 6, 1, 1, 1)
                    }
                    GradientStop {
                        position: 6 / 6
                        color: Qt.hsva(0, 1, 1, 1)
                    }
                }
                Rectangle {
                    x: root.hue * (hueBar.width - width)
                    anchors.verticalCenter: parent.verticalCenter
                    width: hueBar.height + 4
                    height: width
                    radius: width / 2
                    color: Qt.hsva(root.hue, 1, 1, 1)
                    border.width: root.cfg.focusRingWidth
                    border.color: Qt.hsva(0, 0, 1, 1)
                }
                MouseArea {
                    anchors.fill: parent
                    readonly property real thumbHalf: (hueBar.height + 4) / 2
                    function pick(m) {
                        root.hue = Math.max(0, Math.min(0.999, (m.x - thumbHalf) / (width - thumbHalf * 2)));
                        root.touch();
                    }
                    onPressed: m => pick(m)
                    onPositionChanged: m => pick(m)
                    onReleased: root.flush()
                }
            }

            // Alpha
            Rectangle {
                id: alphaBar
                width: parent.width
                height: root.cfg.colorBarHeight
                radius: height / 2
                color: Appearance.colors.transparent
                YChecker {
                    anchors.fill: parent
                }
                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop {
                            position: 0
                            color: Qt.hsva(root.hue, root.sat, root.val, 0)
                        }
                        GradientStop {
                            position: 1
                            color: Qt.hsva(root.hue, root.sat, root.val, 1)
                        }
                    }
                }
                Rectangle {
                    x: root.alpha * (alphaBar.width - width)
                    anchors.verticalCenter: parent.verticalCenter
                    width: alphaBar.height + 4
                    height: width
                    radius: width / 2
                    color: root.current
                    border.width: root.cfg.focusRingWidth
                    border.color: Qt.hsva(0, 0, 1, 1)
                }
                MouseArea {
                    anchors.fill: parent
                    readonly property real thumbHalf: (alphaBar.height + 4) / 2
                    function pick(m) {
                        root.alpha = Math.max(0, Math.min(1, (m.x - thumbHalf) / (width - thumbHalf * 2)));
                        root.touch();
                    }
                    onPressed: m => pick(m)
                    onPositionChanged: m => pick(m)
                    onReleased: root.flush()
                }
            }

            // Before -> after preview, hex input
            Row {
                spacing: root.cfg.rowPaddingY
                Item {
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.cfg.controlHeight
                    height: width
                    YChecker {
                        anchors.fill: parent
                    }
                    Rectangle {
                        anchors.fill: parent
                        radius: root.cfg.controlRadius / 2
                        color: root.before
                        border.width: 1
                        border.color: Appearance.colors.inputBorder
                    }
                }
                Text {
                    id: arrow
                    anchors.verticalCenter: parent.verticalCenter
                    text: ""
                    color: Appearance.colors.textMuted
                    font.family: Appearance.fonts.primary
                    font.pixelSize: Appearance.fonts.sizes.xs
                }
                Item {
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.cfg.controlHeight
                    height: width
                    YChecker {
                        anchors.fill: parent
                    }
                    Rectangle {
                        anchors.fill: parent
                        radius: root.cfg.controlRadius / 2
                        color: root.current
                        border.width: 1
                        border.color: Appearance.colors.inputBorder
                    }
                }
                Rectangle {
                    width: root.innerWidth - root.cfg.controlHeight * 2 - root.cfg.rowPaddingY * 3 - arrow.width
                    height: root.cfg.controlHeight
                    radius: root.cfg.controlRadius
                    color: hexInput.activeFocus ? Appearance.colors.hoverSoft : Appearance.colors.transparent
                    border.width: 1
                    border.color: Appearance.colors.inputBorder

                    TextInput {
                        id: hexInput
                        anchors.fill: parent
                        anchors.margins: root.cfg.rowPaddingY + 2
                        verticalAlignment: TextInput.AlignVCenter
                        selectByMouse: true
                        color: Appearance.colors.textPrimary
                        selectionColor: Appearance.colors.selection
                        selectedTextColor: Appearance.colors.textPrimary
                        font.family: Appearance.fonts.ui
                        font.features: { "tnum": 1 }
                        font.pixelSize: Appearance.fonts.sizes.sm
                        onEditingFinished: {
                            const hex = ColorHelpers.parseHex(text);
                            if (hex.length > 0) {
                                root.load(hex);
                                root._dirty = true;
                                root.flush();
                            } else {
                                text = String(root.current);
                            }
                        }
                        Keys.onEscapePressed: event => {
                            text = String(root.current);
                            root.close();
                            event.accepted = true;
                        }
                    }
                }
            }

            // Quick swatches
            Flow {
                width: parent.width
                spacing: root.cfg.rowPaddingY - 2
                Repeater {
                    model: root.quick
                    Item {
                        id: chip
                        required property string modelData
                        width: root.cfg.accentSwatch - 4
                        height: width
                        YChecker {
                            anchors.fill: parent
                        }
                        Rectangle {
                            anchors.fill: parent
                            radius: root.cfg.controlRadius / 2
                            color: chip.modelData
                            border.width: ColorHelpers.same(chip.modelData, root.current) ? root.cfg.focusRingWidth : 1
                            border.color: ColorHelpers.same(chip.modelData, root.current) ? Appearance.colors.focusRing : Appearance.colors.inputBorder
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.apply(chip.modelData, true)
                        }
                    }
                }
            }

            // Eyedropper (only when hyprpicker is installed)
            Rectangle {
                visible: Eyedropper.available
                width: parent.width
                height: root.cfg.controlHeight
                radius: root.cfg.controlRadius
                color: eyeArea.containsMouse ? Appearance.colors.hoverSoft : Appearance.colors.transparent
                border.width: 1
                border.color: Appearance.colors.inputBorder
                Row {
                    anchors.centerIn: parent
                    spacing: root.cfg.rowPaddingY
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: ""
                        color: Appearance.colors.textPrimary
                        font.family: Appearance.fonts.primary
                        font.pixelSize: Appearance.fonts.sizes.sm
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: I18n.tr(Eyedropper.picking ? "colorPicker.picking" : "colorPicker.pickFromScreen")
                        color: Appearance.colors.textPrimary
                        font.family: Appearance.fonts.ui
                        font.pixelSize: Appearance.fonts.sizes.sm
                    }
                }
                MouseArea {
                    id: eyeArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Eyedropper.pick()
                }
            }
        }
    }
}
