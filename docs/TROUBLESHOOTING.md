# Решение проблем при подключении к mafiann.ru

Журнал реально возникших при настройке ошибок и как их исправить.

---

## 1. Сертификат: «certificate common name doesn't match»

```text
lftp:> ls
ls: Fatal error: Certificate verification: certificate common name doesn't
match requested host name 'mafiann.ru'
```

**Причина:** сервер FTP отдаёт общий сертификат `*.cishost.ru`, а подключаетесь
вы к `mafiann.ru`. У FTP нет SNI — сертификат один на всех.

**Решение:** подключаться к имени из обратного DNS сервера:

```bash
# узнать имя сервера по IP
python3 -c "import socket; print(socket.gethostbyaddr('31.41.40.16'))"
# → s16.cishost.ru

lftp -u user72751,ВАШ_ПАРОЛЬ ftp://s16.cishost.ru
```

Либо отключить проверку (менее безопасно):

```bash
# в lftp
set ssl:verify-certificate no
```

Проверить сертификат вручную:

```bash
echo | openssl s_client -connect mafiann.ru:21 -starttls ftp 2>/dev/null | openssl x509 -noout -subject
```

## 2. curlftpfs не устанавливается в Ubuntu 24.04

```text
E: Для пакета «curlftpfs» не найден кандидат на установку
```

**Причина:** пакет удалили из архива Ubuntu 24.04 (Noble) — не собирался с 2015 года.

**Решение:** использовать rclone (есть во всех репозиториях):

```bash
sudo apt install rclone
```

## 3. Ошибка при создании remote: «remote 'mafiann:' не найден»

```text
Ошибка: remote 'mafiann:' не найден. Установите конфиг: mafiann-config-install.sh <файл>
```

Причины (проверять по порядку):

1. Конфиг ещё не создан — выполните:

   ```bash
   ./mafiann-config-install.sh mafiann.params
   ```

2. Конфиг привязан к пользователю. Под root конфиг в `/root/.config/rclone/rclone.conf`,
   под vadmin — в `/home/vadmin/.config/rclone/`. Если настраивали под одним
   пользователем, а запускаете под другим — «не найден». Решение: работать всегда
   под одним или пересоздать конфиг под текущим:

   ```bash
   ./mafiann-config-install.sh mafiann.params   # от имени текущего пользователя
   ```

3. Файл `mafiann.params` не передан как аргумент — скрипт печатает справку
   (это не ошибка, а подсказка по форматам).

## 4. Предупреждение «password contains leading/trailing whitespace»

При интерактивном rclone config пароль вставлен с пробелом/переводом строки —
такой пароль не пройдёт. Решение: не вводить пароль вручную, а использовать:

```bash
rclone config create mafiann ftp \
  host s16.cishost.ru port 21 user user72751 \
  pass "$(rclone obscure ВАШ_ПАРОЛЬ)" \
  tls false explicit_tls true
```

## 5. Implicit vs Explicit TLS (опция tls)

В интерактивном конфиге rclone пункт tls — это Implicit FTPS (порт 990),
который «ломает совместимость с не-TLS-серверами». Наш сервер — порт 21,
нужен Explicit FTPS:

```ini
tls = false
explicit_tls = true
```

При интерактивной настройке: `tls>` → Enter (false), `explicit_tls>` → y.

## 6. fusermount: missing mountpoint argument

Команда fusermount запущена без аргументов. Нужно:

```bash
fusermount -u /opt/mafiann.ru        # отключить
```

## 7. Монтирование через sudo «не видит» конфиг

`sudo rclone ...` читает `/root/.config/rclone/rclone.conf`, а конфиг создавался
от обычного пользователя. Монтировать без sudo:

```bash
fusermount -u /opt/mafiann.ru 2>/dev/null   # сначала снять старое (если от root)
rclone mount mafiann:www/mafiann.ru /opt/mafiann.ru --daemon
```

Папка `/opt/mafiann.ru` должна принадлежать текущему пользователю
(скрипт `mafiann-mount.sh` делает chown сам).

## 8. Скрипты исчезли после монтирования

Причина: инструменты лежали внутри точки монтирования
(`/opt/mafiann.ru/tools/...`) — mount перекрыл их содержимым сайта.

Решение: держать скрипты вне:

```bash
mv /opt/mafiann.ru/tools/mafiann-tools /opt/mafiann-tools
# (до монтирования; если уже смонтировано — сначала fusermount -u)
```

## 9. Стрелки выдают ^[[A, промпт без пути

Вы в sh (dash) вместо bash — у dash нет истории с стрелками и нормального промпта.

```bash
echo $0                # sh → значит dash
bash                   # переключиться сейчас
sudo usermod -s /bin/bash $(whoami)   # сделать bash постоянным
```

Если `echo $0` даёт bash, а стрелки всё равно ломаются:

```bash
export TERM=xterm-256color
source ~/.bashrc
```

## 10. sudo постоянно спрашивает пароль

Нормальное поведение sudo. Убрать для своего пользователя:

```bash
echo "$(whoami) ALL=(ALL) NOPASSWD:ALL" | sudo tee /etc/sudoers.d/$(whoami)
sudo chmod 440 /etc/sudoers.d/$(whoami)
sudo -n true && echo "OK — sudo без пароля"
```

⚠️ Настоящий файл в `/etc/sudoers.d/` не должен содержать точек в имени
и должен иметь права 440.

## 11. Диагностика: команда «всё сразу»

```bash
# конфиг есть?
rclone listremotes

# сервер отвечает?
rclone lsd mafiann:
rclone lsd mafiann:www/mafiann.ru

# смонтировано?
mountpoint /opt/mafiann.ru
df -h /opt/mafiann.ru

# или одним махом
mafiann-status
```

### Полезные команды rclone

```bash
rclone lsd mafiann:                     # список папок аккаунта
rclone ls mafiann:www/mafiann.ru        # файлы сайта
rclone copy mafiann:www/mafiann.ru ./backup   # скачать локально
rclone config show mafiann              # показать конфиг remote
rclone obscure ПАРОЛЬ                   # зашифровать пароль для rclone.conf
```
