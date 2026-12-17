{ pkgs, ... }:

{
  users.users.anton = {
    isNormalUser = true;
    description = "Anton";
    shell = pkgs.zsh;
    extraGroups = [
      "wheel"
      "networkmanager"
      "podman"
      "libvirtd"
      "adbusers"
    ];
  };

  services.displayManager = {
    autoLogin = {
      enable = true;
      user = "anton";
    };
  };
}
