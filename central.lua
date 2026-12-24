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
      broadcast("START", warning, duration)
      local started = computer.uptime()
      while true do
        local remaining = math.max(0, duration - (computer.uptime() - started))
        broadcast("TICK", warning, remaining)
        if remaining <= 0 then break end
        event.pull(1)
      end
      broadcast("COMPLETE", warning, 0)
      print("Meldung abgeschlossen.")
      event.pull(2)
    elseif choice == "2" then
      broadcast("STOP", "", 0)
      return
    end
  end
end

main()
