# nixos-cfg

Конфигурации машин на Nix. Каждая машина — отдельная ветка со своим `flake.nix`;
`main` только указывает на них.

| Ветка | Машина | Система | nixpkgs |
|---|---|---|---|
| [`korsar`](../../tree/korsar) | ноутбук Lenovo, Intel + NVIDIA | NixOS | `nixos-unstable` |
| [`kolobok`](../../tree/kolobok) | ноутбук Lenovo, Intel | NixOS | `nixos-unstable` |
| [`server`](../../tree/server) | сервер с GPU: сервисы + игровая станция | NixOS | `nixos-26.05` |
| [`macos`](../../tree/macos) | рабочий Mac | nix-darwin | `nixpkgs-unstable` |

## Почему ветки, а не хосты в одном дереве

- На машине checkout только её ветки: собрать или накатить чужую конфигурацию нельзя.
- У каждой ветки один выход flake (`nixosConfigurations.<имя>` / `darwinConfigurations.macos`),
  `nh` настроен на него, поэтому `nh os switch` / `nh darwin switch` работают без аргументов
  и не зависят от hostname.
- Общего кода нет: конфигурации машин расходятся. Нужную правку переносить `git cherry-pick` или руками.

## Структура NixOS-ветки

```
flake.nix  flake.lock  configuration.nix  hardware-configuration.nix  README.md
base/       на чём стоит машина: boot, hardware, system, users, network, shell, packages, fonts
features/   что машина умеет: desktop, development, gaming, obs, flatpak, virtualization
services/   фоновые сервисы, по файлу на сервис (только server)
```

Установка, переход с каналов и обновление — в README соответствующей ветки.

## Новая машина

```sh
git switch --orphan <имя>        # или от ветки похожей машины: git switch -c <имя> korsar
```

Выход flake и `programs.nh.flake` назвать именем ветки, `hardware-configuration.nix` закоммитить,
`system.stateVersion` — релиз первой установки.
