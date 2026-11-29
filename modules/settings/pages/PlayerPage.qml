import QtQuick
import "../../common"
import "../../../services"
import "../controls"
import "../rows"
import "../scaffold"
import "../views"

SettingsPage {
    id: root

    readonly property bool visualizerSetting: Settings.get("modules.player.visualizer") === true
    readonly property bool visualizerOverridden: Settings.visualizer !== visualizerSetting

    function _has(list) {
        for (let i = 0; i < list.length; i++) {
            if (list[i] === "player")
                return true;
        }
        return false;
    }

    readonly property string whereSummary: {
        const parts = [];
        if (_has(Settings.get("layout.topbar.left")))
            parts.push(I18n.tr("player.where.left"));
        if (_has(Settings.get("layout.topbar.center")))
            parts.push(I18n.tr("player.where.center"));
        if (_has(Settings.get("layout.topbar.right")))
            parts.push(I18n.tr("player.where.right"));
        if (_has(Settings.get("layout.dock.items")))
            parts.push(I18n.tr("player.where.dock"));
        return parts.length > 0 ? parts.join(I18n.tr("common.separator")) : I18n.tr("player.where.none");
    }

    NowPlayingCard {}

    ThumbPickerRow {
        path: "modules.player.variant"
        title: I18n.tr("player.variant.title")
        description: I18n.tr("player.variant.description")
        options: [
            {
                value: "full",
                label: I18n.tr("player.variant.full")
            },
            {
                value: "minimal",
                label: I18n.tr("player.variant.minimal")
            },
            {
                value: "compact",
                label: I18n.tr("player.variant.compact")
            }
        ]
        preview: Component {
            Rectangle {
                id: pv
                property string optionValue: ""
                readonly property var cfg: Appearance.sizing.settings
                readonly property bool full: optionValue === "full"
                readonly property bool compact: optionValue === "compact"

                radius: cfg.popupRadius - cfg.focusRingWidth
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: Appearance.colors.previewTop
                    }
                    GradientStop {
                        position: 1
                        color: Appearance.colors.previewBottom
                    }
                }

                // The player card
                Rectangle {
                    anchors.centerIn: parent
                    width: pv.full ? parent.width - pv.cfg.rowGap * 2 : parent.width * 0.62
                    height: pv.full ? pv.cfg.controlHeight * 1.7 : pv.cfg.controlHeight * 1.15
                    radius: pv.cfg.controlRadius
                    color: Appearance.colors.notch

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: pv.cfg.rowPaddingY
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: pv.cfg.rowPaddingY

                        Rectangle {
                            width: pv.full ? pv.cfg.controlHeight * 1.2 : pv.cfg.controlHeight * 0.7
                            height: width
                            radius: pv.cfg.dotSize / 2
                            color: Appearance.colors.textMuted
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: pv.cfg.dotSize / 2

                            Rectangle {
                                width: pv.cfg.controlHeight * 1.3
                                height: pv.cfg.dotSize / 1.5
                                radius: height / 2
                                color: Appearance.colors.textPrimary
                            }
                            Rectangle {
                                visible: !pv.compact
                                width: pv.cfg.controlHeight * 0.9
                                height: pv.cfg.dotSize / 1.5
                                radius: height / 2
                                color: Appearance.colors.textMuted
                            }
                            // Transport controls
                            Row {
                                visible: pv.full
                                spacing: pv.cfg.dotSize / 1.5
                                Repeater {
                                    model: 3
                                    Rectangle {
                                        width: pv.cfg.dotSize
                                        height: width
                                        radius: width / 2
                                        color: Appearance.colors.textSecondary
                                    }
                                }
                            }
                        }
                    }

                    // Waveform bars
                    Row {
                        visible: pv.full
                        anchors.right: parent.right
                        anchors.rightMargin: pv.cfg.rowPaddingY
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: pv.cfg.dotSize / 3
                        Repeater {
                            model: [0.45, 0.8, 0.55, 1, 0.65, 0.35]
                            Rectangle {
                                required property real modelData
                                anchors.verticalCenter: parent.verticalCenter
                                width: pv.cfg.dotSize / 2
                                height: pv.cfg.controlHeight * 0.8 * modelData
                                radius: width / 2
                                color: Appearance.colors.accent
                            }
                        }
                    }
                }
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("player.group.behavior")

        SettingsRow {
            path: "modules.player.visualizer"
            title: I18n.tr("player.visualizer.label")
            description: !root.visualizerOverridden ? I18n.tr("player.visualizer.description") : (Settings.visualizer ? I18n.tr("player.visualizer.overriddenOn") : I18n.tr("player.visualizer.overridden"))
            enabled: !root.visualizerOverridden

            YSwitch {
                checked: root.visualizerOverridden ? Settings.visualizer : root.visualizerSetting
                onToggled: value => Settings.set("modules.player.visualizer", value)
            }
        }
        NavRow {
            visible: root.visualizerOverridden
            title: I18n.tr("player.performance.label")
            description: I18n.tr("player.performance.description")
            target: "performance"
        }
        NavRow {
            title: I18n.tr("player.where.label")
            description: I18n.tr("player.where.description")
            target: "topbar"
            summary: root.whereSummary
        }
    }
}
