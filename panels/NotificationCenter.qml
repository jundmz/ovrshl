import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var service: null
    RowLayout {
        Switch {
            text: "Do Not Disturb"
            enabled: root.service !== null
            checked: root.service?.doNotDisturb ?? false
            onToggled: if (root.service) root.service.doNotDisturb = checked
        }
        Item { Layout.fillWidth: true }
        Button {
            text: "Dismiss all"
            enabled: root.service !== null
            onClicked: {
                const notifications = root.service.notifications.values.slice();
                notifications.forEach(n => n.dismiss());
            }
        }
    }
    Label {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        visible: !root.service
        text: "Notification server is disabled to avoid conflicting with your current daemon. Stop it yourself, then start mshell with MSHELL_NOTIFICATIONS=1."
    }
    Label {
        visible: root.service !== null && list.count === 0
        text: "No active notifications"
    }
    ListView {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 12
        model: root.service ? root.service.notifications : null
        delegate: ColumnLayout {
            required property var modelData
            width: ListView.view.width
            RowLayout {
                Layout.fillWidth: true
                Label { Layout.fillWidth: true; text: modelData.appName + " · " + modelData.summary; font.bold: true; textFormat: Text.PlainText; elide: Text.ElideRight }
                Button { text: "Dismiss"; onClicked: modelData.dismiss() }
            }
            Label { Layout.fillWidth: true; text: modelData.body; textFormat: Text.PlainText; wrapMode: Text.WordWrap }
        }
        ScrollBar.vertical: ScrollBar {}
    }
    Label { text: "Active notifications only; persistent history and actions are planned."; opacity: 0.6 }
}
