# Установка вручную

Для случаев, когда команда из README не запускается: рабочий ноутбук без прав, антивирус, запрет скриптов. Те же шаги, только руками. Займёт 10–15 минут.

## Mac

1. **Claude Code.** Откройте страницу установки Claude Code на сайте Anthropic ([docs.claude.com](https://docs.claude.com) → Claude Code → Setup) и выполните команду для macOS. Нужен аккаунт в поддерживаемом регионе — либо используйте этот же шаблон с альтернативной моделью через `AGENTS.md`.
2. **Шаблон.** На странице [github.com/ranopostarel/insight-agent-starter](https://github.com/ranopostarel/insight-agent-starter) нажмите **Code → Download ZIP**. Распакуйте архив в домашнюю папку (в Finder: Переход → Домой) и переименуйте папку в `my-agent`.
3. **Проверка.** Откройте Терминал и выполните:
   ```
   cd ~/my-agent
   bash setup/check.sh
   ```
   В конце должно быть «Всё встало».

## Windows

1. **Git for Windows.** Скачайте с [git-scm.com/download/win](https://git-scm.com/download/win) и установите, во всех окнах оставляя настройки по умолчанию. Без него Claude Code на Windows не запускается.
2. **Claude Code.** Откройте страницу установки Claude Code на сайте Anthropic ([docs.claude.com](https://docs.claude.com) → Claude Code → Setup) и выполните команду для Windows в PowerShell. Нужен аккаунт в поддерживаемом регионе — либо используйте этот же шаблон с альтернативной моделью через `AGENTS.md`.
3. **Шаблон.** На странице [github.com/ranopostarel/insight-agent-starter](https://github.com/ranopostarel/insight-agent-starter) нажмите **Code → Download ZIP**. Распакуйте в `C:\Users\<ваше имя>\` (Проводник → Локальный диск C → Пользователи → папка с вашим именем) и переименуйте папку в `my-agent`.
4. **Проверка.** Откройте новое окно PowerShell и выполните (флаг `-ExecutionPolicy Bypass` разрешает запуск проверки на один раз; альтернатива на текущую сессию — `Set-ExecutionPolicy -Scope Process RemoteSigned`, затем `.\setup\check.ps1`):
   ```
   cd $HOME\my-agent
   powershell -ExecutionPolicy Bypass -File setup\check.ps1
   ```
   В конце должно быть «Всё встало».

## Если пишет, что команда не найдена

Закройте окно Терминала или PowerShell и откройте новое: программа уже установилась, но старое окно о ней не знает.

## Если нельзя ставить программы совсем

Обратитесь к администратору рабочего ноутбука или поставьте агента на личный компьютер. Шаблон при этом можно скачать и смотреть где угодно: это обычные текстовые файлы.
