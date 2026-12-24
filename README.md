# Boron OS

Boron OS besteht aus genau zwei eigenständigen Lua-Programmen:

- `central.lua`: Boron Central OS, Admin-Anmeldung, Warnmeldung, Countdown und Netzwerkübertragung.
- `display.lua`: Boron Display OS, Empfang der Meldungen, Countdown und Darstellung auf angeschlossenen Bildschirmen.

Die Audio-Komponenten-Erkennung und die Ausgabe ihrer API-Dokumentation sind direkt in beiden Dateien enthalten. Eine separate Diagnose-Datei ist nicht erforderlich.

Dieses Projekt zeigt ausschließlich Warnmeldungen und Countdowns. Es enthält keine Explosions-, Waffen- oder destruktiven Steuerfunktionen.

## Installation

1. `central.lua` auf den Hauptcomputer kopieren.
2. `display.lua` auf jeden Displaycomputer kopieren.
3. Alle Computer benötigen ein kompatibles Modem und müssen sich im selben erreichbaren Netzwerk befinden.
4. Auf dem Hauptcomputer `lua central.lua` starten.
5. Auf jedem Displaycomputer `lua display.lua` starten.

Beim ersten Start wird auf dem Hauptcomputer ein Admin-Passwort eingerichtet und lokal unter `/etc/boron-admin.cfg` gespeichert. Dies ist nur eine einfache lokale Passwortprüfung, keine verschlüsselte Speicherung. Der Netzwerk-Schlüssel ist ebenfalls nur ein einfacher Nachrichtenfilter.

## Audio-Kompatibilität

Zielversion ist OpenComputers Rebooted v1.9.4-5. Die beiden Programme suchen automatisch nach Audio-/Sound-/Speaker-Komponenten und erkennen verfügbare Methoden wie `start`, `pause`, `resume`, `play`, `open` und `stop`. Die vorhandenen Methoden-Dokumentationen werden direkt beim Programmstart angezeigt.

Die eigentliche Wiedergabe ist noch nicht aktiviert: Dafür müssen die tatsächlichen Methodenparameter und das unterstützte Audioformat auf deiner Hardware bestätigt werden. Die OGG-Datei wird nicht ungeprüft an eine unbekannte API übergeben. Die Wiedergabe darf erst nach einem erfolgreichen Hardwaretest als fertig gelten.

## Countdown und Bildschirme

Der voreingestellte Countdown beträgt 396.867 Sekunden und basiert auf der zuvor genannten Länge von `ESDSOC.ogg`; bitte vor dem Einsatz mit der tatsächlichen Audiodatei abgleichen. Displaycomputer zeigen die Warnmeldung und den Countdown auf angeschlossenen Bildschirmen. Der Code wurde noch nicht im Spiel getestet.
