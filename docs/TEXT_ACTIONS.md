# Text actions: ovrshl UI, independent processing

## Launcher prerequisite

On this machine `qs` is not on PATH. Use `/home/jundmz/backup/ovrshl/scripts/ovrshl.sh`
instead. The launcher prefers `QS_BIN`, then `qs` on PATH, then the local
`.cache/bin/qs` symlink to the available Nix-store binary. It adds the project
path automatically and works from any directory. If that cached binary is garbage
collected, install Quickshell or set `QS_BIN` to an available executable.

```sh
/home/jundmz/backup/ovrshl/scripts/ovrshl.sh ipc call shell status
# Only if ovrshl is NOT already running, start it in another terminal:
/home/jundmz/backup/ovrshl/scripts/ovrshl.sh
```

IPC commands need an already-running shell. A binding in an example file is not an
installed binding. This machine's niri config is Home Manager-managed: merge the
bindings into its source and apply your normal Home Manager configuration, rather
than replacing/editing the symlink into `/nix/store`. Super+T already opens Alacritty,
so the toolbar examples use Super+Y and Super+Shift+Y.

## Use it now

1. Select text in your browser and copy it with **Ctrl+C**.
2. Open the panel from the palette (search for “Text actions”), or run:
   ```sh
   /home/jundmz/backup/ovrshl/scripts/ovrshl.sh ipc call shell toggle text
   ```
3. Click **Paste clipboard** or press **Ctrl+V** in the text field. Review/edit it.
4. Choose an action and click **Run action**. Copy the result or run again.

The regular text panel uses the focused monitor and reads nothing until you paste.
On Wayland it must have keyboard focus to read the clipboard.

## Desktop-wide floating toolbar

Select text in any application, then invoke the toolbar with a compositor shortcut:

```sh
# Read the primary selection once, before showing/focusing the toolbar:
/home/jundmz/backup/ovrshl/scripts/ovrshl.sh ipc call shell toolbar

# Explicit alternative: copy the text first, then read the regular clipboard:
/home/jundmz/backup/ovrshl/scripts/ovrshl.sh ipc call shell clipboardToolbar
```

The example niri/Hyprland bindings now use **Super+Y** for primary selection and
**Super+Shift+Y** for copied text. Review conflicts and merge them yourself; no
compositor configuration or bindings are installed automatically. Invoking the
same shortcut again closes the toolbar (including an in-progress selection read).
The palette also lists both toolbar modes; a direct shortcut avoids changing the
source application's selection while interacting with the palette.

Selection capture requires `wl-paste` from **wl-clipboard**. It is a one-shot read,
with text-only MIME negotiation, a 3-second timeout and a 16,000-character limit.
It never runs `wl-paste --watch`. Primary selection is not supported by every app;
it can also contain an older selection. Always review the visible preview. An
unavailable/empty primary selection opens a helpful empty toolbar rather than
silently substituting potentially unrelated clipboard text. Use **Paste clipboard**
there, or the explicit clipboard shortcut. Native Paste still works if `wl-paste`
is missing. No text is uploaded just by invoking the toolbar.

### Position and dismissal

The toolbar appears on the focused monitor. It uses Qt pointer events delivered
to its own transparent popup surface to position beside the pointer, flipping and
clamping inside the screen edges. It captures at most the first position during
the initial 250ms, then stays still. If the compositor does not deliver an initial
pointer event, or the pointer is on another monitor, it stays centered on the
focused monitor. There is no global mouse listener, cursor warping, or dependency
on compositor-specific pointer IPC (niri's inspected IPC has no cursor query).

This is **shortcut-triggered**, not automatic on mouse release, and is positioned
near the pointer rather than the exact text-selection bounds. Keyboard selections
may be nowhere near the pointer. Real niri/Hyprland placement and fractional-scaling
acceptance still need live testing.

The popup background outside the toolbar is transparent, not dimmed. While open,
that surface takes keyboard focus and consumes an outside click to dismiss; it is
not a permanently click-through window. Escape, Close, or `ipc call shell close`
also dismiss it, stop processing/capture, and discard in-memory text/results.

### Choose and customize tools

Default buttons: **Copy, Translate, Summarize, Explain, Rewrite, Image search**.
- Copy copies the preview text locally.
- Offline processing buttons run on click and expand the existing text/results UI.
- External buttons open the editable preview and provider consent UI; they do not
  send anything until you approve and click **Run action**.
- Image search prepares a link locally; opening it remains a separate action.
- **Tools…** lets you enable/disable built-in tools and reorder enabled tools using
  ↑ / ↓. Statistics, whitespace cleanup and case conversion are also available.
- Click **Save tools** to persist choices; **Defaults** resets the draft, then Save
  makes that reset persistent. Removing every tool is allowed; Tools… remains.

Only tool IDs and their order are saved, atomically, to
`$XDG_CONFIG_HOME/ovrshl/text-toolbar.json` (default `~/.config/ovrshl/text-toolbar.json`).
No selections, results, provider keys or arbitrary commands are saved there.
Changes apply immediately in the current session; unsaved changes do not survive
a shell restart. Invalid settings keep the defaults and show an error under Tools….
A browser extension and automatic mouse-release triggering remain out of scope.

### Included actions

| Action | Processing / destination |
| --- | --- |
| Text statistics | Offline Python helper |
| Clean whitespace | Offline; preserves line breaks |
| Uppercase / lowercase | Offline Unicode case conversion |
| Image search | Builds a Google Images URL locally; **Open Google Images** explicitly sends the query to Google in your browser |
| Summarize / explain / rewrite / translate | Requires your configured external processor and per-request consent |

Input is limited to 16,000 characters; image queries to 500. Results are plain
text, never executable QML or rendered HTML. Close the popup or press Escape to
clear its session and stop its active processor. Copying a result deliberately
leaves that result in your system clipboard, which may be retained by your
clipboard manager. Image-search **Copy result** copies the prepared URL.

## Architecture

```text
panels/SelectionToolbar.qml    floating tool buttons + customizable order
  ├── services/SelectionCapture.qml → scripts/selection.py (one-shot wl-paste)
  ├── services/ToolbarSettings.qml → scripts/toolbar_settings.py (tool IDs only)
  └── panels/TextActions.qml    editable preview, consent, results
          │
services/TextProcessor.qml      one process/request; JSON stdin/stdout
          ├── scripts/text_actions.py       built-in offline actions
          └── your executable              AI / translation integration
```

The external processor is an ordinary executable, not a daemon or a QML plugin.
It can live anywhere outside this repository. No Python dependencies are needed
for the supplied helpers. The executable path is a **single absolute path**, not
a shell command; use a shebang or your own launcher if it needs an interpreter.
Text is sent on stdin, never placed in process arguments or interpolated into a
shell command. Each request is independent; this is not a chat/history interface.

### Working external example: local Ollama

`examples/text_processor_ollama.py` is a standalone example. It implements all four
external actions via Ollama's chat endpoint at `http://127.0.0.1:11434/api/chat`.
It bypasses environment proxies and refuses redirects. You must already have
Ollama running and a suitable model installed; ovrshl never starts the server or
downloads a model. Model output can be inaccurate—review it before use.

To keep processing outside ovrshl, copy the example yourself:

```sh
mkdir -p ~/.local/bin
cp /home/jundmz/backup/ovrshl/examples/text_processor_ollama.py ~/.local/bin/ovrshl-text-processor
chmod +x ~/.local/bin/ovrshl-text-processor

# Substitute the name of an already-installed local model.
OVRSHL_TEXT_PROCESSOR="$HOME/.local/bin/ovrshl-text-processor" \
OVRSHL_TEXT_DESTINATION='Local Ollama · 127.0.0.1:11434' \
OVRSHL_OLLAMA_MODEL='your-installed-model' \
/home/jundmz/backup/ovrshl/scripts/ovrshl.sh
```

These variables must be in the environment of the **shell process**, not just a
later IPC command. Restart ovrshl with them if it is already running. Select an
external action, inspect the destination label, check the consent box, then Run.
Consent is cleared after each run and whenever input/action/language changes.

The destination label is supplied by you; it is not proof of where an arbitrary
processor sends data. Only configure processors you trust. If you modify the
example for a remote provider, update the label to identify that provider and
its network destination. Credentials belong in the processor's environment or
private configuration, **never in QML or version control**. The provided local
example needs no credentials.

### Protocol v1

One UTF-8 JSON line is written to stdin, then stdin is closed:

```json
{"version":1,"action":"translate","text":"Hello world","options":{"language":"Arabic"}}
```

Supported external action names: `summarize`, `explain`, `rewrite`, `translate`.
The `language` option is relevant to translation. Successful stdout response:

```json
{"version":1,"ok":true,"text":"مرحبا بالعالم"}
```

Expected failures can exit normally with:

```json
{"version":1,"ok":false,"error":"Provider unavailable. Try again later."}
```

Implementation outline for another provider:

```python
request = json.loads(sys.stdin.readline())
# Validate version, action, input length and options BEFORE contacting a provider.
# Read credentials from private configuration/environment, if necessary.
# Call your provider with an explicit timeout and no automatic retries.
# Bound response size, extract plain text, and sanitize errors.
print(json.dumps({"version": 1, "ok": True, "text": result}))
```

See the complete example for validation, bounded reads, timeout handling and
request construction. Test its protocol independently of ovrshl with **non-private
sample text**; this command contacts your configured local Ollama:

```sh
printf '%s\n' '{"version":1,"action":"summarize","text":"A short example paragraph.","options":{}}' \
  | OVRSHL_OLLAMA_MODEL='your-installed-model' ~/.local/bin/ovrshl-text-processor
```

Requirements for your processor:
- Emit exactly one newline-terminated JSON response; do not print banners or progress.
- Keep the response line below 128,000 characters and result text below 64,000.
  The supplied Python readers also cap request bytes at 128,000.
- Handle a 16,000-character input and validate `options.language` (1–80 characters).
- Exit after the response. Nonzero exit/no response is shown as a generic failure.
- Return safe error descriptions without echoing input, credentials or raw provider
  responses. The shell does not log input/output or processor stderr.
- Do not spawn detached/background jobs. ovrshl kills the direct process on Cancel,
  timeout (65 seconds), or panel destruction; it is not a process-tree supervisor.
- Set a shorter provider timeout (the example uses 55 seconds). Cancellation cannot
  recall text already transmitted or guarantee a server stops processing it.

This interface is **not a sandbox**: a configured executable has your user account's
permissions. Output length checks are protocol validation, not protection against
a malicious process flooding stdout. Review your processor before enabling it.
The UI ignores URLs returned by external processors. Only the built-in image
search can produce a clickable browser link.

## Image search: current scope and next step

Current support is a text-query link, not reverse-image search or an embedded
image grid. No screenshot, image file or clipboard image is collected/uploaded;
no remote images are fetched by the shell. Opening the link is a separate explicit
action and may record the query in your browser history or Google account.

To add an in-panel image grid later:
1. Choose an authorized image-search API and keep its key in the external helper.
2. Add a dedicated `image_search` response schema (title, source page, thumbnail URL).
3. Validate HTTPS URLs and show the provider/consent UI before requesting results.
4. Treat fetching thumbnails as a separate privacy boundary: loading remote QML
   Images contacts those hosts. Use explicit opt-in and bounded downloads/cache.
5. Preserve source links/attribution and handle rate limits and unavailable images.

Do not silently turn today's local link-building action into an upload or automatic
thumbnail downloader. Reverse-image search needs a separate explicit file picker,
preview and upload confirmation.

## Validation

`python3 -m unittest discover -s tests -v` checks local transformations, input
validation, URL encoding and the example provider with **mocked HTTP only**.
`bash scripts/smoke.sh` additionally loads both text UIs and runs offline fixtures
to verify QML process I/O, consent gating, malformed responses, cancellation/retry,
toolbar expansion, bounds, settings persistence and capture/dismiss races. A mock
`wl-paste` and temporary XDG config directory prevent access to the real clipboard
or settings. No browser is opened, model invoked or text uploaded during tests.

Live acceptance still needs application primary-selection support, browser paste,
keyboard focus, near-pointer positioning/scaling, narrow screens, Escape/close
during processing, and a deliberately configured real provider.
The available smoke binary is Quickshell 0.3.0; the target API is 0.3.2.
