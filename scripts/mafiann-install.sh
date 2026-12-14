#!/usr/bin/env bash
# mafiann-install.sh — устанавливает все скрипты в /usr/local/bin,
# чтобы они вызывались как обычные команды (mafiann-mount, mafiann-umount, ...)
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

declare -A MAP=(
  [mafiann-mount.sh]=mafiann-mount
  [mafiann-umount.sh]=mafiann-umount
  [mafiann-status.sh]=mafiann-status
  [mafiann-backup.sh]=mafiann-backup
  [mafiann-config-delete.sh]=mafiann-config-del
  [mafiann-config-install.sh]=mafiann-config-install
)

for src in "${!MAP[@]}"; do
  [[ -f "$SRC/$src" ]] || { echo "нет файла: $SRC/$src" >&2; exit 1; }
  sudo install -m 0755 "$SRC/$src" "/usr/local/bin/${MAP[$src]}"
  echo "установлен: /usr/local/bin/${MAP[$src]}"
done

echo
echo "Готово! Доступные команды:"
printf '  %s\n' "${MAP[@]}"
