param(
    [switch]$DryRun,
    [switch]$Yes
)

Write-Host "=== Безопасная очистка меток Claude (Windows) ===" -ForegroundColor Cyan
if ($DryRun) {
    Write-Host "Режим: ПРЕДПРОСМОТР (-DryRun). Ничего удаляться не будет." -ForegroundColor Yellow
}
Write-Host ""

# Проверка, что Claude закрыт
if (-not $DryRun) {
    $procs = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match "^claude$" }
    if ($procs) {
        Write-Host "[ОШИБКА] Закрой Claude Desktop (полностью, через иконку в трее) и запусти скрипт снова." -ForegroundColor Red
        exit 1
    }
}

$targets = [System.Collections.Generic.List[string]]::new()

# Консольный Claude Code (папку ~/.claude целиком НЕ трогаем!)
$fixedPaths = @(
    (Join-Path $env:USERPROFILE ".claude.json"),
    (Join-Path $env:USERPROFILE ".claude\cache"),
    (Join-Path $env:USERPROFILE ".claude\telemetry"),
    (Join-Path $env:USERPROFILE ".claude\mcp-needs-auth-cache.json"),
    (Join-Path $env:APPDATA "Claude")
)
foreach ($p in $fixedPaths) {
    if (Test-Path -LiteralPath $p) { $targets.Add($p) }
}

# Скрытые файлы .user-data-ids.* в AppData\Roaming
$roamingIds = Get-ChildItem -Path $env:APPDATA -Force -Filter ".user-data-ids*" -ErrorAction SilentlyContinue
foreach ($f in $roamingIds) { $targets.Add($f.FullName) }

# Версия из Microsoft Store (MSIX): LocalCache\Roaming\Claude и .user-data-ids.*
$packagesDir = Join-Path $env:LOCALAPPDATA "Packages"
if (Test-Path $packagesDir) {
    $msixDirs = Get-ChildItem -Path $packagesDir -Filter "Claude_*" -Directory -ErrorAction SilentlyContinue
    foreach ($pkg in $msixDirs) {
        $r = Join-Path $pkg.FullName "LocalCache\Roaming"
        if (Test-Path $r) {
            $cDir = Join-Path $r "Claude"
            if (Test-Path $cDir) { $targets.Add($cDir) }
            $mIds = Get-ChildItem -Path $r -Force -Filter ".user-data-ids*" -ErrorAction SilentlyContinue
            foreach ($f in $mIds) { $targets.Add($f.FullName) }
        }
    }
}

# Проверка настроек MCP
$mcpConfig = Join-Path $env:APPDATA "Claude\claude_desktop_config.json"
$hasMcp = Test-Path -LiteralPath $mcpConfig

Write-Host "Будут СОХРАНЕНЫ (не трогаем):" -ForegroundColor Green
Write-Host "  - %USERPROFILE%\.claude\skills, CLAUDE.md, settings.json, agents, commands, hooks, projects"
if ($hasMcp) {
    Write-Host "  - claude_desktop_config.json (настройки MCP будут сохранены и возвращены)"
}
Write-Host ""

Write-Host "Будут УДАЛЕНЫ:" -ForegroundColor Yellow
if ($targets.Count -eq 0) {
    Write-Host "  (файлов для удаления не найдено)"
} else {
    foreach ($t in $targets) { Write-Host "  - $t" }
}
Write-Host ""

if ($DryRun) {
    Write-Host "Предпросмотр завершён. Для реальной очистки запусти без -DryRun."
    exit 0
}

if (-not $Yes) {
    $confirm = Read-Host "Точно удалить перечисленные файлы? (введи y для подтверждения)"
    if ($confirm -notmatch "^[YyДд]$") {
        Write-Host "Отменено. Ничего не удалено."
        exit 0
    }
}

# Бэкап MCP
$mcpBackup = $null
if ($hasMcp) {
    $mcpBackup = [System.IO.Path]::GetTempFileName()
    Copy-Item -LiteralPath $mcpConfig -Destination $mcpBackup -Force
}

# Удаление
foreach ($t in $targets) {
    if (Test-Path -LiteralPath $t) {
        Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction Continue
        Write-Host "[OK] Удалено: $t" -ForegroundColor Green
    }
}

# Восстановление MCP
if ($mcpBackup -and (Test-Path $mcpBackup)) {
    $claudeDir = Join-Path $env:APPDATA "Claude"
    New-Item -ItemType Directory -Path $claudeDir -Force | Out-Null
    Copy-Item -LiteralPath $mcpBackup -Destination $mcpConfig -Force
    Remove-Item -LiteralPath $mcpBackup -Force
    Write-Host "[OK] Восстановлен: $mcpConfig" -ForegroundColor Green
}

Write-Host ""
Write-Host "=== Очистка завершена ===" -ForegroundColor Cyan
Write-Host "Перед входом в новый аккаунт:"
Write-Host "  1. Почисти куки claude.ai и anthropic.com в браузере (или открой новый профиль браузера)."
Write-Host "  2. Включи системный VPN (чистый IP, без IPv6) и проверь его через scripts\check-win.ps1."
Write-Host "  3. После входа проверь, что автозапуск Claude Desktop выключен."
