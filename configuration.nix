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

      ./features/desktop.nix
      ./features/fonts.nix
      ./features/development.nix
      ./features/gaming.nix
      ./features/obs.nix
      ./features/flatpak.nix
      ./features/virtualization.nix
    ];

  networking.hostName = "korsar";

  # Release of the first install, not the current one: never bump it together with nixpkgs.
  system.stateVersion = "26.11";
}
