# Selective documentation / reference index

## Official documentation (source of truth)
- Qt Quick: https://doc.qt.io/qt-6/qtquick-qmlmodule.html
- QML language: https://quickshell.org/docs/v0.3.2/guide/qml-language/
- Quickshell types: https://quickshell.org/docs/v0.3.2/types/

Qt's `qt-6` pages track current Qt; check the installed Qt version before using
new Qt features. Quickshell APIs should target **0.3.2**. The local Nix store has
0.3.0 available for smoke tests, not full target-version validation.

## Lookup workflow
1. Identify a type from the task or current code.
2. Cache that page only:
   ```sh
   python3 scripts/docs.py https://quickshell.org/docs/v0.3.2/types/Quickshell.Services.Pipewire/PwNode/
   rg -n 'audio|isStream|isSink' .cache/docs/
   ```
3. Read the matching section, not the whole cache. Follow parent/type links only
   when needed. The helper does not crawl links; the cache is ignored by Git.
4. Record only useful conclusions here. Refresh a page by running the same command.

## Feature → types
| Feature | Modules / types |
| --- | --- |
| Per-monitor bar | Quickshell: Variants, PanelWindow, Quickshell.screens |
| Date/time | Quickshell: SystemClock |
| Workspaces | Quickshell.Hyprland: Hyprland, HyprlandWorkspace, HyprlandMonitor; niri workspace IPC |
| Metrics | Quickshell.Io: Process, SplitParser; Linux /proc and /sys |
| Mixer | Quickshell.Services.Pipewire: Pipewire, PwNode, PwNodeAudio, PwObjectTracker |
| Palette | Quickshell: DesktopEntries, DesktopEntry; Quickshell.Io: IpcHandler |
| Notifications | Quickshell.Services.Notifications: NotificationServer, Notification |
| Later: tray/media/battery | Quickshell.Services.SystemTray / Mpris / UPower |

Type URL pattern: `https://quickshell.org/docs/v0.3.2/types/<module>/<type>/`.
Use Qt Quick / Qt Quick Controls docs for layouts, controls and focus behavior.

## Local design reference
- Repository: https://github.com/end-4/dots-hyprland
- Location: `.references/dots-hyprland/` (shallow clone; not vendored)
- Inspected commit: `cbd6bd02f80547431d0e68b095f1d3ae4aeab201`
- QML root: `dots/.config/quickshell/ii/`
- Useful areas: `services/Audio.qml`, `services/Notifications.qml`,
  `services/ResourceUsage.qml`, `modules/ii/bar/Workspaces.qml`,
  `modules/ii/sidebarRight/volumeMixer/`, `modules/ii/overlay/`.
- Current upstream README targets Hyprland 0.55+. Do not assume compatibility.
- Root license: GPL-3.0; additional notices exist in `licenses/` and individual
  files. This project uses independently written components; copying/adapting
  reference code later requires reviewing and preserving applicable licensing.
- Do not run `setup` or fetch its media assets for this project.

Recreate the reference clone if absent:
```sh
git clone --depth 1 https://github.com/end-4/dots-hyprland .references/dots-hyprland
```
This follows upstream HEAD; use the recorded commit when comparing behavior.

## niri (current local session)
- Detected running compositor: niri 26.04. The reference repository's use of
  Hyprland is not evidence that this project should require Hyprland.
- IPC protocol: https://github.com/YaLTeR/niri/blob/v26.04/niri-ipc/src/lib.rs
- Read selected `Request`, `Event`, `WorkspaceReferenceArg` sections only.
- `EventStream` begins with a full workspace snapshot. Subsequent activation
  events deactivate other workspaces on the same output, not all outputs.
- Use `Action.FocusWorkspace.reference.Id` for activation; per-output indices
  can refer to different workspaces. Do not run activation during automated tests.

## Verified API notes
- `workspace.active` is per monitor; `workspace.focused` additionally requires
  that monitor to have keyboard focus. `workspace.activate()` switches to it.
- PipeWire volume/mute/properties require `PwObjectTracker`. Defaults may become
  null when a device disconnects. `preferredDefaultAudioSink/Source` are writable;
  `defaultAudioSink/Source` report the actual selected devices.
- Quickshell's `isSink` flags classify **both hardware outputs and application
  playback streams as sinks**; input devices and recording streams are sources.
  Do not infer stream flags from physical graph direction. Verified against
  v0.3.2 `PwNodeType.AudioOutStream = Audio | Sink | Stream` in
  https://github.com/quickshell-mirror/quickshell/blob/v0.3.2/src/services/pipewire/node.hpp.
- Notifications must be marked `tracked = true` in `onNotification` to retain
  them. **Documentation discrepancy:** v0.3.2 docs say `expireTimeout` is in
  seconds, but v0.3.0 and v0.3.2 `src/services/notifications/notification.cpp`
  assign the protocol's millisecond value directly. Use milliseconds, confirmed
  by the isolated notification-expiry test on 0.3.0. Display bodies as plain text.
  Source: https://github.com/quickshell-mirror/quickshell/blob/v0.3.2/src/services/notifications/notification.cpp
- Text actions: v0.3.2 `Quickshell.clipboardText` is readable/writable, but on
  Wayland reading needs a focused Quickshell window. Read it only on explicit paste.
  `Process.write()` needs `stdinEnabled: true`; setting it false closes stdin.
  `Process.signal(9)` kills the direct worker for cancellation; `running = false`
  only sends SIGTERM. These APIs are also covered by the 0.3.0 isolated smoke.
- Floating selection toolbar: niri's inspected v26.04 `Request` enum has no
  cursor-position request. Use Qt `HoverHandler.point.position` from the popup's
  own mapped surface (first event only), otherwise center on the focused output.
  No global mouse monitoring or selection-change subscription is used. A full-screen
  transparent PanelWindow provides local pointer coordinates and outside-click dismissal;
  `exclusiveZone: 0` avoids changing window layout. Live placement/scaling is still pending.
- DesktopEntry.execute() currently ignores `runInTerminal`; terminal entries
  need an explicit configured terminal argv prefix.
