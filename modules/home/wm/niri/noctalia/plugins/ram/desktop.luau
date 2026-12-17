--!nonstrict
-- usage: TUI-карточка в стиле mono-ascii — RAM // USAGE:
-- overview (RAM + бар + FREE) и breakdown по клику (USED/FREE/TOTAL/SWAP).
-- Настройки — из единого конфига plugins/_shared/config.luau (секция ram + appearance).

local mono = require("../_shared/mono_ascii.luau")
local GIB = 1024 * 1024 * 1024

local view = mono.widget("ram")
local WIDTH = view.width

local mode = 0

local function stats()
  if type(noctalia.systemStats) ~= "function" then return nil end
  local ok, result = pcall(noctalia.systemStats)
  if not ok or type(result) ~= "table" then return nil end
  return result
end

local function header(tag)
  return mono.header(view, "RAM // USAGE", tag)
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
  local stats = stats()
  if stats == nil then
    desktopWidget.render(card({
      header("MEM"),
      label({ text = "NO DATA", fontSize = 14, fontWeight = "bold", color = "on_surface" }),
    }))
    return
  end

  local ram = stats.ram
  local swap = stats.swap
  local totalMb = tonumber(ram and ram.totalMb) or 0
  local usedMb = tonumber(ram and ram.usedMb) or 0
  local freeMb = totalMb - usedMb
  local pct = math.floor(math.max(0, math.min(1, (totalMb > 0 and usedMb / totalMb or 0)) * 100 + 0.5))

  if mode == 1 then
    local rows = {
      { "> USED", string.format("%.1f GB", usedMb / 1024), view.accent },
      { "  FREE", string.format("%.1f GB", freeMb / 1024), "on_surface_variant" },
      { "  TOTAL", string.format("%.1f GB", totalMb / 1024), "on_surface_variant" },
    }
    if view.show_swap and swap then
      local sUsed = tonumber(swap.usedMb) or 0
      local sTotal = tonumber(swap.totalMb) or 0
      table.insert(rows, { "  SWAP", string.format("%.1f / %.1f GB", sUsed / 1024, sTotal / 1024), "on_surface_variant" })
    end
    local children = { header("MEM") }
    for _, r in ipairs(rows) do
      table.insert(children, metricRow(r[1], r[2], r[3]))
    end
    desktopWidget.render(card(children))
    return
  end

  local freeBytes = math.max(0, freeMb * 1024 * 1024)
  local totalBytes = math.max(0, totalMb * 1024 * 1024)
  local usedBytes = math.max(0, usedMb * 1024 * 1024)
  local frac = totalBytes > 0 and math.max(0, math.min(1, usedBytes / totalBytes)) or 0

  desktopWidget.render(card({
    header("MEM"),
    metricRow("RAM", string.format("%.1f/%.1fG · %d%%", usedMb / 1024, totalMb / 1024, pct), "on_surface_variant"),
    bar(frac),
    label({ text = string.format("FREE %.1fG", freeMb / 1024), fontSize = 10, color = "on_surface_variant" }),
  }))
end

function onCardClick()
  mode = 1 - mode
  render()
end

function update()
  noctalia.setUpdateInterval(view.update_ms)
  render()
end

update()
