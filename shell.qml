//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "components"
import "panels"
import "services"

ShellRoot {
    id: root
    property string activePanel: ""
    property var panelScreen: null
    // Explicit names stay stable when focus changes; fall back on disconnect.
    readonly property var configuredMainMonitors: (Quickshell.env("OVRSHL_MAIN_MONITORS") || "")
        .split(",").map(name => name.trim()).filter(name => name.length > 0)
    readonly property var mainMonitors: {
        const connected = Quickshell.screens.filter(s => configuredMainMonitors.includes(s.name));
        return connected.length > 0 ? connected : Quickshell.screens.slice(0, 1);
    }
    readonly property var titles: ({
        palette: "Command palette", performance: "Performance", mixer: "Audio mixer",
        notifications: "Notifications", help: "Cheat sheet", power: "Power",
        text: "Text actions"
    })
    function openPanel(name, output) {
        if (name === "toolbar" || name === "clipboard-toolbar") {
            activePanel = "";
            selectionToolbar.toggle(name === "toolbar" ? "primary" : "clipboard");
            return;
        }
        if (!titles[name]) return;
        selectionToolbar.dismiss();
        panelScreen = output || Quickshell.screens.find(s => s.name === workspaceService.focusedOutput)
                      || Quickshell.screens[0] || null;
        activePanel = name;
    }
    function toggle(name) {
        if (activePanel === name) activePanel = "";
        else openPanel(name, null);
    }

    SystemClock { id: systemClock; precision: SystemClock.Minutes }
    Metrics { id: metricsService }
    Workspaces { id: workspaceService }
    SelectionToolbar { id: selectionToolbar; workspaces: workspaceService }
    Loader {
        id: notifications
        active: Quickshell.env("OVRSHL_NOTIFICATIONS") === "1"
        sourceComponent: Component {
            Notifications { onOpenRequested: root.openPanel("notifications", null) }
        }
    }
    Variants {
        id: bars
        model: Quickshell.screens
        delegate: Bar {
            required property var modelData
            screen: modelData
            mainMonitor: root.mainMonitors.some(s => s.name === modelData.name)
            workspaces: workspaceService
            metrics: metricsService
            clock: systemClock
            notificationCount: notifications.item?.notifications.values.length ?? 0
            onOpenPanel: (name, output) => root.openPanel(name, output)
        }
    }
    IpcHandler {
        target: "shell"
        function toggle(panel: string): void { root.toggle(panel); }
        function open(panel: string): void { root.openPanel(panel, null); }
        function toolbar(): void { root.openPanel("toolbar", null); }
        function clipboardToolbar(): void { root.openPanel("clipboard-toolbar", null); }
        function close(): void { root.activePanel = ""; selectionToolbar.dismiss(); }
        function status(): string {
            return JSON.stringify({
                panel: root.activePanel, screens: Quickshell.screens.length,
                bars: bars.instances.map(bar => ({
                    screen: bar.screen?.name || "", edge: bar.mainMonitor ? "bottom" : "left",
                    width: bar.width, height: bar.height,
                    workspaces: bar.screenWorkspaces.map(w => w.id)
                })),
                compositor: workspaceService.compositor,
                workspaces: workspaceService.workspaces.length,
                notifications: notifications.item?.notifications.values.length ?? 0,
                metricsReady: metricsService.data.memory !== null,
                toolbarVisible: selectionToolbar.visible,
                toolbarCapturing: selectionToolbar.capturing,
                toolbarTools: selectionToolbar.enabledTools,
                toolbarGeometryValid: selectionToolbar.geometryValid
            });
        }
    }
    PanelWindow {
        id: overlay
        screen: root.panelScreen
        visible: root.activePanel !== ""
        anchors { top: true; bottom: true; left: true; right: true }
        exclusiveZone: 0
        focusable: true
        color: "#99000000"
        MouseArea { anchors.fill: parent; onClicked: root.activePanel = "" }
        Pane {
            anchors.centerIn: parent
            width: Math.min(700, parent.width - 32)
            height: Math.min(640, parent.height - 80)
            padding: 20
            palette.window: "#111827"
            palette.base: "#1f2937"
            palette.button: "#374151"
            palette.text: "#f3f4f6"
            palette.windowText: "#f3f4f6"
            palette.buttonText: "#f3f4f6"
            palette.highlight: "#2563eb"
            palette.highlightedText: "#ffffff"
            background: Rectangle { color: "#111827"; radius: 14; border.color: "#374151" }
            // Consume blank-area clicks so they do not dismiss the panel.
            MouseArea { anchors.fill: parent }
            ColumnLayout {
                anchors.fill: parent
                spacing: 16
                RowLayout {
                    Label { text: root.titles[root.activePanel] || ""; font.pixelSize: 22; font.bold: true }
                    Item { Layout.fillWidth: true }
                    Button { text: "Close"; onClicked: root.activePanel = "" }
                }
                Loader {
                    id: panelLoader
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    sourceComponent: {
                        switch (root.activePanel) {
                        case "palette": return palettePanel;
                        case "performance": return performancePanel;
                        case "mixer": return mixerPanel;
                        case "notifications": return notificationPanel;
                        case "help": return helpPanel;
                        case "power": return powerPanel;
                        case "text": return textPanel;
                        default: return null;
                        }
                    }
                }
            }
        }
        Shortcut { sequence: "Escape"; enabled: overlay.visible; onActivated: root.activePanel = "" }
    }
    Component {
        id: palettePanel
        Palette {
            onOpenPanel: name => root.openPanel(name, root.panelScreen)
            onCloseRequested: root.activePanel = ""
        }
    }
    Component { id: performancePanel; Performance { metrics: metricsService } }
    Component { id: mixerPanel; Mixer {} }
    Component { id: notificationPanel; NotificationCenter { service: notifications.item } }
    Component { id: helpPanel; Help {} }
    Component { id: powerPanel; Power {} }
    Component { id: textPanel; TextActions {} }
}
