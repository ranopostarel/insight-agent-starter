# Установщик стартового набора «моя оболочка агента» для Windows.
# Что делает:
#   1) проверяет Git for Windows (без него Claude Code на Windows не работает), нет — ставит через winget;
#   2) ставит Claude Code официальным установщиком Anthropic, если его ещё нет;
#   3) скачивает шаблон ZIP-архивом в папку %USERPROFILE%\my-agent;
#   4) запускает проверку и пишет «Всё встало» или что не так.
# Ничего не удаляет. Если папка my-agent уже есть — не трогает её.
#
# Запуск одной строкой в PowerShell (адрес — в README):
#   irm https://raw.githubusercontent.com/ranopostarel/insight-agent-starter/v1.0/setup/install.ps1 | iex
#
# Настройки для проверки и запасных путей (необязательно, задать до запуска):
#   $env:STARTER_DIR = 'папка'           куда положить шаблон
#   $env:STARTER_ZIP = 'путь или адрес'  взять архив шаблона отсюда
#   $env:SKIP_CLAUDE = '1'               не ставить Git и Claude Code

& {
    $ErrorActionPreference = 'Continue'
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

    $Repo    = 'ranopostarel/insight-agent-starter'
    $Version = 'v1.0'
    $Dir     = if ($env:STARTER_DIR) { $env:STARTER_DIR } else { Join-Path $env:USERPROFILE 'my-agent' }
    $ZipSrc  = if ($env:STARTER_ZIP) { $env:STARTER_ZIP } else { "https://github.com/$Repo/archive/refs/tags/$Version.zip" }
    $LocalBin = Join-Path $env:USERPROFILE '.local\bin'

    function Ok($t)   { Write-Host "  [ok] $t" -ForegroundColor Green }
    function Fail($t) { Write-Host "  [!!] $t" -ForegroundColor Yellow }
    function Say($t)  { Write-Host $t }

    function Refresh-Path {
        $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
        $user    = [Environment]::GetEnvironmentVariable('Path', 'User')
        $env:Path = "$LocalBin;$machine;$user"
    }

    Say ''
    Say 'Ставлю стартовый набор агента.'
    Say ''

    # Шаг 1. Git for Windows
    Say 'Шаг 1 из 4. Git for Windows (нужен Claude Code для работы)'
    if ($env:SKIP_CLAUDE -eq '1') {
        Ok 'пропускаю по просьбе (SKIP_CLAUDE=1)'
    } elseif (Get-Command git -ErrorAction SilentlyContinue) {
        Ok 'уже установлен'
    } elseif (Get-Command winget -ErrorAction SilentlyContinue) {
        Say '  Ставлю через winget, это 1–3 минуты…'
        winget install --id Git.Git -e --source winget --accept-package-agreements --accept-source-agreements
        Refresh-Path
        if (Get-Command git -ErrorAction SilentlyContinue) { Ok 'установлен' }
        else { Fail 'не поставился. Скачайте вручную с git-scm.com/download/win, установите с настройками по умолчанию и запустите команду снова.' }
    } else {
        Fail 'нет winget. Скачайте Git с git-scm.com/download/win, установите с настройками по умолчанию и запустите команду снова.'
    }
    Say ''

    # Шаг 2. Claude Code
    Say 'Шаг 2 из 4. Claude Code'
    Refresh-Path
    if ($env:SKIP_CLAUDE -eq '1') {
        Ok 'пропускаю по просьбе (SKIP_CLAUDE=1)'
    } elseif (Get-Command claude -ErrorAction SilentlyContinue) {
        Ok ("уже установлен: " + (claude --version 2>$null | Select-Object -First 1))
    } else {
        Say '  Скачиваю официальный установщик Anthropic…'
        # Отдельный процесс: если официальный установщик завершится через exit, наш скрипт продолжит работу
        & powershell -NoProfile -ExecutionPolicy Bypass -Command "[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; irm https://claude.ai/install.ps1 | iex"
        Refresh-Path
        if (Get-Command claude -ErrorAction SilentlyContinue) {
            Ok ("установлен: " + (claude --version 2>$null | Select-Object -First 1))
        } else {
            Fail 'Claude Code не поставился.'
            Say  '     Проверьте интернет и доступность сервиса в вашем регионе (либо используйте шаблон с Codex или Gemini CLI через AGENTS.md).'
            Say  '     Запасной путь, если стоит Node.js:  npm install -g @anthropic-ai/claude-code'
            Say  '     Шаблон всё равно скачаю, чтобы вернуться к агенту позже.'
        }
    }
    Say ''

    # Шаг 3. Шаблон
    Say "Шаг 3 из 4. Шаблон в папку $Dir"
    $Existing = Get-Item -LiteralPath $Dir -Force -ErrorAction SilentlyContinue
    if ($Existing -and -not (Test-Path -LiteralPath $Dir)) {
        Fail "$Dir — сломанная ссылка, не трогаю её"
        Say  '     Удалите её вручную или задайте другую папку через $env:STARTER_DIR.'
        return
    } elseif ($Existing -and -not $Existing.PSIsContainer) {
        Fail "$Dir уже существует, но это не папка"
        Say  '     Уберите этот файл или задайте другую папку через $env:STARTER_DIR.'
        return
    } elseif (Test-Path -LiteralPath $Dir -PathType Container) {
        Ok 'папка уже есть, не трогаю её'
    } else {
        $Tmp = Join-Path ([IO.Path]::GetTempPath()) ("starter-" + [Guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $Tmp | Out-Null
        $Zip = Join-Path $Tmp 'starter.zip'
        try {
            if ($ZipSrc -like 'https://*') {
                try { Invoke-WebRequest -UseBasicParsing -Uri $ZipSrc -OutFile $Zip -ErrorAction Stop } catch { }
            } elseif ($ZipSrc -like 'http://*') {
                Fail "поддерживается только HTTPS (не HTTP): $ZipSrc"
                return
            } else {
                try { Copy-Item -LiteralPath $ZipSrc -Destination $Zip -ErrorAction Stop } catch { }
            }
            if (-not (Test-Path -LiteralPath $Zip) -or (Get-Item -LiteralPath $Zip).Length -eq 0) {
                Fail "не смог скачать шаблон: $ZipSrc"
                Say  '     Проверьте интернет или скачайте ZIP вручную: на странице шаблона кнопка Code, затем Download ZIP.'
                return
            }
            try {
                Expand-Archive -Path $Zip -DestinationPath (Join-Path $Tmp 'x') -Force -ErrorAction Stop
            } catch {
                Fail 'архив шаблона повреждён или не тот'
                return
            }
            $Inner = Get-ChildItem (Join-Path $Tmp 'x') -Directory | Select-Object -First 1
            if (-not $Inner -or -not (Test-Path -LiteralPath (Join-Path $Inner.FullName 'AGENTS.md'))) {
                Fail 'архив шаблона повреждён или не тот'
                return
            }
            $Parent = Split-Path $Dir -Parent
            if ($Parent -and -not (Test-Path -LiteralPath $Parent)) { New-Item -ItemType Directory -Path $Parent | Out-Null }
            Move-Item -LiteralPath $Inner.FullName -Destination $Dir
            Ok 'шаблон на месте'
        } finally {
            if (Test-Path -LiteralPath $Tmp) { Remove-Item -LiteralPath $Tmp -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
    Say ''

    # Шаг 4. Проверка
    Say 'Шаг 4 из 4. Проверка'
    $Check = Join-Path $Dir 'setup\check.ps1'
    if (-not (Test-Path -LiteralPath $Check -PathType Leaf) -or -not (Test-Path -LiteralPath (Join-Path $Dir 'AGENTS.md') -PathType Leaf)) {
        Fail "в папке $Dir нет файлов шаблона (setup\check.ps1 и AGENTS.md)"
        Say  '     Похоже, папка создана для других задач. Задайте другую папку через $env:STARTER_DIR или переименуйте старую.'
        return
    }
    & powershell -NoProfile -ExecutionPolicy Bypass -File $Check -Dir $Dir
    if ($LASTEXITCODE -eq 0) {
        Say 'Дальше:'
        Say "  cd `"$Dir`""
        Say '  claude'
        Say 'При первом запуске войдите в свой аккаунт и напишите агенту: привет'
        Say 'Если PowerShell пишет, что команда claude не найдена, — закройте окно и откройте новое.'
    }
}
