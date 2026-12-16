--!nonstrict
-- usage: TUI-карточка в стиле mono-ascii — DISK // USAGE:
-- overview (DSK + бар + FREE) и breakdown по клику (USED/FREE/TOTAL).

local GIB = 1024 * 1024 * 1024
local SEGMENTS = 16
local ASCII_CELLS = 18
local WIDTH = 260
local PAD = 14
local CONTENT_W = WIDTH - PAD * 2
local FONT = "FiraCode Nerd Font Mono"

local GLYPH_BANKS = {
  blocks = { fill = "█", empty = "░" },
  chars = { fill = "#", empty = "·" },
  dots = { fill = "●", empty = "·" },
}

local function sanitizePath(path)
  if type(path) ~= "string" or path == "" then return "/" end
  local first = path:sub(1, 1)
  if first == "/" or first == "~" then return path end
  return "/" .. path
end

local function normalizeAccent(value)
  if value == "primary" then return value end
  if type(value) == "string" then
    if #value == 7 and value:match("^#%x%x%x%x%x%x$") then return value end
    if #value == 9 and value:match("^#%x%x%x%x%x%x%x%x$") then return value end
  end
  return "primary"
end

local PATH = sanitizePath(noctalia.getConfig("path"))
local BAR = noctalia.getConfig("bar")
if BAR ~= "ascii" then BAR = "segments" end
local GLYPHS = noctalia.getConfig("glyphs")
if GLYPH_BANKS[GLYPHS] == nil then GLYPHS = "blocks" end
local ACCENT = normalizeAccent(noctalia.getConfig("accent"))

local TRANSPARENCY = tonumber(noctalia.getConfig("transparency"))
if not TRANSPARENCY or TRANSPARENCY < 0 or TRANSPARENCY > 100 then TRANSPARENCY = 30 end
local ALPHA_BYTE = math.floor((100 - TRANSPARENCY) * 255 / 100 + 0.5)
local CARD_FILL = string.format("#000000%02x", ALPHA_BYTE)

local mode = 0
local latest = nil

local function ellipsize(text, maxChars)
  if #text <= maxChars then return text end
  if maxChars <= 1 then return text:sub(1, maxChars) end
  return text:sub(1, maxChars - 1) .. "…"
end

local function label(props)
  props.fontFamily = FONT
  return ui.label(props)
end

local function stats()
  if type(noctalia.diskStats) ~= "function" then return nil end
  local ok, result = pcall(noctalia.diskStats, PATH)
  if not ok or type(result) ~= "table" then return nil end
  return result
end

local function header(tag)
  local bracketColor = "on_surface_variant"
  return ui.row({ width = CONTENT_W, gap = 4, align = "center" }, {
    ui.box({ width = 3, height = 12, radius = 1, fill = ACCENT }),
    label({ text = "[", fontSize = 11, fontWeight = "bold", color = bracketColor }),
    label({ text = "DISK // USAGE", fontSize = 11, fontWeight = "bold", color = ACCENT }),
    label({ text = "]", fontSize = 11, fontWeight = "bold", color = bracketColor }),
    ui.box({ height = 1, flexGrow = 1, fill = "outline_variant/0.5" }),
    label({ text = "[", fontSize = 10, fontWeight = "bold", color = bracketColor }),
    label({ text = tag, fontSize = 10, fontWeight = "bold", color = bracketColor }),
    label({ text = "]", fontSize = 10, fontWeight = "bold", color = bracketColor }),
  })
end

local function card(children)
  return ui.column({
    width = WIDTH,
    padding = PAD,
    gap = 10,
    align = "start",
    fill = CARD_FILL,
    radius = 16,
    onClick = "onCardClick",
  }, children)
end

local function metricRow(name, value, nameColor)
  return ui.row({ width = CONTENT_W, align = "center", justify = "space_between" }, {
    label({ text = name, fontSize = 12, fontWeight = "bold", color = nameColor }),
    label({ text = value, fontSize = 12, color = "on_surface" }),
  })
end

local function segmentsBar(frac)
  local active = math.floor(frac * SEGMENTS + 0.5)
  local segs = {}
  for i = 1, SEGMENTS do
    segs[i] = ui.box({
      height = 7,
      radius = 2,
      flexGrow = 1,
      fill = i <= active and ACCENT or "outline_variant/0.25",
    })
  end
  return ui.row({ width = CONTENT_W, gap = 2, align = "center" }, segs)
end

local function asciiBar(frac)
  local bank = GLYPH_BANKS[GLYPHS]
  local filled = math.max(0, math.min(ASCII_CELLS, math.floor(frac * ASCII_CELLS + 0.5)))
  local text = "[" .. string.rep(bank.fill, filled) .. string.rep(bank.empty, ASCII_CELLS - filled) .. "]"
  return label({ text = text, fontSize = 12, color = "on_surface_variant" })
end

local function bar(frac)
  if BAR == "ascii" then return asciiBar(frac) end
  return segmentsBar(frac)
end

local function render()
  if latest == nil then
    desktopWidget.render(card({
      header("FS"),
      label({ text = "NO DATA", fontSize = 14, fontWeight = "bold", color = "on_surface" }),
      label({ text = ellipsize(PATH, 30), fontSize = 11, color = "on_surface_variant" }),
    }))
    return
  end

  local total = tonumber(latest.totalBytes) or 0
  local freeBytes = tonumber(latest.freeBytes) or 0
  local used = math.max(0, total - freeBytes)
  local free = tonumber(latest.availableBytes) or freeBytes
  local frac = total > 0 and math.max(0, math.min(1, used / total)) or 0
  local pct = math.floor(frac * 100 + 0.5)

  if mode == 1 then
    desktopWidget.render(card({
      header("FS"),
      metricRow("> USED", string.format("%.1f GB", used / GIB), ACCENT),
      metricRow("  FREE", string.format("%.1f GB", free / GIB), "on_surface_variant"),
      metricRow("  TOTAL", string.format("%.1f GB", total / GIB), "on_surface_variant"),
    }))
    return
  end

  desktopWidget.render(card({
    header("FS"),
    metricRow("DSK", string.format("%.1f/%.0fG · %d%%", used / GIB, total / GIB, pct), "on_surface_variant"),
    bar(frac),
    label({ text = string.format("FREE %.1fG", free / GIB), fontSize = 10, color = "on_surface_variant" }),
  }))
end

function onCardClick()
  latest = stats()
  mode = 1 - mode
  render()
end

local function update()
  noctalia.setUpdateInterval(10000)
  latest = stats()
  render()
end

update()
