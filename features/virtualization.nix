{ pkgs, config, ... }:

{
  virtualisation.docker = {
    enable = true;
    enableNvidia = true;

    # Автоматический запуск демона при загрузке системы
    enableOnBoot = true;

    # Запуск от имени root (стандартный режим для сервера)
    rootless = {
      enable = false;
    };

    # Опционально: регулярная автоматическая очистка неиспользуемых образов/контейнеров
    autoPrune = {
      enable = true;
      dates = "weekly";
      flags = [ "--all" "--force" ];
    };
  };

  virtualisation.libvirtd.enable = true;
  virtualisation.libvirtd.qemu.vhostUserPackages = [ pkgs.virtiofsd ];
  virtualisation.spiceUSBRedirection.enable = true;

  programs.virt-manager.enable = true;

  # Дополнительные полезные CLI-утилиты для работы с контейнерами на сервере
  environment.systemPackages = with pkgs; [
    docker-compose
    ctop
    distrobox
  ];

  environment.variables = {
    DISTROBOX_EXPORT_PATH = "$(which distrobox-export)";
  };
}
