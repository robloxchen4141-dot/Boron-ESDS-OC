-- Boron Display OS - OpenComputers
-- Mirrors warning/countdown to screens attached to this display computer.
local component = require("component")
local event = require("event")
local computer = require("computer")

local PORT = 28420
local PROTOCOL = "BORON1"
local KEY = "BoronNet-ESDS-26-8F3A"
local AUDIO_FILE = "/home/ESDSOCV1 (1).wav"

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
      local streamAudio = methods.open and methods.play and methods.send and methods.close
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

-- Audio playback via the tested OpenComputers Rebooted 1.9.4-5 audio-card API.
local audioHandle = nil

-- Download the Boron warning WAV from this repository if it is missing.
local AUDIO_URL = "https://raw.githubusercontent.com/robloxchen4141-dot/Boron-ESDS-OC/main/ESDSOCV1%20(1).wav"
local function ensureAudioFile()
  local existing = io.open(AUDIO_FILE, "rb")
  if existing then
    local size = existing:seek("end") or 0
    existing:close()
    if size > 44 then return true end
  end
  local ok, internet = pcall(require, "internet")
  if not ok or not internet or type(internet.request) ~= "function" then
    print("Audio-Download: Internet-Modul nicht verfügbar.")
    return false
  end
  print("Lade Boron-WAV herunter...")
  local requestOk, stream = pcall(internet.request, AUDIO_URL)
  if not requestOk or not stream then
    print("Audio-Download fehlgeschlagen: " .. tostring(stream))
    return false
  end
  local file, fileErr = io.open(AUDIO_FILE, "wb")
  if not file then
    print("Kann WAV nicht speichern: " .. tostring(fileErr))
    return false
  end
  local total = 0
  local readOk, readErr = pcall(function()
    for chunk in stream do
      if chunk then
        file:write(chunk)
        total = total + #chunk
      end
    end
  end)
  file:close()
  if not readOk or total <= 44 then
    os.remove(AUDIO_FILE)
    print("WAV-Download unvollständig: " .. tostring(readErr or total))
    return false
  end
  print("Boron-WAV geladen (" .. tostring(total) .. " Bytes).")
  return true
end

local function startWarningAudio()
  if not audioCard then
    print("Audio: keine Audio-Karte erkannt.")
    return false
  end
  if not (audioMethods.open and audioMethods.send and audioMethods.play and audioMethods.close) then
    print("Audio: open/send/play/close fehlen auf der Audio-Karte.")
    return false
  end
  if audioHandle then pcall(audioCard.close, audioHandle); audioHandle = nil end
  if not ensureAudioFile() then return false end

  local file, err = io.open(AUDIO_FILE, "rb")
  if not file then
    print("Audio-Datei fehlt: " .. AUDIO_FILE .. " (" .. tostring(err) .. ")")
    return false
  end
  local wav = file:read("*a")
  file:close()
  if not wav then print("WAV konnte nicht gelesen werden."); return false end

  -- Read a standard PCM WAV and return its raw sample data and audio format.
  local function readWavSamples(wav)
    local function u16(p)
      local a, b = wav:byte(p, p + 1)
      if not b then return nil end
      return a + b * 256
    end
    local function u32(p)
      local a, b, c, d = wav:byte(p, p + 3)
      if not d then return nil end
      return a + b * 256 + c * 65536 + d * 16777216
    end
    if not wav or wav:sub(1, 4) ~= "RIFF" or wav:sub(9, 12) ~= "WAVE" then
      return nil, "Datei ist keine gültige RIFF/WAVE-Datei"
    end
    local pos, formatCode, channels, sampleRate, bits, dataStart, dataSize = 13, nil, nil, nil, nil, nil, nil
    while pos + 7 <= #wav do
      local chunk = wav:sub(pos, pos + 3)
      local size = u32(pos + 4)
      if not size then break end
      if chunk == "fmt " and size >= 16 then
        formatCode = u16(pos + 8)
        channels = u16(pos + 10)
        sampleRate = u32(pos + 12)
        bits = u16(pos + 22)
      elseif chunk == "data" then
        dataStart, dataSize = pos + 8, size
      end
      pos = pos + 8 + size + (size % 2)
    end
    if formatCode ~= 1 then return nil, "Nur unkomprimiertes PCM wird unterstützt" end
    if bits ~= 8 then return nil, "WAV muss 8-Bit-PCM sein (gefunden: " .. tostring(bits) .. "-Bit)" end
    if channels ~= 1 and channels ~= 2 then return nil, "WAV muss Mono oder Stereo sein" end
    if not sampleRate or not dataStart or not dataSize then return nil, "WAV-Format- oder Datenblock fehlt" end
    local mode = channels == 1 and "mono8" or "stereo8"
    return wav:sub(dataStart, math.min(#wav, dataStart + dataSize - 1)), sampleRate, mode
  end
  local pcm, sampleRate, mode = readWavSamples(wav)
  if not pcm then
    print("WAV-Fehler: " .. tostring(sampleRate))
    return false
  end
  print("Boron-Audio: " .. tostring(sampleRate) .. " Hz, " .. mode .. ", " .. tostring(#pcm) .. " Bytes.")
  local ok, handle = pcall(audioCard.open, 0, sampleRate, mode)
  if not ok or handle == nil then
    print("Audio open fehlgeschlagen: " .. tostring(handle))
    return false
  end
  audioHandle = handle
  local sent, sendErr = pcall(audioCard.send, audioHandle, pcm)
  if not sent then
    print("Audio send fehlgeschlagen: " .. tostring(sendErr))
    pcall(audioCard.close, audioHandle); audioHandle = nil
    return false
  end
  local played, playErr = pcall(audioCard.play, audioHandle)
  if not played then
    print("Audio play fehlgeschlagen: " .. tostring(playErr))
    pcall(audioCard.close, audioHandle); audioHandle = nil
    return false
  end
  print("Boron-Warnsound gestartet.")
  return true
end
local function stopWarningAudio()
  if audioHandle then
    pcall(audioCard.close, audioHandle)
    audioHandle = nil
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
      if action == "START" then startWarningAudio() end
      state.warning = warning or "WARNMELDUNG"
      state.remaining = tonumber(remaining) or 0
      state.active, state.complete = true, false
      lastTick = computer.uptime()
    elseif action == "COMPLETE" then
      stopWarningAudio()
      state.remaining, state.active, state.complete = 0, false, true
      state.warning = warning or state.warning
    elseif action == "STOP" then
      stopWarningAudio()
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
