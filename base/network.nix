{ ... }:

{
#  networking.enableIPv6 = false;

  # Включаем NetworkManager для управления сетевыми подключениями.
  networking.networkmanager.enable = true;
  networking.networkmanager.settings = {
    main = {
      dhcp = "internal";
    };
    connectivity = {
      enabled = true;
      uri = "http://nmcheck.gnome.org/check_network_status.txt";
      interval = 300;
    };
    connection = {
      autoconnect-retries = 0;
    };
  };

  # Порты KDE Connect (1714-1764) открывает programs.kdeconnect, mDNS (5353) - avahi.openFirewall.
  networking.firewall.enable = true;

  # Avahi (mDNS / IPP discovery) для автоматического обнаружения принтеров и других сервисов.
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };
}
