# ovrshl

[GitHub](https://github.com/jundmz/ovrshl) · formerly mshell

A modular Quickshell starter for **niri and Hyprland**. Target: Quickshell 0.3.2.
The current machine runs niri; the compositor adapter is selected automatically.
`end-4/dots-hyprland` is a local design reference, not a runtime dependency.

## Included in this first pass
- Always-visible transparent bars: full widgets at the bottom on main monitors,
  vertical workspace-only bars on the left of side monitors, buttons near the top.
- CPU, memory, root filesystem usage and available batteries in the main bars and
  performance panel (one shared reader).
- PipeWire mixer: devices, default input/output selection, application playback /
  recording volume and mute. Device routing per application is not implemented.
- Searchable application / shell-action palette, plus IPC controls.
- Opt-in notification server: latest toast, active list, dismiss, Do Not Disturb.
- Cheat sheet and confirmation-based sleep/reboot/shutdown menu.
- Text-actions popup and desktop-wide floating toolbar: shortcut-triggered selection
  capture, customizable tools, offline transformations, opt-in external AI/translation
  processing and click-to-open image-search links.

**Not a finished desktop suite:** AI/translation require your own configured
processor (a local Ollama example is included). Embedded image results, persistent
notification history, real compositor keybinding import and the suggested
tray/network/Bluetooth/media controls are still pending.
See [the roadmap](docs/ROADMAP.md) for the exact scope and acceptance checklist.

## Run
Requirements:
- Quickshell with Qt Quick Controls, Wayland/layer-shell, PipeWire, notification
  and Hyprland modules; Python 3.10+.
- A running niri or Hyprland session. Other layer-shell compositors can show the
  UI but do not currently get a workspace adapter.
- PipeWire/WirePlumber for audio. `systemctl` + logind/polkit for power actions.
- A terminal supporting `-e` for terminal desktop entries (default: `foot`).
- `wl-paste` from wl-clipboard for toolbar selection capture (native paste is the fallback).

```sh
cd /home/jundmz/backup/ovrshl
qs --version
qs -p .
```

Quickshell is not currently on this machine's PATH. The project launcher works
with the existing binary via a local `.cache/bin/qs` symlink:
```sh
./scripts/ovrshl.sh ipc call shell status
./scripts/ovrshl.sh  # Start only if no ovrshl instance is already running
```
The launcher adds `-p` automatically. It resolves `QS_BIN` first, then `qs` on PATH,
then the local cached symlink. The symlink is machine-local and may become invalid
after Nix garbage collection; install Quickshell or supply `QS_BIN` in that case.
For a permanent install use your Nix configuration, or temporarily (version follows your nixpkgs):
```sh
nix shell nixpkgs#quickshell nixpkgs#python3 -c qs -p "$PWD"
```
Check `qs --version`: this project's documentation target is **0.3.2**, while the
local smoke tests used the existing **0.3.0** Nix-store binary. No packages or
system/compositor configuration were installed or changed by this project.

### Installing through Home Manager
This is an independent Git repository. Its flake exports
`homeManagerModules.default` (also named `homeManagerModules.ovrshl`) using the
consumer's existing packages; it adds no nixpkgs dependency of its own.

The module deploys a filtered runtime snapshot and a stable `ovrshl` command with
its dependencies. Startup/bindings remain explicitly managed by your desktop
configuration. Use `inputs.ovrshl.url = "github:jundmz/ovrshl"`. Edit this checkout,
commit and push, then update the consuming flake's `ovrshl` input to deploy a new
version—not the generated files under `~/.config`.

See [docs/NIX_MIGRATION.md](docs/NIX_MIGRATION.md) for flake integration, updates,
validation, migration from mshell (including `OVRSHL_*` environment variables and
settings paths), and safe handover of the running shell.

### Monitor bars
Every bar is always visible with a transparent background: main bars are 34 pixels
high; side bars are 22 pixels wide. Main monitors have a bottom bar with the
launcher, workspaces, system metrics, battery status, panel buttons and clock/date.
Side monitors show only their workspaces in a vertical left-edge bar, starting
12 pixels below the top. Labels stay upright; long names have tooltips, and the
list scrolls vertically if necessary.
Workspace buttons always belong to their own monitor; button backgrounds remain
visible for readability and active/hover feedback.

Controls sit at the window-facing edge. The current source's 10-pixel separation
from windows is preserved for both orientations. The bar compensates for the
compositor's outer window gap in its reserved space (never below zero).
The default compensation is 16 pixels on
niri, matching this machine's `layout { gaps 16; }`, and zero elsewhere. This is
not auto-detected: if your compositor gap differs, set `OVRSHL_WINDOW_GAP` to its
actual value, e.g. `OVRSHL_WINDOW_GAP=0 qs -p .` for a gapless layout. An excessive
value can make windows overlap the bar. Compositor configuration is not changed.

By default the first screen reported by Quickshell is the main monitor. To choose
one or more explicitly, use comma-separated output names (from `niri msg outputs`
or `hyprctl monitors`):
```sh
OVRSHL_MAIN_MONITORS=DP-1 qs -p .
# Multiple main monitors:
OVRSHL_MAIN_MONITORS=DP-1,HDMI-A-1 qs -p .
```
If none of the configured monitors is connected, the first available screen is
used. Monitor roles do not follow keyboard focus. Other panels remain accessible
through the keyboard shortcuts / IPC below.

### Notifications
Disabled by default to avoid conflicting with an existing notification daemon.
After **you** stop your existing daemon, opt in:
```sh
OVRSHL_NOTIFICATIONS=1 qs -p .
```
Do not run two notification servers on the same session bus. This MVP keeps only
active notifications, not persistent history. Expired notifications disappear;
critical / non-expiring notifications remain until dismissed or closed by the app.
Do Not Disturb suppresses toasts. No notification sounds are added.

### Terminal applications
```sh
OVRSHL_TERMINAL=alacritty qs -p .
```
`OVRSHL_TERMINAL` is one executable name or path, not a shell command. The palette
uses the terminal's `-e` option; adapt it if your terminal uses another convention.

### Text actions
Select text in any application, then invoke the floating toolbar:
```sh
./scripts/ovrshl.sh ipc call shell toolbar           # Primary selection; app support varies
./scripts/ovrshl.sh ipc call shell clipboardToolbar  # Explicit alternative after copying text
./scripts/ovrshl.sh ipc call shell toggle text       # Regular manual-paste panel
```
Suggested bindings: **Super+Y** and **Super+Shift+Y** (examples only; not installed).
Super+T already launches Alacritty on this machine. Its niri config is Home
Manager-managed; add bindings to that config's source, not its Nix-store symlink.
The toolbar positions near the pointer when popup pointer events are available,
otherwise centered on the focused monitor. **Tools…** lets you add/remove/reorder
built-in tools; **Save tools** persists your choices. It does not appear automatically
on mouse release. Primary capture never silently falls back to the clipboard.
Statistics, whitespace cleanup and case conversion work offline. Image search
prepares a link; only clicking **Open Google Images** sends the query to Google.
Summarize/explain/rewrite/translate require an external processor and explicit
consent. Selection/clipboard reads happen only when explicitly invoked; choosing
an external tool opens its preview/consent UI without sending text.

See [docs/TEXT_ACTIONS.md](docs/TEXT_ACTIONS.md) for external processor setup,
the JSON protocol, the standalone local Ollama example and image-search scope.

### Keyboard shortcuts / IPC
```sh
qs -p . ipc call shell toggle palette
qs -p . ipc call shell open mixer
qs -p . ipc call shell close
qs -p . ipc call shell status
```
Panel names: `palette`, `performance`, `mixer`, `notifications`, `help`, `power`, `text`.
Escape or clicking the dimmed background closes a panel. Power actions always
require a second confirmation; merely opening the power panel does nothing.

Review and merge the appropriate example yourself:
- niri: [`config/niri.kdl.example`](config/niri.kdl.example)
- Hyprland's `.conf` syntax: [`config/hyprland.conf.example`](config/hyprland.conf.example)

No bindings are installed automatically. Workspaces remain compositor-managed:
the shell displays them and switches on click; it does not renumber or create
persistent workspace assignments. On niri it uses stable IDs, not ambiguous
per-monitor indices.

## Documentation and reference workflow
- [`AGENTS.md`](AGENTS.md): concise instructions for coding assistants.
- [`docs/REFERENCES.md`](docs/REFERENCES.md): versioned links, reference commit,
  feature-to-type lookup and confirmed API pitfalls.
- `.references/dots-hyprland/`: shallow reference clone, ignored by Git. Do not
  run its installer or assume its current Hyprland APIs match this machine.
- `.cache/docs/`: selective, searchable documentation cache, ignored by Git.

```sh
python3 scripts/docs.py https://quickshell.org/docs/v0.3.2/types/Quickshell/SystemClock/
rg -n 'precision' .cache/docs/
```
The helper fetches **one page**, never its recursive links. Read relevant sections
only. No reference code/assets are runtime dependencies; review upstream licensing
before copying or adapting anything from it.

## Tests
```sh
python3 -m unittest discover -s tests -v
python3 scripts/metrics.py --once
# With qs, sway and optionally notify-send on PATH:
bash scripts/smoke.sh
```
The smoke test starts a private D-Bus session, a separate runtime directory and a
headless Sway compositor with three outputs (one bottom bar and two left bars). It checks all panels via IPC, mock niri
workspaces, metrics, and (when `notify-send` is available) notification receipt /
expiry. An offline text-processor fixture checks process I/O, consent, malformed
responses, cancellation and retry. A mock selection reader also tests toolbar
capture/dismissal, expanded tools, geometry and settings in a temporary config directory.
Tests do not read the real clipboard, contact an AI provider, open browser links
or execute audio/power actions.
Override binary locations with `QS_BIN`, `SWAY_BIN`, and `NOTIFY_SEND_BIN`.
Logs are in `.cache/tests/`. A PipeWire connection failure is expected in this
isolated runtime because it intentionally cannot reach your real audio server.

This does **not** validate real audio devices, workspace switching, visual quality,
keyboard interaction, bar positioning/transparency or physical display hotplug.
Those still need live acceptance testing, including on the target Quickshell version. Qt's `offscreen` backend alone
cannot load Quickshell PanelWindow; use a compositor for UI smoke testing.

## Privacy / safety
No AI provider, network upload, screenshot capture or clipboard watcher is enabled
by default. Text actions read selections only through the explicit toolbar command
or paste; there is no selection/clipboard watcher. External processing requires
configuration and consent. Image-search links contact Google
only when opened. Metrics read `/proc` and `/sys`; niri IPC emits only workspace
data. Built-in offline features require no credentials. A shell overlay is not a secure screen locker—configure a proper
locker separately before relying on lock-on-sleep behavior.
