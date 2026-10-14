# Cell auf Forever — Änderungsverlauf

Grundlage: Cell `r277-beta` von enderneko.
Forever = Classic-Plus auf der Midnight-Engine (12.x), Client-Build 1.60.1.70338,
Interface 16001, `WOW_PROJECT_CAMELOT`.

## Versionsschema

`## Version:` in den `.toc`-Dateien lautet `r277-beta-fMAJOR.MINOR.PATCH`.
Der Teil vor dem `-f` bleibt der Stand des Originals, damit immer ablesbar ist,
worauf dieser Zweig aufsetzt.

- **MAJOR** — neue Grundlage (anderer Cell-Stand übernommen)
- **MINOR** — Funktion ergänzt oder wiederhergestellt
- **PATCH** — Fehler behoben, nichts Neues

Jede Version ist als git-Tag `vMAJOR.MINOR.PATCH` gesetzt.

## f1.0.0

Ausgangsstand. Alles, was bis zum 13.10.2026 angepasst wurde:

- Typografie des Optionsfensters auf Inter umgestellt
- Geheimwert-Wächter in `F.IsInRange`, `F.UpdateTextWidth`,
  `Indicator_DefaultSpells`
- Namensfarbe gegen geheime Bools abgesichert (`UnitButton_UpdateNameTextColor`)
- `AuraLedger`: Namensvergleich gegen geheime Namen abgesichert
- Nachname wird angezeigt (`GetUnitName` statt `UnitName`)
- `healthThresholds:CheckThresholdMidnight` implementiert — der Aufruf stand
  im Code, die Methode fehlte
