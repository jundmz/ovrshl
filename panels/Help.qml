import QtQuick
import QtQuick.Controls

ScrollView {
    id: root
    contentWidth: availableWidth
    TextArea {
        readOnly: true
        wrapMode: Text.WordWrap
        textFormat: TextEdit.PlainText
        text: "OVRSHL CHEAT SHEET\n\n"
              + "Bar: click a workspace to activate it on its monitor.\n"
              + "ovrshl: open the application / command palette.\n"
              + "Stats: CPU, memory, disk and battery.\n"
              + "Audio: devices and per-application playback / recording volume.\n"
              + "Alerts: active notifications and Do Not Disturb.\n"
              + "Power: sleep, reboot, shutdown (confirmation required).\n\n"
              + "Palette: type to search, ↑ / ↓ select, Enter opens.\n"
              + "Panels: Escape or click the dimmed background to close.\n\n"
              + "Suggested compositor bindings (NOT installed automatically):\n"
              + "Super+Space → palette\nSuper+A → mixer\nSuper+N → notifications\n"
              + "Super+Y → selection toolbar\nSuper+Shift+Y → clipboard toolbar\n"
              + "Super+/ → cheat sheet\nSuper+Shift+Escape → power\n\n"
              + "See config/niri.kdl.example or config/hyprland.conf.example.\n"
              + "Actual compositor keybinding discovery is planned.\n\n"
              + "Select text, then invoke the toolbar. Primary selection needs wl-clipboard\n"
              + "and application support; copied text is the explicit fallback.\n"
              + "Tools… enables/disables/reorders tools; Save tools persists them.\n"
              + "The toolbar uses popup pointer events, or centers on the focused monitor.\n"
              + "It does not watch global mouse releases. Escape / outside click closes it.\n"
              + "The regular Text actions panel also supports explicit paste.\n"
              + "Local actions work offline. AI/translation require an external processor\n"
              + "and explicit consent. Image search prepares a link; opening it sends\n"
              + "the query to Google. Selection is read only when invoked, never watched.\n"
              + "See docs/TEXT_ACTIONS.md for setup and the processor protocol."
    }
}
