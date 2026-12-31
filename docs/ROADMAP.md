# Feature roadmap

## First implementation (requires live desktop acceptance testing)
- [x] Always-visible transparent bars: full widgets at the bottom on configurable
  main monitors; 22px vertical workspace-only bars on the left of side monitors,
  with upright buttons near the top and scrolling for overflow.
- [x] Existing workspaces filtered by monitor, active/urgent state, click to switch.
  Separate auto-detected niri (stable-ID IPC) and native Hyprland adapters.
- [x] Shared CPU, memory, root filesystem usage and per-battery metrics.
- [x] Mixer: output/input devices, default device selection, playback/recording
  application streams, per-node volume/mute; no automatic changes on startup.
- [x] Searchable application + shell-action palette; keyboard navigation and IPC.
- [x] Opt-in basic notification server, latest toast, active notification list,
  dismiss and Do Not Disturb. No other notification daemon is stopped.
- [x] Project shortcut cheat sheet.
- [x] Confirmed sleep/reboot/shutdown, with command errors shown.

## Next: complete desktop experience
- [ ] Notification history (bounded persistence), actions, icons, grouping,
  timeout/replacement/urgency acceptance tests.
- [ ] Calendar popover; timezone/format preferences.
- [ ] Persistent empty workspace slots configured per monitor; special workspaces.
- [ ] Detailed performance graphs, filesystem chooser, UPower health/time remaining.
- [ ] Per-application audio routing and channel balance (volume/mute already present).
- [ ] Import real niri/Hyprland keybindings for the cheat sheet.
- [ ] Theme/settings persistence, accessibility, narrow-display layout polish.

## Overlay suite — provider and privacy decisions required
- [x] Text-actions popup: explicit paste/edit, offline actions, JSON process adapter,
  per-request consent, cancel/timeout/error handling and plain-text results.
- [x] Standalone local Ollama processor example for summarize/explain/rewrite/translate;
  user supplies an installed model and enables it explicitly. See `TEXT_ACTIONS.md`.
- [x] Text-query image search: locally prepared Google Images link, opened explicitly.
- [x] Shortcut-triggered floating selection toolbar: primary selection or explicit
  clipboard capture, near-pointer popup-event placement with focused-monitor fallback,
  configurable tool visibility/order, settings persistence and inline text/result UI.
- [ ] AI conversation overlay: choose local Ollama or an API provider/model.
  Secrets belong in an external credential source, not this repository.
- [ ] Live AI/translation provider acceptance; optional additional provider adapters.
- [ ] Region OCR/translation: explicit selection and preview before sending text.
- [ ] Embedded image-search results / reverse-image search: choose authorized API;
  preview + confirmation before uploading any image. No automatic thumbnail loads.
- [x] Shared overlay host and text-request cancellation, timeout and errors.

## Deployment
- [x] Home Manager module: filtered runtime snapshot, stable `mshell` launcher,
  package/runtime dependencies and main-monitor/gap options; no implicit autostart.
- [x] Module evaluation/source-filter harness and flake migration guide.
- [ ] Build/activate within the user's actual pinned NixOS/Home Manager flake.

## Useful additions
1. System tray (important for background apps).
2. Network/Wi-Fi/VPN and Bluetooth controls.
3. Brightness and media transport controls.
4. Lock screen integration and idle/sleep inhibitor. A shell overlay is NOT a
   secure lock screen; integrate an established locker such as hyprlock.
5. Screenshot/region capture tools.
6. Optional clipboard history with exclusion/clear controls (sensitive data).
7. Low-battery warnings and microphone-use indicator.

## Acceptance checklist
- [ ] Quickshell 0.3.2 + actual installed Qt version.
- [ ] niri and Hyprland: two outputs, independent active workspaces, unplug/replug, scaling.
- [ ] Bars: physical monitor selection/fallback, left/bottom reservation, upright side
  labels/overflow, hotplug/scaling and readability over different wallpapers.
- [ ] PipeWire: no devices, USB/Bluetooth hotplug, multiple playback/recording apps.
- [ ] Palette: empty search, no results, arrows/Enter/Escape, terminal applications.
- [x] Isolated headless smoke: three outputs (one bottom and two left bars),
  output-local stable workspace IDs, all panels, mock niri workspace data,
  shared metrics, notification delivery and expiration (Quickshell 0.3.0).
- [ ] Notifications: opt-in desktop ownership, replacement, DND and critical cases.
- [ ] Metrics: no battery, multiple batteries, inaccessible sysfs, unavailable disk.
- [ ] Power: test cancellation/errors without executing a real power operation.
- [x] Offline text-processor smoke: JSON I/O, consent gating, invalid response,
  cancellation and retry without any model/network request.
- [x] Isolated toolbar smoke: fake selection reader, expanded tools, consent gating,
  settings save, geometry bounds, dismiss/capture races and cleared text state.
- [ ] Text UI: real application selections/clipboard, focused-monitor/pointer placement,
  scaling/hotplug, close while processing, configured provider and browser handoff.
