#!/usr/bin/env bash
# mafiann-mount.sh — монтирует сайт mafiann.ru с FTP хостера в /opt/mafiann.ru
set -euo pipefail

REMOTE="mafiann:www/mafiann.ru"
MOUNTPOINT="/opt/mafiann.ru"

die() { echo "Ошибка: $*" >&2; exit 1; }

command -v rclone >/dev/null 2>&1 || die "rclone не установлен (sudo apt install rclone)"
rclone listremotes 2>/dev/null | grep -qx "mafiann:" || \
  die "remote 'mafiann:' не найден. Установите конфиг: mafiann-config-install.sh <файл>"

# Если уже смонтировано — сначала отключаем (старое подключение могло быть от root)
if mountpoint -q "$MOUNTPOINT" 2>/dev/null; then
  echo "Уже смонтировано — переподключаю..."
  fusermount -u "$MOUNTPOINT" 2>/dev/null \
    || fusermount3 -u "$MOUNTPOINT" 2>/dev/null \
    || sudo umount "$MOUNTPOINT" 2>/dev/null \
    || true
  sleep 1
fi

# Папка назначения: создаём при необходимости и отдаём текущему пользователю
# (FUSE-монтирование без root требует, чтобы папкой владел монтирующий)
if [[ ! -d "$MOUNTPOINT" ]]; then
  sudo mkdir -p "$MOUNTPOINT"
fi
if [[ ! -w "$MOUNTPOINT" ]]; then
  sudo chown "$(id -u):$(id -g)" "$MOUNTPOINT"
fi

echo "Монтирую $REMOTE → $MOUNTPOINT ..."
rclone mount "$REMOTE" "$MOUNTPOINT" --daemon

# Ждём появления маунта (до ~6 сек)
for _ in $(seq 1 20); do
  mountpoint -q "$MOUNTPOINT" && break
  sleep 0.3
done

if ! mountpoint -q "$MOUNTPOINT"; then
  die "монтирование не удалось. Проверьте подключение: rclone lsd $REMOTE"
fi

echo "OK: каталог смонтирован."
df -h "$MOUNTPOINT" | tail -1
echo "--- содержимое (первые 15 строк) ---"
ls -la "$MOUNTPOINT" | head -15
