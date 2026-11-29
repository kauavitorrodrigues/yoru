import QtQuick
import QtQuick.Dialogs
import Quickshell
import "../../common"
import "../../../services"
import "../helpers/paths.js" as Paths
import "../consts/dialogs.js" as DialogConsts

// Path field + trailing "Choose..." button that opens a native dialog.
//
// API (use PathRow in rows/ for a setting-bound row; this is the bare control):
//   string value          current absolute path ("" = unset). Shown with $HOME as "~".
//   string mode           "folder" (default) or "file"
//   var    nameFilters    file mode only, e.g. ["Images (*.png *.jpg *.jpeg *.webp *.gif)"]
//   string placeholder    text shown when value is empty
//   string dialogTitle    title of the dialog (defaults to a translated one)
//   bool   mono           monospace text (default false)
//   signal picked(string path)   emitted with a plain absolute path (no file://,
//                                no "~") when the user chooses via the dialog OR
//                                commits typed text (typed "~" is expanded).
//
// Example:
//   YPathPicker { value: x; mode: "file"; nameFilters: ["Images (*.png *.jpg)"]; onPicked: p => x = p }
Row {
    id: root

    property string value
    property string mode: DialogConsts.PathPickerMode.FOLDER
    property var nameFilters: []
    property string placeholder
    property string dialogTitle
    property bool mono: false
    signal picked(string path)

    readonly property var cfg: Appearance.sizing.settings
    readonly property string home: Quickshell.env("HOME") ?? ""
    readonly property bool fileMode: mode === DialogConsts.PathPickerMode.FILE

    function abbreviate(p) {
        if (home.length > 0 && (p === home || p.startsWith(home + "/")))
            return "~" + p.substring(home.length);
        return p;
    }
    function expand(p) {
        if (p === "~")
            return home;
        if (p.startsWith("~/"))
            return home + p.substring(1);
        return p;
    }

    spacing: cfg.rowPaddingY

    YTextField {
        text: root.abbreviate(root.value)
        placeholder: root.placeholder
        mono: root.mono
        width: root.cfg.sliderWidth + root.cfg.menuMinWidth // paths are long
        onCommitted: t => {
            const p = root.expand(t.trim());
            if (p !== root.value)
                root.picked(p);
        }
    }

    YButton {
        glyph: root.fileMode ? "\uf15b" : "\uf07b"
        text: I18n.tr("common.choose")
        onClicked: loader.active = true
    }

    // The dialog is only created on demand and dropped once it closes.
    Loader {
        id: loader
        active: false
        sourceComponent: root.fileMode ? fileDialog : folderDialog
        onLoaded: item.open()
    }

    Component {
        id: folderDialog
        FolderDialog {
            title: root.dialogTitle.length > 0 ? root.dialogTitle : I18n.tr("common.chooseFolder")
            currentFolder: root.value.length > 0 ? "file://" + root.value : "file://" + root.home
            onAccepted: {
                root.picked(Paths.fromFileUrl(selectedFolder));
                loader.active = false;
            }
            onRejected: loader.active = false
        }
    }

    Component {
        id: fileDialog
        FileDialog {
            title: root.dialogTitle.length > 0 ? root.dialogTitle : I18n.tr("common.chooseFile")
            nameFilters: root.nameFilters
            currentFolder: {
                const v = root.value;
                const i = v.lastIndexOf("/");
                return "file://" + (i > 0 ? v.substring(0, i) : root.home);
            }
            onAccepted: {
                root.picked(Paths.fromFileUrl(selectedFile));
                loader.active = false;
            }
            onRejected: loader.active = false
        }
    }
}
