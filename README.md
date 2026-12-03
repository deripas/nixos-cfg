# macOS (nix-darwin)

Конфигурация рабочего Mac на [nix-darwin](https://github.com/nix-darwin/nix-darwin).
На flake: версии nixpkgs и nix-darwin зафиксированы в `flake.lock`, каналы не используются.

Каждая машина живёт в своей ветке репозитория, эта ветка — `macos`.
Общего кода между ветками нет: нужную правку переносить `git cherry-pick` или руками.

```
flake.nix           # входы (nixpkgs, nix-darwin) и единственный выход darwinConfigurations.macos
flake.lock          # зафиксированные версии входов
configuration.nix   # настройки nix (gc, optimise), системные пакеты, шрифты
```

Имя выхода `macos` не зависит от hostname машины. `NH_DARWIN_FLAKE=/etc/nix-darwin#macos`
задаётся в `configuration.nix`, поэтому `nh darwin switch` работает без аргументов.

Flake видит только файлы, известные git: новый файл сначала `git add`, иначе сборка его не найдёт.

## Установка с нуля

### 1. Nix

Официальный установщик (multi-user):

```sh
sh <(curl -L https://nixos.org/nix/install)
```

Он создаёт отдельный зашифрованный APFS-том `Nix Store`, монтируемый в `/nix`,
пользователей `_nixbld*` и демон `org.nixos.nix-daemon`.

> Determinate Nix installer тоже подходит, но тогда в конфиге нужно
> `nix.enable = false;` — Nix управляет он, а не nix-darwin.

### 2. Репозиторий в `/etc/nix-darwin`

```sh
sudo mkdir -p /etc/nix-darwin
sudo chown $(id -nu):staff /etc/nix-darwin
git clone -b macos git@github.com:deripas/nixos-cfg.git /etc/nix-darwin
```

### 3. Первая активация

`darwin-rebuild` и `nh` ещё не установлены, берём `darwin-rebuild` прямо из flake nix-darwin.
Flakes в свежем Nix выключены — включаем их флагом на одну команду:

```sh
sudo nix --extra-experimental-features 'nix-command flakes' \
  run 'nix-darwin/master#darwin-rebuild' -- switch --flake '/etc/nix-darwin#macos'
```

Скорее всего упадёт с `Unexpected files in /etc, aborting activation` —
установщик Nix дописал свои блоки в `/etc/zshrc` и `/etc/bashrc`.
nix-darwin чужие файлы не перезаписывает, их нужно убрать с дороги и повторить команду:

```sh
sudo mv /etc/zshrc  /etc/zshrc.before-nix-darwin
sudo mv /etc/bashrc /etc/bashrc.before-nix-darwin
```

Переименовывать **только** после ошибки: без этих файлов новый шелл не найдёт
`nix`, пока активация не пройдёт.

После успешного `switch` — новый терминал, дальше `nh darwin switch`.

## Повседневное

`nh` запускать от своего пользователя, не через `sudo`: права для активации он запросит сам.

```sh
nh darwin switch                    # применить конфиг (покажет diff пакетов)
nh darwin build                     # только собрать, без активации
nh darwin switch -u                 # обновить flake.lock и применить
git commit -m 'flake update' flake.lock   # зафиксировать обновление
sudo darwin-rebuild switch --rollback     # откат на предыдущее поколение
darwin-rebuild --list-generations
```

Откатить обновление пакетов — вернуть `flake.lock` (`git checkout flake.lock`) и `nh darwin switch`.

GC (`--delete-older-than 14d`, по воскресеньям) и `nix-store --optimise`
запускаются launchd'ом сами (`configuration.nix`).
`nix.settings.auto-optimise-store` на macOS не включаем — известны случаи порчи store.

## Нюансы и поломки

### После перезагрузки пропал `nix`, `/nix` пустой

Том `Nix Store` зашифрован (FileVault) и не разблокировался при загрузке:

```sh
diskutil info "Nix Store" | grep -E 'Mounted|Locked|Volume UUID'
#   Mounted: No / Locked: Yes
```

Монтирование держится на трёх вещах, которые создаёт установщик Nix.
Если что-то из них пропало (повторная установка, неудачный uninstall,
обновление macOS) — `/nix` не монтируется:

| Что | Зачем |
|---|---|
| `/etc/synthetic.conf` со строкой `nix` | создаёт точку монтирования `/nix` в read-only корне |
| `/etc/fstab`: `UUID=<uuid> /nix apfs rw,noauto,nobrowse,suid,owners` | параметры монтирования (`noauto` — монтирует не система, а демон ниже) |
| `/Library/LaunchDaemons/org.nixos.darwin-store.plist` | при загрузке берёт пароль тома из System keychain и разблокирует его |

Пароль тома хранится в System keychain под именем `Nix Store`
(service = UUID тома):

```sh
sudo security find-generic-password -s <UUID> /Library/Keychains/System.keychain
```

**Починка:**

```sh
UUID=$(diskutil info "Nix Store" | awk -F': *' '/Volume UUID/ {print $2}')

# смонтировать сейчас
sudo security find-generic-password -s "$UUID" -w /Library/Keychains/System.keychain \
  | sudo diskutil apfs unlockVolume "$UUID" -stdinpassphrase -mountpoint /nix

# synthetic.conf (если нет — нужна перезагрузка, чтобы появился /nix)
grep -qx nix /etc/synthetic.conf 2>/dev/null || echo nix | sudo tee -a /etc/synthetic.conf

# fstab (правильнее через `sudo vifs`)
grep -q "$UUID" /etc/fstab 2>/dev/null || \
  echo "UUID=$UUID /nix apfs rw,noauto,nobrowse,suid,owners" | sudo tee -a /etc/fstab

# демон разблокировки тома при загрузке
sudo tee /Library/LaunchDaemons/org.nixos.darwin-store.plist >/dev/null <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>org.nixos.darwin-store</string>
  <key>RunAtLoad</key><true/>
  <key>ProgramArguments</key>
  <array>
    <string>/bin/sh</string><string>-c</string>
    <string>/usr/bin/security find-generic-password -s $UUID -w /Library/Keychains/System.keychain | /usr/sbin/diskutil apfs unlockVolume $UUID -stdinpassphrase -mountpoint /nix</string>
  </array>
</dict>
</plist>
EOF
sudo chown root:wheel /Library/LaunchDaemons/org.nixos.darwin-store.plist
sudo launchctl bootstrap system /Library/LaunchDaemons/org.nixos.darwin-store.plist

sudo launchctl kickstart -k system/org.nixos.nix-daemon
```

Проверка после перезагрузки:

```sh
mount | grep /nix
sudo launchctl print system/org.nixos.darwin-store | grep -iE 'state|exit'
```

### После обновления macOS пропал `nix` в шелле

macOS может перезаписать `/etc/zshrc` своим. nix-darwin держит его симлинком
на `/etc/static/zshrc`:

```sh
ls -la /etc/zshrc     # должно быть -> /etc/static/zshrc
```

Если нет — переименовать `/etc/zshrc` в `.before-nix-darwin` и
`sudo /nix/var/nix/profiles/system/sw/bin/darwin-rebuild switch --flake '/etc/nix-darwin#macos'`.

### `/run/current-system` нет после перезагрузки

`/run` → `/private/var/run` и очищается при загрузке; симлинк восстанавливает
демон `org.nixos.activate-system`. Если его нет — активация ни разу не прошла
успешно, см. «Первая активация».

### Абсолютные пути на бинарники из brew

Инструменты, которые прописывают полный путь к бинарнику, ломаются при
переезде с Homebrew. Пример — kubeconfig для GKE:

```
exec: fork/exec /opt/homebrew/share/google-cloud-sdk/bin/gke-gcloud-auth-plugin: no such file or directory
```

1. В nix `google-cloud-sdk` идёт без плагинов, их подключают явно:
   `google-cloud-sdk.withExtraComponents [ google-cloud-sdk.components.gke-gcloud-auth-plugin ]`
   (см. `configuration.nix`).
2. В `~/.kube/config` заменить путь на имя:
   ```sh
   sed -i '' 's#/opt/homebrew/share/google-cloud-sdk/bin/gke-gcloud-auth-plugin#gke-gcloud-auth-plugin#g' ~/.kube/config
   ```
   Если GUI-приложение (IDE) не находит плагин — у него нет nix в PATH,
   тогда прописать `/run/current-system/sw/bin/gke-gcloud-auth-plugin`.

Поиск оставшихся ссылок на brew: `grep -rn /opt/homebrew ~/.kube ~/.config ~/.*rc 2>/dev/null`.

### Переезд с Homebrew

| brew | nixpkgs |
|---|---|
| `docker` | `docker-client` (только CLI; демон — Docker Desktop) |
| `kubernetes-cli` | `kubectl` |
| `midnight-commander` | `mc` |
| cask `font-meslo-lg-nerd-font` | `fonts.packages = [ nerd-fonts.meslo-lg ]` |

Проверить, что имя есть в nixpkgs:

```sh
nix eval 'nixpkgs#kubectl.name'
```

Порядок переезда: добавить пакеты в конфиг → `switch` → `which -a <cmd>`
(первым должен быть `/run/current-system/sw/bin`) → `brew uninstall`.
Homebrew целиком удаляется официальным скриптом
(`uninstall.sh`, сначала с `--dry-run`), затем
`sudo rm -f /etc/paths.d/homebrew && sudo rm -rf /opt/homebrew`.

Для GUI-приложений, которых нет в nixpkgs, у nix-darwin есть модуль `homebrew`
(casks описываются декларативно, ставит их `darwin-rebuild`).
