{ pkgs, ... }:

{
  nixpkgs.config = {
    allowUnfree = true;
    allowBroken = false;
  };

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
  };

  # nixpkgs and nix-darwin come from flake.lock, channels are not used
  nix.channel.enable = false;

  # nh picks this configuration without arguments: `nh darwin switch`
  environment.variables.NH_DARWIN_FLAKE = "/etc/nix-darwin#macos";

  # auto-optimise-store is known to break the store on macOS, use periodic optimise instead
  nix.optimise.automatic = true;

  nix.gc = {
    automatic = true;
    interval = { Weekday = 0; Hour = 3; Minute = 0; };
    options = "--delete-older-than 14d";
  };

  environment.systemPackages = with pkgs; [
    nh
    mc
    nano
    vim
    neovim
    tree
    broot
    git
    ripgrep
    adr-tools

    # dev
    protobuf
    grpcurl
    golangci-lint
    k6
    uv
    nodejs_26
    pnpm
    yarn
    go_1_26

    # cloud / k8s
    (google-cloud-sdk.withExtraComponents [
      google-cloud-sdk.components.gke-gcloud-auth-plugin
    ])
    kubectl
    kubectx
    docker-client
    glab
    freelens-bin

    qpdf
    ghostscript
  ];

  fonts.packages = with pkgs; [
    jetbrains-mono
    nerd-fonts.meslo-lg
    nerd-fonts.jetbrains-mono
  ];

  # Used for backwards compatibility, please read the changelog before changing.
  # $ darwin-rebuild changelog
  system.stateVersion = 6;
}
