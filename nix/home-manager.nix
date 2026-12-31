# Import this module from your existing Home Manager configuration.
# It installs ovrshl but deliberately does not start it or alter compositor binds.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.ovrshl;
  qmlFiles =
    directory: lib.fileset.fileFilter (file: file.hasExt "qml" || file.hasExt "js") directory;
  runtimeSource = lib.fileset.toSource {
    root = ../.;
    # Explicit allowlist: no caches, reference repos, tests, docs or credentials.
    fileset = lib.fileset.unions [
      ../shell.qml
      (qmlFiles ../components)
      (qmlFiles ../panels)
      (qmlFiles ../services)
      (lib.fileset.fileFilter (file: file.hasExt "py") ../scripts)
    ];
  };
  configPath = "${config.xdg.configHome}/quickshell/ovrshl";
  launcher = pkgs.writeShellApplication {
    name = "ovrshl";
    runtimeInputs = [
      cfg.package
      pkgs.python3
      pkgs.wl-clipboard
    ];
    text = ''
      export OVRSHL_MAIN_MONITORS=${lib.escapeShellArg (lib.concatStringsSep "," cfg.mainMonitors)}
      export OVRSHL_WINDOW_GAP=${lib.escapeShellArg (toString cfg.windowGap)}
      exec ${lib.escapeShellArg (lib.getExe cfg.package)} -p ${lib.escapeShellArg configPath} "$@"
    '';
  };
in
{
  options.programs.ovrshl = {
    enable = lib.mkEnableOption "the ovrshl Quickshell desktop shell";
    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.quickshell;
      description = "Quickshell package. Target 0.3.2; verify the version provided by your flake.";
    };
    mainMonitors = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "HDMI-A-1" ];
      description = "Outputs with full bottom bars. All other outputs get workspace-only left bars. Empty means first connected output.";
    };
    windowGap = lib.mkOption {
      type = lib.types.ints.unsigned;
      default = 16;
      description = "Compositor outer window gap to compensate for in bar reservation. Match your niri/Hyprland configuration.";
    };
  };

  config = lib.mkIf cfg.enable {
    xdg.enable = true;
    xdg.configFile."quickshell/ovrshl".source = runtimeSource;
    home.packages = [
      cfg.package
      launcher
    ];
  };
}
