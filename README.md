# Survive from MrBon 2D — День 2 (MrBon StudioX)

Godot 4.4.1 + GDScript. Заставка MrBon StudioX, персонаж игрока и MrBon, карта 5×5 (клетка 512).

## Загрузка на GitHub с телефона
1. Создайте на github.com новый репозиторий и отметьте "Add a README file".
2. В репозитории: **Code → Codespaces → Create codespace on main** (лучше включить в браузере "Версия для ПК").
3. В списке файлов: долгое нажатие на пустое место → **Upload...** → выберите ZIP.
4. В терминале Codespace выполните по очереди:
```
unzip -o SurviveFromMrBon2D.zip
cp -r SurviveFromMrBon2D/. .
rm -rf SurviveFromMrBon2D SurviveFromMrBon2D.zip
git add -A
rm -f scripts/player.gd
git add -A
git commit -m "Day 2"
git push
```

## Скачать APK
1. Вкладка **Actions** → запуск **Build** (ждите зелёную галочку).
2. Внизу, **Artifacts** → `SurviveFromMrBon2D-android-debug`.
3. Распакуйте скачанный ZIP и откройте APK. Разрешите установку из неизвестных источников.

Это debug APK. Ключ создаётся заново при каждой сборке, поэтому перед установкой новой версии удалите старую.
Ручной запуск: Actions → Build → Run workflow.

## Управление
- Телефон: джойстик слева, **RUN** (удерживать) справа внизу, **HERO** справа вверху
- ПК: WASD/стрелки, Shift — бег. Геймпад: левый стик, A — бег

## Обновление: бой и OP Menu
Касание MrBon снимает 25% здоровья, затем 3 с защиты. Регенерация: через 15 с без урона, +5 каждые 2 с.
После смерти экран с кровью 3 с, затем перезапуск. Кнопка **OP** слева вверху.
**Не реализовано:** VR-режим Meta Quest, VR-контроллеры, переключение режимов по устройству.
**Не проверено:** Godot не запускался, всё новое требует проверки на телефоне.

## День 3
Лобби PLAY / SANDBOX. Музыка матча: положите `audio/match_music.mp3` (без неё конца по времени нет).
Звуки кадров: см. `audio/frames/README.txt`. OP Menu только в Sandbox. Godot локально не запускался.

## Настройки
В `scenes/player.tscn` и `scenes/mrbon.tscn` (или scripts/character.gd): `walk_speed`, `run_speed`,
`walk_frame_time` (0.5), `run_frame_time` (0.3), `footsteps_volume_db`, `gamepad_deadzone`.

Управляется только выбранный персонаж, второй стоит. Для будущего поведения монстра есть `ai_input` и `ai_running`.

## ПК
- **Windows:** workflow сам собирает артефакт `SurviveFromMrBon2D-windows`.
- **Linux:** добавьте в workflow шаг (или выполните там, где есть Godot и шаблоны):
  `mkdir -p build/linux && godot --headless --export-debug "Linux" build/linux/SurviveFromMrBon2D.x86_64`
- **macOS:** `mkdir -p build/macos && godot --headless --export-debug "macOS" build/macos/SurviveFromMrBon2D.zip`
  Приложение не подписано и не нотаризовано, macOS может его заблокировать.

## Meta Quest (НЕ реализовано)
VR-поддержки сейчас нет. План: включить OpenXR в настройках проекта, добавить XROrigin3D/XRController3D,
игровой мир показать через SubViewport на 3D-плоскости, а стик контроллера передавать в `external_input`
у MrBon. Потребуется отдельный preset с OpenXR-плагином и проверка на шлеме.

## Файлы
- `scenes/` — intro, main, player, mrbon
- `scripts/` — intro, main, character (бывший player.gd), virtual_joystick, action_button, character_picker
- `assets/sprites/` — MrBon; `assets/player/` — игрок; `assets/ui/` — логотип и иконка
- `audio/footsteps.ogg` — шаги MrBon; `audio/player_footsteps.ogg` — шаги игрока
- `source/` — оригиналы и PNG в полном размере

## Тестирование
**Проверено:** прозрачность картинок (на цветном фоне), извлечение звука, наличие всех файлов по ссылкам res://.

**НЕ проверено (Godot не запускался):** заставка, анимации 0.5/0.3 с, звуки шагов, поворот, управление двумя пальцами,
бег, выбор персонажа, карта 5×5 на экране, камера, сборка APK и Windows.
