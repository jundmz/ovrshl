import QtQuick
import Quickshell

Scope {
    id: root
    readonly property string compositor: Quickshell.env("NIRI_SOCKET") ? "niri"
        : Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ? "hyprland" : "unsupported"
    readonly property var workspaces: backend.item?.workspaces ?? []
    readonly property string focusedOutput: backend.item?.focusedOutput ?? ""
    function activate(id) { if (backend.item) backend.item.activate(id); }
    Loader {
        id: backend
        source: root.compositor === "niri" ? "NiriWorkspaces.qml"
            : root.compositor === "hyprland" ? "HyprlandWorkspaces.qml" : ""
    }
}
