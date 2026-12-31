import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../services" as Services

ColumnLayout {
    id: root
    spacing: 8
    property string initialText: ""
    property string initialAction: "stats"
    property bool runOnOpen: false
    property bool compact: false
    property alias currentText: input.text
    readonly property bool busy: processor.busy
    function selectTool(actionId, runLocal) {
        if (processor.busy) return;
        const index = processor.actions.findIndex(action => action.id === actionId);
        if (index < 0) return;
        actionPicker.currentIndex = index;
        resetConsent();
        if (runLocal && !selectedAction.external)
            processor.run(actionId, input.text, language.text, false);
    }
    Component.onCompleted: {
        input.text = initialText;
        selectTool(initialAction, runOnOpen);
        input.forceActiveFocus();
    }
    readonly property var selectedAction: processor.actions[actionPicker.currentIndex] || processor.actions[0]
    function resetConsent() {
        consent.checked = false;
        processor.clearResult();
    }
    Services.TextProcessor { id: processor }

    Label {
        visible: !root.compact
        Layout.fillWidth: true
        text: root.initialText ? "Review the captured text. External processing requires consent."
            : "Copy text in any application, then paste here. Nothing is read or sent automatically."
        wrapMode: Text.WordWrap
    }
    RowLayout {
        visible: !root.compact
        Button {
            text: "Paste clipboard"
            enabled: !processor.busy
            onClicked: {
                input.text = Quickshell.clipboardText;
                input.forceActiveFocus();
            }
        }
        Button {
            text: "Clear"
            enabled: !processor.busy
            onClicked: { input.clear(); root.resetConsent(); }
        }
        Item { Layout.fillWidth: true }
        Label {
            text: input.length + " / 16000"
            color: input.length > 16000 ? "#fca5a5" : "#cbd5e1"
        }
    }
    ScrollView {
        Layout.fillWidth: true
        Layout.preferredHeight: root.compact ? 80 : 120
        contentWidth: availableWidth
        TextArea {
            id: input
            placeholderText: "Paste or type the text to process…"
            textFormat: TextEdit.PlainText
            wrapMode: TextEdit.Wrap
            readOnly: processor.busy
            selectByMouse: true
            onTextChanged: root.resetConsent()
        }
    }
    RowLayout {
        ComboBox {
            id: actionPicker
            Layout.fillWidth: true
            model: processor.actions
            textRole: "name"
            enabled: !processor.busy
            onActivated: root.resetConsent()
        }
        TextField {
            id: language
            visible: root.selectedAction.id === "translate"
            Layout.preferredWidth: 150
            text: "English"
            placeholderText: "Target language"
            maximumLength: 80
            enabled: !processor.busy
            onTextEdited: root.resetConsent()
        }
    }
    Label {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: root.selectedAction.external
            ? (processor.externalAvailable ? "External processor destination: " + processor.destination
                : "Not configured. Set OVRSHL_TEXT_PROCESSOR and OVRSHL_TEXT_DESTINATION; see docs/TEXT_ACTIONS.md.")
            : (root.selectedAction.id === "image_search"
                ? "Creates a Google Images link locally. Only opening it sends the query to Google."
                : "Offline processing on this computer. No network access.")
    }
    CheckBox {
        id: consent
        visible: root.selectedAction.external
        enabled: processor.externalAvailable && !processor.busy
        text: "Allow this text to be sent to the destination above"
    }
    RowLayout {
        Button {
            text: processor.busy ? "Processing…" : "Run action"
            enabled: !processor.busy && input.text.trim().length > 0 && input.length <= 16000
                && (!root.selectedAction.external || (processor.externalAvailable && consent.checked))
            onClicked: {
                processor.run(root.selectedAction.id, input.text, language.text, consent.checked);
                consent.checked = false;
            }
        }
        Button {
            text: "Cancel"
            visible: processor.busy
            onClicked: processor.cancel("")
        }
        BusyIndicator { running: processor.busy; visible: running; Layout.preferredWidth: 28; Layout.preferredHeight: 28 }
        Item { Layout.fillWidth: true }
        Button {
            text: "Copy result"
            enabled: !processor.busy && processor.result.length > 0
            onClicked: Quickshell.clipboardText = processor.resultUrl || processor.result
        }
    }
    Label {
        Layout.fillWidth: true
        visible: processor.error.length > 0
        text: processor.error
        textFormat: Text.PlainText
        color: "#fca5a5"
        wrapMode: Text.WordWrap
    }
    ScrollView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 60
        contentWidth: availableWidth
        TextArea {
            text: processor.result
            placeholderText: "Results appear here. Close the panel to discard this session."
            readOnly: true
            selectByMouse: true
            wrapMode: TextEdit.Wrap
            textFormat: TextEdit.PlainText
        }
    }
    Button {
        visible: !processor.busy && processor.resultUrl.length > 0
        text: "Open Google Images · sends query to Google"
        onClicked: Qt.openUrlExternally(processor.resultUrl)
    }
}
