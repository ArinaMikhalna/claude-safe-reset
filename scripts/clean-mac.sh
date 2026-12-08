#!/usr/bin/env bash
set -euo pipefail

DRY_RUN=0
AUTO_YES=0
for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    --yes|-y)  AUTO_YES=1 ;;
  esac
done

echo "=== Безопасная очистка меток Claude (macOS) ==="
if [ "$DRY_RUN" -eq 1 ]; then
  echo "Режим: ПРЕДПРОСМОТР (--dry-run). Ничего удаляться не будет."
fi
echo

# Проверка, что Claude закрыт (только при реальной очистке)
if [ "$DRY_RUN" -eq 0 ]; then
  if pgrep -fi "Claude.app" >/dev/null 2>&1; then
    echo "[ОШИБКА] Закрой Claude Desktop (Cmd+Q) перед очисткой и запусти скрипт снова."
    exit 1
  fi
fi

# Список целей для удаления (НЕ включает ~/.claude целиком!)
TARGETS=(
  "$HOME/.claude.json"
  "$HOME/.claude/cache"
  "$HOME/.claude/telemetry"
  "$HOME/.claude/mcp-needs-auth-cache.json"
  "$HOME/Library/Application Support/Claude"
  "$HOME/Library/Preferences/com.anthropic.claudefordesktop.plist"
  "$HOME/Library/Caches/com.anthropic.claudefordesktop"
  "$HOME/Library/Caches/com.anthropic.claudefordesktop.ShipIt"
  "$HOME/Library/Caches/claude-cli-nodejs"
)

MCP_CONFIG="$HOME/Library/Application Support/Claude/claude_desktop_config.json"
MCP_BACKUP=""

echo "Будут СОХРАНЕНЫ (не трогаем):"
echo "  - ~/.claude/skills, CLAUDE.md, settings.json, agents, commands, hooks, projects"
if [ -f "$MCP_CONFIG" ]; then
  echo "  - claude_desktop_config.json (настройки MCP будут сохранены и возвращены)"
fi
echo

echo "Будут УДАЛЕНЫ:"
FOUND_ANY=0
for item in "${TARGETS[@]}"; do
  if [ -e "$item" ]; then
    echo "  - $item"
    FOUND_ANY=1
  fi
done
echo "  - Записи в Связке ключей (Keychain): 'Claude Code-credentials', 'Claude Safe Storage' (если есть)"
echo

if [ "$FOUND_ANY" -eq 0 ]; then
  echo "Файлов для удаления не найдено."
fi

if [ "$DRY_RUN" -eq 1 ]; then
  echo "Предпросмотр завершён. Для реальной очистки запусти без --dry-run."
  exit 0
fi

if [ "$AUTO_YES" -eq 0 ]; then
  read -r -p "Точно удалить перечисленные файлы? (введи y для подтверждения): " CONFIRM
  if [[ ! "$CONFIRM" =~ ^[YyДд]$ ]]; then
    echo "Отменено. Ничего не удалено."
    exit 0
  fi
fi

# Бэкап настроек MCP из Claude Desktop
if [ -f "$MCP_CONFIG" ]; then
  MCP_BACKUP=$(mktemp)
  cp "$MCP_CONFIG" "$MCP_BACKUP"
fi

# Удаление файлов и папок
for item in "${TARGETS[@]}"; do
  if [ -e "$item" ]; then
    rm -rf "$item"
    echo "[OK] Удалено: $item"
  fi
done

# Восстановление настроек MCP
if [ -n "$MCP_BACKUP" ] && [ -f "$MCP_BACKUP" ]; then
  mkdir -p "$HOME/Library/Application Support/Claude"
  cp "$MCP_BACKUP" "$MCP_CONFIG"
  rm -f "$MCP_BACKUP"
  echo "[OK] Восстановлен: $MCP_CONFIG"
fi

# Очистка записей в Связке ключей macOS
for svc in "Claude Code-credentials" "Claude Safe Storage"; do
  while security delete-generic-password -s "$svc" >/dev/null 2>&1; do
    echo "[OK] Удалена запись в Keychain: $svc"
  done
done

echo
echo "=== Очистка завершена ==="
echo "Перед входом в новый аккаунт:"
echo "  1. Почисти куки claude.ai и anthropic.com в браузере (или открой новый профиль браузера)."
echo "  2. Включи системный VPN (чистый IP, без IPv6) и проверь его через scripts/check-mac.sh."
echo "  3. После входа проверь, что автозапуск Claude Desktop выключен."
