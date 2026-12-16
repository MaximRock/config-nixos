# Disk usage (`max/disk`) — десктоп-виджет Noctalia

TUI-виджет в стиле [`zen-dix/mono-ascii`](https://github.com/zen-dix/mono-ascii):
использование файловой системы в моноширинной типографике, с сегментированным
или ASCII-баром и breakdown по клику.

## Что показывает

Overview (по умолчанию):

```
▌ [ DISK // USAGE ] ────────────────── [ FS ]

DSK                      144.8/218G · 66%
■ ■ ■ ■ ■ ■ ■ ■ ■ ■ ■ □ □ □ □ □
FREE 62.1G
```

Breakdown (клик по карточке; повторный клик возвращает overview):

```
▌ [ DISK // USAGE ] ────────────────── [ FS ]

> USED                        144.8 GB
  FREE                         62.1 GB
  TOTAL                       218.0 GB
```

Нет данных (`diskStats` вернул `nil`/ошибку):

```
▌ [ DISK // USAGE ] ────────────────── [ FS ]

NO DATA
/no/such/path
```

Данные: `total = totalBytes`, `used = totalBytes - freeBytes`,
`free = availableBytes or freeBytes`, объёмы в GiB (1024³). Обновление — раз
в 10 секунд; клик дополнительно перечитывает `diskStats`.

## Настройки

Настройки entry `usage` (в GUI — инспектор виджета; в конфиге — под
`[desktop_widgets.widget.disk_usage.settings]`):

| Ключ | Тип | По умолчанию | Значение |
|---|---|---|---|
| `path` | string | `"/"` | Точка монтирования (абсолютный путь или `~/...`; без ведущего `/` дополняется) |
| `bar` | select | `"segments"` | `segments` — 16 сегментов; `ascii` — строка `[██████████░░░░░░░░]` (18 ячеек) |
| `glyphs` | select | `"blocks"` | Банк для `bar = ascii`: `blocks` (`█`/`░`), `chars` (`#`/`·`), `dots` (`●`/`·`) |
| `accent` | string | `"primary"` | `primary` (цвет темы) или hex `#rrggbb` / `#rrggbbaa`; некорректное значение → `primary` |

Пример в `settings.toml`:

```toml
[desktop_widgets.widget.disk_usage.settings]
path = "/"
bar = "ascii"
glyphs = "chars"
accent = "#ff9e64"
```

Учёт слоёв конфига: базовый `modules/home/wm/niri/noctalia/settings.toml`
подключён симлинком в `~/.config/noctalia/settings.toml`, а GUI-правки
(в том числе редактор виджетов) пишутся в `~/.local/state/noctalia/settings.toml`
и перекрывают базовый слой. После правок в репо — `noctalia msg config-reload`.

## Устройство

- `plugin.toml` — `id = "max/disk"`, `plugin_api = 16`, `[[desktop_widget]]`
  `id = "usage"`, настройки `path`/`bar`/`glyphs`/`accent`.
- `desktop.luau` — `update()` раз в 10 с + `onCardClick()`; рендер через
  декларативный `ui.*` (`desktopWidget.render`).
- `translations/en.json`, `translations/ru.json` — подписи настроек.
- Типографика — `FiraCode Nerd Font Mono` (системный моноширинный шрифт);
  цвета — роли палитры Noctalia (`primary`, `on_surface`, `on_surface_variant`,
  `outline_variant`, `surface_container`), поэтому виджет следует теме обоев.
- Путь санитизируется; `diskStats` вызывается в `pcall`, при ошибке — `NO DATA`.

## Перемещение виджета (редактор Noctalia)

```sh
noctalia msg desktop-widgets-edit    # открыть редактор
noctalia msg desktop-widgets-exit    # закрыть (или кнопка Done)
```

Открывать на пустом workspace; перетаскивать мышью (`Shift+drag` — без привязки
к сетке, `G` — сетка 16 px). Позиция сохраняется в
`~/.local/state/noctalia/settings.toml` и перекрывает базовые `cx/cy` из
`modules/home/wm/niri/noctalia/settings.toml`.

## Диагностика

```sh
noctalia plugins lint modules/home/wm/niri/noctalia/plugins/disk
noctalia msg plugins list | grep max/disk
noctalia msg config-reload
tail -n 80 ~/.cache/noctalia/noctalia.log | grep -iE 'max/disk|plugin'
```

Проверка TOML/переводов:

```sh
python3 - <<'EOF'
import tomllib, json
tomllib.load(open("modules/home/wm/niri/noctalia/plugins/disk/plugin.toml", "rb"))
tomllib.load(open("modules/home/wm/niri/noctalia/settings.toml", "rb"))
for lang in ("en", "ru"):
    json.load(open(f"modules/home/wm/niri/noctalia/plugins/disk/translations/{lang}.json"))
EOF
```

## Ограничения

- Только декларативный `ui.*` + Luau: нет произвольного Canvas, scanlines и
  посимвольной двухцветной раскраски ASCII-бара (одна строка `ui.label`).
- Обновление раз в 10 секунд, без анимаций/истории графика.
- Ширина карточки фиксированная (260 px), позиция и поворот — на стороне хоста.
