-- Boron OS audio diagnostics
-- Run with: lua audio_probe.lua
local component = require("component")
print("=== BORON AUDIO DIAGNOSTIC ===")
local found = 0
for address, kind in component.list() do
  if tostring(kind):lower():find("audio") or tostring(kind):lower():find("sound") or tostring(kind):lower():find("speaker") then
    found = found + 1
    print("")
    print("Component type: " .. tostring(kind))
    print("Address: " .. tostring(address))
    local methods = component.methods(address) or {}
    for method in pairs(methods) do
      print("")
      print("METHOD: " .. tostring(method))
      local ok, doc = pcall(component.doc, address, method)
      if ok and doc then print(tostring(doc)) end
    end
  end
end
if found == 0 then print("Keine Audio-/Sound-/Speaker-Komponente gefunden.") end
print("")
print("=== ENDE ===")
