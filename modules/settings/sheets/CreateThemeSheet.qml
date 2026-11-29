import QtQuick
import "../../../services"
import "../state"

// Asks for a name and saves the current look as a new user theme.
// Open it with `open("")`. Used by the Appearance and Themes pages.
ConfirmSheet {
    input: true
    title: I18n.tr("themes.new.title")
    message: I18n.tr("themes.new.message")
    inputPlaceholder: I18n.tr("themes.name.placeholder")
    confirmText: I18n.tr("themes.new.confirm")
    confirmEnabled: inputText.trim().length > 0
    onConfirmed: {
        ThemeService.create(inputText);
        SettingsState.showToast(I18n.tr("themes.created", {
            "name": inputText.trim()
        }));
    }
}
