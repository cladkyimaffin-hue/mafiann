#!/usr/bin/env bash
# mafiann-config-install.sh — установка конфига rclone из файла.
# Поддерживаются ДВА формата файла:
#
#   Формат 1 — готовый rclone.conf с секцией [mafiann]
#     (пароль в нём должен быть obscured: rclone obscure ПАРОЛЬ)
#
#   Формат 2 — простые параметры key=value
#     (пароль обычный, скроется автоматически)
set -euo pipefail

FILE="${1:-}"
die() { echo "Ошибка: $*" >&2; exit 1; }

if [[ -z "$FILE" || ! -f "$FILE" ]]; then
  cat >&2 <<'EOF'
Использование: mafiann-config-install.sh /путь/к/файлу

Формат 1 — готовый rclone.conf (пароль должен быть obscured):
  [mafiann]
  type = ftp
  host = s16.cishost.ru
  port = 21
  user = user72751
  pass = <сюда вывод: rclone obscure ПАРОЛЬ>
  tls = false
  explicit_tls = true

Формат 2 — параметры key=value (пароль обычный, скроется сам):
  host=s16.cishost.ru
  port=21
  user=user72751
  pass=ПАРОЛЬ
  tls=false
  explicit_tls=true
EOF
  exit 1
fi

command -v rclone >/dev/null 2>&1 || die "rclone не установлен"

CONF_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/rclone"
CONF="$CONF_DIR/rclone.conf"

if grep -qE '^\[mafiann\]' "$FILE"; then
  # ---------- Формат 1: полный rclone.conf ----------
  mkdir -p "$CONF_DIR"
  if [[ -f "$CONF" ]]; then
    BACKUP="$CONF.backup.$(date +%Y%m%d-%H%M%S)"
    cp -a "$CONF" "$BACKUP"
    echo "Старый конфиг сохранён: $BACKUP"
  fi
  cp "$FILE" "$CONF"
  chmod 600 "$CONF"
  echo "Конфиг установлен: $CONF"
else
  # ---------- Формат 2: key=value ----------
  declare -A OPTS=()
  while IFS='=' read -r key val || [[ -n "$key" ]]; do
    key="${key%" ${key##*[![:space:]]}"}"        # trim справа
    key="${key#"${key%%[![:space:]]*}"}"        # trim слева
    val="${val%$'\r'}"                          # убрать \r (Windows)
    [[ -z "$key" || "$key" == \#* ]] && continue
    val="${val#"${val%%[![:space:]]*}"}"        # trim слева значения
    OPTS["$key"]="$val"
  done < "$FILE"

  [[ -n "${OPTS[host]:-}" ]] || die "в файле нет строки host="
  [[ -n "${OPTS[user]:-}" ]] || die "в файле нет строки user="

  ARGS=()
  for key in host port user tls explicit_tls vendor; do
    [[ -n "${OPTS[$key]:-}" ]] && ARGS+=("$key" "${OPTS[$key]}")
  done
  if [[ -n "${OPTS[pass]:-}" ]]; then
    ARGS+=(pass "$(rclone obscure "${OPTS[pass]}")")
  fi

  rclone config delete mafiann >/dev/null 2>&1 || true
  rclone config create mafiann ftp "${ARGS[@]}"
  echo "Remote 'mafiann' создан."
fi

# ---------- Проверка ----------
echo
echo "--- Проверка ---"
rclone listremotes 2>/dev/null | grep -qx "mafiann:" || die "remote 'mafiann:' не найден после установки"
echo "✓ remote 'mafiann:' есть"

if rclone lsd "mafiann:www/mafiann.ru" >/dev/null 2>&1; then
  echo "✓ связь с сервером OK (mafiann:www/mafiann.ru доступна)"
else
  echo "⚠ сервер не отвечает или путь не найден. Проверьте: rclone lsd mafiann:"
fi
