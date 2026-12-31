{
  description = "mshell: a modular Quickshell desktop shell";

  # Use the consuming Home Manager configuration's packages, not another nixpkgs.
  outputs = { self }: {
    homeManagerModules = {
      mshell = import ./nix/home-manager.nix;
      default = self.homeManagerModules.mshell;
    };
  };
}
