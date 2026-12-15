# Проверка, что стартовый набор встал. Ничего не меняет.
# Запуск из папки агента:
#   powershell -ExecutionPolicy Bypass -File setup\check.ps1

param([string]$Dir = (Split-Path -Parent $PSScriptRoot))

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$LocalBin = Join-Path $env:USERPROFILE '.local\bin'
$env:Path = "$LocalBin;" + [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
$script:Problems = 0

function Ok($t)   { Write-Host "  [ok] $t" -ForegroundColor Green }
function Fail($t) { Write-Host "  [!!] $t" -ForegroundColor Yellow; $script:Problems++ }
function Note($t) { Write-Host "  [--] $t" }

# 1. Агент
if (Get-Command claude -ErrorAction SilentlyContinue) {
    Ok ("1. Claude Code отвечает: " + (claude --version 2>$null | Select-Object -First 1))
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        Fail '1. Нет Git for Windows — без него Claude Code не запустится. Поставьте с git-scm.com/download/win.'
    }
} elseif ((Get-Command codex -ErrorAction SilentlyContinue) -or (Get-Command gemini -ErrorAction SilentlyContinue)) {
    Ok '1. Claude Code нет, но есть другой агент (Codex или Gemini CLI)'
} else {
    Fail '1. Агент не найден. Откройте новое окно PowerShell и запустите проверку снова. Не помогло — запустите установку ещё раз.'
}

# 2. Папка
if (Test-Path $Dir) { Ok "2. Папка агента: $Dir" } else { Fail "2. Нет папки $Dir" }

# 3. Голова
if ((Test-Path (Join-Path $Dir 'AGENTS.md')) -and (Test-Path (Join-Path $Dir 'CLAUDE.md'))) {
    Ok '3. Голова на месте (AGENTS.md и CLAUDE.md)'
} else {
    Fail '3. Нет AGENTS.md или CLAUDE.md — скачайте шаблон заново'
}

# 4. Папка скиллов
$Sk = Join-Path $Dir '.claude\skills'
if (Test-Path $Sk) { Ok '4. Папка скиллов на месте' } else { Fail '4. Нет папки .claude\skills — скачайте шаблон заново' }

# 5. Скиллы (информация, не ошибка)
if (Test-Path $Sk) {
    $Names = @(Get-ChildItem $Sk -Directory | Where-Object { Test-Path (Join-Path $_.FullName 'SKILL.md') } | ForEach-Object { $_.Name })
    if ($Names.Count -le 1) { Note ("5. Скиллов: " + $Names.Count + " (" + ($Names -join ' ') + ") — пока только учебный, свои добавите на практике") }
    else { Ok ("5. Скиллов: " + $Names.Count + " (" + ($Names -join ' ') + ")") }
}

Write-Host ''
if ($script:Problems -eq 0) {
    Write-Host 'Всё встало.' -ForegroundColor Green
    Write-Host ''
    exit 0
} else {
    Write-Host "Не встало: пунктов с проблемой — $($script:Problems). Что сделать — написано в строках с [!!]." -ForegroundColor Yellow
    Write-Host ''
    exit 1
}
