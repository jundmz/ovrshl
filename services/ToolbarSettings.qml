import QtQuick
import Quickshell
import Quickshell.Io
import "TextToolCatalog.js" as Catalog

Scope {
    id: root
    readonly property var catalog: Catalog.allTools
    property var tools: Catalog.defaults.slice()
    readonly property var orderedCatalog: tools.map(id => catalog.find(t => t.id === id))
        .concat(catalog.filter(t => !tools.includes(t.id)))
    property bool busy: false
    property string message: ""
    property string operation: "load"
    property bool received: false
    readonly property string helper: decodeURIComponent(Qt.resolvedUrl("../scripts/toolbar_settings.py").toString().replace(/^file:\/\//, ""))

    function enableTool(id, enabled) {
        if (busy || !catalog.some(t => t.id === id)) return;
        const next = tools.filter(tool => tool !== id);
        if (enabled) next.push(id);
        tools = next;
        message = "Unsaved changes";
    }
    function moveTool(id, direction) {
        if (busy) return;
        const next = tools.slice();
        const from = next.indexOf(id);
        const to = from + direction;
        if (from < 0 || to < 0 || to >= next.length) return;
        next.splice(from, 1);
        next.splice(to, 0, id);
        tools = next;
        message = "Unsaved changes";
    }
    function defaults() {
        if (busy) return;
        tools = Catalog.defaults.slice();
        message = "Unsaved changes";
    }
    function execute(op) {
        if (busy) return;
        operation = op;
        busy = true;
        received = false;
        worker.command = ["python3", helper, op];
        worker.stdinEnabled = op === "save";
        deadline.restart();
        worker.running = true;
    }
    Process {
        id: worker
        onStarted: {
            if (root.operation === "save") {
                write(JSON.stringify({ version: 1, tools: root.tools }) + "\n");
                stdinEnabled = false;
            }
        }
        stdout: SplitParser {
            onRead: data => {
                root.received = true;
                try {
                    const response = JSON.parse(data);
                    if (!response.ok) { root.message = response.error || "Toolbar settings failed."; return; }
                    if (!Array.isArray(response.tools) || response.tools.length > root.catalog.length
                            || response.tools.some((id, index) => !root.catalog.some(t => t.id === id)
                                || response.tools.indexOf(id) !== index)) throw new Error();
                    root.tools = response.tools;
                    root.message = root.operation === "save" ? "Tools saved" : "";
                } catch (_) { root.message = "Invalid toolbar settings response."; }
            }
        }
        onExited: (code, status) => {
            deadline.stop();
            root.busy = false;
            if (code !== 0 || status !== 0 || !root.received)
                root.message = "Toolbar settings helper failed; current tools kept.";
        }
    }
    Timer {
        id: deadline
        interval: 5000
        onTriggered: {
            worker.signal(9);
            root.busy = false;
            root.message = "Toolbar settings helper timed out.";
        }
    }
    Component.onCompleted: execute("load")
}
