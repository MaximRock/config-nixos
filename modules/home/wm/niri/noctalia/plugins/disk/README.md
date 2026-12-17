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

Все настройки виджета (`path`, `bar`, `glyphs`, `accent`, `transparency`,
`update_ms` и др.) берутся из **единого конфига**
`modules/home/wm/niri/noctalia/plugins/_shared/config.luau` — секция `disk`
плюс общая `appearance`/`glyph_banks`. Правка этого файла перезагружает все
виджеты (hot-reload модуля), отдельная перезагрузка Noctalia не нужна.

| Ключ | Где задаётся | По умолчанию | Значение |
|---|---|---|---|
| `path` | `config.luau` → `disk.path` | `"/"` | Точка монтирования (абсолютный путь или `~/...`; без ведущего `/` дополняется) |
| `update_ms` | `config.luau` → `disk.update_ms` | `10000` | Период перерисовки карточки, мс |
| `accent` | `config.luau` → `disk.accent` или `appearance.accent` | `"primary"` | `primary` (цвет темы) или hex `#rrggbb` / `#rrggbbaa`; некорректное значение → `primary` |
| `bar` | `config.luau` → `disk.bar` или `appearance.bar` | `"segments"` | `segments` — 16 сегментов; `ascii` — строка `[██████████░░░░░░░░]` (18 ячеек) |
| `glyphs` | `config.luau` → `disk.glyphs` или `appearance.glyphs` | `"blocks"` | Банк для `bar = ascii`: `blocks` (`█`/`░`), `chars` (`#`/`·`), `dots` (`●`/`·`), `shade` (`▓`/`░`) |
| `transparency` | `config.luau` → `disk.transparency` или `appearance.transparency` | `30` | Прозрачность фона карточки, `0..100`: `0` — сплошной чёрный, `100` — полностью прозрачный |

### Примеры в `config.luau`

Дефолт (сегменты, акцент темы):

```lua
disk = {
  path = "/",
  update_ms = 10000,
},
```

ASCII-бар с заливкой блоками и оранжевым акцентом:

```lua
disk = {
  path = "/home",
  bar = "ascii",
  glyphs = "blocks",
  accent = "#ff9e64",
},
```

ASCII-бар с символами и синим акцентом с альфа-каналом:

```lua
disk = {
  path = "/boot",
  bar = "ascii",
  glyphs = "chars",
  accent = "#7aa2f7cc",
},
```

Точки вместо блоков, путь без ведущего слэша (дополнится автоматически):

```lua
disk = {
  path = "boot",
  bar = "segments",
  glyphs = "dots",
},
```

Переопределить только для disk, оставив общий `appearance`:

```lua
disk = {
  path = "/",
  transparency = 60,
  glyphs = { fill = "▓", empty = "░" },
},
```

Обязательно `background = false` — иначе Noctalia рисует под карточкой свою
полупрозрачную подложку (`surface_container`, `background_opacity = 0.8`),
которая застилает обои и портит прозрачность фона карточки:

```toml
[desktop_widgets.widget.disk_usage.settings]
background = false
```

В конфиге виджета не задавайте `path`/`bar`/`glyphs`/`accent`/`transparency`
— они игнорируются (есть только в `config.luau`).

## Устройство

- `plugin.toml` — `id = "max/disk"`, `plugin_api = 22` (нужен `require`),
  `[[desktop_widget]] id = "usage"`, без блоков `[[setting]]` (единый конфиг).
- `desktop.luau` — `update()` раз в `disk.update_ms` + `onCardClick()`;
  рендер через декларативный `ui.*` (`desktopWidget.render`) и общую библиотеку
  `plugins/_shared/mono_ascii.luau`.
- `plugins/_shared/config.luau` — единый источник правды настроек всех
  виджетов mono-ascii (см. `plugins/_shared/README.md` для полного описания
  опций всех виджетов).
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

Проверка TOML:

```sh
python3 - <<'EOF'
import tomllib
tomllib.load(open("modules/home/wm/niri/noctalia/plugins/disk/plugin.toml", "rb"))
tomllib.load(open("modules/home/wm/niri/noctalia/settings.toml", "rb"))
print("TOML OK")
EOF
```

## Ограничения

- Только декларативный `ui.*` + Luau: нет произвольного Canvas, scanlines и
  посимвольной двухцветной раскраски ASCII-бара (одна строка `ui.label`).
- Обновление раз в 10 секунд, без анимаций/истории графика.
- Ширина карточки фиксированная (260 px), позиция и поворот — на стороне хоста.
