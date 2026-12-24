-- Boron OS audio diagnostics for OpenComputers Rebooted v1.9.4-5
-- Run with: lua audio_probe.lua
-- This only inspects component APIs. It does not start or change playback.
local component = require("component")
print("=== BORON AUDIO DIAGNOSTIC ===")
local found = 0
local known = {
  start=true, pause=true, resume=true, stop=true,
  play=true, open=true, close=true, send=true,
  isPlaying=true, getState=true, load=true, setSource=true
}
for address, kind in component.list() do
  local methods = component.methods(address) or {}
  local typeName = tostring(kind):lower()
  local named = typeName:find("audio", 1, true)
    or typeName:find("sound", 1, true)
    or typeName:find("speaker", 1, true)
  local matched = false
  for method in pairs(known) do
    if methods[method] then matched = true end
  end
  if named or matched then
    found = found + 1
    print("")
    print("COMPONENT: " .. tostring(kind))
    print("ADDRESS: " .. tostring(address))
    for method in pairs(methods) do
      print("")
      print("METHOD: " .. tostring(method))
      local ok, doc = pcall(component.doc, address, method)
      if ok and doc then print(tostring(doc)) end
    end
  end
end
if found == 0 then print("Keine passende Audio-Komponente gefunden.") end
print("")
print("=== ENDE ===")
