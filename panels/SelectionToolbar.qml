import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../services" as Services

PanelWindow {
    id: root
    required property var workspaces
    property bool opened: false
    property string outputName: ""
    property string snapshot: ""
    property string notice: ""
    property string detailAction: ""
    property bool editingTools: false
    property bool awaitingPointer: false
    property bool hasPointer: false
    property real pointerX: 0
    property real pointerY: 0
    readonly property bool capturing: capture.busy
    readonly property var enabledTools: settings.tools
    readonly property bool processing: details.item?.busy ?? false
    readonly property bool geometryValid: bubble.x >= 0 && bubble.y >= 0
        && bubble.x + bubble.width <= width && bubble.y + bubble.height <= height

    screen: Quickshell.screens.find(s => s.name === outputName) || Quickshell.screens[0] || null
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: 0
    visible: opened && Quickshell.screens.length > 0
    focusable: true
    color: "transparent"

    function dismiss() {
        opened = false;
        awaitingPointer = false;
        pointerDeadline.stop();
        capture.cancel();
        detailAction = "";
        snapshot = "";
        notice = "";
        editingTools = false;
    }
    function toggle(source) {
        if (opened || capture.busy) { dismiss(); return; }
        outputName = workspaces.focusedOutput || Quickshell.screens[0]?.name || "";
        hasPointer = false;
        // Read before mapping/focusing our window, preserving the source selection.
        capture.start(source);
    }
    function locate(x, y) {
        if (!opened || !awaitingPointer || !Number.isFinite(x) || !Number.isFinite(y)) return;
        pointerX = x;
        pointerY = y;
        hasPointer = true;
        awaitingPointer = false;
    }
    function choose(id) {
        if (processing) return;
        if (details.item) snapshot = details.item.currentText;
        if (id === "copy") {
            Quickshell.clipboardText = snapshot;
            notice = "Copied to clipboard.";
        } else {
            editingTools = false;
            if (details.item) details.item.selectTool(id, true);
            detailAction = id;
        }
    }
    function showTools() {
        if (processing) return;
        if (details.item) snapshot = details.item.currentText;
        detailAction = "";
        editingTools = !editingTools;
    }
    function paste() {
        if (processing) return;
        const text = Quickshell.clipboardText;
        if (text.length > 16000) { notice = "Clipboard text is too large (maximum 16,000 characters)."; return; }
        snapshot = text;
        if (details.item) details.item.currentText = text;
        notice = text.trim() ? "Clipboard pasted locally. Choose a tool." : "Clipboard has no text. Paste with Ctrl+V in the text panel instead.";
    }

    Services.SelectionCapture {
        id: capture
        onCaptured: (text, message) => {
            root.snapshot = text;
            root.notice = message;
            root.awaitingPointer = true;
            root.opened = true;
            pointerDeadline.restart();
        }
    }
    Services.ToolbarSettings { id: settings }
    Timer { id: pointerDeadline; interval: 250; onTriggered: root.awaitingPointer = false }

    Item {
        anchors.fill: parent
        // Observe only pointer events delivered to this explicitly opened surface.
        // No global mouse monitoring or compositor configuration is needed.
        HoverHandler {
            onHoveredChanged: if (hovered) root.locate(point.position.x, point.position.y)
            onPointChanged: if (hovered) root.locate(point.position.x, point.position.y)
        }
        MouseArea { anchors.fill: parent; onClicked: root.dismiss() }
        Pane {
            id: bubble
            width: Math.max(0, Math.min(660, root.width - 24))
            height: Math.max(0, Math.min(root.height - 24, root.detailAction ? 650 : content.implicitHeight + 24))
            x: Math.max(0, Math.min(root.width - width - 12,
                root.hasPointer ? (root.pointerX + 12 + width <= root.width - 12
                    ? root.pointerX + 12 : root.pointerX - width - 12) : (root.width - width) / 2))
            y: Math.max(0, Math.min(root.height - height - 12,
                root.hasPointer ? (root.pointerY + 12 + height <= root.height - 12
                    ? root.pointerY + 12 : root.pointerY - height - 12) : (root.height - height) / 2))
            padding: 12
            clip: true
            palette.window: "#111827"
            palette.base: "#1f2937"
            palette.button: "#374151"
            palette.text: "#f3f4f6"
            palette.windowText: "#f3f4f6"
            palette.buttonText: "#f3f4f6"
            palette.highlight: "#2563eb"
            palette.highlightedText: "#ffffff"
            background: Rectangle { color: "#111827"; radius: 12; border.color: "#64748b" }
            MouseArea { anchors.fill: parent }
            ColumnLayout {
                id: content
                anchors.fill: parent
                spacing: 8
                RowLayout {
                    Label { text: "Text tools"; font.bold: true }
                    Item { Layout.fillWidth: true }
                    Button { text: "Paste clipboard"; enabled: !root.processing; onClicked: root.paste() }
                    Button {
                        text: "Tools…"
                        enabled: !root.processing
                        onClicked: root.showTools()
                    }
                    Button { text: "Close"; onClicked: root.dismiss() }
                }
                Label {
                    Layout.fillWidth: true
                    text: root.notice
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                }
                Label {
                    visible: root.detailAction === "" && root.snapshot.length > 0
                    Layout.fillWidth: true
                    text: root.snapshot
                    textFormat: Text.PlainText
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    wrapMode: Text.WordWrap
                    color: "#cbd5e1"
                }
                Flow {
                    Layout.fillWidth: true
                    Layout.preferredHeight: implicitHeight
                    spacing: 6
                    Repeater {
                        model: settings.tools
                        Button {
                            required property string modelData
                            text: settings.catalog.find(t => t.id === modelData)?.name || modelData
                            enabled: !root.processing && (details.item ? details.item.currentText.trim().length > 0 : root.snapshot.trim().length > 0)
                            onClicked: root.choose(modelData)
                        }
                    }
                }
                Label { visible: settings.tools.length === 0; text: "No tools enabled. Use Tools… to add some." }
                ScrollView {
                    id: toolsScroll
                    visible: root.editingTools
                    Layout.fillWidth: true
                    Layout.preferredHeight: 220
                    contentWidth: availableWidth
                    ColumnLayout {
                        width: toolsScroll.availableWidth
                        Repeater {
                            model: settings.orderedCatalog
                            RowLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                CheckBox {
                                    Layout.fillWidth: true
                                    text: modelData.name
                                    checked: settings.tools.includes(modelData.id)
                                    enabled: !settings.busy
                                    onClicked: settings.enableTool(modelData.id, checked)
                                }
                                Button {
                                    text: "↑"
                                    enabled: !settings.busy && settings.tools.indexOf(modelData.id) > 0
                                    onClicked: settings.moveTool(modelData.id, -1)
                                }
                                Button {
                                    text: "↓"
                                    enabled: !settings.busy && settings.tools.includes(modelData.id)
                                        && settings.tools.indexOf(modelData.id) < settings.tools.length - 1
                                    onClicked: settings.moveTool(modelData.id, 1)
                                }
                            }
                        }
                    }
                }
                RowLayout {
                    visible: root.editingTools
                    Button { text: "Save tools"; enabled: !settings.busy; onClicked: settings.execute("save") }
                    Button { text: "Defaults"; enabled: !settings.busy; onClicked: settings.defaults() }
                    Label { text: settings.message; textFormat: Text.PlainText; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                }
                Loader {
                    id: details
                    active: root.detailAction !== ""
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: active
                    sourceComponent: Component {
                        TextActions {
                            initialText: root.snapshot
                            initialAction: root.detailAction
                            runOnOpen: true
                            compact: true
                        }
                    }
                }
            }
        }
    }
    Shortcut { sequence: "Escape"; enabled: root.visible; onActivated: root.dismiss() }
}
