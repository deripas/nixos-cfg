# server (NixOS)

Домашний сервер с GPU (NVIDIA): фоновые сервисы (immich, postgresql, ollama, caddy, tailscale)
и игровая станция со стримингом через Sunshine, KDE Plasma.
nixpkgs — стабильный релиз `nixos-26.05`; immich берётся из `nixpkgs-unstable`.

Каждая машина живёт в своей ветке репозитория, эта ветка — `server`.
Общего кода между ветками нет: нужную правку переносить `git cherry-pick` или руками.

## Структура

```
flake.nix                   # входы (nixpkgs, nixpkgs-unstable, nix-flatpak) и единственный выход nixosConfigurations.server
flake.lock                  # зафиксированные версии входов
configuration.nix           # список модулей, hostName, stateVersion
hardware-configuration.nix  # генерирует nixos-generate-config, хранится в git

base/       # на чём стоит машина, меняется редко
  boot.nix          ядро, загрузчик, sysctl, swap, raid
  hardware.nix      GPU (intel/nvidia), bluetooth, питание и запрет сна, SSD
  system.nix        nix, gc, nh, локаль, часовой пояс, timesyncd
  users.nix         пользователи, ssh-ключи
  network.nix       NetworkManager, firewall, avahi
  shell.nix         zsh, kitty
  packages.nix      CLI-утилиты, диагностика, screen, rclone
  fonts.nix         шрифты и fontconfig

features/   # что машина умеет
  desktop.nix       KDE, порталы, pipewire, печать, firefox, vlc
  development.nix   go, c, node, python
  gaming.nix        steam, gamemode, gamescope, lutris
  obs.nix
  flatpak.nix       nix-flatpak и список flatpak-приложений
  virtualization.nix  docker (nvidia), distrobox, libvirt

services/   # фоновые сервисы, по файлу на сервис
  ssh.nix           openssh только по ключам
  tunnel.nix        tailscale
  web.nix           caddy: стартовая страница и проксирование
  postgresql.nix    postgresql + pgadmin
  immich.nix        immich, бэкапы restic (local + B2)
  ollama.nix        ollama (cuda) + open-webui
  sunshine.nix      стриминг рабочего стола и игр
```

Новый модуль — файл в `base/`, `features/` или `services/` и строка в `imports` в `configuration.nix`.
Файлов `default.nix` нет: всё, что подключено, видно в `configuration.nix`.

Flake видит только файлы, известные git: новый файл сначала `git add`, иначе сборка его не найдёт.

Имя выхода `server` не зависит от hostname машины. `programs.nh.flake = "/etc/nixos#server"`
(`base/system.nix`), поэтому `nh os switch` без аргументов собирает только эту машину.

## Переход с каналов (машина уже стоит на старом `main`)

В `/etc/nixos` лежит клон репозитория на `main` и локальный `configuration.nix` вне git.

```sh
cd /etc/nixos
grep stateVersion configuration.nix        # запомнить значение
mv configuration.nix configuration.nix.channels
git fetch && git switch server
```

`mv` обязателен: `configuration.nix` в `.gitignore` старого `main`, а игнорируемые файлы
`git switch` перезаписывает молча.

1. Сверить `system.stateVersion` в `configuration.nix` (26.05) со значением в `configuration.nix.channels`.
   Если там было что-то кроме импортов и `stateVersion` — перенести в нужный модуль.
2. `git add hardware-configuration.nix && git commit -m 'server: hardware-configuration' && git push`.
3. Убрать root-каналы **до сборки**: новая конфигурация (`nix.channel.enable = false`)
   уберёт команду `nix-channel` из системы, а flake каналы не нужны.
   ```sh
   sudo nix-channel --list                  # обычно канал называется nixos
   sudo nix-channel --remove nixos
   ```
4. Первая сборка — `nh` ещё не установлен, берём его из nixpkgs:
   ```sh
   nix run 'nixpkgs#nh' -- os boot '/etc/nixos#server'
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
git clone -b server git@github.com:deripas/nixos-cfg.git /tmp/cfg
cp /mnt/etc/nixos/hardware-configuration.nix /tmp/cfg/
cd /tmp/cfg && git add hardware-configuration.nix
nixos-install --flake '/tmp/cfg#server'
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

Секреты (`/home/srv/restic/*-env`, `/home/srv/tailscale/authkey`, `/home/srv/pgadmin/pwd`) в git не хранятся
и при переустановке переносятся руками.

## Переход на новый релиз (26.05 → 26.11)

1. В `flake.nix` поменять `nixos-26.05` на `nixos-26.11`, затем `nh os boot --update`.
2. Убрать `boot.initrd.verbose` из `base/boot.nix`: в новых релизах скриптовый stage 1 удалён
   и опция ломает сборку (на unstable уже так).
3. `stateVersion` не трогать.

Откатить обновление пакетов — вернуть `flake.lock` (`git checkout flake.lock`) и `nh os switch`.
