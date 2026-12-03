{ inputs, ... }:

{
  imports = [
    inputs.nix-flatpak.nixosModules.nix-flatpak
  ];

  services.flatpak.enable = true;

  services.flatpak.overrides.global = {
    Context = {
      filesystems = [
        "/nix/store:ro"
        "~/.local/share/fonts:ro"
        "/run/current-system/sw/share/X11/fonts:ro"
      ];
    };
  };

  services.flatpak.packages = [
    "com.github.Matoking.protontricks"
    "com.github.wwmm.easyeffects"
    "com.github.tchx84.Flatseal"
    "ru.yandex.Browser"
    "io.podman_desktop.PodmanDesktop"
    "org.telegram.desktop"
    "net.davidotek.pupgui2"
    "org.onlyoffice.desktopeditors"
    "com.xnview.XnViewMP"
  ];
}
