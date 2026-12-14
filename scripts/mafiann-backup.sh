#!/usr/bin/env bash
# mafiann-backup.sh — локальная резервная копия сайта с ротацией.
# Использование: mafiann-backup.sh [сколько хранить бэкапов, по умолчанию 5]
set -euo pipefail

REMOTE="mafiann:www/mafiann.ru"
BACKUP_ROOT="$HOME/backups/mafiann"
KEEP="${1:-5}"

command -v rclone >/dev/null 2>&1 || { echo "Ошибка: rclone не установлен" >&2; exit 1; }
rclone listremotes 2>/dev/null | grep -qx "mafiann:" || {
  echo "Ошибка: remote 'mafiann:' не настроен" >&2
  exit 1
}

STAMP="$(date +%Y%m%d-%H%M%S)"
DEST="$BACKUP_ROOT/$STAMP"
mkdir -p "$DEST"

echo "Скачиваю сайт ($REMOTE) → $DEST"
rclone copy "$REMOTE" "$DEST"

FILES=$(find "$DEST" -type f | wc -l)
SIZE=$(du -sh "$DEST" | cut -f1)
echo "✓ Готово: $SIZE, файлов: $FILES"

# Ротация: оставляем KEEP последних бэкапов
ls -1dt "$BACKUP_ROOT"/*/ 2>/dev/null | tail -n +$((KEEP + 1)) | while read -r old; do
  echo "Удаляю старый бэкап: $old"
  rm -rf "$old"
done

echo "Бэкапы хранятся в: $BACKUP_ROOT"
