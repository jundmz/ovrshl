# Install the independent ovrshl repository through Home Manager

ovrshl lives at `/home/jundmz/backup/ovrshl`, outside the NixOS configuration at
`/home/jundmz/backup/nimos`. It exports `homeManagerModules.default` and
`homeManagerModules.ovrshl`, using the consumer's existing `pkgs.quickshell`.
No extra nixpkgs input or independently pinned Quickshell is required.

## Flake integration

Add to the consuming flake's inputs:

```nix
inputs.ovrshl.url = "github:jundmz/ovrshl";
```

This public GitHub input pins a published revision in `flake.lock`. It is not a
live checkout or an out-of-store symlink, and requires no local source checkout
on build machines. Commit and push changes before running `nix flake update ovrshl`.

For NixOS-integrated Home Manager, pass inputs to Home Manager alongside its
existing settings:

```nix
home-manager.extraSpecialArgs = { inherit inputs; };
```

In your existing Home Manager desktop module:

```nix
{ inputs, ... }:
{
  imports = [ inputs.ovrshl.homeManagerModules.default ];
  programs.ovrshl = {
    enable = true;
    mainMonitors = [ "DP-3" ]; # Use your actual main output.
    windowGap = 11; # Match your compositor's outer gap.
  };
}
```

Merge these snippets rather than replacing your complete configuration. These
options belong to Home Manager, not the NixOS option namespace. Use `niri msg outputs`
or `hyprctl monitors` to find output names. If no configured main output is present,
the first connected output is selected. Other outputs receive workspace-only bars.
The Quickshell API target is 0.3.2; verify the consumer's package version or override
`programs.ovrshl.package` if necessary.

The module installs a stable `ovrshl` launcher with Python and wl-clipboard and
links filtered QML/JS/Python runtime sources into `~/.config/quickshell/ovrshl`.
Caches, reference repositories, tests, docs and non-code credential files are not
part of that runtime snapshot. Everything in the Nix store is locally readable:
never embed secrets in tracked source, Nix strings or environment files.

## Startup and bindings remain in the desktop configuration

The module does not start a shell, install keybindings, enable notifications or
change the compositor. Keep one startup mechanism, not two.

For niri, merge into your existing configuration and binds block:

```kdl
spawn-at-startup "ovrshl"
binds {
    Mod+Y { spawn "ovrshl" "ipc" "call" "shell" "toolbar"; }
    Mod+Shift+Y { spawn "ovrshl" "ipc" "call" "shell" "clipboardToolbar"; }
}
```

For Hyprland:

```ini
exec-once = ovrshl
bind = SUPER, Y, exec, ovrshl ipc call shell toolbar
bind = SUPER SHIFT, Y, exec, ovrshl ipc call shell clipboardToolbar
```

Keep the Home Manager profile on the compositor's PATH. The installed launcher
supplies `-p` itself. Edit your compositor configuration's source, not generated
`~/.config` symlinks. In nimos, the Niri startup entry now invokes `ovrshl`.

## Update and validate

From this checkout:

```sh
python3 -m unittest discover -s tests -v
nix flake check
# Use your consumer's formatter, without adding a separate nixpkgs input:
nix run /home/jundmz/backup/nimos#formatter.x86_64-linux -- \
  flake.nix nix/home-manager.nix tests/nix_module_eval.nix
git add <changed-files>
git commit -m "Update shell"
git push origin main
```

The standalone flake check validates the flake structure; it does not build a full
Home Manager configuration. The lightweight module harness can also be run with:

```sh
nix-instantiate --eval --read-write-mode --strict --json tests/nix_module_eval.nix
```

That harness uses `<nixpkgs>` unless supplied with `--arg pkgs`. It checks module
outputs and source filtering, not a complete activation. An optional isolated
headless compositor test is available via `bash scripts/smoke.sh`.

Then, from nimos:

```sh
nix flake update ovrshl
nix flake check
nix build .#nixosConfigurations.heavy6.config.system.build.toplevel --no-link
```

Review and commit nimos's lock-file update. Uncommitted or unpushed source edits
are not included in the newly pinned GitHub revision. nimos's formatter/linter no longer
recursively checks this external repository; validate it here before committing.

## Migrating from mshell

The project, launcher, Home Manager option and named module export are now
`ovrshl`, `programs.ovrshl` and `homeManagerModules.ovrshl`. Environment variables
use `OVRSHL_*` instead of `MSHELL_*`; update custom session/provider settings too.
The source launcher is now `scripts/ovrshl.sh`. No compatibility aliases are installed.

Before the first renamed activation, use **`mshell kill`** while the old installed
wrapper still exists, rather than the `ovrshl kill` command below. If you customized
the toolbar, manually copy `~/.config/mshell/text-toolbar.json` to
`~/.config/ovrshl/text-toolbar.json` without overwriting an existing file. No user
settings are moved or deleted automatically. Rename any external processor paths
only if you also update `OVRSHL_TEXT_PROCESSOR` to match.

## Activate separately and hand over the running instance

A build or input update does not activate the system or restart the shell. Once
you are ready, stop the old installed instance before switching its store snapshot:

```sh
ovrshl kill
sudo nixos-rebuild switch --flake /home/jundmz/backup/nimos#heavy6
# Run from your graphical session:
ovrshl --daemonize
ovrshl ipc call shell status
```

If you manage the shell through a service, use that service's stop/start instead.
Quickshell identity can follow the resolved source path, so a newly installed
wrapper may not control an older running snapshot. Do not mix source-checkout IPC
with installed-instance IPC, or start duplicate bars/notification servers.

For source development, stop the installed shell first, then use
`./scripts/ovrshl.sh` in this checkout. Local `.cache` helpers and `.references`
were moved with the source but remain ignored by Git; cached executable symlinks
may become invalid after Nix garbage collection.

Toolbar preferences in `~/.config/ovrshl/text-toolbar.json` and any external
processor in `~/.local/bin` remain separate. Keep provider credentials in private
runtime configuration, never in Nix or source control.

## Repository history

The initial standalone commit contains the extracted working tree. Earlier
history is retained in nimos's Git history; no nimos history is rewritten. Back up
or publish this independent repository as well as the NixOS configuration.
