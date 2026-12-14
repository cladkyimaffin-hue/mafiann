#!/usr/bin/env bash
# mafiann-umount.sh — отключает /opt/mafiann.ru
set -euo pipefail

MOUNTPOINT="/opt/mafiann.ru"

if ! mountpoint -q "$MOUNTPOINT" 2>/dev/null; then
  echo "Не смонтировано — нечего отключать."
  exit 0
fi

if fusermount -u "$MOUNTPOINT" 2>/dev/null \
   || fusermount3 -u "$MOUNTPOINT" 2>/dev/null; then
  echo "Отмонтировано: $MOUNTPOINT"
elif sudo umount "$MOUNTPOINT" 2>/dev/null; then
  echo "Отмонтировано (через umount): $MOUNTPOINT"
else
  echo "Не удалось отмонтировать. Попробуйте вручную:" >&2
  echo "  sudo umount -l $MOUNTPOINT" >&2
  exit 1
fi
