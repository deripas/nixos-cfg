{ pkgs, ... }:

{

  environment.sessionVariables = {
    PROTON_ENABLE_WAYLAND = "1";
  };

  programs.steam = {
    enable = true;

    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = true;
    localNetworkGameTransfers.openFirewall = true;
  };

  programs.gamemode = {
    enable = true;
  };

  programs.gamescope = {
    enable = true;
  };

  environment.systemPackages = with pkgs; [
    lutris
    winetricks
    mangohud
    zenity
    libadwaita
  ];
}
