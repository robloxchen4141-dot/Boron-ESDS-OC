-- Boron Central OS - OpenComputers
-- Harmless warning text and synchronized countdown broadcast only.
local component = require("component")
local event = require("event")
local computer = require("computer")
local term = require("term")

local PORT = 28420
local PROTOCOL = "BORON1"
local KEY = "CHANGE-THIS-KEY-ON-EVERY-PC"
local DEFAULT_DURATION = 396.867

local modem = component.isAvailable("modem") and component.modem
if not modem then io.stderr:write("Boron Central: Kein Modem gefunden.\n"); return end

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
