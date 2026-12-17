--!nonstrict
-- usage: TUI-карточка в стиле mono-ascii — DISK // USAGE:
-- overview (DSK + бар + FREE) и breakdown по клику (USED/FREE/TOTAL).
-- Настройки — из единого конфига plugins/_shared/config.luau (секция disk + appearance).

local mono = require("../_shared/mono_ascii.luau")
local GIB = 1024 * 1024 * 1024

local view = mono.widget("disk")
local WIDTH = view.width

local function sanitizePath(path)
  if type(path) ~= "string" or path == "" then return "/" end
  local first = path:sub(1, 1)
  if first == "/" or first == "~" then return path end
  return "/" .. path
end

local PATH = sanitizePath(view.path)

local mode = 0
local latest = nil

local function ellipsize(text, maxChars)
  if #text <= maxChars then return text end
  if maxChars <= 1 then return text:sub(1, maxChars) end
  return text:sub(1, maxChars - 1) .. "…"
end

local function stats()
  if type(noctalia.diskStats) ~= "function" then return nil end
  local ok, result = pcall(noctalia.diskStats, PATH)
  if not ok or type(result) ~= "table" then return nil end
  return result
end

local function header(tag)
  return mono.header(view, "DISK // USAGE", tag)
end

local function card(children)
  return mono.card(view, children)
end

local function metricRow(name, value, nameColor)
  return mono.metricRow(view, name, value, nameColor)
end

local function bar(frac)
  return mono.bar(view, frac)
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
      metricRow("> USED", string.format("%.1f GB", used / GIB), view.accent),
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

function update()
  noctalia.setUpdateInterval(view.update_ms)
  latest = stats()
  render()
end

update()
