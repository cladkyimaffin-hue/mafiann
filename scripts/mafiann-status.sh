#!/usr/bin/env bash
# mafiann-status.sh — проверка состояния: конфиг, монтирование, связь с сервером
set -euo pipefail

MOUNTPOINT="/opt/mafiann.ru"
REMOTE="mafiann:www/mafiann.ru"

echo "=== Конфиг rclone ==="
if command -v rclone >/dev/null 2>&1 && rclone listremotes 2>/dev/null | grep -qx "mafiann:"; then
  echo "✓ remote 'mafiann:' настроен"
else
  echo "✗ remote 'mafiann:' НЕ настроен → mafiann-config-install.sh <файл>"
fi

echo
echo "=== Монтирование ==="
if mountpoint -q "$MOUNTPOINT" 2>/dev/null; then
  echo "✓ смонтирован: $MOUNTPOINT"
  df -h "$MOUNTPOINT" | tail -1
  echo "элементов в корне: $(ls -A "$MOUNTPOINT" 2>/dev/null | wc -l)"
else
  echo "✗ не смонтировано → mafiann-mount.sh"
fi

echo
echo "=== Связь с сервером ==="
if rclone lsd "$REMOTE" >/dev/null 2>&1; then
  echo "✓ сервер отвечает, путь $REMOTE доступен"
else
  echo "✗ сервер недоступен или путь не найден"
fi
