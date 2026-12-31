import QtQuick
import QtQuick.Controls

Button {
    id: root
    implicitHeight: 26
    padding: 8
    topPadding: 4
    bottomPadding: 4
    font.pixelSize: 13
    contentItem: Text {
        text: root.text
        font: root.font
        color: root.highlighted ? "#111827" : "#e5e7eb"
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        textFormat: Text.PlainText
        elide: Text.ElideRight
    }
    background: Rectangle {
        radius: 7
        color: root.highlighted ? "#93c5fd" : root.hovered ? "#374151" : "#1f2937"
        border.color: root.activeFocus ? "#93c5fd" : "transparent"
    }
}
