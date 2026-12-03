{ pkgs, ... }:

{
  services.desktopManager.plasma6.enable = true;
  services.displayManager.plasma-login-manager.enable = true;

  programs.dconf.enable = true;
  programs.kdeconnect.enable = true;

  # Включаем порталы для интеграции приложений (Flatpak, Snap) с рабочим столом.
  # Это нужно для диалогов открытия/сохранения файлов, тем оформления и т.д.
  xdg.portal = {
    enable = true;
    xdgOpenUsePortal = true;
    extraPortals = [
      pkgs.kdePackages.xdg-desktop-portal-kde
      pkgs.xdg-desktop-portal-gtk
    ];
  };

  # Для Wayland сессии рекомендуется включить.
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  # Отключаем старый звуковой сервер PulseAudio.
  services.pulseaudio.enable = false;

  # RtKit необходим для предоставления прав реального времени звуковым серверам.
  security.rtkit.enable = true;

  # Включаем PipeWire.
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true; # Поддержка 32-битных ALSA-приложений.
    pulse.enable = true;      # Предоставляет совместимость с PulseAudio.

    # если планируете использовать JACK-приложения.
    jack.enable = true;
  };

  # Enable CUPS to print documents.
  services.printing = {
    enable = true;
    drivers = [ pkgs.gutenprint ];
  };

  programs.firefox.enable = true;

  environment.systemPackages = (with pkgs.kdePackages; [
    phonon-vlc
    kate
    kcalc
    konsole
    kolourpaint
    ksystemlog
    ktorrent
    filelight
    partitionmanager
  ]) ++ (with pkgs; [
    vlc

    # проверка графики
    mesa-demos
    libva-utils
    vulkan-tools
    vulkan-validation-layers
  ]);
}
