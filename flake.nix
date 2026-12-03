{
  description = "korsar (NixOS)";

  inputs = {
    # korsar follows unstable as a rolling release
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nix-flatpak.url = "github:gmodena/nix-flatpak/v0.7.0";
  };

  outputs = { self, nixpkgs, ... }@inputs: {
    # The branch holds a single machine, so the output name is fixed and does not depend on the hostname.
    nixosConfigurations.korsar = nixpkgs.lib.nixosSystem {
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
