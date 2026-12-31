import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Scope {
    id: root
    property bool doNotDisturb: false
    property alias notifications: server.trackedNotifications
    property var latest: ({ id: -1, summary: "", body: "" })
    property bool toastVisible: false
    signal openRequested()
    onDoNotDisturbChanged: if (doNotDisturb) toastVisible = false

    NotificationServer {
        id: server
        bodySupported: true
        bodyMarkupSupported: false
        actionsSupported: false
        persistenceSupported: false
        onNotification: notification => {
            notification.tracked = true;
            if (!root.doNotDisturb && !notification.lastGeneration) {
                root.latest = { id: notification.id, summary: notification.summary, body: notification.body };
                root.toastVisible = true;
                toastTimer.restart();
            }
        }
    }
    // Non-persistent MVP: expiration removes notifications from the active list.
    Variants {
        model: server.trackedNotifications.values
        delegate: Scope {
            id: lifetime
            required property var modelData
            Timer {
                id: expiry
                // 0.3.0 and 0.3.2 source use protocol milliseconds, despite the docs saying seconds.
                interval: Math.max(1, lifetime.modelData.expireTimeout < 0 ? 8000 : lifetime.modelData.expireTimeout)
                running: lifetime.modelData.expireTimeout !== 0 && lifetime.modelData.urgency !== NotificationUrgency.Critical
                onTriggered: lifetime.modelData.expire()
            }
            Connections {
                target: lifetime.modelData
                function onClosed(reason) {
                    if (root.latest.id === lifetime.modelData.id) root.toastVisible = false;
                }
                function onSummaryChanged() {
                    if (lifetime.modelData.expireTimeout !== 0 && lifetime.modelData.urgency !== NotificationUrgency.Critical)
                        expiry.restart();
                }
            }
        }
    }
    Timer { id: toastTimer; interval: 5000; onTriggered: root.toastVisible = false }
    PanelWindow {
        visible: root.toastVisible
        anchors { top: true; right: true }
        margins { top: 50; right: 12 }
        implicitWidth: 360
        implicitHeight: 110
        exclusiveZone: 0
        color: "#1f2937"
        Column {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 8
            Text { width: parent.width; text: root.latest.summary; color: "#f9fafb"; font.bold: true; textFormat: Text.PlainText; elide: Text.ElideRight }
            Text { width: parent.width; text: root.latest.body; color: "#cbd5e1"; textFormat: Text.PlainText; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: { root.toastVisible = false; root.openRequested(); }
        }
    }
}
