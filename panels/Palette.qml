import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

ColumnLayout {
    id: root
    signal openPanel(string name)
    signal closeRequested()
    property var actions: [
        { name: "Selection toolbar · primary selection", panel: "toolbar" },
        { name: "Clipboard toolbar · copied text", panel: "clipboard-toolbar" },
        { name: "Text actions · translate / summarize / image search", panel: "text" },
        { name: "Performance", panel: "performance" },
        { name: "Audio mixer", panel: "mixer" },
        { name: "Notifications", panel: "notifications" },
        { name: "Cheat sheet", panel: "help" },
        { name: "Power · sleep / reboot / shutdown", panel: "power" }
    ]
    readonly property var results: {
        const query = search.text.trim().toLowerCase();
        const commands = actions.filter(a => a.name.toLowerCase().includes(query));
        const apps = DesktopEntries.applications.values
            .filter(a => !a.noDisplay && (a.name + " " + a.genericName + " " + a.keywords.join(" ")).toLowerCase().includes(query))
            .sort((a, b) => a.name.localeCompare(b.name))
            .map(a => ({ name: a.name, entry: a }));
        return commands.concat(apps);
    }
    function activate(index) {
        const result = results[index];
        if (!result) return;
        if (result.panel) {
            openPanel(result.panel);
        } else if (result.entry.runInTerminal) {
            // One executable name/path; never parse an environment value as shell code.
            const terminal = Quickshell.env("OVRSHL_TERMINAL") || "foot";
            Quickshell.execDetached({ command: [terminal, "-e"].concat(result.entry.command), workingDirectory: result.entry.workingDirectory });
            closeRequested();
        } else {
            result.entry.execute();
            closeRequested();
        }
    }
    TextField {
        id: search
        Layout.fillWidth: true
        placeholderText: "Search apps and shell actions…"
        focus: true
        Component.onCompleted: forceActiveFocus()
        onTextChanged: list.currentIndex = 0
        onAccepted: root.activate(list.currentIndex)
        Keys.onDownPressed: list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1)
        Keys.onUpPressed: list.currentIndex = Math.max(0, list.currentIndex - 1)
    }
    ListView {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        model: root.results
        currentIndex: 0
        spacing: 4
        delegate: ItemDelegate {
            required property var modelData
            required property int index
            width: ListView.view.width
            text: (modelData.panel ? "›  " : "") + modelData.name
            highlighted: ListView.isCurrentItem
            onClicked: root.activate(index)
        }
        ScrollBar.vertical: ScrollBar {}
    }
    Label { visible: root.results.length === 0; text: "No matches" }
    Label { text: "↑ / ↓ select · Enter open · Esc close"; opacity: 0.6 }
}
