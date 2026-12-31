# Survive from MrBon 2D — День 1 (MrBon StudioX)

Godot 4.4.1 + GDScript. MrBon ходит по большой пустой карте 40000×40000.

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
git commit -m "Day 1"
git push
```

## Скачать APK
1. Вкладка **Actions** → запуск **Build** (ждите зелёную галочку).
2. Внизу, **Artifacts** → `SurviveFromMrBon2D-android-debug`.
3. Распакуйте скачанный ZIP и откройте APK. Разрешите установку из неизвестных источников.

Это debug APK. Ключ создаётся заново при каждой сборке, поэтому перед установкой новой версии удалите старую.
Ручной запуск: Actions → Build → Run workflow.

## Управление
- ПК: WASD или стрелки
- Телефон/планшет: круглый джойстик слева внизу
- Геймпад: левый стик

## Настройки (scripts/player.gd)
| Параметр | Что делает |
|---|---|
| `speed` | скорость |
| `gamepad_deadzone` | мёртвая зона стика |
| `footsteps_volume_db` | громкость шагов |
| `frame_time` | смена кадра ходьбы (0.5 с) |
| `flip_when_moving_left` | зеркалить при ходьбе влево (выключено) |

Слабая сетка на полу нужна, чтобы было видно движение. Отключить: `show_grid = false` в scripts/main.gd.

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
- `scenes/` — main, player
- `scripts/` — main, player, virtual_joystick
- `assets/sprites/` — прозрачные PNG 512×512 для игры
- `source/transparent_2048/` — прозрачные PNG в полном размере
- `source/original/` — ваш оригинальный файл со звуком (MP4)
- `audio/footsteps.ogg` — звук из MP4 в формате для Godot

## Тестирование
**Проверено:** фон PNG прозрачный (проверено на зелёном фоне), звук извлечён из MP4, файл workflow читается как YAML.

**НЕ проверено (Godot не запускался):** открытие проекта, загрузка спрайтов в игре, анимация, движение,
звук шагов, камера, джойстик, геймпад, сборка APK и Windows в GitHub Actions.
