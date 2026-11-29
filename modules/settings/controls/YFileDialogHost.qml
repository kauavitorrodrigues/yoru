import QtQuick
import QtQuick.Dialogs
import Quickshell
import "../../common"
import "../../../services"
import "../helpers/paths.js" as Paths
import "../consts/dialogs.js" as DialogConsts

// On-demand native dialog for actions that are not a path field (YPathPicker is the
// field + button control). Call pick() and listen for chosen(path); a cancelled
// dialog emits nothing. The dialog only exists while open.
//
//   YFileDialogHost { id: dlg; onChosen: p => ... }
//   dlg.pick({ mode: "save", title: "...", name: "backup.json", filters: ["JSON (*.json)"] })
//
// mode: "open" | "save" | "folder". Paths come back plain (no file://).
Item {
    id: root

    property var request: ({})
    signal chosen(string path)

    readonly property string home: Quickshell.env("HOME") ?? ""

    function pick(req) {
        root.request = req;
        loader.active = false;
        loader.active = true;
    }

    Loader {
        id: loader
        active: false
        sourceComponent: root.request.mode === DialogConsts.FileDialogMode.FOLDER ? folderDialog : fileDialog
        onLoaded: item.open()
    }

    Component {
        id: folderDialog
        FolderDialog {
            title: root.request.title ?? ""
            currentFolder: "file://" + (root.request.folder ?? root.home)
            onAccepted: {
                root.chosen(Paths.fromFileUrl(selectedFolder));
                loader.active = false;
            }
            onRejected: loader.active = false
        }
    }

    Component {
        id: fileDialog
        FileDialog {
            title: root.request.title ?? ""
            fileMode: root.request.mode === DialogConsts.FileDialogMode.SAVE ? FileDialog.SaveFile : FileDialog.OpenFile
            nameFilters: root.request.filters ?? []
            currentFolder: "file://" + (root.request.folder ?? root.home)
            Component.onCompleted: if (root.request.name)
                selectedFile = "file://" + (root.request.folder ?? root.home) + "/" + root.request.name
            onAccepted: {
                root.chosen(Paths.fromFileUrl(selectedFile));
                loader.active = false;
            }
            onRejected: loader.active = false
        }
    }
}
