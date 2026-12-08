# Claude Safe Reset

Готовый скилл и скрипты для **macOS** и **Windows**:
1. **Диагностика сети и автозапуска** — проверка, не уходит ли трафик терминала мимо VPN, нет ли утечки IPv6 и выключен ли автозапуск `Claude Desktop`. Ничего не удаляет.
2. **Безопасная очистка меток устройства при переезде на новый аккаунт** — удаляет `machineID`, `userID`, `ant-did`, куки, кэш и токены входа, **сохраняя все ваши скиллы, `CLAUDE.md`, `settings.json`, проекты и настройки MCP**.

> **Важно:** если текущий аккаунт Claude живой и работает — **не запускайте очистку**. Используйте только проверку (`check`). Очистка (`clean`) нужна **только перед входом в новый аккаунт** (например, после бана старого).

---

## Скачать

**[Скачать готовый архив `claude-safe-reset.zip` (последняя версия)](https://github.com/ArinaMikhalna/claude-safe-reset/releases/latest/download/claude-safe-reset.zip)**

Или клонировать репозиторий:
```bash
git clone https://github.com/ArinaMikhalna/claude-safe-reset.git
```

---

## Как подключить как скилл

Распакуйте архив и положите папку `claude-safe-reset` в папку скиллов вашего агента:
- **Claude Code:** `~/.claude/skills/claude-safe-reset`
- **Antigravity / Gemini:** `~/.gemini/config/skills/claude-safe-reset`

После этого напишите агенту:
- *«Проверь мой Claude на утечки и автозапуск»* — безопасная проверка, ничего не удаляет.
- *«Помоги безопасно почистить Claude перед переездом на новый аккаунт»* — сначала покажет список файлов (`--dry-run`) и спросит подтверждение.

---

## Как запустить вручную (если Claude уже забанен и не открывается)

Откройте терминал в распакованной папке `claude-safe-reset`.

### macOS (Терминал)
1. **Проверка сети и автозапуска (ничего не удаляет):**
   ```bash
   bash scripts/check-mac.sh
   ```
2. **Предпросмотр очистки (покажет, что будет удалено, ничего не трогая):**
   ```bash
   bash scripts/clean-mac.sh --dry-run
   ```
3. **Очистка меток устройства** (предварительно закройте `Claude Desktop` через `Cmd + Q` и терминалы с `Claude Code`):
   ```bash
   bash scripts/clean-mac.sh
   ```
   Скрипт ещё раз покажет список и попросит ввести `y` для подтверждения.

### Windows (PowerShell)
1. **Проверка сети и автозапуска (ничего не удаляет):**
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\check-win.ps1
   ```
2. **Предпросмотр очистки:**
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\clean-win.ps1 -DryRun
   ```
3. **Очистка меток устройства** (предварительно полностью закройте `Claude Desktop` через иконку в трее):
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\clean-win.ps1
   ```
   Скрипт ещё раз покажет список и попросит ввести `y` для подтверждения.

---

## Что скрипт НЕ трогает
- Скиллы (`~/.claude/skills`)
- Правила и настройки (`~/.claude/CLAUDE.md`, `settings.json`)
- Агентов, команды, хуки и историю проектов (`~/.claude/agents`, `commands`, `hooks`, `projects`)
- Настройки MCP в Claude Desktop (`claude_desktop_config.json` сохраняется и автоматически возвращается обратно)

---

## Чек-лист перед входом в новый аккаунт
1. Закройте Claude и выполните очистку скриптом.
2. В браузере очистите куки и данные сайтов `claude.ai` и `anthropic.com` (а лучше заведите отдельный чистый профиль браузера).
3. Включите **системный VPN** на весь трафик (режим TUN, чистый статичный IP, отключённый IPv6) и проверьте его через `check-mac.sh` / `check-win.ps1`.
4. После входа в `Claude Desktop` сразу выключите автозапуск при старте системы.
5. Не используйте банковскую карту и номер телефона от забаненного аккаунта.
