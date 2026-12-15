#!/usr/bin/env bash
# Установщик стартового набора «моя оболочка агента» для Mac (и Linux).
# Что делает:
#   1) ставит Claude Code официальным установщиком Anthropic, если его ещё нет;
#   2) скачивает шаблон ZIP-архивом (git не нужен) в папку ~/my-agent;
#   3) запускает проверку и пишет «Всё встало» или что не так.
# Ничего не удаляет. Если папка ~/my-agent уже есть — не трогает её.
#
# Запуск одной строкой (адрес — в README):
#   curl -fsSL https://raw.githubusercontent.com/ranopostarel/insight-agent-starter/v1.0/setup/install.sh | bash
#
# Настройки для проверки и запасных путей (необязательно):
#   STARTER_DIR=папка          куда положить шаблон (по умолчанию ~/my-agent)
#   STARTER_ZIP=путь_или_адрес  взять архив шаблона отсюда
#   SKIP_CLAUDE=1              не ставить Claude Code (например, если ставите Codex или Gemini CLI)

set -u

REPO="ranopostarel/insight-agent-starter"
VERSION="v1.0"
STARTER_DIR="${STARTER_DIR:-$HOME/my-agent}"
STARTER_ZIP="${STARTER_ZIP:-https://github.com/$REPO/archive/refs/tags/$VERSION.zip}"

say()  { printf '%s\n' "$*"; }
ok()   { printf '  [ok] %s\n' "$*"; }
fail() { printf '  [!!] %s\n' "$*"; }

TMP=""
cleanup() { [ -n "$TMP" ] && [ -d "$TMP" ] && rm -rf "$TMP"; }
trap cleanup EXIT INT TERM

# Всё внутри main: при запуске через «curl | bash» скрипт выполнится, только когда скачается целиком.
main() {
  say ""
  say "Ставлю стартовый набор агента."
  say ""

  # Шаг 1. Claude Code
  export PATH="$HOME/.local/bin:$PATH"
  say "Шаг 1 из 3. Claude Code"
  if [ "${SKIP_CLAUDE:-0}" = "1" ]; then
    ok "пропускаю по просьбе (SKIP_CLAUDE=1)"
  elif command -v claude >/dev/null 2>&1; then
    ok "уже установлен: $(claude --version 2>/dev/null | head -n 1)"
  else
    say "  Скачиваю официальный установщик Anthropic…"
    if curl -fsSL --proto '=https' --tlsv1.2 https://claude.ai/install.sh | bash; then
      export PATH="$HOME/.local/bin:$PATH"
      hash -r 2>/dev/null
    fi
    if command -v claude >/dev/null 2>&1; then
      ok "установлен: $(claude --version 2>/dev/null | head -n 1)"
    else
      fail "Claude Code не поставился."
      say  "     Проверьте интернет и доступность сервиса в вашем регионе (либо используйте шаблон с Codex или Gemini CLI через AGENTS.md)."
      say  "     Запасной путь, если стоит Node.js:  npm install -g @anthropic-ai/claude-code"
      say  "     Шаблон всё равно скачаю, чтобы вернуться к агенту позже."
    fi
  fi
  say ""

  # Шаг 2. Шаблон
  say "Шаг 2 из 3. Шаблон в папку $STARTER_DIR"
  if [ -L "$STARTER_DIR" ] && [ ! -e "$STARTER_DIR" ]; then
    fail "$STARTER_DIR — сломанная ссылка, не трогаю её"
    say  "     Удалите её вручную или задайте другую папку через STARTER_DIR."
    return 1
  elif [ -e "$STARTER_DIR" ] && [ ! -d "$STARTER_DIR" ]; then
    fail "$STARTER_DIR уже существует, но это не папка"
    say  "     Уберите этот файл или задайте другую папку через STARTER_DIR."
    return 1
  elif [ -d "$STARTER_DIR" ]; then
    ok "папка уже есть, не трогаю её"
  else
    TMP="$(mktemp -d 2>/dev/null)"
    if [ -z "$TMP" ] || [ ! -d "$TMP" ]; then
      fail "не смог создать временную папку"
      return 1
    fi
    ZIP="$TMP/starter.zip"
    case "$STARTER_ZIP" in
      https://*) curl -fsSL --proto '=https' --tlsv1.2 "$STARTER_ZIP" -o "$ZIP" ;;
      http://*)
        fail "поддерживается только HTTPS (не HTTP): $STARTER_ZIP"
        return 1
        ;;
      *)         cp "$STARTER_ZIP" "$ZIP" ;;
    esac
    if [ ! -s "$ZIP" ]; then
      fail "не смог скачать шаблон: $STARTER_ZIP"
      say  "     Проверьте интернет или скачайте ZIP вручную: на странице шаблона кнопка Code → Download ZIP."
      return 1
    fi
    unzip -q "$ZIP" -d "$TMP/x" >/dev/null 2>&1
    INNER="$(find "$TMP/x" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | head -n 1)"
    if [ -z "$INNER" ] || [ ! -f "$INNER/AGENTS.md" ]; then
      fail "архив шаблона повреждён или не тот"
      return 1
    fi
    mkdir -p "$(dirname "$STARTER_DIR")"
    mv "$INNER" "$STARTER_DIR"
    rm -rf "$TMP"
    TMP=""
    ok "шаблон на месте"
  fi
  say ""

  # Шаг 3. Проверка
  say "Шаг 3 из 3. Проверка"
  CHECK="$STARTER_DIR/setup/check.sh"
  if [ ! -f "$CHECK" ] || [ -L "$CHECK" ] || [ ! -f "$STARTER_DIR/AGENTS.md" ]; then
    fail "в папке $STARTER_DIR нет файлов шаблона (setup/check.sh и AGENTS.md)"
    say  "     Похоже, папка создана для других задач. Задайте другую папку через STARTER_DIR или переименуйте старую."
    return 1
  fi
  bash "$CHECK" "$STARTER_DIR"
  CODE=$?

  if [ $CODE -eq 0 ]; then
    say "Дальше:"
    say "  cd \"$STARTER_DIR\""
    say "  claude"
    say "При первом запуске войдите в свой аккаунт и напишите агенту: привет"
    say "Если терминал пишет «command not found: claude» — закройте окно Терминала и откройте новое."
  fi
  return $CODE
}

main "$@"
exit $?
