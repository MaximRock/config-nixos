# Единый конфиг виджетов mono-ascii (`plugins/_shared`)

Единый источник правды настроек всех десктоп-виджетов Noctalia в стиле
`zen-dix/mono-ascii`:

- `max/disk` — диск (used / free / total)
- `max/ram` — RAM (used / free / total, swap)
- `max/cpu` — CPU (load, freq, temp, ядра)
- `max/gpu` — GPU (load, temp, VRAM)
- `max/system` — сводная панель (CPU/RAM/DSK/GPU/SWP, uptime, load, net)

Все настройки живут в **одном файле**
`modules/home/wm/niri/noctalia/plugins/_shared/config.luau` (аналог
общего `mono_ascii_prefs` в `zen-dix/mono-ascii`). Правка этого файла
горячо перезагружает все загруженные виджеты через `require` — отдельная
перезагрузка Noctalia не нужна.

## Структура

```
plugins/_shared/
├── config.luau   # единый источник правды (править только этот файл)
├── mono_ascii.luau   # общая библиотека рендера (карточка, бары, форматтеры)
└── README.md     # этот файл
```

Каждый виджет (`plugins/<имя>/desktop.luau`) делает
`require("../_shared/mono_ascii.luau")` → `mono.widget("<имя>")` и получает
свой стиль: секция виджета перекрывает общую `appearance`, отсутствующие ключи
наследуются из `appearance`.

## config.luau — схема

```lua
return {
  appearance = {
    font       = "FiraCode Nerd Font Mono", -- шрифт карточек
    accent     = "primary",                 -- "primary" | "#rrggbb" | "#rrggbbaa"
    transparency = 30,                      -- 0..100: 0 = чёрный, 100 = прозрачный
    bar        = "segments",                -- "segments" | "ascii"
    glyphs     = "blocks",                  -- имя банка или { fill = "...", empty = "..." }
    width      = 260,
    radius     = 16,
    segments   = 16,
    ascii_cells= 18,
  },

  glyph_banks = {
    blocks = { fill = "█", empty = "░" },
    chars  = { fill = "#", empty = "·" },
    dots   = { fill = "●", empty = "·" },
    shade  = { fill = "▓", empty = "░" },
  },
  sparkline = { "▁", "▂", "▃", "▄", "▅", "▆", "▇", "█" },

  disk  = { update_ms = 10000,  path = "/" },
  ram   = { update_ms = 2000,   show_swap = true },
  cpu   = { update_ms = 2000,   show_temp = true, show_freq = true,
            show_load = true, cores = "sparkline" },
  gpu   = { update_ms = 5000,   show_temp = true, show_vram = true },
  system= { update_ms = 3000,   disk_path = "/",
            rows = { "cpu", "ram", "disk", "gpu" },
            show_uptime = true, show_net = true, show_load = true },
}
```

### appearance (общее для всех виджетов)

| Ключ | Тип | Дефолт | Описание |
|---|---|---|---|
| `font` | string | `"FiraCode Nerd Font Mono"` | Моноширинный шрифт карточек |
| `accent` | string | `"primary"` | `"primary"` (цвет темы) или hex `#rrggbb` / `#rrggbbaa`; некорректное → `primary` |
| `transparency` | int | `30` | Прозрачность фона карточки, `0..100` (`0` = сплошной чёрный, `100` = полностью прозрачный) |
| `bar` | string | `"segments"` | `"segments"` — 16 сегментов; `"ascii"` — строка `[████░░░░░░░░]` |
| `glyphs` | string/table | `"blocks"` | Имя банка из `glyph_banks` или таблица `{ fill = "...", empty = "..." }` |
| `width` | int | `260` | Ширина карточки в px |
| `radius` | int | `16` | Радиус скругления карточки |
| `segments` | int | `16` | Количество сегментов в баре (`bar = segments`) |
| `ascii_cells` | int | `18` | Количество ячеек ASCII-бара (`bar = ascii`) |

Любой ключ `appearance` можно переопределить в секции конкретного виджета. Например, только для `ram` другой акцент:

```lua
ram = {
  accent = "#ff9e64",
  transparency = 50,
},
```

### glyph_banks — замена символов

Банки глифов для `bar = ascii`. Можно менять существующие или добавлять свои, затем выбирать по имени в `glyphs`:

```lua
glyph_banks = {
  blocks = { fill = "█", empty = "░" },
  chars  = { fill = "#", empty = "·" },
  dots   = { fill = "●", empty = "·" },
  shade  = { fill = "▓", empty = "░" },
  -- свой банк:
  braille = { fill = "⣿", empty = "⠀" },
},
```

Или задать глифы прямо в секции виджета (таблица, а не имя):

```lua
disk = {
  glyphs = { fill = "▓", empty = "░" },
},
```

### sparkline

Глифы для отображения загрузки ядер CPU (`cpu.cores = "sparkline"`):

```lua
sparkline = { "▁", "▂", "▃", "▄", "▅", "▆", "▇", "█" },
```

## Опции по виджетам

### max/disk

| Ключ | Тип | Дефолт | Описание |
|---|---|---|---|
| `path` | string | `"/"` | Точка монтирования (абсолютный путь или `~/...`) |
| `update_ms` | int | `10000` | Период перерисовки, мс |

### max/ram

| Ключ | Тип | Дефолт | Описание |
|---|---|---|---|
| `update_ms` | int | `2000` | Период перерисовки, мс |
| `show_swap` | bool | `true` | Показывать строку SWAP в breakdown |

### max/cpu

| Ключ | Тип | Дефолт | Описание |
|---|---|---|---|
| `update_ms` | int | `2000` | Период перерисовки, мс |
| `show_temp` | bool | `true` | Показывать температуру CPU |
| `show_freq` | bool | `true` | Показывать частоту CPU |
| `show_load` | bool | `true` | Показывать load average |
| `cores` | string | `"sparkline"` | `"sparkline"` | `"bars"` | `"off"` — отображение ядер |

### max/gpu

| Ключ | Тип | Дефолт | Описание |
|---|---|---|---|
| `update_ms` | int | `5000` | Период перерисовки, мс |
| `show_temp` | bool | `true` | Показывать температуру GPU |
| `show_vram` | bool | `true` | Показывать VRAM |

### max/system

| Ключ | Тип | Дефолт | Описание |
|---|---|---|---|
| `update_ms` | int | `3000` | Период перерисовки, мс |
| `disk_path` | string | `"/"` | Путь для метрики DSK |
| `rows` | array | `{"cpu","ram","disk","gpu"}` | Порядок и состав строк overview (`cpu`, `ram`, `disk`, `gpu`, `swap`) |
| `show_uptime` | bool | `true` | Показывать uptime (в теге и breakdown) |
| `show_net` | bool | `true` | Показывать сетевой трафик (breakdown) |
| `show_load` | bool | `true` | Показывать load average (breakdown) |

## Макет карточек

Все виджеты используют общую TUI-карточку:

```
▌ [ TITLE // SUB ] ──────────────────── [ TAG ]

метрика          значение · %
■ ■ ■ ■ □ □ □ □ □ □ □ □ □ □ □ □
футер...
```

- Клик по карточке переключает overview ↔ breakdown (как у `max/disk`).
- Фон — `#000000RR` с прозрачностью из `transparency`; обязательно
  `background = false` в настройках виджета (иначе подложка Noctalia зальёт
  обои).
- Шрифт — `FiraCode Nerd Font Mono`; цвета — роли палитры Noctalia.

## Hot-reload

Редактирование любого загруженного модуля (`config.luau`, `mono_ascii.luau`,
или `desktop.luau` виджета) перезагружает все владеющие виджеты автоматически.
Достаточно сохранить файл — виджеты перерисуются с новыми настройками.

## Связь `update_ms` с `[system.monitor]`

`update_ms` задаёт частоту перерисовки карточки. Реальная частота семплинга
задаётся глобально в `[system.monitor]` (cpu/mem 2 с, net 3 с, gpu 5 с,
disk 10 с). Дефолты `update_ms` подобраны под эти интервалы; более частая
перерисовка просто покажет последнее семплирование.

## Диагностика

```sh
noctalia plugins lint modules/home/wm/niri/noctalia/plugins/{disk,ram,cpu,gpu,system}
noctalia msg config-reload
noctalia msg plugins list
tail -n 80 ~/.cache/noctalia/noctalia.log | grep -iE 'max/(disk|ram|cpu|gpu|system)'
```

- `NO DATA` — `[system.monitor]` выключен или данные недоступны.
- `NO GPU SENSOR` — монитор работает, но нет сенсоров GPU (temp/usage/VRAM).
- `N/A` — отдельная метрика недоступна (карта не падает).

## Ограничения

- Только декларативный `ui.*` + Luau: нет произвольного Canvas, scanlines и
  посимвольной двухцветной раскраски ASCII-бара.
- Карточка фиксированной ширины (260 px по умолчанию); позиция — на стороне хоста.
- `settings.toml` в репо — симлинк на nix-store слой: правки базового
  `modules/home/wm/niri/noctalia/settings.toml` требуют
  `sudo nixos-rebuild switch --flake .#nixos`; для немедленной проверки записи
  дублируются в `~/.local/state/noctalia/settings.toml` (GUI-слой, приоритетнее).

## Связь с другими виджетами

Настройки `max/disk` также переехали в этот единый конфиг (секция `disk`);
старые `[[desktop_widget.setting]]` и `translations/` удалены. См.
`plugins/disk/README.md`.
