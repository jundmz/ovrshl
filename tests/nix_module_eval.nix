# Lightweight evaluation without fetching Home Manager. This checks our module's
# outputs with a small option harness, not a complete Home Manager activation.
{
  pkgs ? import <nixpkgs> { },
}:
let
  inherit (pkgs) lib;
  evaluate =
    enabled:
    lib.evalModules {
      specialArgs = { inherit pkgs; };
      modules = [
        ../nix/home-manager.nix
        {
          options = {
            home.packages = lib.mkOption {
              type = lib.types.listOf lib.types.package;
              default = [ ];
            };
            xdg.enable = lib.mkOption {
              type = lib.types.bool;
              default = false;
            };
            xdg.configHome = lib.mkOption {
              type = lib.types.str;
              default = "/home/test/.config";
            };
            xdg.configFile = lib.mkOption {
              default = { };
              type = lib.types.attrsOf (
                lib.types.submodule {
                  options.source = lib.mkOption { type = lib.types.path; };
                }
              );
            };
          };
          config.programs.mshell = {
            enable = enabled;
            mainMonitors = [ "HDMI-A-1" ];
          };
        }
      ];
    };
  enabled = (evaluate true).config;
  disabled = (evaluate false).config;
  source = enabled.xdg.configFile."quickshell/mshell".source;
in
assert enabled.xdg.enable;
assert builtins.length enabled.home.packages == 2;
assert disabled.home.packages == [ ];
assert disabled.xdg.configFile == { };
assert builtins.pathExists (source + "/shell.qml");
assert builtins.pathExists (source + "/scripts/selection.py");
assert builtins.pathExists (source + "/services/TextToolCatalog.js");
assert !(builtins.pathExists (source + "/.cache"));
assert !(builtins.pathExists (source + "/.references"));
assert !(builtins.pathExists (source + "/tests"));
{
  quickshellVersion = pkgs.quickshell.version;
  launcher = (builtins.elemAt enabled.home.packages 1).name;
  runtimeSource = toString source;
}
