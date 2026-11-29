import QtQuick
import QtQuick.Effects
import "../../common"
import "../../../services"
import "../controls"

// Round avatar: initials on a colour taken from the name, with the image on top once
// it is ready. Never shows a loading state: the previous image stays until the new one
// is ready, then they cross-fade; on error the previous image (or the initials) stay.
// Children go inside the circle, above the image (e.g. an "Edit" overlay).
Item {
    id: root

    property string name
    property string url
    property real size: 30
    // false: decode at display size (saves memory); true: keep the file's own size.
    property bool full: false
    // Small GitHub chip at the bottom-right when the photo is a GitHub avatar.
    property bool showBadge: false
    readonly property bool isGithub: /^https:\/\/(github\.com\/[^\/]+\.(png|jpg|jpeg)|avatars\.githubusercontent\.com\/)/i.test(url)

    // Status of the image being loaded: Image.Null / Loading / Ready / Error.
    readonly property int status: {
        if (_resolved.length === 0)
            return Image.Null;
        return _pending ? _loading.status : _shown.status;
    }
    // Natural size of the image being loaded (valid once status is Ready).
    readonly property size naturalSize: _pending ? Qt.size(_loading.implicitWidth, _loading.implicitHeight) : Qt.size(_shown.implicitWidth, _shown.implicitHeight)

    default property alias overlay: stack.data

    readonly property string _resolved: ImageCache.source(url)
    property bool _aShown: true
    property bool _pending: false
    readonly property Image _shown: _aShown ? imgA : imgB
    readonly property Image _loading: _aShown ? imgB : imgA

    readonly property string initials: {
        const parts = name.trim().split(/\s+/).filter(p => p.length > 0);
        if (parts.length === 0)
            return "";
        if (parts.length === 1)
            return parts[0].substring(0, 2).toUpperCase();
        return (parts[0].charAt(0) + parts[parts.length - 1].charAt(0)).toUpperCase();
    }
    // Small palette of hues (degrees); the name picks one deterministically.
    readonly property var hues: [212, 262, 330, 8, 32, 150, 178, 196]
    readonly property color tint: {
        let h = 0;
        for (let i = 0; i < name.length; i++)
            h = (h * 31 + name.charCodeAt(i)) % 100003;
        return Qt.hsla(hues[h % hues.length] / 360, 0.42, 0.34, 1);
    }

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    function _swap() {
        const incoming = _loading;
        const outgoing = _shown;
        incoming.opacity = 1;
        outgoing.opacity = 0;
        _aShown = !_aShown;
        _pending = false;
        clearOld.target = outgoing;
        clearOld.restart();
    }

    function _apply() {
        if (_resolved.length === 0) {
            _pending = false;
            imgA.opacity = 0;
            imgB.opacity = 0;
            clearOld.target = null;
            clearTimer.restart();
            return;
        }
        // Load into the hidden image; it fades in once ready.
        _pending = true;
        _loading.source = _resolved;
        if (_loading.status === Image.Ready)
            _swap();
    }

    on_ResolvedChanged: _apply()
    Component.onCompleted: _apply()

    Item {
        id: stack
        anchors.fill: parent
        layer.enabled: true
        layer.smooth: true
        layer.textureSize: Qt.size(root.width * 2, root.height * 2)
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: mask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }

        Rectangle {
            anchors.fill: parent
            color: root.tint
        }

        Text {
            anchors.centerIn: parent
            opacity: 1 - Math.max(imgA.opacity, imgB.opacity)
            text: root.initials
            color: Appearance.colors.textPrimary
            font.family: Appearance.fonts.ui
            font.pixelSize: root.size * 0.38
            font.weight: Font.Bold
        }

        Image {
            id: imgA
            anchors.fill: parent
            opacity: 0
            fillMode: Image.PreserveAspectCrop
            smooth: true
            mipmap: true
            asynchronous: true
            autoTransform: true
            sourceSize: root.full ? Qt.size(0, 0) : Qt.size(root.size * 2, root.size * 2)
            Behavior on opacity {
                NumberAnimation {
                    duration: Appearance.animation.normal
                    easing.type: Appearance.animationCurves.inOutQuad
                }
            }
            onStatusChanged: if (status === Image.Ready && root._pending && root._loading === imgA)
                root._swap()
        }

        Image {
            id: imgB
            anchors.fill: parent
            opacity: 0
            fillMode: Image.PreserveAspectCrop
            smooth: true
            mipmap: true
            asynchronous: true
            autoTransform: true
            sourceSize: root.full ? Qt.size(0, 0) : Qt.size(root.size * 2, root.size * 2)
            Behavior on opacity {
                NumberAnimation {
                    duration: Appearance.animation.normal
                    easing.type: Appearance.animationCurves.inOutQuad
                }
            }
            onStatusChanged: if (status === Image.Ready && root._pending && root._loading === imgB)
                root._swap()
        }
    }

    // Frees the hidden image after its fade-out.
    Timer {
        id: clearOld
        property Image target
        interval: Appearance.animation.normal + 50
        onTriggered: {
            if (target && target !== root._shown)
                target.source = "";
        }
    }

    Timer {
        id: clearTimer
        interval: Appearance.animation.normal + 50
        onTriggered: {
            if (root._resolved.length === 0) {
                imgA.source = "";
                imgB.source = "";
            }
        }
    }

    Item {
        id: mask
        visible: false
        layer.enabled: true
        layer.smooth: true
        layer.textureSize: Qt.size(root.width * 2, root.height * 2)
        width: root.width
        height: root.height
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            antialiasing: true
        }
    }

    Rectangle {
        visible: root.showBadge && root.isGithub
        readonly property real chip: Math.max(14, Math.round(root.size * 0.3))
        width: chip
        height: chip
        radius: chip / 2
        x: root.width - chip + Math.round(chip * 0.12)
        y: root.height - chip + Math.round(chip * 0.12)
        color: Appearance.colors.popoverSurface
        border.width: Math.max(1, Math.round(chip / 10))
        border.color: Appearance.colors.cardSurface
        antialiasing: true
        YGlyph {
            anchors.fill: parent
            text: ""
            pixelSize: Math.round(parent.chip * 0.62)
        }
    }
}
