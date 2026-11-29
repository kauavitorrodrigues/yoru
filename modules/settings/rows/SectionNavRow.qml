import QtQuick
import "../../../services"

// NavRow to a subpage that edits one settings section (the size pages): the
// summary says whether that section still has its default values.
NavRow {
    property string section

    summary: Settings.isSectionDefault(section) ? I18n.tr("common.default") : I18n.tr("common.custom")
}
