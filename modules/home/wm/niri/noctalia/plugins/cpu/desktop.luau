--!nonstrict
-- usage: TUI-карточка в стиле mono-ascii — CPU // LOAD:
-- overview (загрузка + бар + футер temp · freq) и breakdown по клику
-- (LOAD, FREQ, TEMP, CORES).
-- Настройки — из единого конфига plugins/_shared/config.luau (секция cpu + appearance).

local mono = require("../_shared/mono_ascii.luau")
local view = mono.widget("cpu")
local WIDTH = view.width

local mode = 0

local CPU_MODEL = nil
local function cpuModel()
  if CPU_MODEL then return CPU_MODEL end
  if type(view.model) == "string" and view.model ~= "" then CPU_MODEL = view.model; return CPU_MODEL end
  if type(noctalia.readFile) ~= "function" then return nil end
  local ok, raw = pcall(noctalia.readFile, "/proc/cpuinfo")
  if not ok or type(raw) ~= "string" then return nil end
  local line = raw:match("[^\n]*model name[^\n]*")
  if not line then return nil end
  local name = line:match(":([^\n]*)") or ""
  name = name:gsub("^%s+", ""):gsub("%s+$", "")
  -- сокращаем бренды вручную (shortCpu может быть недоступен при частичной загрузке модуля)
  name = name:gsub("12th Gen ", ""):gsub("Intel(R) ", ""):gsub("Intel ", "")
       :gsub("AMD ", ""):gsub("Ryzen ", "R "):gsub("Core(TM)", "")
       :gsub("Processor", ""):gsub("CPU", ""):gsub("%s+", " ")
       :gsub("^%s+", ""):gsub("%s+$", "")
  CPU_MODEL = mono.format.fit(name, 24)
  return CPU_MODEL
end

local function stats()
  if type(noctalia.systemStats) ~= "function" then return nil end
  local ok, result = pcall(noctalia.systemStats)
  if not ok or type(result) ~= "table" then return nil end
  return result
end

local function header(tag)
  return mono.header(view, "CPU // LOAD", tag)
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

local function coresSparkline(stats)
  if type(noctalia.cpuCores) ~= "function" then return nil end
  local ok, cores = pcall(noctalia.cpuCores)
  if not ok or type(cores) ~= "table" or #cores == 0 then return nil end
  local values = {}
  for i = 1, #cores do
    values[i] = tonumber(cores[i]) or 0
  end
  return values
end

local function coresBars(stats)
  if type(noctalia.cpuCores) ~= "function" then return nil end
  local ok, cores = pcall(noctalia.cpuCores)
  if not ok or type(cores) ~= "table" or #cores == 0 then return nil end
  local boxes = {}
  local count = #cores
  if count > 24 then count = 24 end
  local rowW = WIDTH - 2 * 14
  local cellW = math.floor(rowW / count + 0.5)
  for i = 1, count do
    local v = tonumber(cores[i]) or 0
    local frac = math.max(0, math.min(1, v / 100))
    boxes[i] = ui.box({
      width = cellW,
      height = 7,
      radius = 2,
      fill = frac > 0 and view.accent or "outline_variant/0.15",
    })
  end
  return ui.row({ width = rowW, gap = 1, align = "center" }, boxes)
end

local function render()
  local stats = stats()
  if stats == nil then
    desktopWidget.render(card({
      header("CPU"),
      label({ text = "NO DATA", fontSize = 14, fontWeight = "bold", color = "on_surface" }),
    }))
    return
  end

  local cpu = stats.cpu
  local usage = tonumber(cpu and cpu.usagePercent) or 0
  local tempC = cpu and cpu.tempC
  local freqMhz = cpu and cpu.freqMhz
  local maxFreqMhz = cpu and cpu.maxFreqMhz
  local load = stats.loadAvg
  local frac = math.max(0, math.min(1, usage / 100))

  if mode == 1 then
    local children = { header("CPU") }

    if view.show_load and load then
      table.insert(children, metricRow("> LOAD",
        string.format("%.2f · %.2f · %.2f", tonumber(load[1]) or 0, tonumber(load[2]) or 0, tonumber(load[3]) or 0),
        view.accent))
    end
    if view.show_freq and freqMhz then
      local fStr = string.format("%.1f GHz", tonumber(freqMhz) / 1000)
      if maxFreqMhz then
        fStr = string.format("%.1f / %.1f GHz", tonumber(freqMhz) / 1000, tonumber(maxFreqMhz) / 1000)
      end
      table.insert(children, metricRow("  FREQ", fStr, "on_surface_variant"))
    end
    if view.show_temp and tempC then
      table.insert(children, metricRow("  TEMP", string.format("%.0f°C", tonumber(tempC)), "on_surface_variant"))
    end
    local coresStyle = view.cores
    if coresStyle == "sparkline" then
      local vals = coresSparkline(stats)
      if vals then
        table.insert(children, metricRow("  CORES", mono.sparkline(view, vals), "on_surface_variant"))
      end
    elseif coresStyle == "bars" then
      local boxes = coresBars(stats)
      if boxes then
        table.insert(children, metricRow("  CORES", boxes, "on_surface_variant"))
      end
    end

    desktopWidget.render(card(children))
    return
  end

  local footerParts = {}
  if tempC then table.insert(footerParts, string.format("%.0f°C", tonumber(tempC))) end
  if freqMhz then table.insert(footerParts, string.format("%.1fG", tonumber(freqMhz) / 1000)) end
  local footer = #footerParts > 0 and table.concat(footerParts, " · ") or ""

  local children = {
    header("CPU"),
    metricRow("CPU", string.format("%d%% %s", math.floor(usage + 0.5), footer), "on_surface_variant"),
    bar(frac),
  }
  local modelLine = CPU_MODEL and mono.format.fit(CPU_MODEL, 24) or ""
  if modelLine ~= "" then
    table.insert(children, ui.label({ text = modelLine, fontSize = 10, color = "on_surface_variant", fontFamily = FONT }))
  end
  desktopWidget.render(card(children))
end

function onCardClick()
  mode = 1 - mode
  render()
end

function update()
  noctalia.setUpdateInterval(view.update_ms)
  if CPU_MODEL == nil then CPU_MODEL = cpuModel() end
  render()
end

update()
