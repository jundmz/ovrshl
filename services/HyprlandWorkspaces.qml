import Quickshell
import Quickshell.Hyprland

Scope {
    readonly property string focusedOutput: Hyprland.focusedMonitor?.name ?? ""
    readonly property var workspaces: Hyprland.workspaces.values.filter(w => w.id > 0)
        .map(w => ({ id: w.id, name: w.name, output: w.monitor?.name ?? "",
                     active: w.active, focused: w.focused, urgent: w.urgent }))
        .sort((a, b) => a.id - b.id)
    function activate(id) {
        const workspace = Hyprland.workspaces.values.find(w => w.id === id);
        if (workspace) workspace.activate();
    }
}
