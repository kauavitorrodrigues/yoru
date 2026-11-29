import QtQuick
import "../controls"
import "../../../services"
import "../consts/dialogs.js" as DialogConsts

// Folder or file setting with a native "Choose..." dialog (see YPathPicker for
// the full API). Stores an absolute path in `path` (e.g. "modules.wallpaper.directory").
//   PathRow { path: "..."; title: ...; mode: "file"; nameFilters: ["Images (*.png *.jpg)"] }
SettingsRow {
    id: root

    property string placeholder
    property string mode: DialogConsts.PathPickerMode.FOLDER
    property var nameFilters: []
    property string dialogTitle

    YPathPicker {
        value: String(Settings.get(root.path) ?? "")
        placeholder: root.placeholder
        mode: root.mode
        nameFilters: root.nameFilters
        dialogTitle: root.dialogTitle
        onPicked: p => Settings.set(root.path, p)
    }
}
