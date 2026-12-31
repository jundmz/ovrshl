import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import "../components"

ScrollView {
    id: root
    clip: true
    contentWidth: availableWidth
    ColumnLayout {
        width: root.availableWidth
        spacing: 16
        Repeater {
            model: [
                { title: "Output devices (speakers / headphones)", stream: false, sink: true },
                { title: "Input devices (microphones)", stream: false, sink: false },
                // Quickshell labels playback streams as sinks (PwNodeType.AudioOutStream).
                { title: "Applications · playback", stream: true, sink: true },
                { title: "Applications · recording", stream: true, sink: false }
            ]
            ColumnLayout {
                id: section
                required property var modelData
                readonly property var nodes: Pipewire.nodes.values.filter(n => n.audio && n.isStream === modelData.stream && n.isSink === modelData.sink)
                Layout.fillWidth: true
                Label { text: section.modelData.title; font.bold: true }
                Label { visible: section.nodes.length === 0; text: "No active nodes"; opacity: 0.6 }
                Repeater {
                    model: section.nodes
                    AudioNode { required property var modelData; node: modelData }
                }
            }
        }
        Label {
            Layout.fillWidth: true
            text: "Volume is limited to 100%. Applications appear while their audio streams exist. Per-app device routing is planned."
            wrapMode: Text.WordWrap
            opacity: 0.7
        }
    }
}
