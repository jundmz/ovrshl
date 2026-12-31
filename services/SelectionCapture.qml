import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    property bool busy: false
    property bool cancelled: false
    property var reply: null
    property string failure: ""
    readonly property string helper: decodeURIComponent(Qt.resolvedUrl("../scripts/selection.py").toString().replace(/^file:\/\//, ""))
    signal captured(string text, string message)

    function start(source) {
        if (busy || (source !== "primary" && source !== "clipboard")) return;
        busy = true;
        cancelled = false;
        reply = null;
        failure = "";
        reader.command = ["python3", helper, source];
        deadline.restart();
        reader.running = true;
    }
    function cancel() {
        cancelled = true;
        reader.signal(15);
        reply = null;
        deadline.stop();
        if (!reader.running) busy = false;
    }
    function finish() {
        if (!busy) return;
        busy = false;
        deadline.stop();
        const response = reply;
        reply = null;
        if (cancelled) return;
        if (response && response.ok && !failure) captured(response.text, "Selection captured locally. Choose a tool; nothing has been sent.");
        else captured("", failure || response?.error || "Selection capture failed. Use Paste clipboard instead.");
    }
    Process {
        id: reader
        stdout: SplitParser {
            onRead: data => {
                if (root.cancelled) return;
                try {
                    if (data.length > 128000) throw new Error();
                    const response = JSON.parse(data);
                    if (typeof response.ok !== "boolean" || typeof response.text !== "string"
                            || response.text.length > 16000) throw new Error();
                    root.reply = response;
                } catch (_) { root.failure = "Invalid selection response."; }
            }
        }
        onExited: (code, status) => {
            if ((code !== 0 || status !== 0) && !root.failure) root.failure = "Selection helper failed. Use Paste clipboard instead.";
            root.finish();
        }
    }
    Timer {
        id: deadline
        interval: 5000
        onTriggered: {
            root.failure = "Selection capture timed out. Use Paste clipboard instead.";
            reader.signal(15);
            if (!reader.running) root.finish();
        }
    }
    Component.onDestruction: reader.signal(15)
}
