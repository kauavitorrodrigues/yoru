import QtQuick
import "../../common"
import "../../../services"
import "../state"
import "../SettingsRegistry.js" as Registry

Item {
    id: root

    Column {
        anchors.centerIn: parent
        spacing: Appearance.sizing.settings.sidebarItemRadius

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: I18n.tr(Registry.pageTitleKey(SettingsState.currentPage))
            color: Appearance.colors.textPrimary
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.base
            font.weight: Font.DemiBold
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: I18n.tr("common.comingSoon")
            color: Appearance.colors.textMuted
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.md
        }
    }
}
