{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    # CLI
    git
    mc
    tree
    jq
    yq-go
    wget
    curl
    htop
    btop
    unzip
    fastfetch
    killall
    libsecret
    pkg-config
    screen
    rclone

    # диагностика
    evtest
    libinput
    pciutils
    usbutils
    binutils
    smartmontools
    lnav
    lazyjournal

    # медиа
    libheif
    exiftool
    (ffmpeg-full.override { withUnfree = true; })
  ];
}
