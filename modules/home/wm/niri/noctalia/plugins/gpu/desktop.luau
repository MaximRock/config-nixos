--!nonstrict
-- usage: TUI-карточка в стиле mono-ascii — GPU // USAGE:
-- overview (загрузка + бар + футер temp · VRAM) и breakdown по клику
-- (USAGE, TEMP, VRAM).
-- Настройки — из единого конфига plugins/_shared/config.luau (секция gpu + appearance).
-- Требует plugin_api 46 (noctalia.setGpuMonitoring).

local mono = require("../_shared/mono_ascii.luau")
local view = mono.widget("gpu")
local WIDTH = view.width
local GIB = 1024 * 1024 * 1024
local FONT = "FiraCode Nerd Font Mono"

local function label(props)
  props.fontFamily = props.fontFamily or FONT
  return ui.label(props)
end

local gpuRequested = false
local mode = 0

local function requestGpuMonitoring()
  if type(noctalia.setGpuMonitoring) ~= "function" then return false end
  local ok = pcall(noctalia.setGpuMonitoring, true)
  gpuRequested = ok == true
  return gpuRequested
end

local function releaseGpuMonitoring()
  if gpuRequested and type(noctalia.setGpuMonitoring) == "function" then
    pcall(noctalia.setGpuMonitoring, false)
    gpuRequested = false
  end
end

local function stats()
  if type(noctalia.systemStats) ~= "function" then return nil end
  local ok, result = pcall(noctalia.systemStats)
  if not ok or type(result) ~= "table" then return nil end
  return result
end

local function header(tag)
  return mono.header(view, "GPU // USAGE", tag)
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

local function fmtVram(usedBytes, totalBytes)
  local used = tonumber(usedBytes) or 0
  local total = tonumber(totalBytes) or 0
  if total > 0 then
    return string.format("%.1f / %.1f GB", used / GIB, total / GIB)
  end
  return string.format("%.1f GB", used / GIB)
end

local function render()
  local stats = stats()
  if stats == nil then
    desktopWidget.render(card({
      header("GPU"),
      label({ text = "NO DATA", fontSize = 14, fontWeight = "bold", color = "on_surface" }),
    }))
    return
  end

  local gpu = stats.gpu
  local usage = gpu and tonumber(gpu.usagePercent)
  local tempC = gpu and tonumber(gpu.tempC)
  local vramUsed = gpu and tonumber(gpu.vramUsedBytes)
  local vramTotal = gpu and tonumber(gpu.vramTotalBytes)

  local anyGpu = usage ~= nil or tempC ~= nil or vramUsed ~= nil or vramTotal ~= nil
  if not anyGpu then
    desktopWidget.render(card({
      header("GPU"),
      label({ text = "NO GPU SENSOR", fontSize = 14, fontWeight = "bold", color = "on_surface" }),
    }))
    return
  end

  local frac = usage and math.max(0, math.min(1, usage / 100)) or 0

  if mode == 1 then
    local children = { header("GPU") }
    table.insert(children, metricRow("> USAGE", usage and string.format("%d%%", math.floor(usage + 0.5)) or "N/A", view.accent))
    if view.show_temp then
      table.insert(children, metricRow("  TEMP", tempC and string.format("%.0f°C", tempC) or "N/A", "on_surface_variant"))
    end
    if view.show_vram then
      table.insert(children, metricRow("  VRAM", fmtVram(vramUsed, vramTotal), "on_surface_variant"))
    end
    desktopWidget.render(card(children))
    return
  end

  local footerParts = {}
  if tempC then table.insert(footerParts, string.format("%.0f°C", tempC)) end
  if vramUsed and vramTotal and vramTotal > 0 then
    table.insert(footerParts, string.format("%.1f/%.1fG", vramUsed / GIB, vramTotal / GIB))
  elseif vramUsed then
    table.insert(footerParts, string.format("%.1fG", vramUsed / GIB))
  end
  local footer = #footerParts > 0 and table.concat(footerParts, " · ") or ""

  local children = {
    header("GPU"),
    metricRow("GPU", usage and string.format("%d%% %s", math.floor(usage + 0.5), footer) or "N/A", "on_surface_variant"),
    bar(frac),
  }
  local gpuModel = type(view.model) == "string" and view.model ~= "" and view.model or nil
  if gpuModel then
    table.insert(children, label({ text = mono.format.fit(gpuModel, 44), fontSize = 10, color = "on_surface_variant" }))
  end
  desktopWidget.render(card(children))
end

function onCardClick()
  mode = 1 - mode
  render()
end

function onExit()
  releaseGpuMonitoring()
end

function update()
  noctalia.setUpdateInterval(view.update_ms)
  requestGpuMonitoring()
  render()
end

update()
