import QtQuick
import Quickshell
import Quickshell.Io
import "TextToolCatalog.js" as Catalog

Scope {
    id: root
    readonly property string processor: Quickshell.env("MSHELL_TEXT_PROCESSOR") || ""
    readonly property string destination: Quickshell.env("MSHELL_TEXT_DESTINATION") || ""
    readonly property bool externalAvailable: processor.startsWith("/") && destination.length > 0
    readonly property string helper: decodeURIComponent(Qt.resolvedUrl("../scripts/text_actions.py").toString().replace(/^file:\/\//, ""))
    property bool busy: false
    property string result: ""
    property string resultUrl: ""
    property string error: ""
    property string request: ""
    property string action: ""
    property bool received: false
    property bool cancelled: false
    readonly property var actions: Catalog.processingTools

    function clearResult() {
        result = "";
        resultUrl = "";
        error = "";
    }
    function run(actionId, text, language, consent) {
        if (busy) return;
        clearResult();
        const selected = actions.find(a => a.id === actionId);
        if (!selected) { error = "Unknown action."; return; }
        if (!text.trim() || text.length > 16000) {
            error = "Enter between 1 and 16,000 characters."; return;
        }
        if (selected.external && (!externalAvailable || !consent)) {
            error = "Configure an external processor and explicitly allow this request first."; return;
        }
        if (actionId === "translate" && (!language.trim() || language.length > 80)) {
            error = "Enter a target language (1–80 characters)."; return;
        }
        action = actionId;
        request = JSON.stringify({ version: 1, action: actionId, text: text,
                                   options: actionId === "translate" ? { language: language } : {} });
        received = false;
        cancelled = false;
        busy = true;
        worker.command = selected.external ? [processor] : ["python3", helper];
        worker.stdinEnabled = true;
        deadline.restart();
        startupCheck.restart();
        worker.running = true;
    }
    function cancel(message) {
        if (!busy) return;
        cancelled = true;
        request = "";
        startupCheck.stop();
        result = "";
        resultUrl = "";
        error = message || "Cancelled. A request already sent cannot be recalled.";
        worker.signal(9);
        // Keep Run disabled until the old process exits, avoiding stale responses.
        if (!worker.running) { busy = false; deadline.stop(); }
    }
    function acceptResponse(data) {
        if (cancelled) return;
        if (received || data.length > 128000) {
            cancel("Invalid or oversized processor response."); return;
        }
        received = true;
        try {
            const response = JSON.parse(data);
            if (response.version !== 1 || typeof response.ok !== "boolean") throw new Error();
            if (!response.ok) {
                error = typeof response.error === "string" ? response.error.slice(0, 2000) : "Processing failed.";
                return;
            }
            if (typeof response.text !== "string" || response.text.length > 64000) throw new Error();
            result = response.text;
            // Only the built-in image-search action may expose a browser link.
            if (action === "image_search" && typeof response.url === "string"
                    && response.url.startsWith("https://www.google.com/search?")) {
                resultUrl = response.url;
            }
        } catch (_) {
            error = "Invalid processor response (expected version 1 JSON).";
        }
    }

    Process {
        id: worker
        onStarted: {
            startupCheck.stop();
            write(root.request + "\n");
            stdinEnabled = false;
            root.request = "";
        }
        stdout: SplitParser { onRead: data => root.acceptResponse(data) }
        // Do not log potentially sensitive processor diagnostics or input.
        onExited: (exitCode, exitStatus) => {
            deadline.stop();
            startupCheck.stop();
            root.busy = false;
            root.request = "";
            if (!root.cancelled && (exitCode !== 0 || exitStatus !== 0 || !root.received)) {
                root.result = "";
                root.resultUrl = "";
                root.error = "Processor failed or returned no response. Check its installation and configuration.";
            }
        }
    }
    Timer {
        id: startupCheck
        interval: 1500
        onTriggered: {
            if (root.busy && !worker.running)
                root.cancel("Could not start the processor. Check its path, executable permission and interpreter.");
        }
    }
    Timer {
        id: deadline
        interval: 65000
        onTriggered: root.cancel("Processing timed out. A request already sent cannot be recalled.")
    }
    Component.onDestruction: worker.signal(9)
}
