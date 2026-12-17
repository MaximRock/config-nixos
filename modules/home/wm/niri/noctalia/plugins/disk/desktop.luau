--!nonstrict
-- usage: TUI-карточка в стиле mono-ascii — DISK // USAGE:
-- overview (загрузка + бар + FREE · модель) и breakdown по клику (USED/FREE/TOTAL/MODEL).
-- Настройки — из единого конфига plugins/_shared/config.luau (секция disk + appearance).

local mono = require("../_shared/mono_ascii.luau")
local GIB = 1024 * 1024 * 1024
local FONT = "FiraCode Nerd Font Mono"

local view = mono.widget("disk")

local function label(props)
  props.fontFamily = props.fontFamily or FONT
  return ui.label(props)
end

local function sanitizePath(path)
  if type(path) ~= "string" or path == "" then return "/" end
  local first = path:sub(1, 1)
  if first == "/" or first == "~" then return path end
  return "/" .. path
end

local PATH = sanitizePath(view.path)
local mode = 0
local latest = nil
local DISK_MODEL = nil

local function diskModel()
  if type(view.model) == "string" and view.model ~= "" then return view.model end
  if type(noctalia.diskMounts) ~= "function" or type(noctalia.readFile) ~= "function" then return nil end
  local ok, mounts = pcall(noctalia.diskMounts)
  if not ok or type(mounts) ~= "table" then return nil end
  local best = nil
  local bestLen = 0
  for _, m in ipairs(mounts) do
    local src = m and m.source
    local mp = m and m.path
    if type(src) == "string" and type(mp) == "string" and #mp > 0 and PATH:sub(1, #mp) == mp and #mp > bestLen then
      best = src; bestLen = #mp
    end
  end
  if not best then return nil end
  local dev = best:match("/dev/(.+)") or ""
  dev = dev:gsub("p?%d+$", "")
  local ok2, raw = pcall(noctalia.readFile, "/sys/class/block/" .. dev .. "/device/model")
  if not ok2 or type(raw) ~= "string" then return nil end
  return raw:gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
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
    local children = { header("FS") }
    table.insert(children, metricRow("> USED", string.format("%.1f GB · %d%%", used / GIB, pct), view.accent))
    table.insert(children, metricRow("  FREE", string.format("%.1f GB", free / GIB), "on_surface_variant"))
    table.insert(children, metricRow("  TOTAL", string.format("%.1f GB", total / GIB), "on_surface_variant"))
    if DISK_MODEL then
      table.insert(children, metricRow("  MODEL", mono.format.fit(DISK_MODEL, 44), "on_surface_variant"))
    end
    desktopWidget.render(card(children))
    return
  end

  local modelStr = DISK_MODEL and mono.format.fit(DISK_MODEL, 44) or ""
  local freeLine = modelStr ~= "" and string.format("FREE %.1fG · %s", free / GIB, modelStr)
    or string.format("FREE %.1fG", free / GIB)

  desktopWidget.render(card({
    header("FS"),
    metricRow("DSK", string.format("%.1f/%.0fG · %d%%", used / GIB, total / GIB, pct), "on_surface_variant"),
    bar(frac),
    label({ text = freeLine, fontSize = 10, color = "on_surface_variant" }),
  }))
end

function onCardClick()
  mode = 1 - mode
  latest = stats()
  render()
end

function update()
  noctalia.setUpdateInterval(view.update_ms)
  latest = stats()
  if DISK_MODEL == nil then DISK_MODEL = diskModel() end
  render()
end

update()
