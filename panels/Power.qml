import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Io

ColumnLayout {
    id: root
    property string pending: ""
    property string error: ""
    readonly property var verbs: ({ "Sleep": "suspend", "Reboot": "reboot", "Shutdown": "poweroff" })
    spacing: 16
    Label { text: "Session power"; font.pixelSize: 20 }
    Label { Layout.fillWidth: true; text: "Save your work first. Sleep also requires a separately configured screen locker."; wrapMode: Text.WordWrap }
    RowLayout {
        Repeater {
            model: ["Sleep", "Reboot", "Shutdown"]
            Button {
                required property string modelData
                text: modelData
                enabled: !process.running
                onClicked: { root.pending = modelData; root.error = ""; }
            }
        }
    }
    Label { visible: root.pending !== ""; text: "Confirm " + root.pending.toLowerCase() + "?"; font.bold: true }
    RowLayout {
        visible: root.pending !== ""
        Button { text: "Cancel"; enabled: !process.running; onClicked: root.pending = "" }
        Button {
            text: "Confirm " + root.pending
            enabled: !process.running
            onClicked: {
                const verb = root.verbs[root.pending];
                if (!verb) return;
                process.command = ["systemctl", verb];
                process.running = true;
                root.pending = "";
            }
        }
    }
    Label { Layout.fillWidth: true; text: root.error; color: "#fca5a5"; wrapMode: Text.WordWrap }
    Item { Layout.fillHeight: true }
    Process {
        id: process
        stderr: StdioCollector { onStreamFinished: root.error = text.trim() }
        onExited: (code, status) => {
            if (code !== 0 && !root.error) root.error = "Power action failed (exit " + code + "). Check logind/polkit permissions.";
        }
    }
}
