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

## f1.1.0

Die losen Enden aus der Bestandsaufnahme vom 14.10.2026 — Stellen, an denen
das Optionsfenster etwas anbot, was im Spiel nichts tat.

**Wiederhergestellt**

- **Schwellenwertfarben und Vollgesundheitsfarbe** (`threshold1/2/3`,
  „volle Gesundheit", auch für den Verlustteil). Sie rechneten mit dem
  Prozentwert, der bei Geheimhaltung auf 0 gesetzt wird — der Balken zeigte
  dauerhaft die Farbe für 0 %. Jetzt über Farbkurven, die
  `UnitHealthPercent(unit, true, kurve)` in C auswertet. Zahlenvergleich gegen
  die Originalfunktionen: 0 Abweichungen über 1001 Stützstellen in sieben
  Konfigurationen.
- **Überschild**: Der Glanz hing an „irgendein Schild liegt an" und war damit
  praktisch immer zu sehen; die Checkbox „Nur Überschilde anzeigen" wurde
  ignoriert. Beide nutzen jetzt den geheimen Bool `clamped` aus einem eigenen
  Rechner mit `SetDamageAbsorbClampMode(MissingHealth)`. Die Überlaufmenge
  selbst bleibt unbestimmbar, das Ob nicht.
- **Seelenstein-Statussymbol**: Der Midnight-Pfad rief `F.FindAuraByName` —
  eine Funktion, die es nicht gibt. Durch das vorangestellte `and` blieb der
  Fehler stumm, das Symbol erschien nie. Jetzt `F.FindAuraById(unit, "BUFF",
  20707)`.

**Ehrlich gemacht statt stillschweigend kaputt**

- **Klick-Zauber**: Mausrad- und Tastaturbelegungen können ohne kompilierbare
  Snippets nichts auslösen. Neue werden abgelehnt (mit Meldung), bereits
  gespeicherte erscheinen ausgegraut und mit Stern.
- **AoE-Heilung**: Die Quelle (Kampflog) ist weg, und aus
  `UNIT_SPELLCAST_SENT/SUCCEEDED` lässt sich nicht ableiten, wen eine
  Flächenheilung getroffen hat. Der Indikator ist im Fenster als „Auf diesem
  Client nicht verfügbar" gekennzeichnet. Die Zeichenlogik bleibt vollständig;
  sobald es eine taugliche API gibt, sind nur `I.EnableAoEHealing` und der
  Hinweisblock in `Modules/Indicators/Indicators.lua` anzufassen.

**Entfernt**

- `B.UpdateHealthColorCurve` und `widgets.healthColorCurve`: pro Button
  angelegt, Funktion definiert, nie aufgerufen — ein festverdrahteter
  rot-gelb-grün Verlauf mit TODO. Durch die echte Umsetzung ersetzt.

**Geprüft**

- Jeder Eingriff mit `luac5.1 -p` und `luacheck` (0 Fehler), Logik-Trockenläufe
  in `lua5.1` gegen einen Platzhalter, der bei Indexzugriff, Rechnung,
  Vergleich und Gleichheit wirft.
- Addon-weites Audit: alle 450 Methodenaufrufe gegen die vorhandenen
  Definitionen, Restmenge gegen die anderen installierten Addons abgeglichen.
  Kein undefinierter Aufruf mehr vom Typ `CheckThresholdMidnight`.
