import QtQuick
import "../../common"
import "../../../services"
import "../controls"
import "../rows"
import "../scaffold"
import "../views"

SettingsPage {
    id: root

    readonly property var languageOptions: {
        const out = [];
        const langs = I18n.languages;
        for (let i = 0; i < langs.length; i++)
            out.push({
                value: langs[i].code,
                label: langs[i].name
            });
        return out;
    }

    TopbarModeHero {}

    SettingsGroup {
        title: I18n.tr("general.group.window")

        KbdRow {
            title: I18n.tr("general.shortcut.label")
            description: I18n.tr("general.shortcut.description")
            keys: [I18n.tr("general.shortcut.super"), ","]
        }
    }

    SettingsGroup {
        visible: I18n.languages.length > 1
        title: I18n.tr("general.group.language")

        SelectRow {
            path: "general.language"
            title: I18n.tr("general.language.label")
            description: I18n.tr("general.language.description")
            options: root.languageOptions
        }
    }

    SettingsGroup {
        title: I18n.tr("general.group.about")

        LinkRow {
            title: I18n.tr("general.about.name")
            description: I18n.tr("general.about.description")
            buttonText: I18n.tr("general.about.github")
            glyph: "" // GitHub mark
            url: "https://github.com/kauavitorrodrigues/yoru"
        }
    }
}
