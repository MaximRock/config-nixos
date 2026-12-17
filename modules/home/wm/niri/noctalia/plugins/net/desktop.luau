--!nonstrict
-- usage: TUI-карточка в стиле mono-ascii — NET // TRAFFIC:
-- overview (download / upload / total, в духе btop) и бары по клику (rate / peak).
-- Настройки — из единого конфига plugins/_shared/config.luau (секция net + appearance).
-- Требует plugin_api 22 (require); данные без шелл-команд.

local mono = require("../_shared/mono_ascii.luau")
local FONT = "FiraCode Nerd Font Mono"

local view = mono.widget("net")

local function label(props)
  props.fontFamily = props.fontFamily or FONT
  return ui.label(props)
end

local mode = 0
local peak = 0

local function netStats()
  if type(noctalia.systemStats) ~= "function" then return nil end
  local ok, result = pcall(noctalia.systemStats)
  if not ok or type(result) ~= "table" then return nil end
  return result
end

-- /proc/net/dev -> { [iface] = { rx = bytes, tx = bytes } }
local function netDev()
  local ok, raw = pcall(noctalia.readFile, "/proc/net/dev")
  if not ok or type(raw) ~= "string" then return nil end
  local devs = {}
  for line in raw:gmatch("[^\n]+") do
    local name, rest = line:match("^%s*([^:]+):%s*(.*)$")
    if name and rest then
      name = name:gsub("%s+", "")
      local fields = {}
      for f in rest:gmatch("%S+") do
        table.insert(fields, tonumber(f) or 0)
      end
      -- поля: rx_bytes rx_packets errs drop fifo frame compressed multicast tx_bytes ...
      local rx = fields[1] or 0
      local tx = fields[9] or 0
      devs[name] = { rx = rx, tx = tx }
    end
  end
  return devs
end

local function pickInterface(devs)
  if type(view.interface) == "string" and view.interface ~= "" then return view.interface end
  local best = nil
  local bestTotal = 0
  for name, d in pairs(devs) do
    if name ~= "lo" then
      local total = (d.rx or 0) + (d.tx or 0)
      if total > bestTotal then
        best = name
        bestTotal = total
      end
    end
  end
  return best
end

local function header(tag)
  return mono.header(view, "NET // TRAFFIC", tag)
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
  local stats = netStats()
  local devs = netDev()
  local iface = devs and pickInterface(devs) or nil

  if stats == nil then
    desktopWidget.render(card({
      header("NET"),
      label({ text = "NO DATA", fontSize = 14, fontWeight = "bold", color = "on_surface" }),
    }))
    return
  end

  local net = stats.net
  local ifaceStats = net and net.interfaces and net.interfaces[iface] or nil
  local rxBps = ifaceStats and ifaceStats.rxBytesPerSec or 0
  local txBps = ifaceStats and ifaceStats.txBytesPerSec or 0

  local dev = devs and devs[iface] or nil
  local rxBytes = dev and dev.rx or 0
  local txBytes = dev and dev.tx or 0
  local totalBytes = rxBytes + txBytes

  local rxKnown = ifaceStats and ifaceStats.rxBytesPerSec ~= nil
  local txKnown = ifaceStats and ifaceStats.txBytesPerSec ~= nil
  local devKnown = dev ~= nil

  local top = math.max(rxBps, txBps)
  if top > peak then peak = top end

  if mode == 1 then
    local function rateFrac(v)
      if peak <= 0 then return 0 end
      return math.max(0, math.min(1, v / peak))
    end
    desktopWidget.render(card({
      header(iface or "NET"),
      metricRow("↓ DOWNLOAD", rxKnown and mono.format.rate(rxBps) or "N/A", view.accent),
      bar(rxKnown and rateFrac(rxBps) or 0),
      metricRow("↑ UPLOAD", txKnown and mono.format.rate(txBps) or "N/A", "on_surface_variant"),
      bar(txKnown and rateFrac(txBps) or 0),
    }))
    return
  end

  desktopWidget.render(card({
    header(iface or "NET"),
    metricRow("↓ DOWNLOAD",
      (rxKnown and string.format("%s · %s", mono.format.rate(rxBps), mono.format.bytes(rxBytes)) or "N/A"),
      view.accent),
    metricRow("↑ UPLOAD",
      (txKnown and string.format("%s · %s", mono.format.rate(txBps), mono.format.bytes(txBytes)) or "N/A"),
      "on_surface_variant"),
    metricRow("Σ TOTAL",
      (devKnown and mono.format.bytes(totalBytes) or "N/A"),
      "on_surface_variant"),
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
