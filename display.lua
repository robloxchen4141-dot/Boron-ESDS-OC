-- Boron Display OS - OpenComputers
-- Mirrors warning/countdown to screens attached to this display computer.
local component = require("component")
local event = require("event")
local computer = require("computer")

local PORT = 28420
local PROTOCOL = "BORON1"
local KEY = "BoronNet-ESDS-26-8F3A"

-- Discover audio candidates dynamically; never rely on a saved UUID.
-- v1.9.4-5 does not provide the v1.9.5 tape/DFPWM audio API.
local function findAudioCard()
  for address, componentType in component.list() do
    local ok, methods = pcall(component.methods, address)
    if ok and type(methods) == "table" then
      local typeName = tostring(componentType):lower()
      local namedAudio = typeName:find("audio", 1, true)
        or typeName:find("sound", 1, true)
        or typeName:find("speaker", 1, true)
      local lifecycleAudio = methods.start and methods.pause and methods.resume
      local streamAudio = methods.open and methods.play and (methods.close or methods.stop)
      if namedAudio or lifecycleAudio or streamAudio then
        return component.proxy(address), address, componentType, methods
      end
    end
  end
  return nil
end

local audioCard, audioAddress, audioType, audioMethods = findAudioCard()

-- Show exact component API documentation inside this program (no extra probe file).
local function printAudioDetails()
  if not audioCard then return end
  print("Audio-Komponente: " .. tostring(audioType))
  local names = {}
  for name in pairs(audioMethods or {}) do names[#names + 1] = name end
  table.sort(names)
  for _, name in ipairs(names) do
    local ok, doc = pcall(component.doc, audioAddress, name)
    if ok and doc and doc ~= "" then
      print("  " .. name .. ": " .. tostring(doc))
    else
      print("  " .. name)
    end
  end
end

local modem = component.isAvailable("modem") and component.modem
local gpu = component.isAvailable("gpu") and component.gpu
if not modem then io.stderr:write("Boron Display: Kein Modem gefunden.\n"); return end
if not gpu then io.stderr:write("Boron Display: Keine GPU gefunden.\n"); return end
if audioCard then
  printAudioDetails()
else
  print("Hinweis: Keine passende Audio-Komponente gefunden.")
end
modem.open(PORT)

local state = {warning="BORON DISPLAY BEREIT", remaining=0, active=false, complete=false}
local lastTick = computer.uptime()

local function draw()
  local w, h = gpu.getResolution()
  gpu.setBackground(0x101827)
  gpu.setForeground(0xFFFFFF)
  gpu.fill(1, 1, w, h, " ")
  local title = "BORON EMERGENCY DISPLAY"
  gpu.setForeground(0x62C8FF)
  gpu.set(math.max(1, math.floor((w-#title)/2)+1), 2, title)
  local warning = tostring(state.warning or "")
  if #warning > w-4 then warning = warning:sub(1, w-4) end
  gpu.setForeground(0xFFFFFF)
  gpu.set(math.max(1, math.floor((w-#warning)/2)+1), math.max(4, math.floor(h/2)-2), warning)
  local status, clock
  if state.complete then
    status, clock = "ANNOUNCEMENT COMPLETE", "00:00"
    gpu.setForeground(0x65E39A)
  elseif state.active then
    status = "WARNING IN PROGRESS"
    local s = math.max(0, math.ceil(state.remaining))
    clock = string.format("%02d:%02d", math.floor(s/60), s%60)
    gpu.setForeground(0xFFD166)
  else
    status, clock = "WAITING FOR CENTRAL", "--:--"
    gpu.setForeground(0xFFFFFF)
  end
  gpu.set(math.max(1, math.floor((w-#clock)/2)+1), math.max(5, math.floor(h/2)), clock)
  gpu.setForeground(0xFFFFFF)
  gpu.set(math.max(1, math.floor((w-#status)/2)+1), math.max(6, math.floor(h/2)+2), status)
end

local function renderAll()
  local screens = {}
  for address in component.list("screen") do screens[#screens+1] = address end
  if #screens == 0 then pcall(draw); return end
  for _, address in ipairs(screens) do
    if pcall(gpu.bind, address, true) then pcall(draw) end
  end
end

print("Boron Display OS gestartet. Warte auf Boron Central...")
renderAll()
while true do
  local name, localAddress, remoteAddress, port, distance, protocol, key, action, warning, remaining =
    event.pull(0.25, "modem_message")
  if name == "modem_message" and port == PORT and protocol == PROTOCOL and key == KEY then
    if action == "START" or action == "TICK" then
      state.warning = warning or "WARNMELDUNG"
      state.remaining = tonumber(remaining) or 0
      state.active, state.complete = true, false
      lastTick = computer.uptime()
    elseif action == "COMPLETE" then
      state.remaining, state.active, state.complete = 0, false, true
      state.warning = warning or state.warning
    elseif action == "STOP" then
      state.warning = "BORON DISPLAY BEREIT"
      state.remaining, state.active, state.complete = 0, false, false
    end
  end
  if state.active then
    local now = computer.uptime()
    state.remaining = math.max(0, state.remaining - (now-lastTick))
    lastTick = now
    if state.remaining <= 0 then state.remaining, state.active, state.complete = 0, false, true end
  end
  renderAll()
end
