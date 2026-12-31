{
  description = "ovrshl: a modular Quickshell desktop shell";

  # Use the consuming Home Manager configuration's packages, not another nixpkgs.
  outputs = { self }: {
    homeManagerModules = {
      ovrshl = import ./nix/home-manager.nix;
      default = self.homeManagerModules.ovrshl;
    };
  };
}
