#!/usr/bin/env bash
set -euo pipefail

echo "=== Диагностика Claude (macOS, только чтение) ==="
echo

# 1. Запущенные процессы
echo "1. Процессы Claude:"
if pgrep -fi "Claude" >/dev/null 2>&1; then
  echo "   [!] Найдены запущенные процессы Claude (перед чисткой их нужно закрыть)."
else
  echo "   [OK] Процессы Claude не запущены."
fi
echo

# 2. Проверка автозапуска (LaunchAgents + системные настройки)
echo "2. Автозапуск:"
LA_FOUND=$(ls -1 "$HOME/Library/LaunchAgents" 2>/dev/null | grep -iE "claude|anthropic" || true)
if [ -n "$LA_FOUND" ]; then
  echo "   [!] Найдены файлы автозапуска в ~/Library/LaunchAgents:"
  echo "$LA_FOUND" | sed 's/^/       /'
else
  echo "   [OK] В ~/Library/LaunchAgents записей Claude не найдено."
fi
echo "   [i] Также проверь вручную: Настройки системы -> Основные -> Объекты входа (Claude должен быть выключен)"
echo "       и внутри Claude Desktop -> Settings -> General -> Launch at login (выкл)."
echo

# 3. Внешний IPv4 терминала
echo "3. Внешний IPv4 из терминала (проверка, идёт ли терминал через VPN):"
if command -v curl >/dev/null 2>&1; then
  IP4_INFO=$(curl -4 -sS --max-time 6 https://ipinfo.io/json 2>/dev/null || true)
  if [ -n "$IP4_INFO" ]; then
    IP4=$(printf '%s' "$IP4_INFO" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("ip","?"))' 2>/dev/null || echo "?")
    COUNTRY=$(printf '%s' "$IP4_INFO" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("country","?"))' 2>/dev/null || echo "?")
    ORG=$(printf '%s' "$IP4_INFO" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("org","?"))' 2>/dev/null || echo "?")
    echo "   IPv4: $IP4 | Страна: $COUNTRY | Провайдер: $ORG"
    if [ "$COUNTRY" = "RU" ] || [ "$COUNTRY" = "BY" ]; then
      echo "   [!] ВНИМАНИЕ: терминал выходит из неподдерживаемого региона ($COUNTRY)."
      echo "       Браузерный VPN терминал не защищает — нужен системный VPN (режим TUN)."
    else
      echo "   [OK] Страна выхода терминала: $COUNTRY."
    fi
  else
    echo "   [?] Не удалось определить IPv4 (нет ответа от ipinfo.io)."
  fi
else
  echo "   [?] Команда curl не найдена."
fi
echo

# 4. Проверка утечки IPv6
echo "4. Проверка утечки IPv6:"
if command -v curl >/dev/null 2>&1; then
  IP6=$(curl -6 -sS --max-time 4 https://api6.ipify.org 2>/dev/null || true)
  if [[ "$IP6" == *:* ]]; then
    echo "   [!] ВНИМАНИЕ: IPv6 активен ($IP6). Убедись, что этот адрес принадлежит твоему VPN, иначе возможна утечка мимо туннеля."
  else
    echo "   [OK] IPv6 недоступен / отключён (утечки IPv6 нет)."
  fi
fi
echo

# 5. Наличие файлов меток (просто факт наличия, без вывода содержимого)
echo "5. Локальные файлы меток устройства:"
[ -f "$HOME/.claude.json" ] && echo "   - ~/.claude.json (найден: хранит machineID/userID)" || echo "   - ~/.claude.json (нет)"
[ -d "$HOME/Library/Application Support/Claude" ] && echo "   - ~/Library/Application Support/Claude (найдена)" || echo "   - ~/Library/Application Support/Claude (нет)"
[ -f "$HOME/Library/Application Support/Claude/ant-did" ] && echo "   - .../Claude/ant-did (найден: device ID десктопа)" || true
echo
echo "Готово. Никакие файлы не изменялись."
