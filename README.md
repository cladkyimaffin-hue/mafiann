# mafiann.ru — настройка и подключение

Всё про подключение к сайту **mafiann.ru** (выездная игра «Мафия» и квесты, Нижний Новгород):
параметры FTP-сервера, скрипты монтирования/бэкапа, ручная настройка lftp и rclone,
решения всех проблем, с которыми столкнулись при настройке.

> ⚠️ Репозиторий **публичный**, поэтому **пароль FTP здесь не хранится** —
> везде стоит заглушка `ПАРОЛЬ_ВСТАВИТЬ`. Впишите свой пароль один раз
> в файл `mafiann.params` (он ваш, локальный).

---

## 1. Параметры сервера

| Параметр | Значение |
|---|---|
| Сайт | `https://mafiann.ru` |
| **FTP-хост** | **`s16.cishost.ru`** |
| Порт | `21` |
| Протокол | FTP + **Explicit FTPS** (AUTH TLS) |
| Настройки TLS | `tls=false`, `explicit_tls=true` |
| Логин | `user72751` |
| Пароль | `ПАРОЛЬ_ВСТАВИТЬ` — вписать свой в `mafiann.params` (из письма хостинга / панели `cp.cishost.ru`) |
| Корень FTP-аккаунта | папки `www/`, `email/`, `tmp/`, `webstat/` и др. |
| **Путь сайта** | **`www/mafiann.ru/`** |
| Имя remote в rclone | `mafiann` |
| Полный remote-путь | `mafiann:www/mafiann.ru` |
| Точка монтирования | `/opt/mafiann.ru` |
| IP сервера | `31.41.40.16` (обратный DNS: `s16.cishost.ru`) |
| Панель хостинга | `cp.cishost.ru` |
| Конфиг rclone | `~/.config/rclone/rclone.conf` (под root — `/root/.config/rclone/`) |

### Почему хост `s16.cishost.ru`, а не `mafiann.ru`

FTP-протокол (в отличие от HTTPS) не передаёт имя сайта на сервер, поэтому сервер
везде отдаёт один общий сертификат **`*.cishost.ru`**. При подключении к `mafiann.ru`
lftp/rclone падают с ошибкой:

```text
Certificate verification: certificate common name doesn't match requested host name 'mafiann.ru'
```

Обратный DNS IP сервера (`31.41.40.16`) как раз даёт `s16.cishost.ru` — это имя
подходит под wildcard-сертификат, и проверка проходит.

Проверить, на кого выдан сертификат:

```bash
echo | openssl s_client -connect mafiann.ru:21 -starttls ftp 2>/dev/null | openssl x509 -noout -subject
# subject=CN = *.cishost.ru
```

## 2. Быстрый старт

Скопировать скрипты на сервер (из папки `scripts/` этого репозитория), вписать
пароль в `mafiann.params` и выполнить:

```bash
chmod +x scripts/*.sh
nano mafiann.params          # заменить ПАРОЛЬ_ВСТАВИТЬ на реальный пароль FTP
./scripts/mafiann-quickstart.sh
```

Скрипт всё сделает сам: прочитает `mafiann.params`, настроит remote `mafiann`
в rclone, проверит связь с сервером и смонтирует сайт в `/opt/mafiann.ru`.
Если пароль не заполнен — вежливо попросит и укажет, что делать.

Ручной эквивалент:

```bash
# 1) параметры подключения: файл mafiann.params (вписать пароль!)
# 2) конфиг rclone из файла
./scripts/mafiann-config-install.sh mafiann.params
# 3) монтирование
./scripts/mafiann-mount.sh
```

## 3. Скрипты

| Скрипт | Команда после установки | Что делает |
|---|---|---|
| `mafiann-quickstart.sh` | — | Всё в одном: конфиг + проверка + монтирование |
| `mafiann-mount.sh` | `mafiann-mount` | Монтирует `mafiann:www/mafiann.ru` → `/opt/mafiann.ru` |
| `mafiann-umount.sh` | `mafiann-umount` | Отключает каталог |
| `mafiann-status.sh` | `mafiann-status` | Конфиг / монтирование / связь с сервером |
| `mafiann-backup.sh` | `mafiann-backup [N]` | Бэкап сайта в `~/backups/mafiann/` с ротацией (N=5 по умолчанию) |
| `mafiann-config-install.sh` | `mafiann-config-install <файл>` | Ставит конфиг rclone из файла (старый — в backup) |
| `mafiann-config-delete.sh` | `mafiann-config-del` | Удаляет remote mafiann |
| `mafiann-install.sh` | — | Раскатывает все скрипты в `/usr/local/bin` |

Установка команд в систему:

```bash
./scripts/mafiann-install.sh
# дальше: mafiann-mount, mafiann-umount, mafiann-status, mafiann-backup...
```

### Форматы mafiann-config-install

Формат 1 — готовый rclone.conf (пароль должен быть obscured):

```ini
[mafiann]
type = ftp
host = s16.cishost.ru
port = 21
user = user72751
pass = <вывод: rclone obscure ВАШ_ПАРОЛЬ>
tls = false
explicit_tls = true
```

Формат 2 — параметры key=value (пароль обычный, скроется сам) — см. `mafiann.params`:

```ini
host=s16.cishost.ru
port=21
user=user72751
pass=ВАШ_ПАРОЛЬ
tls=false
explicit_tls=true
```

## 4. Ручная настройка (без скриптов)

### rclone

```bash
# создать remote одной командой (пароль скрывается сам)
rclone config create mafiann ftp \
  host s16.cishost.ru port 21 user user72751 \
  pass "$(rclone obscure ВАШ_ПАРОЛЬ)" \
  tls false explicit_tls true

# проверить
rclone lsd mafiann:                # корень аккаунта
rclone lsd mafiann:www/mafiann.ru  # папка сайта

# смонтировать (БЕЗ sudo — иначе rclone читает чужой конфиг /root!)
mkdir -p /opt/mafiann.ru
rclone mount mafiann:www/mafiann.ru /opt/mafiann.ru --daemon

# отключить
fusermount -u /opt/mafiann.ru
```

### lftp

```bash
lftp -u user72751,ВАШ_ПАРОЛЬ ftp://s16.cishost.ru
lftp:> ls
lftp:> cd www/mafiann.ru
lftp:> mirror -R /локальная/папка .    # загрузка файлов на сервер
lftp:> exit
```

Если сертификат всё равно ругается:

```bash
set ssl:verify-certificate no
```

### FileZilla (GUI)

Протокол FTP, хост s16.cishost.ru, порт 21, логин/пароль из таблицы выше,
режим «Обычный вход». Если не соединяется: Настройки → Соединение → FTP → Пассивный режим.

## 5. Монтирование: важные детали

- Всегда без sudo — при sudo rclone используется конфиг root-пользователя
  (`/root/.config/rclone/`), а не ваш. Если монтировали через sudo — сначала
  отмонтируйте: `sudo fusermount -u /opt/mafiann.ru`.
- Папка `/opt/mafiann.ru` при первом запуске создаётся с sudo и отдаётся
  текущему пользователю — дальше sudo не нужен.
- Инструменты не держать внутри `/opt/mafiann.ru` — это точка монтирования:
  после mount содержимое под ней становится невидимым (включая сами скрипты).
  Правильное место: `/opt/mafiann-tools`.
- Это живой сайт: правки в `/opt/mafiann.ru` сразу видны посетителям.
  Перед изменениями — `mafiann-backup`.

### Автозапуск при входе (systemd --user)

```bash
mkdir -p ~/.config/systemd/user
cat > ~/.config/systemd/user/mafiann-mount.service <<'EOF'
[Unit]
Description=Mount mafiann.ru (rclone FTP)
After=network-online.target

[Service]
ExecStart=/usr/bin/rclone mount mafiann:www/mafiann.ru /opt/mafiann.ru --daemon
ExecStop=/usr/bin/fusermount -u /opt/mafiann.ru
Restart=on-failure

[Install]
WantedBy=default.target
EOF

systemctl --user daemon-reload
systemctl --user enable --now mafiann-mount.service
loginctl enable-linger "$USER"   # работало без открытой сессии
```

## 6. Структура на сервере

```text
(корень FTP)
├── www/
│   ├── mafiann.ru/      ← наш сайт (монтируется в /opt/mafiann.ru)
│   ├── bunkermn.ru/
│   ├── sovaov.ru/
│   └── ...
├── email/
├── webstat/
└── ...

/opt/mafiann.ru/          ← точка монтирования (пустая, пока не смонтировано)
/opt/mafiann-tools/       ← скрипты (ВНЕ точки монтирования!)
```

## 7. Рабочее окружение (терминал)

Стрелки выдают `^[[A`, промпт без пути → вы в `sh` (dash), а не bash.
Переключиться: `bash`. Навсегда: `sudo usermod -s /bin/bash $(whoami)`.

sudo постоянно спрашивает пароль → нормальное поведение. Убрать для своего
пользователя:

```bash
echo 'USER ALL=(ALL) NOPASSWD:ALL' | sudo tee /etc/sudoers.d/USER
sudo chmod 440 /etc/sudoers.d/USER
```

(⚠️ кто получит доступ к сессии — сможет выполнять sudo без пароля).

Подробности и остальные ошибки: [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).

## Безопасность

Пароль FTP в этом репозитории НЕ хранится (заглушка `ПАРОЛЬ_ВСТАВИТЬ`).
Впишите его только в локальный `mafiann.params` и держите файл приватным (`chmod 600`).
Аккаунт хостинга — это ещё несколько сайтов в `www/` (`bunkermn.ru`, `sovaov.ru`…),
относитесь к паролю бережно.

FTP с `tls=false`: control-канал шифруется через AUTH TLS, но не считайте
это хранилищем секретов — не держите в аккаунте лишнего.
Ротация бэкапов (`mafiann-backup`) — минимум перед любой правкой на проде.
