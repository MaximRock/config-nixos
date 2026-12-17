-- Единый источник правды настроек виджетов mono-ascii (disk/ram/cpu/gpu/system/net).
-- Аналог общего `mono_ascii_prefs` в zen-dix/mono-ascii.
-- Правка этого файла перезагружает все загруженные виджеты (hot-reload модуля).
-- Все комментарии — на русском; подписи виджетов ( английский uppercase ) — как в mono-ascii.
return {
  appearance = {
    font = "FiraCode Nerd Font Mono",
    accent = "primary",        -- "primary" | "#rrggbb" | "#rrggbbaa"
    transparency = 30,         -- 0..100: 0 = сплошной чёрный, 100 = полностью прозрачный
    bar = "segments",          -- "segments" | "ascii"
    glyphs = "blocks",         -- имя банка из glyph_banks или { fill = "...", empty = "..." }
    width = 260,
    radius = 16,
    segments = 16,
    ascii_cells = 18,
    min_height = 0,            -- 0 = авто (высота под контент); >0 = минимум
  },

  -- Замена символов: банки можно менять или добавлять свои; виджет выбирает по имени.
  glyph_banks = {
    blocks = { fill = "█", empty = "░" },
    chars  = { fill = "#", empty = "·" },
    dots   = { fill = "●", empty = "·" },
    shade  = { fill = "▓", empty = "░" },
  },
  sparkline = { "▁", "▂", "▃", "▄", "▅", "▆", "▇", "█" },

  -- Любой ключ appearance можно переопределить в секции виджета;
  -- отсутствующий ключ в секции наследует значение из appearance.
  disk = {
    update_ms = 10000,
    path = "/",
    model = "",                -- "" = авто из sysfs (TOSHIBA-TR200)
  },
  ram = {
    update_ms = 2000,
    show_swap = true,
    model = "Kingston KF552C40-16",
  },
  cpu = {
    update_ms = 2000,
    show_temp = true,
    show_freq = true,
    show_load = true,
    cores = "sparkline",       -- "sparkline" | "bars" | "off"
    model = "",                -- "" = авто из /proc/cpuinfo → i5-12600K
  },
  gpu = {
    update_ms = 5000,
    show_temp = true,
    show_vram = true,
    model = "RX 6600",         -- API не отдаёт имя GPU; задаётся вручную
  },
  system = {
    update_ms = 3000,
    disk_path = "/",
    rows = { "cpu", "ram", "disk", "gpu" }, -- порядок и состав строк (ещё: "swap")
    show_uptime = true,
    show_net = true,
    show_load = true,
    min_height = 0,            -- авто: карточка растёт под содержимое (выше остальных)
  },
  net = {
    update_ms = 3000,
    interface = "",            -- "" = авто: интерфейс с максимальным трафиком (без lo)
  },
}
