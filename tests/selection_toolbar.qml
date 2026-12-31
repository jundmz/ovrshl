import QtQuick
import Quickshell
import Quickshell.Io
import "panels"
import "services"

ShellRoot {
    Scope { id: workspace; property string focusedOutput: "HEADLESS-1" }
    SelectionToolbar { id: toolbar; workspaces: workspace }
    ToolbarSettings { id: preferences }
    IpcHandler {
        target: "toolbartest"
        function open(): void { toolbar.toggle("primary"); }
        function choose(action: string): void { toolbar.choose(action); }
        function configure(): void { toolbar.showTools(); }
        function close(): void { toolbar.dismiss(); }
        function customize(): void {
            preferences.enableTool("stats", true);
            preferences.enableTool("copy", false);
            preferences.moveTool("stats", -1);
            preferences.execute("save");
        }
        function status(): string {
            return JSON.stringify({ visible: toolbar.visible, capturing: toolbar.capturing,
                processing: toolbar.processing, action: toolbar.detailAction,
                editing: toolbar.editingTools, geometry: toolbar.geometryValid,
                capturedLength: toolbar.snapshot.length, settingsBusy: preferences.busy,
                tools: preferences.tools, settingsMessage: preferences.message });
        }
    }
}
