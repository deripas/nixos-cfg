{ pkgs, ... }:

{
  virtualisation = {
    containers = {
      enable = true;
      registries.settings = {
        registry = [
          { location = "docker.io"; }
          { location = "quay.io"; }
        ];
      };
    };
    podman = {
      enable = true;
      dockerCompat = true;
      defaultNetwork.settings.dns_enabled = true;
    };

    libvirtd.enable = true;
    libvirtd.qemu.vhostUserPackages = [ pkgs.virtiofsd ];
    spiceUSBRedirection.enable = true;
  };

  programs.virt-manager.enable = true;

  environment.systemPackages = with pkgs; [
    podman-compose
    distrobox
  ];

  environment.variables = {
    DISTROBOX_EXPORT_PATH = "$(which distrobox-export)";
  };
}
