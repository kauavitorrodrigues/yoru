import QtQuick
import Quickshell
import Quickshell.Io
import "../../common"
import "../../../services"
import "../controls"
import "../rows"
import "../state"
import "../scaffold"
import "../sheets"
import "../helpers/json.js" as JsonHelpers
import "../helpers/settingsImport.js" as SettingsImport
import "../consts/dialogs.js" as DialogConsts
import "../consts/advanced.js" as AdvancedConsts

Item {
    id: root

    readonly property var cfg: Appearance.sizing.settings
    readonly property string home: Quickshell.env("HOME") ?? ""
    readonly property string filePath: Settings.filePath
    readonly property string fileDir: filePath.substring(0, filePath.lastIndexOf("/"))
    readonly property string shownPath: home.length > 0 && filePath.startsWith(home + "/") ? "~" + filePath.substring(home.length) : filePath
    readonly property var sections: ["general", "profile", "layout", "modules", "appearance", "performance"]

    // Import plan: { changes: {path: value}, count, skipped, unknown }
    property var plan: ({
        "changes": {},
        "count": 0,
        "skipped": 0,
        "unknown": 0
    })

    function formatSize(bytes) {
        if (bytes < 0)
            return "";
        if (bytes === 0)
            return I18n.tr("advanced.cache.empty");
        if (bytes < 1024 * 1024)
            return I18n.tr("advanced.cache.kb", {
                "value": I18n.formatNumber(Math.max(1, bytes / 1024), 0)
            });
        return I18n.tr("advanced.cache.mb", {
            "value": I18n.formatNumber(bytes / (1024 * 1024), 1)
        });
    }


    // Reads the parsed file into a plan: which known settings change, which have the
    // wrong type (skipped) and how many keys are not settings at all (ignored).
    function analyze(text) {
        let data;
        try {
            data = JSON.parse(text);
        } catch (e) {
            data = null;
        }
        if (!JsonHelpers.isObject(data)) {
            SettingsState.showToast(I18n.tr("advanced.import.invalid"));
            return;
        }
        const known = {};
        const changes = {};
        let skipped = 0;
        for (const section of sections) {
            for (const path of Settings.leavesOf(section)) {
                known[path] = true;
                const v = JsonHelpers.lookup(data, path);
                if (v === undefined)
                    continue;
                const r = SettingsImport.validate(path, Settings.defaultValue(path), v, I18n.languages);
                if (!r.ok) {
                    skipped++;
                    continue;
                }
                const cur = Settings.get(path);
                if (!Settings._equal(cur, r.value))
                    changes[path] = r.value;
            }
        }
        let unknown = 0;
        for (const path of JsonHelpers.leavesOfJson(data, "", [])) {
            if (!known[path])
                unknown++;
        }
        const count = Object.keys(changes).length;
        root.plan = {
            "changes": changes,
            "count": count,
            "skipped": skipped,
            "unknown": unknown
        };
        const lines = [];
        lines.push(count > 0 ? I18n.trn("advanced.import.sheet.willChange", count) : I18n.tr("advanced.import.sheet.nothing"));
        if (skipped > 0)
            lines.push(I18n.trn("advanced.import.sheet.skipped", skipped));
        if (unknown > 0)
            lines.push(I18n.trn("advanced.import.sheet.unknown", unknown));
        importSheet.lines = lines;
        importSheet.open();
    }

    function applyImport() {
        const paths = Object.keys(plan.changes);
        const snap = Settings.snapshot(paths);
        for (const p of paths)
            Settings.set(p, plan.changes[p]);
        SettingsState.showToast(I18n.trn("advanced.import.done", paths.length), snap, SettingsState.longToastMs);
    }

    Component.onCompleted: ImageCache.refreshUsage()

    SettingsPage {
        anchors.fill: parent

        SettingsGroup {
            title: I18n.tr("advanced.group.file")

            SettingsRow {
                title: I18n.tr("advanced.file.label")
                description: I18n.tr("advanced.file.description")
                Row {
                    spacing: root.cfg.rowPaddingY
                    YButton {
                        glyph: ""
                        text: I18n.tr("advanced.file.open")
                        onClicked: Qt.openUrlExternally("file://" + root.filePath)
                    }
                    YButton {
                        glyph: ""
                        text: I18n.tr("advanced.file.showInFolder")
                        onClicked: Qt.openUrlExternally("file://" + root.fileDir)
                    }
                }
            }

            Item {
                width: parent.width
                height: pathText.implicitHeight + root.cfg.rowPaddingY * 2
                Hairline {}
                Text {
                    id: pathText
                    anchors.left: parent.left
                    anchors.leftMargin: root.cfg.rowPaddingX
                    anchors.right: parent.right
                    anchors.rightMargin: root.cfg.rowPaddingX
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideMiddle
                    text: root.shownPath
                    color: Appearance.colors.textSecondary
                    font.family: Appearance.fonts.primary
                    font.pixelSize: Appearance.fonts.sizes.sm
                }
            }

            SettingsRow {
                title: I18n.tr("advanced.reload.label")
                description: I18n.tr("advanced.reload.description")
                YButton {
                    glyph: ""
                    text: I18n.tr("advanced.reload.button")
                    onClicked: {
                        Settings.reload();
                        SettingsState.showToast(I18n.tr("advanced.reload.done"));
                    }
                }
            }

            SettingsRow {
                title: I18n.tr("advanced.export.label")
                description: I18n.tr("advanced.export.description")
                YButton {
                    glyph: ""
                    text: I18n.tr("advanced.export.button")
                    onClicked: dialogs.pick({
                        "mode": DialogConsts.FileDialogMode.SAVE,
                        "title": I18n.tr("advanced.export.dialogTitle"),
                        "name": I18n.tr("advanced.export.fileName"),
                        "filters": [I18n.tr("advanced.import.filter") + " (*.json)"],
                        "purpose": AdvancedConsts.FilePurpose.EXPORT
                    })
                }
            }

            SettingsRow {
                title: I18n.tr("advanced.import.label")
                description: I18n.tr("advanced.import.description")
                YButton {
                    glyph: ""
                    text: I18n.tr("advanced.import.button")
                    onClicked: dialogs.pick({
                        "mode": DialogConsts.FileDialogMode.OPEN,
                        "title": I18n.tr("advanced.import.dialogTitle"),
                        "filters": [I18n.tr("advanced.import.filter") + " (*.json)"],
                        "purpose": AdvancedConsts.FilePurpose.IMPORT
                    })
                }
            }
        }

        SettingsGroup {
            title: I18n.tr("advanced.group.reset")

            SettingsRow {
                title: I18n.tr("advanced.restore.label")
                description: I18n.tr("advanced.restore.description")
                YButton {
                    glyph: ""
                    text: I18n.tr("advanced.restore.button")
                    danger: true
                    onClicked: restoreSheet.open()
                }
            }
        }

        SettingsGroup {
            title: I18n.tr("advanced.group.cache")

            SettingsRow {
                title: I18n.tr("advanced.cache.label")
                description: I18n.tr("advanced.cache.description")
                Row {
                    spacing: root.cfg.rowGap
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.formatSize(ImageCache.usageBytes)
                        color: Appearance.colors.textSecondary
                        font.family: Appearance.fonts.ui
                        font.features: ({"tnum": 1})
                        font.pixelSize: Appearance.fonts.sizes.sm
                    }
                    YButton {
                        glyph: ""
                        text: I18n.tr("advanced.cache.clear")
                        enabled: ImageCache.usageBytes !== 0
                        onClicked: {
                            ImageCache.clearAll();
                            SettingsState.showToast(I18n.tr("advanced.cache.cleared"));
                        }
                    }
                }
            }
        }
    }

    ConfirmSheet {
        id: importSheet
        title: I18n.tr("advanced.import.sheet.title")
        confirmText: I18n.tr("advanced.import.sheet.confirm")
        confirmEnabled: root.plan.count > 0
        onConfirmed: root.applyImport()
    }

    ConfirmSheet {
        id: restoreSheet
        title: I18n.tr("advanced.restore.sheet.title")
        message: I18n.tr("advanced.restore.sheet.message")
        confirmText: I18n.tr("advanced.restore.sheet.confirm")
        danger: true
        onConfirmed: SettingsState.restoreDefaults(root.sections, true)
    }

    YFileDialogHost {
        id: dialogs
        onChosen: path => {
            if (request.purpose === AdvancedConsts.FilePurpose.EXPORT) {
                exportProc.dest = path;
                exportProc.running = true;
            } else {
                importFile.path = "";
                importFile.path = path;
            }
        }
    }

    FileView {
        id: importFile
        blockLoading: true
        onLoaded: root.analyze(text())
        onLoadFailed: if (path.length > 0)
            SettingsState.showToast(I18n.tr("advanced.import.unreadable"))
    }

    Process {
        id: exportProc
        property string dest
        command: ["cp", "-f", "--", root.filePath, dest]
        onExited: code => SettingsState.showToast(I18n.tr(code === 0 ? "advanced.export.done" : "advanced.export.failed"))
    }
}
