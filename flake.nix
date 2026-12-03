{
  description = "macOS (nix-darwin)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, nix-darwin }: {
    # The branch holds a single machine, so the output name is fixed and does not depend on the hostname.
    darwinConfigurations.macos = nix-darwin.lib.darwinSystem {
      modules = [
        ./configuration.nix
        {
          nixpkgs.hostPlatform = "aarch64-darwin";
          system.configurationRevision = self.rev or self.dirtyRev or null;
        }
      ];
    };
  };
}
