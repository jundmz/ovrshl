import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

PanelWindow {
    id: root
    required property var metrics
    required property var clock
    required property var workspaces
    required property bool mainMonitor
    property int notificationCount: 0
    readonly property int barThickness: mainMonitor ? 34 : 22
    readonly property var screenWorkspaces: workspaces.workspaces.filter(w => w.output === root.screen?.name)
    // Match the compositor's outer gap without changing gaps between windows.
    readonly property int windowGap: {
        const configured = Quickshell.env("OVRSHL_WINDOW_GAP");
        const value = Number(configured);
        return configured && Number.isFinite(value) && value >= 0
            ? Math.round(value) : (workspaces.compositor === "niri" ? 16 : 0);
    }
    signal openPanel(string name, var output)

    anchors {
        top: !root.mainMonitor
        bottom: true
        left: true
        right: root.mainMonitor
    }
    implicitWidth: barThickness
    implicitHeight: barThickness
    // Preserve the current 10px separation, along the anchored edge in either orientation.
    exclusiveZone: Math.max(0, barThickness - windowGap + 10)
    color: "transparent"

    Item {
        anchors.fill: parent
        clip: true
        RowLayout {
            visible: root.mainMonitor
            anchors.horizontalCenter: parent.horizontalCenter
            // Bottom bar controls sit against the window-facing edge.
            y: 0
            width: parent.width - 12
            height: root.barThickness - 8
            spacing: 6
            BarButton {
                visible: root.mainMonitor
                text: "ovrshl"
                onClicked: root.openPanel("palette", root.screen)
            }
            Repeater {
                model: root.screenWorkspaces
                BarButton {
                    required property var modelData
                    implicitHeight: root.mainMonitor ? 26 : 20
                    topPadding: root.mainMonitor ? 4 : 2
                    bottomPadding: root.mainMonitor ? 4 : 2
                    font.pixelSize: root.mainMonitor ? 13 : 12
                    text: (modelData.urgent ? "! " : "") + modelData.name
                    highlighted: modelData.active
                    onClicked: root.workspaces.activate(modelData.id)
                }
            }
            Item { visible: root.mainMonitor; Layout.fillWidth: true }
            Text {
                visible: root.mainMonitor && root.width > 1000
                color: "#cbd5e1"
                font.pixelSize: 12
                text: "CPU " + root.metrics.percent(root.metrics.data.cpu)
                      + "   RAM " + root.metrics.percent(root.metrics.data.memory?.percent)
                      + "   Disk / " + root.metrics.percent(root.metrics.data.storage?.percent)
            }
            Text {
                visible: root.mainMonitor && root.width > 760 && root.metrics.data.batteries.length > 0
                color: "#cbd5e1"
                font.pixelSize: 12
                text: root.metrics.data.batteries.map(b => b.name + " " + b.percent + "%" + (b.status === "Charging" ? "+" : "")).join("  ")
            }
            BarButton {
                visible: root.mainMonitor
                text: "Stats"
                onClicked: root.openPanel("performance", root.screen)
            }
            BarButton {
                visible: root.mainMonitor
                text: "Audio"
                onClicked: root.openPanel("mixer", root.screen)
            }
            BarButton {
                visible: root.mainMonitor
                text: "Alerts " + root.notificationCount
                onClicked: root.openPanel("notifications", root.screen)
            }
            BarButton {
                visible: root.mainMonitor
                text: "?"
                onClicked: root.openPanel("help", root.screen)
            }
            BarButton {
                visible: root.mainMonitor
                text: "Power"
                onClicked: root.openPanel("power", root.screen)
            }
            Text {
                visible: root.mainMonitor
                color: "#f9fafb"
                font.pixelSize: 13
                text: Qt.formatDateTime(root.clock.date, root.width > 760 ? "ddd, dd MMM  hh:mm" : "hh:mm")
            }
        }
        Flickable {
            id: sidebar
            visible: !root.mainMonitor
            anchors.fill: parent
            anchors.topMargin: 12
            anchors.bottomMargin: 12
            contentWidth: width
            contentHeight: workspaceColumn.implicitHeight
            flickableDirection: Flickable.VerticalFlick
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            Column {
                id: workspaceColumn
                width: sidebar.width
                spacing: 6
                Repeater {
                    model: root.screenWorkspaces
                    BarButton {
                        id: workspaceButton
                        required property var modelData
                        // A compact, upright label; long workspace names have a tooltip.
                        width: Math.max(0, workspaceColumn.width - 2)
                        x: workspaceColumn.width - width
                        implicitHeight: 20
                        leftPadding: 1
                        rightPadding: 1
                        topPadding: 2
                        bottomPadding: 2
                        font.pixelSize: 12
                        text: (modelData.urgent ? "!" : "") + modelData.name
                        highlighted: modelData.active
                        ToolTip {
                            id: workspaceTip
                            visible: workspaceButton.hovered
                            delay: 500
                            text: (workspaceButton.modelData.urgent ? "Urgent: " : "") + workspaceButton.modelData.name
                            contentItem: Text {
                                text: workspaceTip.text
                                textFormat: Text.PlainText
                                font: workspaceTip.font
                                color: workspaceTip.palette.toolTipText
                            }
                        }
                        onClicked: root.workspaces.activate(modelData.id)
                    }
                }
            }
        }
    }
}
