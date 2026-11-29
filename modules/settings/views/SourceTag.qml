import QtQuick
import "../../common"
import "../../../services"

// Tag shown beside an override control: where the effective value comes from.
Tag {
    property bool custom: false

    filled: custom
    tone: custom ? Appearance.colors.modified : Appearance.colors.textMuted
    label: custom ? I18n.tr("performance.tag.custom") : I18n.tr("performance.tag.fromProfile")
}
