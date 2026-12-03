{
  description = "server (NixOS)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    # only for packages that must be newer than the release (immich)
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    nix-flatpak.url = "github:gmodena/nix-flatpak/v0.7.0";
  };

  outputs = { self, nixpkgs, ... }@inputs: {
    # The branch holds a single machine, so the output name is fixed and does not depend on the hostname.
    nixosConfigurations.server = nixpkgs.lib.nixosSystem {
      specialArgs = { inherit inputs; };
      modules = [
        ./configuration.nix
        {
          system.configurationRevision = self.rev or self.dirtyRev or null;
        }
      ];
    };
  };
}
