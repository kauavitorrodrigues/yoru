import QtQuick
import "../../common"
import "../../../services"
import "../controls"
import "../rows"
import "../state"
import "../consts/appearance.js" as AppearanceConsts
import "../helpers/color.js" as ColorHelpers
import "../scaffold"
import "../sheets"
import "../views"

SettingsPage {
    id: root

    readonly property string colorsPath: "appearance.colors."
    readonly property var fontKeys: ["xs", "sm", "md", "base"]

    // ---- Theme ------------------------------------------------------------

    readonly property string newId: "__new__"

    function pickTheme(id) {
        if (id === root.newId) {
            nameSheet.open("");
            return;
        }
        const t = ThemeService.byId(id);
        if (!t || (id === ThemeService.activeId && !ThemeService.isModified))
            return;
        const snap = ThemeService.apply(id);
        SettingsState.showToast(I18n.tr("themes.applied", {
            "name": t.name
        }), snap);
    }

    // ---- Accent -----------------------------------------------------------

    readonly property string accentNow: Settings.get(colorsPath + "accent")
    readonly property string accentMono: Settings.defaultValue(colorsPath + "accent")
    readonly property string accentId: {
        if (ColorHelpers.same(accentNow, accentMono))
            return "mono";
        for (const a of AppearanceConsts.accents) {
            if (ColorHelpers.same(accentNow, a.color))
                return a.id;
        }
        return "custom";
    }

    function setAccent(color) {
        Settings.set(colorsPath + "accent", color);
        Settings.set(colorsPath + "accentInk", ColorHelpers.inkFor(color, Settings.defaultValue(colorsPath + "accentInk"), Settings.defaultValue(colorsPath + "textPrimary")));
    }

    function setMono() {
        Settings.reset(colorsPath + "accent");
        Settings.reset(colorsPath + "accentInk");
    }

    // ---- Transparency -----------------------------------------------------

    function alphaOf(path) {
        return Qt.color(Settings.get(path)).a;
    }

    function defAlpha(path) {
        return Qt.color(Settings.defaultValue(path)).a;
    }

    function withAlpha(path, a) {
        const c = Qt.color(Settings.get(path));
        return String(Qt.rgba(c.r, c.g, c.b, Math.max(0, Math.min(1, a))));
    }

    // The glass level is the shell surface alpha; the elevated and window
    // surfaces keep their default offset from it (so 100% is fully opaque).
    function setGlass(percent) {
        const a = percent / 100;
        const sp = colorsPath + "shellSurface", ep = colorsPath + "shellSurfaceElevated", wp = colorsPath + "windowSurface";
        const eo = defAlpha(ep) - defAlpha(sp), wo = defAlpha(wp) - defAlpha(sp);
        Settings.set(sp, withAlpha(sp, a));
        Settings.set(ep, withAlpha(ep, a + eo));
        Settings.set(wp, withAlpha(wp, a + wo));
    }

    // ---- Text size --------------------------------------------------------

    function scaledSizes(scale) {
        return fontKeys.map(k => Math.round(Settings.defaultValue("appearance.fonts.sizes." + k) * scale));
    }

    readonly property string sizeId: {
        const cur = fontKeys.map(k => Settings.get("appearance.fonts.sizes." + k));
        for (const id of ["small", "normal", "large"]) {
            const t = scaledSizes(AppearanceConsts.textScales[id]);
            if (t.every((v, i) => v === cur[i]))
                return id;
        }
        return "custom";
    }

    function setTextSize(id) {
        const t = scaledSizes(AppearanceConsts.textScales[id]);
        for (let i = 0; i < fontKeys.length; i++)
            Settings.set("appearance.fonts.sizes." + fontKeys[i], t[i]);
    }

    readonly property var sizePaths: fontKeys.map(k => "appearance.fonts.sizes." + k).slice(1)

    // ---- UI ---------------------------------------------------------------

    ThumbPickerRow {
        path: "appearance.theme"
        autoWrite: false
        title: I18n.tr("appearance.theme.title")
        description: I18n.tr("appearance.theme.description")
        badge: ThemeService.isModified && !ThemeService.activeIsUser ? I18n.tr("appearance.theme.modified") : ""
        options: ThemeService.themes.map(t => ({
            value: t.id,
            label: t.name
        })).concat([
            {
                value: root.newId,
                label: I18n.tr("appearance.theme.new")
            }
        ])
        columns: 4
        onActivated: v => root.pickTheme(v)
        preview: Component {
            ThemePreview {}
        }
    }

    SettingsGroup {
        visible: ThemeService.isModified && !ThemeService.activeIsUser

        SettingsRow {
            title: I18n.tr("appearance.theme.saveAs.label")
            description: I18n.tr("appearance.theme.saveAs.description")
            YButton {
                glyph: "\uf0c7"
                text: I18n.tr("appearance.theme.saveAs.action")
                onClicked: nameSheet.open("")
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("appearance.group.colors")

        SettingsRow {
            path: root.colorsPath + "accent"
            extraPaths: [root.colorsPath + "accentInk"]
            title: I18n.tr("appearance.accent.label")
            description: I18n.tr("appearance.accent." + root.accentId)

            Row {
                spacing: root.cfg.rowPaddingY

                component Dot: Rectangle {
                    id: dot
                    property bool selected
                    property bool hovered: dotArea.containsMouse
                    signal clicked
                    width: root.cfg.accentSwatch
                    height: width
                    radius: width / 2
                    border.width: selected ? root.cfg.focusRingWidth : 1
                    border.color: selected ? Appearance.colors.textPrimary : (hovered ? Appearance.colors.focusRing : Appearance.colors.inputBorder)
                    MouseArea {
                        id: dotArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: dot.clicked()
                    }
                }

                Dot {
                    color: root.accentMono
                    selected: root.accentId === "mono"
                    onClicked: root.setMono()
                }
                Repeater {
                    model: AppearanceConsts.accents
                    Dot {
                        required property var modelData
                        color: modelData.color
                        selected: root.accentId === modelData.id
                        onClicked: root.setAccent(modelData.color)
                    }
                }
                Dot {
                    id: customDot
                    color: root.accentId === "custom" ? root.accentNow : Appearance.colors.transparent
                    selected: root.accentId === "custom"
                    onClicked: accentPopover.openAt(customDot, root.accentNow)
                    Text {
                        visible: root.accentId !== "custom"
                        anchors.centerIn: parent
                        text: ""
                        color: Appearance.colors.textSecondary
                        font.family: Appearance.fonts.primary
                        font.pixelSize: Appearance.fonts.sizes.sm
                    }
                    YColorPopover {
                        id: accentPopover
                        onEdited: c => root.setAccent(c)
                    }
                }
            }
        }

        SettingsRow {
            path: root.colorsPath + "shellSurface"
            extraPaths: [root.colorsPath + "shellSurfaceElevated", root.colorsPath + "windowSurface"]
            title: I18n.tr("appearance.glass.label")
            description: I18n.tr("appearance.glass.description")
            YSlider {
                from: 30
                to: 100
                unit: I18n.tr("common.unit.percent")
                value: Math.round(root.alphaOf(root.colorsPath + "shellSurface") * 100)
                onCommitted: v => root.setGlass(v)
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("appearance.group.text")

        SettingsRow {
            path: "appearance.fonts.ui"
            title: I18n.tr("appearance.font.ui.label")
            description: I18n.tr("appearance.font.ui.description")
            YFontPicker {
                value: Settings.get("appearance.fonts.ui")
                placeholder: I18n.tr("appearance.font.search")
                onPicked: f => Settings.set("appearance.fonts.ui", f)
            }
        }
        SettingsRow {
            path: "appearance.fonts.primary"
            title: I18n.tr("appearance.font.mono.label")
            description: I18n.tr("appearance.font.mono.description")
            YFontPicker {
                value: Settings.get("appearance.fonts.primary")
                placeholder: I18n.tr("appearance.font.search")
                onPicked: f => Settings.set("appearance.fonts.primary", f)
            }
        }
        SettingsRow {
            path: "appearance.fonts.sizes.xs"
            extraPaths: root.sizePaths
            title: I18n.tr("appearance.textSize.label")
            description: root.sizeId === "custom" ? I18n.tr("appearance.textSize.custom") : I18n.tr("appearance.textSize.description")
            YSegmented {
                value: root.sizeId
                options: ["small", "normal", "large"].map(id => ({
                    value: id,
                    label: I18n.tr("appearance.textSize." + id)
                }))
                onPicked: v => root.setTextSize(v)
            }
        }
    }

    SettingsGroup {
        NavRow {
            title: I18n.tr("appearance.themes.title")
            description: I18n.tr("appearance.themes.description")
            target: "appearance/themes"
            summary: ThemeService.activeTheme ? ThemeService.activeTheme.name : ""
        }
        NavRow {
            title: I18n.tr("appearance.customize.title")
            description: I18n.tr("appearance.customize.description")
            target: "appearance/customize"
        }
    }

    overlays: [
        CreateThemeSheet {
            id: nameSheet
        }
    ]
}
