# Cell auf Midnight — Änderungsverlauf

Zweig `midnight` des Forever-Forks. Abgezweigt von `f1.34.1`; Arbeitsverzeichnis
ist `_retail_\Interface\AddOns\Cell`.

## Wozu dieser Zweig

Der Forever-Zweig (`master`) ist gegen den Forever-Client gemessen: Client-Build
1.60.1.70338, Interface 16001, `WOW_PROJECT_CAMELOT`. Alle Entscheidungen dort
darüber, ob ein Wert gelesen werden darf, beruhen auf Messungen an **diesem**
Client.

Auf Midnight gelten andere Regeln. Blizzard entscheidet über Geheimwerte mit
Prädikaten — `SecretWhenInCombat`, `SecretOnRestrictedMaps`,
`SecretInActivePvPMatch` und weitere —, und was auf Forever offen liegt, kann
dort verborgen sein. Der erste Lauf des Forever-Pakets auf Midnight zeigte das
sofort: `UnitIsUnit` warf bei jedem Layout-Durchlauf.

## Verhältnis der beiden Zweige

- **`master`** — Forever. Bleibt die Grundlage.
- **`midnight`** — dieser Zweig. Übernimmt alles aus `master` und ergänzt, was
  Midnight zusätzlich braucht.

Was beide betrifft — und die Geheimwerte betreffen beide —, wird auf `master`
behoben und hierher übernommen. Nur wirklich Client-Eigenes bleibt hier.

## Versionsschema

`## Version:` in den `.toc`-Dateien lautet `r277-beta-mMAJOR.MINOR.PATCH`;
`m` statt `f`, damit ein installiertes Paket seinen Zweig nennt. Git-Tags
heißen `mMAJOR.MINOR.PATCH` gegenüber `vMAJOR.MINOR.PATCH` auf `master`.

## Grundsatz für diesen Zweig

Kein roher Wahrheitstest auf dem Rückgabewert einer Unit-Abfrage — unabhängig
davon, was eine Messung auf irgendeinem Client ergeben hat. Auf `master` galt
bisher "gemessen lesbar, also nicht anfassen"; diese Begründung trägt hier
nicht, weil dieselbe Abfrage je nach Zone, Kampfzustand und Spielmodus
unterschiedlich antwortet.

## m1.0.0

Abzweig von `f1.34.1`. Inhaltlich identisch; eigenes Versionsschema und dieser
Verlauf.

Mitgebracht wird damit auch die erste Midnight-Korrektur, die auf `master`
entstand: `UnitIsUnit` in `UnitButton_UpdateTarget` läuft über `KlarerBool`.

## m1.0.1

Übernimmt `f1.34.1` und `f1.34.2` aus `master` — beide entstanden aus
Messungen auf **diesem** Client:

- **`UnitIsUnit` in `UnitButton_UpdateTarget`** (f1.34.1). Warf bei jedem
  Layout-Durchlauf über alle Knöpfe.
- **`F.IsInRange` durchgängig** (f1.34.2). Der erste Lauf mit BugGrabber ergab
  genau einen Cell-Fehler, aber 1197 Mal in fünf Minuten: `Utils.lua:2886`,
  wieder `UnitIsUnit`, diesmal beim Reichweitentest, der bei jedem Takt für
  jeden Knopf läuft. Sechs weitere Abfragen in derselben Funktion wären als
  nächste drangewesen und sind mit abgesichert.

Damit ist der Grundsatz dieses Zweigs zum ersten Mal angewandt worden: nicht
nur die gemeldete Zeile, sondern die ganze Funktion.

### Zwei Dinge, die beim Arbeiten mit zwei Zweigen auffielen

**`git push --mirror` ist seit dem Abzweig verboten.** Es spiegelt exakt und
hätte den Midnight-Zweig samt Tag aus dem Spiegel gelöscht, weil der
Forever-Ordner ihn nicht kennt. Git hat es abgelehnt, aber dabei vier
Sperrdateien hinterlassen, die jeden weiteren Push blockierten. Richtig ist
`git push <ziel> master --tags` beziehungsweise `… midnight --tags`.

**Die `.toc`-Dateien kollidieren bei jedem Übernehmen**, weil beide Zweige
dieselbe Zeile führen — `f…` hier, `m…` dort. Das ist kein Fehler, sondern
die Folge des eigenen Versionsschemas: Konflikt zugunsten dieses Zweigs
auflösen, Version setzen, `ForeverChangelog.lua` neu erzeugen.
