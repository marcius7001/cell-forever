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
