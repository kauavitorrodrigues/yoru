import QtQuick
import QtQuick.Shapes
import "../../common"
import "../../../services"
import "../rows"
import "../scaffold"

SettingsPage {
    id: root

    readonly property var cfg: Appearance.sizing.settings
    readonly property int idleW: Number(Settings.get("appearance.sizing.island.idleWidth"))
    readonly property int idleH: Number(Settings.get("appearance.sizing.island.idleHeight"))
    readonly property int rad: Number(Settings.get("appearance.sizing.island.radius"))
    readonly property int flare: Number(Settings.get("appearance.sizing.island.flare"))

    // Live preview of the collapsed island
    Rectangle {
        width: parent.width
        height: root.cfg.shapePreviewHeight
        radius: root.cfg.popupRadius
        border.width: 1
        border.color: Appearance.colors.border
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

        Item {
            id: stage
            anchors.fill: parent
            anchors.margins: 1
            clip: true

            // Body: only the bottom corners are rounded (the top is cut by the edge).
            Rectangle {
                x: (stage.width - width) / 2
                y: -radius
                width: root.idleW
                height: root.idleH + radius
                radius: Math.min(root.rad, width / 2)
                color: Appearance.colors.notch
            }

            // Concave flares where the island meets the top edge
            Shape {
                x: (stage.width - root.idleW) / 2 - root.flare
                width: root.flare
                height: root.flare
                ShapePath {
                    strokeWidth: -1
                    fillColor: Appearance.colors.notch
                    startX: 0
                    startY: 0
                    PathLine {
                        x: root.flare
                        y: 0
                    }
                    PathLine {
                        x: root.flare
                        y: root.flare
                    }
                    PathArc {
                        x: 0
                        y: 0
                        radiusX: root.flare
                        radiusY: root.flare
                        direction: PathArc.Counterclockwise
                    }
                }
            }
            Shape {
                x: (stage.width + root.idleW) / 2
                width: root.flare
                height: root.flare
                ShapePath {
                    strokeWidth: -1
                    fillColor: Appearance.colors.notch
                    startX: root.flare
                    startY: 0
                    PathLine {
                        x: 0
                        y: 0
                    }
                    PathLine {
                        x: 0
                        y: root.flare
                    }
                    PathArc {
                        x: root.flare
                        y: 0
                        radiusX: root.flare
                        radiusY: root.flare
                        direction: PathArc.Clockwise
                    }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.idleH + root.cfg.rowPaddingY
                text: root.idleW + " × " + root.idleH + " " + I18n.tr("common.unit.px")
                color: Appearance.colors.textSecondary
                font.family: Appearance.fonts.ui
                font.features: ({"tnum": 1})
                font.pixelSize: Appearance.fonts.sizes.sm
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("island.shapePage.collapsed")

        SliderRow {
            path: "appearance.sizing.island.idleHeight"
            title: I18n.tr("island.shapePage.height")
            from: 20
            to: 60
            unit: I18n.tr("common.unit.px")
        }
        SliderRow {
            path: "appearance.sizing.island.idleWidth"
            title: I18n.tr("island.shapePage.width")
            from: 60
            to: 300
            stepSize: 2
            unit: I18n.tr("common.unit.px")
        }
        SliderRow {
            path: "appearance.sizing.island.radius"
            title: I18n.tr("island.shapePage.radius")
            from: 0
            to: 40
            unit: I18n.tr("common.unit.px")
        }
        SliderRow {
            path: "appearance.sizing.island.flare"
            title: I18n.tr("island.shapePage.flare")
            description: I18n.tr("island.shapePage.flareDescription")
            from: 0
            to: 30
            unit: I18n.tr("common.unit.px")
        }
    }

    SettingsGroup {
        title: I18n.tr("island.shapePage.hidden")

        SliderRow {
            path: "appearance.sizing.island.hiddenHeight"
            title: I18n.tr("island.shapePage.hiddenHeight")
            description: I18n.tr("island.shapePage.hiddenHeightDescription")
            from: 2
            to: 12
            unit: I18n.tr("common.unit.px")
        }
        SliderRow {
            path: "appearance.sizing.island.hotspotWidth"
            title: I18n.tr("island.shapePage.hotspotWidth")
            description: I18n.tr("island.shapePage.hotspotWidthDescription")
            from: 100
            to: 800
            stepSize: 10
            unit: I18n.tr("common.unit.px")
        }
    }

    SettingsGroup {
        title: I18n.tr("island.shapePage.expanded")

        SliderRow {
            path: "appearance.sizing.island.padding"
            title: I18n.tr("island.shapePage.padding")
            description: I18n.tr("island.shapePage.paddingDescription")
            from: 8
            to: 40
            unit: I18n.tr("common.unit.px")
        }
        SliderRow {
            path: "appearance.sizing.island.maxWidth"
            title: I18n.tr("island.shapePage.maxWidth")
            from: 300
            to: 800
            stepSize: 10
            unit: I18n.tr("common.unit.px")
        }
        SliderRow {
            path: "appearance.sizing.island.openMargin"
            title: I18n.tr("island.shapePage.openMargin")
            description: I18n.tr("island.shapePage.openMarginDescription")
            from: 0
            to: 40
            unit: I18n.tr("common.unit.px")
        }
    }
}
