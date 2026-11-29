import QtQuick
import "../../common"
import "../../../services"
import "../controls"
import "../consts/layout.js" as LayoutConsts

// Hero card that switches `layout.topbar.mode` between the top bar and the Island,
// with a mock preview of each. Shown on the General and Island pages.
HeroCard {
    id: root

    readonly property bool islandMode: Settings.get("layout.topbar.mode") === LayoutConsts.TopbarMode.ISLAND

    title: I18n.tr("island.mode.title")
    description: I18n.tr("island.mode.description")

    previewContent: [
        Rectangle {
            anchors.fill: parent
            radius: Appearance.sizing.settings.popupRadius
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
            clip: true

            // Mock top bar or notch
            Rectangle {
                visible: !root.islandMode
                width: parent.width
                height: Appearance.sizing.settings.rowPaddingY
                color: Appearance.colors.notch
            }
            Rectangle {
                visible: root.islandMode
                anchors.horizontalCenter: parent.horizontalCenter
                y: -radius
                width: parent.width / 3
                height: parent.height / 6 + radius
                radius: Appearance.sizing.settings.controlRadius
                color: Appearance.colors.notch
            }
        }
    ]

    YSegmented {
        options: [
            {
                value: LayoutConsts.TopbarMode.BAR,
                label: I18n.tr("island.mode.bar")
            },
            {
                value: LayoutConsts.TopbarMode.ISLAND,
                label: I18n.tr("island.mode.island")
            }
        ]
        value: Settings.get("layout.topbar.mode")
        onPicked: v => Settings.set("layout.topbar.mode", v)
    }
}
