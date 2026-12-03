# korsar (NixOS)

Ноутбук Lenovo (Intel + NVIDIA prime offload), KDE Plasma. nixpkgs — `nixos-unstable` (rolling release).

Каждая машина живёт в своей ветке репозитория, эта ветка — `korsar`.
Общего кода между ветками нет: нужную правку переносить `git cherry-pick` или руками.

## Структура

```
flake.nix                   # входы (nixpkgs, nix-flatpak) и единственный выход nixosConfigurations.korsar
flake.lock                  # зафиксированные версии входов
configuration.nix           # список модулей, hostName, stateVersion
hardware-configuration.nix  # генерирует nixos-generate-config, хранится в git

base/       # на чём стоит машина, меняется редко
  boot.nix          ядро, загрузчик, sysctl
  hardware.nix      GPU (intel/nvidia), bluetooth, питание, SSD
  system.nix        nix, gc, nh, локаль, часовой пояс
  users.nix         пользователи, автологин
  network.nix       NetworkManager, firewall, avahi
  shell.nix         zsh, kitty
  packages.nix      CLI-утилиты, диагностика, пакеты этой машины
  fonts.nix         шрифты и fontconfig

features/   # что машина умеет
  desktop.nix       KDE, порталы, pipewire, печать, firefox, vlc
  development.nix   go, c, node, python
  gaming.nix        steam, gamemode, gamescope, lutris
  obs.nix
  flatpak.nix       nix-flatpak и список flatpak-приложений
  virtualization.nix  podman, distrobox, libvirt
```

Новый модуль — файл в `base/` или `features/` и строка в `imports` в `configuration.nix`.
Файлов `default.nix` нет: всё, что подключено, видно в `configuration.nix`.

Flake видит только файлы, известные git: новый файл сначала `git add`, иначе сборка его не найдёт.

Имя выхода `korsar` не зависит от hostname машины. `programs.nh.flake = "/etc/nixos#korsar"`
(`base/system.nix`), поэтому `nh os switch` без аргументов собирает только эту машину.

## Переход с каналов (машина уже стоит на старом `main`)

В `/etc/nixos` лежит клон репозитория на `main` и локальный `configuration.nix` вне git.

```sh
cd /etc/nixos
grep stateVersion configuration.nix        # запомнить значение
mv configuration.nix configuration.nix.channels
git fetch && git switch korsar
```

`mv` обязателен: `configuration.nix` в `.gitignore` старого `main`, а игнорируемые файлы
`git switch` перезаписывает молча.

1. Сверить `system.stateVersion` в `configuration.nix` (26.11) со значением в `configuration.nix.channels`.
   Если там было что-то кроме импортов и `stateVersion` — перенести в нужный модуль.
2. `git add hardware-configuration.nix && git commit -m 'korsar: hardware-configuration' && git push`.
3. Убрать root-каналы **до сборки**: новая конфигурация (`nix.channel.enable = false`)
   уберёт команду `nix-channel` из системы, а flake каналы не нужны.
   ```sh
   sudo nix-channel --list                  # обычно канал называется nixos
   sudo nix-channel --remove nixos
   ```
4. Первая сборка — `nh` ещё не установлен, берём его из nixpkgs:
   ```sh
   nix run 'nixpkgs#nh' -- os boot '/etc/nixos#korsar'
   ```
   `boot`, а не `switch`: переход на flake заодно обновляет nixpkgs, безопаснее применить после перезагрузки.
5. Перезагрузиться и удалить старый файл: `rm configuration.nix.channels`.

Если каналы не убрали до перезагрузки — `nix-channel` есть в store рядом с `nix`:

```sh
NC="$(dirname "$(readlink -f "$(command -v nix)")")/nix-channel"
sudo "$NC" --remove nixos
```

## Установка с нуля

```sh
# после разметки и монтирования в /mnt, из установщика NixOS
nixos-generate-config --root /mnt
git clone -b korsar git@github.com:deripas/nixos-cfg.git /tmp/cfg
cp /mnt/etc/nixos/hardware-configuration.nix /tmp/cfg/
cd /tmp/cfg && git add hardware-configuration.nix
nixos-install --flake '/tmp/cfg#korsar'
# после перезагрузки: перенести /tmp/cfg в /etc/nixos и закоммитить hardware-configuration.nix
```

`stateVersion` — релиз первой установки, от него зависят форматы данных сервисов.
При переустановке с сохранением данных (`/home`, `/var/lib`) оставить прежним; при установке начисто —
поставить текущий релиз.

## Повседневное

`nh` запускать от своего пользователя, не через `sudo`: права для активации он запросит сам.
Каталог `/etc/nixos` должен принадлежать пользователю (`sudo chown -R $(id -nu): /etc/nixos`),
иначе `nh` не сможет обновить `flake.lock`.

```sh
nh os switch                       # применить конфиг (алиас rebuild)
nh os boot --update                # обновить flake.lock, применить после перезагрузки (алиас upgrade)
git commit -m 'flake update' flake.lock
sudo nixos-rebuild switch --rollback   # откат на предыдущее поколение
```

Откатить обновление пакетов — вернуть `flake.lock` (`git checkout flake.lock`) и `nh os switch`.
