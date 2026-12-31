import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    property var data: ({ cpu: null, memory: null, storage: null, batteries: [], errors: [] })
    property string error: ""
    function percent(value) {
        return value === null || value === undefined ? "—" : Math.round(value) + "%";
    }
    Process {
        id: reader
        command: ["python3", decodeURIComponent(Qt.resolvedUrl("../scripts/metrics.py").toString().replace(/^file:\/\//, ""))]
        running: true
        stdout: SplitParser {
            onRead: line => {
                try {
                    root.data = JSON.parse(line);
                    root.error = root.data.errors.join("\n");
                } catch (error) {
                    root.error = "Invalid metrics response: " + error;
                }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: if (text.trim()) root.error = text.trim()
        }
        onExited: {
            root.data = { cpu: null, memory: null, storage: null, batteries: [], errors: [] };
            root.error = "Metrics helper stopped; retrying…";
            restart.start();
        }
    }
    Timer {
        id: restart
        interval: 5000
        onTriggered: reader.running = true
    }
}
