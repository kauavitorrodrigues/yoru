import QtQuick
import "../../common"
import "../../../services"
import "../state"
import "../controls"
import "../SettingsRegistry.js" as Registry

Item {
    id: root

    implicitHeight: Appearance.sizing.settings.toolbarHeight

    readonly property var resolved: Registry.resolve(SettingsState.currentPage)
    readonly property bool isSub: resolved.sub !== null
    readonly property var paths: resolved.paths
    readonly property bool allDefault: {
        for (let i = 0; i < paths.length; i++) {
            if (!Settings.isSectionDefault(paths[i]))
                return false;
        }
        return true;
    }

    component NavButton: Rectangle {
        id: btn
        property string glyph
        property bool enabledNav: true
        signal clicked

        width: Appearance.sizing.settings.tileSize + Appearance.sizing.settings.tileRadius / 3
        height: width
        radius: Appearance.sizing.settings.tileRadius
        color: area.pressed && btn.enabledNav ? Appearance.colors.hoverStrong : (area.containsMouse && btn.enabledNav ? Appearance.colors.hoverSoft : Appearance.colors.transparent)
        scale: area.pressed && btn.enabledNav ? 1 - (1 - Appearance.sizing.settings.popupScale) * 0.4 : 1
        Behavior on scale {
            NumberAnimation {
                duration: Appearance.animation.instant
                easing.type: Appearance.animationCurves.outCubic
            }
        }
        Behavior on color {
            ColorAnimation {
                duration: Appearance.animation.fast
                easing.type: Appearance.animationCurves.outCubic
            }
        }
        Text {
            anchors.centerIn: parent
            text: btn.glyph
            font.family: Appearance.fonts.primary
            font.pixelSize: Appearance.fonts.sizes.base
            color: btn.enabledNav ? Appearance.colors.textSecondary : Appearance.colors.textDisabled
            Behavior on color {
                ColorAnimation {
                    duration: Appearance.animation.fast
                }
            }
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            enabled: btn.enabledNav
            onClicked: btn.clicked()
        }
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: Appearance.sizing.settings.contentPadding
        spacing: Appearance.sizing.settings.contentPadding / 2

        Row {
            anchors.verticalCenter: parent.verticalCenter
            NavButton {
                glyph: ""
                enabledNav: SettingsState.canGoBack
                onClicked: SettingsState.back()
            }
            NavButton {
                glyph: ""
                enabledNav: SettingsState.canGoForward
                onClicked: SettingsState.forward()
            }
        }

        // Parent page (clickable when inside a subpage)
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: I18n.tr(Registry.pageTitleKey(root.resolved.parent ?? SettingsState.currentPage))
            visible: root.isSub
            color: parentArea.containsMouse ? Appearance.colors.textPrimary : Appearance.colors.textMuted
            Behavior on color {
                ColorAnimation {
                    duration: Appearance.animation.fast
                }
            }
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.base
            font.weight: Font.Medium
            MouseArea {
                id: parentArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: SettingsState.navigate(root.resolved.parent)
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.isSub
            text: ""
            color: Appearance.colors.textMuted
            font.family: Appearance.fonts.primary
            font.pixelSize: Appearance.fonts.sizes.base
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: I18n.tr(root.isSub ? Registry.subpageTitleKey(SettingsState.currentPage) : Registry.pageTitleKey(SettingsState.currentPage))
            color: Appearance.colors.textPrimary
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sizes.base
            font.weight: Font.DemiBold
        }
    }

    YButton {
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: Appearance.sizing.settings.contentPadding
        variant: "ghost"
        glyph: ""
        text: root.isSub ? I18n.tr("common.resetSection") : I18n.tr("common.resetDefaults")
        enabled: !root.allDefault && root.paths.length > 0
        onClicked: SettingsState.restoreDefaults(root.paths)
    }
}
