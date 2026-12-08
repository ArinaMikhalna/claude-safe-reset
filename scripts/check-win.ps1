Write-Host "=== Диагностика Claude (Windows, только чтение) ===" -ForegroundColor Cyan
Write-Host ""

# 1. Запущенные процессы
Write-Host "1. Процессы Claude:"
$procs = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match "claude" }
if ($procs) {
    Write-Host "   [!] Найдены запущенные процессы Claude (перед чисткой их нужно закрыть)." -ForegroundColor Yellow
} else {
    Write-Host "   [OK] Процессы Claude не запущены." -ForegroundColor Green
}
Write-Host ""

# 2. Автозапуск
Write-Host "2. Автозапуск:"
$runKeys = @(
    "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run",
    "HKLM:\Software\Microsoft\Windows\CurrentVersion\Run"
)
$foundStartup = $false
foreach ($key in $runKeys) {
    if (Test-Path $key) {
        $props = (Get-ItemProperty $key).PSObject.Properties | Where-Object { $_.Name -match "claude" -or "$($_.Value)" -match "claude" }
        foreach ($p in $props) {
            Write-Host "   [!] Найдена запись автозапуска: $($p.Name)" -ForegroundColor Yellow
            $foundStartup = $true
        }
    }
}
if (-not $foundStartup) {
    Write-Host "   [OK] В ветках реестра Run записей Claude не найдено." -ForegroundColor Green
}
Write-Host "   [i] Также проверь вручную: Диспетчер задач -> Автозагрузка (Claude должен быть отключён)"
Write-Host "       и внутри Claude Desktop -> Settings -> General -> Launch at login (выкл)."
Write-Host ""

# 3. Внешний IPv4 терминала
Write-Host "3. Внешний IPv4 из терминала (проверка, идёт ли терминал через VPN):"
try {
    $info = Invoke-RestMethod -Uri "https://ipinfo.io/json" -TimeoutSec 6
    Write-Host "   IPv4: $($info.ip) | Страна: $($info.country) | Провайдер: $($info.org)"
    if ($info.country -eq "RU" -or $info.country -eq "BY") {
        Write-Host "   [!] ВНИМАНИЕ: терминал выходит из неподдерживаемого региона ($($info.country))." -ForegroundColor Red
        Write-Host "       Браузерный VPN терминал не защищает — нужен системный VPN (режим TUN)."
    } else {
        Write-Host "   [OK] Страна выхода терминала: $($info.country)." -ForegroundColor Green
    }
} catch {
    Write-Host "   [?] Не удалось определить IPv4 (нет ответа от ipinfo.io)." -ForegroundColor Yellow
}
Write-Host ""

# 4. Проверка утечки IPv6
Write-Host "4. Проверка утечки IPv6:"
try {
    $ip6 = (curl.exe -6 -sS --max-time 4 https://api6.ipify.org 2>$null)
    if ($ip6 -and ($ip6 -match ":")) {
        Write-Host "   [!] ВНИМАНИЕ: IPv6 активен ($ip6). Убедись, что он идёт через VPN, иначе возможна утечка." -ForegroundColor Yellow
    } else {
        Write-Host "   [OK] IPv6 недоступен / отключён (утечки IPv6 нет)." -ForegroundColor Green
    }
} catch {
    Write-Host "   [OK] IPv6 недоступен / отключён." -ForegroundColor Green
}
Write-Host ""

# 5. Наличие файлов меток
Write-Host "5. Локальные файлы меток устройства:"
$claudeJson = Join-Path $env:USERPROFILE ".claude.json"
if (Test-Path $claudeJson) { Write-Host "   - $claudeJson (найден: хранит machineID/userID)" } else { Write-Host "   - $claudeJson (нет)" }

$roamingClaude = Join-Path $env:APPDATA "Claude"
if (Test-Path $roamingClaude) { Write-Host "   - $roamingClaude (найдена)" } else { Write-Host "   - $roamingClaude (нет)" }

$hiddenIds = Get-ChildItem -Path $env:APPDATA -Force -Filter ".user-data-ids*" -ErrorAction SilentlyContinue
foreach ($f in $hiddenIds) { Write-Host "   - $($f.FullName) (найден скрытый файл device ID)" }

$msixPaths = Get-ChildItem -Path (Join-Path $env:LOCALAPPDATA "Packages") -Filter "Claude_*" -Directory -ErrorAction SilentlyContinue
foreach ($pkg in $msixPaths) {
    $r = Join-Path $pkg.FullName "LocalCache\Roaming"
    if (Test-Path $r) {
        $mIds = Get-ChildItem -Path $r -Force -Filter ".user-data-ids*" -ErrorAction SilentlyContinue
        foreach ($f in $mIds) { Write-Host "   - $($f.FullName) (найден скрытый файл device ID MSIX)" }
    }
}

Write-Host ""
Write-Host "Готово. Никакие файлы не изменялись."
