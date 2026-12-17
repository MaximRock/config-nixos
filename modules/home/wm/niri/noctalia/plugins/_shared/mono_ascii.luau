--!nonstrict
-- Общая библиотека рендера TUI-карточек в стиле mono-ascii
-- для виджетов Noctalia max/{disk,ram,cpu,gpu,system}.
-- Читает единый конфиг: require("./config.luau") из той же папки.
-- Требует плагин API 22 (require); Noctalia v5.6.0 поддерживает до API 56.
local config = require("./config.luau")

local FONT = "FiraCode Nerd Font Mono"
local PAD = 14
local BORDER_W = 2 * PAD -- 28

local GLYPH_BANKS = type(config.glyph_banks) == "table" and config.glyph_banks or {
  blocks = { fill = "█", empty = "░" },
  chars  = { fill = "#", empty = "·" },
  dots   = { fill = "●", empty = "·" },
}

local M = {}

-- утилиты --------------------------------------------------------------
local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

local function toInt(v, def)
  if type(v) ~= "number" then return def end
  return math.floor(v + 0.5)
end

-- акцент --------------------------------------------------------------
local function normalizeAccent(value)
  if value == "primary" then return value end
  if type(value) == "string" then
    if #value == 7 and value:match("^#%x%x%x%x%x%x$") then return value end
    if #value == 9 and value:match("^#%x%x%x%x%x%x%x%x$") then return value end
  end
  return "primary"
end

local function fillFor(transparency)
  local t = clamp(toInt(transparency, 30), 0, 100)
  local alphaByte = math.floor((100 - t) * 255 / 100 + 0.5)
  return string.format("#000000%02x", alphaByte)
end

-- глифы ---------------------------------------------------------------
local function resolveGlyphs(glyphs)
  if type(glyphs) == "string" then
    local bank = GLYPH_BANKS[glyphs]
    if bank then return bank end
    return GLYPH_BANKS.blocks
  end
  if type(glyphs) == "table" and type(glyphs.fill) == "string" and type(glyphs.empty) == "string" then
    return glyphs
  end
  return GLYPH_BANKS.blocks
end

-- стиль виджета: appearance + переопределения секции ------------------
function M.widget(name)
  local section = type(config[name]) == "table" and config[name] or {}
  local app = type(config.appearance) == "table" and config.appearance or {}

  local style = {}
  style.font       = type(section.font) == "string" and section.font or app.font or FONT
  style.accent     = normalizeAccent(type(section.accent) == "string" and section.accent or app.accent)
  style.transparency = clamp(toInt(section.transparency, app.transparency or 30), 0, 100)
  style.fill       = fillFor(style.transparency)
  local barVal = type(section.bar) ~= "nil" and section.bar or app.bar
  style.bar        = barVal == "ascii" and "ascii" or "segments"
  style.glyphs     = resolveGlyphs(type(section.glyphs) ~= "nil" and section.glyphs or app.glyphs)
  style.width      = clamp(toInt(section.width, app.width or 260), 120, 2000)
  style.radius     = clamp(toInt(section.radius, app.radius or 16), 0, 128)
  style.segments   = clamp(toInt(section.segments, app.segments or 16), 4, 64)
  style.ascii_cells= clamp(toInt(section.ascii_cells, app.ascii_cells or 18), 8, 64)
  style.update_ms  = clamp(toInt(section.update_ms, 1000), 500, 300000)
  -- пробрасываем остальные ключи секции (disk_path, rows, show_swap, show_temp, …)
  for k, v in pairs(section) do
    if style[k] == nil then
      style[k] = v
    end
  end
  return style
end

-- разметка -------------------------------------------------------------
local function label(props)
  props.fontFamily = props.fontFamily or FONT
  return ui.label(props)
end

function M.card(style, children)
  return ui.column({
    width = style.width,
    padding = PAD,
    gap = 10,
    align = "start",
    fill = style.fill,
    radius = style.radius,
    onClick = "onCardClick",
  }, children)
end

function M.header(style, title, tag)
  local bracketColor = "on_surface_variant"
  local contentW = style.width - BORDER_W
  return ui.row({ width = contentW, gap = 4, align = "center" }, {
    ui.box({ width = 3, height = 12, radius = 1, fill = style.accent }),
    label({ text = "[", fontSize = 11, fontWeight = "bold", color = bracketColor }),
    label({ text = title, fontSize = 11, fontWeight = "bold", color = style.accent }),
    label({ text = "]", fontSize = 11, fontWeight = "bold", color = bracketColor }),
    ui.box({ height = 1, flexGrow = 1, fill = "outline_variant/0.5" }),
    label({ text = "[", fontSize = 10, fontWeight = "bold", color = bracketColor }),
    label({ text = tag, fontSize = 10, fontWeight = "bold", color = bracketColor }),
    label({ text = "]", fontSize = 10, fontWeight = "bold", color = bracketColor }),
  })
end

function M.metricRow(style, name, value, nameColor)
  local contentW = style.width - BORDER_W
  return ui.row({ width = contentW, align = "center", justify = "space_between" }, {
    label({ text = name, fontSize = 12, fontWeight = "bold", color = nameColor }),
    label({ text = value, fontSize = 12, color = "on_surface" }),
  })
end

function M.segmentsBar(style, frac)
  local active = math.floor(frac * style.segments + 0.5)
  local segs = {}
  for i = 1, style.segments do
    segs[i] = ui.box({
      height = 7,
      radius = 2,
      flexGrow = 1,
      fill = i <= active and style.accent or "outline_variant/0.25",
    })
  end
  return ui.row({ width = style.width - BORDER_W, gap = 2, align = "center" }, segs)
end

function M.asciiBar(style, frac)
  local bank = style.glyphs
  local filled = math.max(0, math.min(style.ascii_cells, math.floor(frac * style.ascii_cells + 0.5)))
  local text = "[" .. string.rep(bank.fill, filled) .. string.rep(bank.empty, style.ascii_cells - filled) .. "]"
  return label({ text = text, fontSize = 12, color = "on_surface_variant" })
end

function M.bar(style, frac)
  if style.bar == "ascii" then return M.asciiBar(style, frac) end
  return M.segmentsBar(style, frac)
end

function M.sparkline(style, values)
  local bank = type(config.sparkline) == "table" and config.sparkline or { "▁", "▂", "▃", "▄", "▅", "▆", "▇", "█" }
  local n = #bank
  local glyphs = {}
  for _, v in ipairs(values) do
    local f = clamp(tonumber(v) or 0, 0, 1)
    local idx = math.floor(f * n + 0.5)
    if idx < 1 then idx = 1 end
    if idx > n then idx = n end
    table.insert(glyphs, bank[idx])
  end
  return label({ text = table.concat(glyphs), fontSize = 12, color = "on_surface_variant" })
end

-- форматеры ------------------------------------------------------------
M.format = {}
local GIB = 1024 * 1024 * 1024

function M.format.gbFromMb(mb)
  local v = tonumber(mb) or 0
  return string.format("%.1f GB", v / 1024)
end

function M.format.gbFromBytes(bytes)
  local v = tonumber(bytes) or 0
  return string.format("%.1f GB", v / GIB)
end

function M.format.pct(n)
  local v = tonumber(n) or 0
  return string.format("%d%%", math.floor(clamp(v, 0, 100) + 0.5))
end

function M.format.rate(bps)
  local v = tonumber(bps) or 0
  if v < 1024 then return string.format("%.0f B/s", v) end
  if v < 1024 * 1024 then return string.format("%.1f KB/s", v / 1024) end
  return string.format("%.1f MB/s", v / (1024 * 1024))
end

function M.format.uptime(seconds)
  local s = math.floor(tonumber(seconds) or 0)
  local d = math.floor(s / 86400); s = s % 86400
  local h = math.floor(s / 3600); s = s % 3600
  local m = math.floor(s / 60)
  if d > 0 then return string.format("%dd %02dh %02dm", d, h, m) end
  if h > 0 then return string.format("%dh %02dm", h, m) end
  return string.format("%dm", m)
end

function M.format.uptimeShort(seconds)
  local s = math.floor(tonumber(seconds) or 0)
  local d = math.floor(s / 86400); s = s % 86400
  local h = math.floor(s / 3600)
  if d > 0 then return string.format("%dd%02dh", d, h) end
  return string.format("%dh", h)
end

return M
