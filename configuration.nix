{ ... }:

{
  imports =
    [
      ./hardware-configuration.nix

      ./base/boot.nix
      ./base/hardware.nix
      ./base/system.nix
      ./base/users.nix
      ./base/network.nix
      ./base/shell.nix
      ./base/packages.nix
      ./base/fonts.nix

      ./features/desktop.nix
      ./features/development.nix
      ./features/gaming.nix
      ./features/obs.nix
      ./features/flatpak.nix
      ./features/virtualization.nix

      ./services/ssh.nix
      ./services/tunnel.nix
      ./services/web.nix
      ./services/postgresql.nix
      ./services/immich.nix
      ./services/ollama.nix
      ./services/sunshine.nix
    ];

  networking.hostName = "server";

  # Release of the first install, not the current one: never bump it together with nixpkgs.
  system.stateVersion = "26.05";
}
