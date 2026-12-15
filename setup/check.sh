#!/usr/bin/env bash
# Проверка, что стартовый набор встал. Ничего не меняет.
# Запуск из папки агента:  bash setup/check.sh

DIR="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
export PATH="$HOME/.local/bin:$PATH"
PROBLEMS=0

ok()   { printf '  [ok] %s\n' "$*"; }
fail() { printf '  [!!] %s\n' "$*"; PROBLEMS=$((PROBLEMS + 1)); }
note() { printf '  [--] %s\n' "$*"; }

# 1. Агент
if command -v claude >/dev/null 2>&1; then
  ok "1. Claude Code отвечает: $(claude --version 2>/dev/null | head -n 1)"
elif command -v codex >/dev/null 2>&1 || command -v gemini >/dev/null 2>&1; then
  ok "1. Claude Code нет, но есть другой агент (Codex или Gemini CLI)"
else
  fail "1. Агент не найден. Откройте новое окно Терминала и запустите проверку снова. Не помогло — запустите установку ещё раз."
fi

# 2. Папка
if [ -d "$DIR" ]; then
  ok "2. Папка агента: $DIR"
else
  fail "2. Нет папки $DIR"
fi

# 3. Голова
if [ -f "$DIR/AGENTS.md" ] && [ -f "$DIR/CLAUDE.md" ]; then
  ok "3. Голова на месте (AGENTS.md и CLAUDE.md)"
else
  fail "3. Нет AGENTS.md или CLAUDE.md — скачайте шаблон заново"
fi

# 4. Папка скиллов
SK="$DIR/.claude/skills"
if [ -d "$SK" ]; then
  ok "4. Папка скиллов на месте"
else
  fail "4. Нет папки .claude/skills — скачайте шаблон заново"
fi

# 5. Скиллы (информация, не ошибка)
if [ -d "$SK" ]; then
  NAMES="$(find "$SK" -mindepth 2 -maxdepth 2 -name SKILL.md -exec dirname {} \; 2>/dev/null | xargs -n 1 basename 2>/dev/null | sort | tr '\n' ' ' | sed 's/ $//')"
  COUNT="$(printf '%s' "$NAMES" | wc -w | tr -d ' ')"
  if [ "$COUNT" -le 1 ]; then
    note "5. Скиллов: $COUNT ($NAMES) — пока только учебный, свои добавите на практике"
  else
    ok "5. Скиллов: $COUNT ($NAMES)"
  fi
fi

echo ""
if [ $PROBLEMS -eq 0 ]; then
  echo "Всё встало."
  echo ""
  exit 0
else
  echo "Не встало: пунктов с проблемой — $PROBLEMS. Что сделать — написано в строках с [!!]."
  echo ""
  exit 1
fi
