import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Services.Pipewire

ColumnLayout {
    id: root
    required property var node
    readonly property bool isDefault: node === Pipewire.defaultAudioSink || node === Pipewire.defaultAudioSource
    Layout.fillWidth: true
    PwObjectTracker { objects: [root.node] }
    Label {
        Layout.fillWidth: true
        text: (root.node.ready ? root.node.properties["application.name"] || "" : "")
              || root.node.description || root.node.name
        textFormat: Text.PlainText
        elide: Text.ElideRight
    }
    RowLayout {
        Layout.fillWidth: true
        Button {
            text: root.node.audio?.muted ? "Unmute" : "Mute"
            enabled: root.node.ready && root.node.audio !== null
            onClicked: root.node.audio.muted = !root.node.audio.muted
        }
        Slider {
            Layout.fillWidth: true
            from: 0
            to: 1
            value: root.node.audio?.volume ?? 0
            enabled: root.node.ready && root.node.audio !== null
            onMoved: root.node.audio.volume = value
        }
        Label {
            Layout.preferredWidth: 45
            text: Math.round((root.node.audio?.volume ?? 0) * 100) + "%"
        }
        Button {
            visible: !root.node.isStream
            enabled: !root.isDefault && root.node.ready
            text: root.isDefault ? "Default" : "Use"
            onClicked: {
                if (root.node.isSink) Pipewire.preferredDefaultAudioSink = root.node;
                else Pipewire.preferredDefaultAudioSource = root.node;
            }
        }
    }
}
