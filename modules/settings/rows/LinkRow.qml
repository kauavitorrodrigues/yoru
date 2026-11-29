import QtQuick
import "../controls"

// Row with a button that opens an external URL.
SettingsRow {
    id: root

    property string url
    property string buttonText
    property string glyph: "" // external-link icon by default

    YButton {
        text: root.buttonText
        glyph: root.glyph
        onClicked: Qt.openUrlExternally(root.url)
    }
}
