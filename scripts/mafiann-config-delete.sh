#!/usr/bin/env bash
# mafiann-config-delete.sh — удаляет remote 'mafiann' из конфига rclone
set -euo pipefail

command -v rclone >/dev/null 2>&1 || { echo "Ошибка: rclone не установлен" >&2; exit 1; }

if ! rclone listremotes 2>/dev/null | grep -qx "mafiann:"; then
  echo "remote 'mafiann:' и так отсутствует — удалять нечего."
  exit 0
fi

read -r -p "Удалить remote 'mafiann' из конфига rclone? [y/N] " ans
if [[ "$ans" =~ ^[YyДд]$ ]]; then
  rclone config delete mafiann
  echo "Удалено. Конфиг: ${XDG_CONFIG_HOME:-$HOME/.config}/rclone/rclone.conf"
else
  echo "Отмена."
fi
