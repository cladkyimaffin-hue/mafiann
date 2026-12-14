#!/usr/bin/env bash
# mafiann-quickstart.sh — ОДНА команда для всего:
#   1) создаёт mafiann.params (если нет) — пароль нужно вписать один раз,
#   2) настраивает remote 'mafiann' в rclone,
#   3) проверяет связь с сервером,
#   4) монтирует сайт в /opt/mafiann.ru.
# Запускать под root или под тем же пользователем, под которым работаете дальше.
set -euo pipefail

REMOTE_NAME="mafiann"
REMOTE_PATH="mafiann:www/mafiann.ru"
MOUNTPOINT="/opt/mafiann.ru"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PARAMS_FILE="$SCRIPT_DIR/mafiann.params"

echo "=== 1/4 rclone ==="
command -v rclone >/dev/null 2>&1 || { echo "✗ rclone не установлен: sudo apt install rclone"; exit 1; }
echo "✓ rclone: $(rclone version | head -1)"

echo
echo "=== 2/4 Параметры подключения ==="
if [[ -f "$PARAMS_FILE" ]]; then
  echo "✓ используем существующий файл: $PARAMS_FILE"
else
  cat > "$PARAMS_FILE" <<'EOF'
host=s16.cishost.ru
port=21
user=user72751
pass=ПАРОЛЬ_ВСТАВИТЬ
tls=false
explicit_tls=true
EOF
  chmod 600 "$PARAMS_FILE"
  echo "✓ создан файл параметров: $PARAMS_FILE"
fi

# читаем key=value из файла
declare -A OPTS=()
while IFS='=' read -r key val || [[ -n "${key:-}" ]]; do
  key="${key#"${key%%[![:space:]]*}"}"
  [[ -z "$key" || "$key" == \#* ]] && continue
  val="${val%$'\r'}"
  val="${val#"${val%%[![:space:]]*}"}"
  OPTS["$key"]="$val"
done < "$PARAMS_FILE"

[[ -n "${OPTS[host]:-}" ]] || { echo "✗ в $PARAMS_FILE нет host="; exit 1; }
[[ -n "${OPTS[user]:-}" ]] || { echo "✗ в $PARAMS_FILE нет user="; exit 1; }
[[ -n "${OPTS[pass]:-}" ]] || { echo "✗ в $PARAMS_FILE нет pass="; exit 1; }

if [[ "${OPTS[pass]}" == "ПАРОЛЬ_ВСТАВИТЬ" ]]; then
  echo "✗ В файле $PARAMS_FILE не заполнен пароль (строка pass=)."
  echo "  Впишите пароль FTP от хостинга (из письма хостинга или панели cp.cishost.ru)"
  echo "  и запустите скрипт снова."
  exit 1
fi

ARGS=(host "${OPTS[host]}")
[[ -n "${OPTS[port]:-}" ]]         && ARGS+=(port "${OPTS[port]}")
ARGS+=(user "${OPTS[user]}")
ARGS+=(pass "$(rclone obscure "${OPTS[pass]}")")
[[ -n "${OPTS[tls]:-}" ]]          && ARGS+=(tls "${OPTS[tls]}")
[[ -n "${OPTS[explicit_tls]:-}" ]] && ARGS+=(explicit_tls "${OPTS[explicit_tls]}")

echo
echo "=== 3/4 Конфиг rclone и связь с сервером ==="
rclone config delete "$REMOTE_NAME" >/dev/null 2>&1 || true
rclone config create "$REMOTE_NAME" ftp "${ARGS[@]}" >/dev/null
echo "✓ remote '$REMOTE_NAME' создан (конфиг: ${XDG_CONFIG_HOME:-$HOME/.config}/rclone/rclone.conf)"

echo "проверяю путь $REMOTE_PATH ..."
if rclone lsd "$REMOTE_PATH" >/dev/null 2>&1; then
  echo "✓ сервер отвечает, путь доступен"
else
  echo "✗ сервер не отвечает или путь не найден. Диагностика:"
  echo "    rclone lsd ${REMOTE_NAME}:"
  exit 1
fi

echo
echo "=== 4/4 Монтирование ==="
if mountpoint -q "$MOUNTPOINT" 2>/dev/null; then
  echo "уже смонтировано — переподключаю"
  fusermount -u "$MOUNTPOINT" 2>/dev/null \
    || fusermount3 -u "$MOUNTPOINT" 2>/dev/null \
    || umount "$MOUNTPOINT" 2>/dev/null \
    || true
  sleep 1
fi
mkdir -p "$MOUNTPOINT"
rclone mount "$REMOTE_PATH" "$MOUNTPOINT" --daemon

for _ in $(seq 1 20); do
  mountpoint -q "$MOUNTPOINT" && break
  sleep 0.3
done

if ! mountpoint -q "$MOUNTPOINT"; then
  echo "✗ монтирование не удалось"
  echo "  проверьте: rclone lsd $REMOTE_NAME:www/mafiann.ru"
  exit 1
fi

echo "✓ СМОНТИРОВАНО: $MOUNTPOINT"
df -h "$MOUNTPOINT" | tail -1
echo "--- содержимое (первые 15 строк) ---"
ls -la "$MOUNTPOINT" | head -15
echo
echo "Готово. Дальше: $MOUNTPOINT — живой сайт. Правки видны сразу."
echo "Отключить: fusermount -u $MOUNTPOINT"
