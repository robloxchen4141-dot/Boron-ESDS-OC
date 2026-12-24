-- Boron Central OS - OpenComputers
-- Harmless warning text and synchronized countdown broadcast only.
local component = require("component")
local event = require("event")
local computer = require("computer")
local term = require("term")

local PORT = 28420
local PROTOCOL = "BORON1"
local KEY = "BoronNet-ESDS-26-8F3A"
local DEFAULT_DURATION = 396.867
local AUDIO_FILE = "/home/nexus.launch-mono8.wav"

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

-- Audio player API verified in the user's earlier working test (OC Rebooted 1.9.4-5).
local audioHandle = nil

-- Download the known-good mono8 WAV from the user's Nexus audio repository
-- when it is not already present on this computer.
local AUDIO_URL = "https://raw.githubusercontent.com/robloxchen4141-dot/nexus-audio/main/nexus.launch-mono8.wav"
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

  print("Lade Audio-Datei herunter...")
  local requestOk, stream = pcall(internet.request, AUDIO_URL)
  if not requestOk or not stream then
    print("Audio-Download konnte nicht gestartet werden: " .. tostring(stream))
    return false
  end

  local file, fileErr = io.open(AUDIO_FILE, "wb")
  if not file then
    print("Audio-Datei kann nicht gespeichert werden: " .. tostring(fileErr))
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
    print("Audio-Download unvollständig: " .. tostring(readErr or total))
    return false
  end
  print("Audio-Datei geladen (" .. tostring(total) .. " Bytes).")
  return true
end

local function startWarningAudio()
  if not audioCard then
    print("Audio: keine Audio-Karte erkannt.")
    return false
  end
  if not (audioMethods.open and audioMethods.send and audioMethods.play
      and audioMethods.close and audioMethods.isPlaying) then
    print("Audio: erwartete open/send/play/close/isPlaying-Methoden fehlen.")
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
  if not wav or #wav <= 44 then
    print("Audio-Datei ist leer oder zu kurz.")
    return false
  end
  -- The previously tested file is an 8-bit / 8000 Hz mono WAV.
  -- The audio card expects the raw sample data, not the 44-byte WAV header.
  local pcm = wav:sub(45)
  local ok, handle = pcall(audioCard.open, 0, 8000, "mono8")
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
  print("Audio-Wiedergabe gestartet.")
  return true
end

local function stopWarningAudio()
  if audioHandle then
    pcall(audioCard.close, audioHandle)
    audioHandle = nil
  end
end

local modem = component.isAvailable("modem") and component.modem
if not modem then io.stderr:write("Boron Central: Kein Modem gefunden.\n"); return end
if audioCard then
  printAudioDetails()
else
  print("Hinweis: Keine passende Audio-Komponente gefunden.")
end

local function ask(prompt)
  io.write(prompt)
  return io.read()
end

local function broadcast(action, warning, remaining)
  modem.broadcast(PORT, PROTOCOL, KEY, action, warning or "", tostring(remaining or 0))
end

local function main()
  term.clear()
  term.setCursor(1, 1)
  print("================================")
  print("         BORON CENTRAL")
  print("================================")
  local check = io.open("/etc/boron-admin.cfg", "r")
  local saved = check and check:read("*a") or nil
  if check then check:close() end

  if not saved then
    print("Ersteinrichtung: Admin-Passwort")
    local password = ask("Neues Passwort (mind. 6 Zeichen): ")
    if not password or #password < 6 then print("Passwort zu kurz."); return end
    local f = io.open("/etc/boron-admin.cfg", "w")
    if not f then print("Kann Passwortdatei nicht speichern."); return end
    f:write(password)
    f:close()
    saved = password
  end

  if ask("Admin-Passwort: ") ~= saved then print("Anmeldung fehlgeschlagen."); return end
  while true do
    term.clear()
    term.setCursor(1, 1)
    print("BORON CENTRAL")
    print("1) Warnmeldung senden")
    print("2) Beenden")
    local choice = ask("> ")
    if choice == "1" then
      local warning = ask("Warntext: ")
      if not warning or warning == "" then warning = "ACHTUNG - WARNMELDUNG" end
      local raw = ask("Countdown-Sekunden (Enter = 396.867): ")
      local duration = tonumber(raw) or DEFAULT_DURATION
      if duration < 1 then duration = DEFAULT_DURATION end
      startWarningAudio()
      broadcast("START", warning, duration)
      local started = computer.uptime()
      while true do
        local remaining = math.max(0, duration - (computer.uptime() - started))
        broadcast("TICK", warning, remaining)
        if remaining <= 0 then break end
        event.pull(1)
      end
      broadcast("COMPLETE", warning, 0)
      stopWarningAudio()
      print("Meldung abgeschlossen.")
      event.pull(2)
    elseif choice == "2" then
      stopWarningAudio()
      broadcast("STOP", "", 0)
      return
    end
  end
end

main()
