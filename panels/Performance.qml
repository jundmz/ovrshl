import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: root
    required property var metrics
    spacing: 16
    Repeater {
        model: [
            { name: "CPU", value: root.metrics.data.cpu },
            { name: "Memory", value: root.metrics.data.memory?.percent },
            { name: "Storage · /", value: root.metrics.data.storage?.percent }
        ]
        ColumnLayout {
            required property var modelData
            Layout.fillWidth: true
            Label { text: modelData.name + "   " + root.metrics.percent(modelData.value) }
            ProgressBar { Layout.fillWidth: true; from: 0; to: 100; value: modelData.value ?? 0 }
        }
    }
    Repeater {
        model: root.metrics.data.batteries
        Label { required property var modelData; text: modelData.name + "   " + modelData.percent + "% · " + modelData.status }
    }
    Label { visible: root.metrics.data.batteries.length === 0; text: "No readable battery detected"; opacity: 0.7 }
    Label { Layout.fillWidth: true; text: root.metrics.error; visible: text !== ""; wrapMode: Text.WordWrap; color: "#fca5a5" }
    Item { Layout.fillHeight: true }
    Label { text: "Updated every 2 seconds. Memory excludes reclaimable cache."; opacity: 0.7 }
}
