import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    property var workspaces: []
    readonly property string focusedOutput: workspaces.find(w => w.focused)?.output ?? ""
    readonly property string helper: decodeURIComponent(Qt.resolvedUrl("../scripts/niri.py").toString().replace(/^file:\/\//, ""))
    function activate(id) { Quickshell.execDetached(["python3", helper, "--activate", String(id)]); }
    Process {
        id: reader
        command: ["python3", root.helper]
        running: true
        stdout: SplitParser {
            onRead: line => {
                try { root.workspaces = JSON.parse(line); }
                catch (error) { console.warn("Invalid niri workspace data:", error); }
            }
        }
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn(text.trim()) }
        onExited: { root.workspaces = []; restart.start(); }
    }
    Timer { id: restart; interval: 3000; onTriggered: reader.running = true }
}
