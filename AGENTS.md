# mshell

A small, modular Quickshell desktop shell for niri and Hyprland. Target Quickshell v0.3.2;
Qt version follows the installed Quickshell build (Qt 6 docs are rolling).

## Working rules
- Read the relevant project QML before consulting external examples.
- Verify version-sensitive APIs against the official v0.3.2 type pages.
- Fetch only pages needed for the current task; never recursively load docs or
  the reference repository. Use `python3 scripts/docs.py URL`, then search
  `.cache/docs/` and read focused sections. See `docs/REFERENCES.md`.
- `.references/dots-hyprland/` is a read-only design reference, not a dependency.
  Do not run its installer, copy its configuration into the user's home, or
  assume its current APIs match our target. Check licensing before copying code.
- Keep monitor-specific UI separate from shared services. One bar per screen;
  show only workspaces assigned to that screen, not duplicated global IDs.
  The current session is niri, not Hyprland; keep compositor adapters separate.
  Niri workspace activation must use stable IDs (indices repeat across outputs).
- Use native Quickshell services when available. Use argv arrays for processes;
  never interpolate user text into shell commands.
- Do not execute power actions, alter compositor configuration, change audio
  settings, or replace a running notification daemon during tests.
- AI/translation/image search must be opt-in. Never upload clipboard contents,
  screenshots, or text automatically. No API keys in QML or version control.
- Handle unavailable batteries/audio devices and monitor hotplug gracefully.
- Confirm reboot/shutdown/suspend. No destructive action from a search match alone.

## Layout
- `shell.qml`: composition and IPC
- `components/`: reusable UI and bar
- `panels/`: command palette, mixer, notifications, power, help
- `services/`: shared state and native service adapters
- `scripts/`: standard-library-only helpers
- `docs/ROADMAP.md`: implementation status and planned features

## Validation
`python3 -m unittest discover -s tests -v`
`python3 scripts/metrics.py --once`
Use `qmlformat -n FILE` to check QML syntax when available. `bash scripts/smoke.sh`
uses an isolated headless compositor and private D-Bus. Qt offscreen alone cannot
load PanelWindow. Run `qs -p .` in a niri/Hyprland session for live acceptance;
isolated smoke tests do not replace real multi-monitor, audio and focus testing.
