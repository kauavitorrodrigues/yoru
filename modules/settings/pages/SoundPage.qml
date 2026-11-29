import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "../../common"
import "../../../services"
import "../controls"
import "../rows"
import "../scaffold"
import "../helpers/lists.js" as Lists
import "../helpers/audio.js" as AudioHelpers

// Live PipeWire controls: nothing is written until the user changes a control.
//  - Output devices:  node.audio != null && node.isSink && !node.isStream
//  - Input devices:   node.audio != null && !node.isSink && !node.isStream
//  - App playback:    node.audio != null && node.isStream && node.isSink
// Yoru's own virtual Spotify sink and its loopback streams are hidden.
SettingsPage {
    id: root

    readonly property var allNodes: Pipewire.ready ? Pipewire.nodes.values : []

    // Audio properties are only readable on bound nodes.
    PwObjectTracker {
        objects: root.allNodes
    }

    function pick(pred) {
        const out = [];
        const list = root.allNodes;
        for (let i = 0; i < list.length; i++) {
            const n = list[i];
            if (n && n.audio && !AudioHelpers.isInternal(n) && pred(n))
                out.push(n);
        }
        return out;
    }

    // Only replaced when the set changes, so open sliders are not rebuilt.
    readonly property var _sinksRaw: pick(n => n.isSink && !n.isStream)
    readonly property var _sourcesRaw: pick(n => !n.isSink && !n.isStream)
    readonly property var _appsRaw: pick(n => n.isStream && n.isSink)
    property var sinks: []
    property var sources: []
    property var apps: []
    on_SinksRawChanged: if (!Lists.sameItems(sinks, _sinksRaw))
        sinks = _sinksRaw
    on_SourcesRawChanged: if (!Lists.sameItems(sources, _sourcesRaw))
        sources = _sourcesRaw
    on_AppsRawChanged: if (!Lists.sameItems(apps, _appsRaw))
        apps = _appsRaw
    Component.onCompleted: {
        sinks = _sinksRaw;
        sources = _sourcesRaw;
        apps = _appsRaw;
    }

    // Icon file or theme name for a stream; "" when none resolves.
    function appIcon(n) {
        const p = n.properties || {};
        const cands = [p["application.icon-name"], p["application.process.binary"], p["application.name"]];
        const entry = DesktopEntries.heuristicLookup(p["application.name"] || "");
        if (entry && entry.icon)
            cands.unshift(entry.icon);
        for (let i = 0; i < cands.length; i++) {
            const c = cands[i];
            if (!c)
                continue;
            if (c.startsWith("/"))
                return "file://" + c;
            const path = Quickshell.iconPath(c, true);
            if (path.length > 0)
                return path;
            const low = Quickshell.iconPath(c.toLowerCase(), true);
            if (low.length > 0)
                return low;
        }
        return "";
    }

    // Device section: select, volume, mute.
    component DeviceGroup: SettingsGroup {
        id: dg
        property var nodes: []
        property var current: null
        property string selectTitle
        property string volumeTitle
        property string muteTitle
        property string emptyText
        signal choose(var node)

        readonly property var audio: current ? current.audio : null

        SettingsRow {
            title: dg.selectTitle
            YSelect {
                options: AudioHelpers.optionsFor(dg.nodes, dg.current)
                value: dg.current ? dg.current.name : ""
                enabled: dg.nodes.length > 0
                onPicked: v => {
                    const n = AudioHelpers.findByName(dg.nodes, v);
                    if (n)
                        dg.choose(n);
                }
            }
        }
        SettingsRow {
            title: dg.volumeTitle
            enabled: dg.audio !== null
            YSlider {
                value: dg.audio ? Math.round(dg.audio.volume * 100) : 0
                from: 0
                to: 100
                unit: "%"
                onCommitted: v => {
                    if (dg.audio)
                        dg.audio.volume = v / 100;
                }
            }
        }
        SettingsRow {
            title: dg.muteTitle
            enabled: dg.audio !== null
            YSwitch {
                checked: dg.audio ? dg.audio.muted : false
                onToggled: v => {
                    if (dg.audio)
                        dg.audio.muted = v;
                }
            }
        }
    }

    DeviceGroup {
        title: I18n.tr("sound.output.title")
        nodes: root.sinks
        current: Pipewire.ready ? Pipewire.defaultAudioSink : null
        selectTitle: I18n.tr("sound.output.device")
        volumeTitle: I18n.tr("sound.output.volume")
        muteTitle: I18n.tr("sound.output.mute")
        onChoose: n => Pipewire.preferredDefaultAudioSink = n
    }

    DeviceGroup {
        title: I18n.tr("sound.input.title")
        nodes: root.sources
        current: Pipewire.ready ? Pipewire.defaultAudioSource : null
        selectTitle: I18n.tr("sound.input.device")
        volumeTitle: I18n.tr("sound.input.volume")
        muteTitle: I18n.tr("sound.input.mute")
        onChoose: n => Pipewire.preferredDefaultAudioSource = n
    }

    SettingsGroup {
        title: I18n.tr("sound.apps.title")

        Item {
            visible: root.apps.length === 0
            width: parent.width
            height: root.cfg.rowMinHeight

            Text {
                anchors.left: parent.left
                anchors.leftMargin: root.cfg.rowPaddingX
                anchors.verticalCenter: parent.verticalCenter
                text: I18n.tr("sound.apps.empty")
                color: Appearance.colors.textMuted
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.sizes.md
            }
        }

        Repeater {
            model: root.apps

            delegate: Item {
                id: app
                required property var modelData
                readonly property var audio: modelData.audio
                readonly property string icon: root.appIcon(modelData)

                width: parent ? parent.width : 0
                implicitHeight: root.cfg.rowMinHeight
                height: implicitHeight

                Hairline {
                    visible: app.y > 0
                }

                Item {
                    id: iconBox
                    anchors.left: parent.left
                    anchors.leftMargin: root.cfg.rowPaddingX
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.cfg.tileSize
                    height: width

                    Image {
                        anchors.fill: parent
                        visible: app.icon.length > 0
                        sourceSize: Qt.size(width, width)
                        asynchronous: true
                        source: app.icon
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: app.icon.length === 0
                        text: ""
                        color: Appearance.colors.textMuted
                        font.family: Appearance.fonts.primary
                        font.pixelSize: Appearance.fonts.sizes.base
                    }
                }

                Text {
                    anchors.left: iconBox.right
                    anchors.leftMargin: root.cfg.rowPaddingY + 2
                    anchors.right: controls.left
                    anchors.rightMargin: root.cfg.rowGap
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    text: AudioHelpers.appName(app.modelData)
                    color: Appearance.colors.textPrimary
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.sizes.md
                }

                Row {
                    id: controls
                    anchors.right: parent.right
                    anchors.rightMargin: root.cfg.rowPaddingX
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: root.cfg.rowPaddingY

                    YSlider {
                        anchors.verticalCenter: parent.verticalCenter
                        value: app.audio ? Math.round(app.audio.volume * 100) : 0
                        from: 0
                        to: 100
                        unit: "%"
                        onCommitted: v => {
                            if (app.audio)
                                app.audio.volume = v / 100;
                        }
                    }
                    YButton {
                        anchors.verticalCenter: parent.verticalCenter
                        variant: "ghost"
                        glyph: AudioHelpers.speakerGlyph(app.audio)
                        onClicked: if (app.audio)
                            app.audio.muted = !app.audio.muted
                    }
                }
            }
        }
    }
}
