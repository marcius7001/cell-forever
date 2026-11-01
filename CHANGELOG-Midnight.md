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

## m1.0.2

Übernimmt `f1.34.3`. Beides stammt wieder aus einer Messung auf diesem
Client:

- **`F.UnitInGroup`** warf 951 Mal in einer Sitzung — eine **oder-Kette**,
  die jedes Glied als Wahrheitswert auswertet und deshalb ohne jedes `if`
  wirft. Dieselbe Form, die schon beim Fähigkeitenbalken zugeschlagen hat
  (`kanal and info[7] or info[8]`). Sie steht nicht auf der Liste, nach der
  die Durchsicht in f1.31.6 gesucht hat — das ist die Lücke, die dieser Zweig
  sichtbar macht.
- **Die Zielrahmen der Mitglieder** erscheinen nach dem Anmelden sofort,
  sobald die Gruppenrahmen stehen, statt auf das nächste Ereignis zu warten.

### Beobachtung nach drei Durchläufen

Jeder Lauf meldet genau **einen** Fehler, aber vierstellig oft — weil alle
bisherigen im Takt-Pfad lagen, der viermal je Sekunde für jeden Knopf läuft.
Und jedes Mal lag der nächste eine Ebene tiefer: erst
`UnitButton_UpdateTarget`, dann `F.IsInRange`, dann `F.UnitInGroup`. Der erste
Fehler verdeckt alle folgenden, weil er die Kette abbricht.

Daraus folgt für das weitere Vorgehen: nicht die gemeldete Zeile absichern,
sondern die **ganze aufgerufene Kette** — sonst kostet jede Ebene einen
Spieldurchlauf.

## m1.0.3

Übernimmt `f1.34.4`: Die Verteilung einer Einstellung traf Knöpfe, deren
Indikatoren noch nicht erzeugt waren — `P.ClearPoints` bekam `nil`. Das war
eine Nebenwirkung des Nachziehens aus `m1.0.2`: seither können
Mitglieder-Zielrahmen jederzeit entstehen, auch während das Optionsfenster
gerade eine Einstellung verteilt.

51 Zugriffe sind jetzt abgesichert, und `indikator_dry.lua` prüft den
Quelltext zeilenweise darauf.

**Erster Fehler in diesem Zweig, der kein Geheimwert war.** Die bisherigen
drei kamen alle aus derselben Familie; dieser hier ist eine gewöhnliche
Rennbedingung, die der Midnight-Lauf nur deshalb aufgedeckt hat, weil dort
häufiger neue Knöpfe entstehen. Er trifft Forever genauso — und ist dort
mitbehoben.

## m1.0.4

Übernimmt `f1.34.5`: Die Zielrahmen der Gruppenmitglieder lösten die
Klickzauber der **Gruppe** aus, weil der Zielsatz nur an den einen großen
Zielrahmen verteilt wurde. Beide Zuweisungen gehen jetzt über `istZielSatz`.
Dazu bekommen frisch erzeugte Knöpfe ihre Klickzauber sofort statt erst beim
nächsten Anlass.

Auch das war kein Geheimwert, sondern ein Konstruktionsfehler, der seit der
Einführung der Mitglieder-Zielrahmen bestand — auf Forever genauso. Sichtbar
wurde er erst, als jemand im Kampf auf ein fremdes Ziel geklickt hat.

## m1.0.5

Übernimmt `f1.34.6`. Eine vollständig gespielte Instanz auf diesem Client
brachte **keinen einzigen Geheimwert-Fehler** mehr — das ist der erste Lauf
ohne. Im Fehlerspeicher standen nur noch zwei andere Dinge, beide je einmal,
und beide betreffen Forever genauso.

**Der Zielrahmen wurde im Kampf verschoben.** `ADDON_ACTION_BLOCKED` auf
`CellTargetFrame:ClearAllPoints()`. Der Zielrahmen trägt Unit-Knöpfe und gilt
dem Spiel deshalb als geschützt; `UpdatePosition` wurde aber unter anderem aus
`GROUP_ROSTER_UPDATE` gerufen, und das feuert auch mitten im Kampf. Die Prüfung
sitzt jetzt in `UpdatePosition` selbst: im Kampf wird die Stellung vorgemerkt
und vom laufenden Takt nachgeholt, sobald der Kampf vorbei ist. Damit sind alle
fünf Aufrufstellen abgedeckt, auch künftige.

**Eine Auren-API, die es hier nicht gibt.** `AuraUtil.FindAura` ruft innerlich
eine Funktion, die auf diesem Client fehlt. `F.FindAuraById` läuft jetzt über
`pcall`; ein Fehlschlag gilt als „kein Urteil möglich" — genau wie eine
gesperrte Aura —, und der Aufrufer lässt den gemerkten Zustand stehen statt ihn
fälschlich zu löschen.

Beides ist kein Geheimwert, sondern erst sichtbar geworden, nachdem die
Geheimwerte aus dem Weg waren.

## m1.1.0

Übernimmt `f1.35.0`: **Ziele der Begleiter** als eigene Option im Layout-Reiter,
standardmäßig aus. Begleiterknöpfe (`pet`, `partypetN`, `raidpetN`) galten
bisher nicht als Mitglieder und bekamen deshalb keinen Zielrahmen; ist die
Option an, zählen sie mit, und ihre Zieleinheit ergibt sich wie überall aus
`Einheit .. "target"`.

Nichts davon ist client-eigen — die Unterscheidung steckt allein in
`IstMitglied`, und die Einheiten-Token sind auf beiden Clients dieselben.

## m1.1.1

Übernimmt `f1.35.1`: Mitglieder-Zielrahmen erbten als Kinder ihres
Besitzerknopfes dessen Durchsichtigkeit — ein Begleiter außer Reichweite ließ
also auch das Bild seines Ziels verblassen. `SetIgnoreParentAlpha(true)` beim
Anlegen; jeder Zielrahmen zeigt jetzt die Reichweite seiner eigenen Einheit.

## m1.2.0

Übernimmt `f1.36.0`: Der Fähigkeitenbalken wird vom Client selbst gefüllt
(`UnitCastingDuration` / `UnitChannelDuration` → `StatusBar:SetTimerDuration`)
und über die `UNIT_SPELLCAST_*`-Ereignisse gestartet statt zehnmal je Sekunde
abgefragt. Zielrahmen fragen weiter ab, weil zusammengesetzte Einheiten-Token
nicht als Ereignisfilter taugen.

Für diesen Zweig ist das die interessantere Hälfte: Auf Midnight sind Anfang
und Ende eines Zaubers in Instanzen geheim, und das Dauer-Objekt ist genau
dafür gemacht — es wird weitergereicht, nie gelesen. Fehlt `SetTimerDuration`
oder nimmt es das Objekt nicht, greift unverändert der bisherige Weg.

## m1.2.1

Übernimmt `f1.36.1`: Der große Zielrahmen wanderte nach außen, weil die
Mitglieder-Zielrahmen in die Messung des Gruppenblocks eingingen. Sie werden
jetzt übersprungen, und ihr Platz wird stattdessen fest eingerechnet.
`/cell ziel` zeigt die Messung mit an.

## m1.3.0

Übernimmt `f1.37.0`: Der **Einzeltasten-Assistent** steht jetzt in der Liste
der allgemeinen Klickzauber-Aktionen. Gebunden wird nicht ein Zauber, sondern
der Aktionsleisten-Platz, auf dem der Assistent liegt (`type = "action"`) —
welcher Zauber dort steckt, schreibt das Spiel im Kampf selbst fort.

Auf diesem Client ist der Assistent zu Hause: Die Blizzard-Oberfläche dafür
ist mit 12.0 gekommen. Auf Forever prüft derselbe Code, ob es die API
überhaupt gibt, und blendet den Eintrag sonst aus.

## m1.3.1

Übernimmt `f1.37.1`: Ein neutrales Ziel färbt sich rot, sobald man es
angreift — erkannt am Wechsel der Bedrohungsliste, nicht an `UNIT_FACTION`,
auf das kein Verlass ist.

Auf diesem Client greift das nur außerhalb von Instanzen. Drinnen ist
`UnitReaction` geheim, dort entscheidet weiterhin `UnitIsFriend`, und alles
nicht nachweislich Befreundete ist ohnehin rot.

## m1.3.2

Übernimmt `f1.37.2`: Der Wechsel neutral → feindlich wird jetzt im Takt
geprüft statt über Ereignisse. `UNIT_THREAT_LIST_UPDATE` trug draußen bei
einem einzelnen Wildtier nicht, `UNIT_FACTION` meldet den Wechsel nicht.

Auf diesem Client ändert das in Instanzen nichts: Dort ist `UnitReaction`
geheim, die Gesinnung kommt aus `UnitIsFriend`, und die ändert sich beim
Angriff nicht — ein nicht befreundetes Ziel war schon vorher rot.

## m1.3.3

Übernimmt `f1.37.3`: Die Gesinnung kommt jetzt in erster Linie aus
`UnitSelectionType` — derselben Quelle wie Blizzards Zielrahmen und der
Auswahlkreis am Boden. `UnitReaction` meldet beim Angriff auf ein neutrales
Ziel weiterhin 4; die Auswahlart wechselt dagegen auf 0.

Für diesen Zweig zusätzlich interessant: Die Auswahlart ist damit eine
weitere Quelle, die in Instanzen tragen könnte, wo `UnitReaction` geheim ist.
Ob sie dort lesbar bleibt, zeigt `/cell ziel` in der nächsten Instanz — die
Zeile steht jetzt mit drin.

## m1.3.4

Übernimmt `f1.37.4`: Ein neutrales Ziel wird rot, wenn es gegen **uns**
kämpft — die Gesinnung selbst ändert sich nie. Gemessen am angegriffenen
Wildtier: `UnitSelectionType` 2 und `UnitReaction` 4, mitten im Kampf.
Entscheidend ist jetzt die Bedrohungslage, ersatzweise der beiderseitige
Kampfzustand.

Für Instanzen auf diesem Client bleibt alles beim Alten: Dort sind die
Gesinnungsquellen geheim, und was nicht nachweislich befreundet ist, gilt
ohnehin als feindlich.

## m1.4.0

Übernimmt `f1.38.0`. Beides ist hier mehr wert als auf Forever:

`F.FindAuraById` sucht jetzt direkt über `C_UnitAuras` statt über
`AuraUtil.FindAura`, dessen Innenleben auf diesem Client fehlt — gemeldet
war der Fehler aus der Seelenstein-Erkennung. Geheime Zauberkennungen werden
übersprungen statt verglichen.

`F.IsSpellReady` verglich Anfang und Dauer ungeprüft. In Instanzen können
diese Zeiten geheim sein, und dann wirft schon der erste Vergleich. Jetzt
zuerst `C_Spell.GetSpellCooldownDuration` mit seinem lesbaren `IsZero`.

## m1.5.0

Übernimmt `f1.39.0`: die Satzleiste. Eine Zeile ganz oben in den Reitern
Layouts, Indikatoren und Klick-Zuweisung, überall gleich, aus einer
gemeinsamen Funktion. „Haupt" heißt jetzt „Gruppe", im Zielsatz der
Klick-Zuweisung wird nichts mehr versteckt, sondern ausgegraut, und die Wahl
gilt im ganzen Fenster.

Reine Oberfläche — nichts davon berührt die Geheimwerte.

## m1.5.1

Übernimmt `f1.39.1`: Auf der Zielseite ragten die beiden Kästchen und die
rechte Reglerspalte über den Fensterrand. Dritte Spalte auf 345, Kästchen in
eine eigene breite Spalte bei 250.

## m1.5.2

Übernimmt `f1.39.2`: Positionsfehler in Allgemein (Blöcke 11 Punkte zu weit
links) und Aussehen (Beschriftung auf der Titellinie, „Krankheiten" am
Nachbarwähler, zu niedrige Farbfläche). Der Prüfer misst jetzt alle fünf
Reiter.

## m1.6.0

Übernimmt `f1.40.0`: Der Reiter „Aussehen" steht jetzt in zwei Spalten und
ist dafür breiter — aus 1045 Punkten Länge werden 640, das Scrollen entfällt.
Dazu war der Block „Einheit Taste Stil" zu niedrig für seine letzte Zeile.

Das Fenster hat damit eine Breite je Reiter (`tabWidth`); alle anderen
bleiben bei 500.

## m1.6.1

Übernimmt `f1.40.1`: „Cell" und „Effekte" sind jetzt gleich hoch, die zweite
Reihe beginnt in beiden Spalten auf gleicher Höhe. Im Reiter „Allgemein"
wurden „Spitzname" und „Verschiedenes" angeglichen.

## m1.6.2

Übernimmt `f1.40.2`: Der Reiter „Allgemein" hat jetzt ein Raster mit einer
einzigen Lücke von 25 statt vier verschiedener Abstände. „Sichtbarkeit" und
„Spitzname" waren zu niedrig für ihren Inhalt.

## m1.6.3

f1.40.3 übernommen: die Karte „Layout Setup" wächst mit der Seite.

Auf allen fünf Seiten war sie gleich hoch (290), der Inhalt nicht -- die
Begleiterseite hing 16 Punkte heraus, die Zielseite ließ 45 leer.
`SEITEN_HOEHE` hält je Seite die gemessene Tiefe plus 15 Punkte Luft,
`SeiteWaehlen` setzt sie beim Wechsel. Die untere Reihe rückt auf 488 und
steht damit 25 unter der höchsten Karte; der Reiter ist 593 statt 582 hoch.

Nebenbei: in `OFFEN-Forever-Release.md` lagen seit einem früheren Merge vier
Konfliktmarkierungen im Text. Die Datei ist jetzt der Stand aus `master`.

## m1.6.4

f1.40.4 übernommen: gleiche Abstände im ganzen Reiter.

`Cell.LEISTE_UNTEN` steht auf 19 statt 12 -- unter der Zeile „Bearbeiten:"
bleiben damit dieselben 11 Punkte sichtbar wie zwischen zwei Karten. Alle
Blöcke der drei Reiter mit Satzleiste rücken um 7 nach unten.

Die untere Reihe des Layouts-Reiters hängt jetzt an der Unterkante der
Karte „Layout Setup" und rückt mit ihr; der Reiter meldet seine Höhe je
Seite über das neue `Cell.ReiterHoeheSetzen`. Die Tipp-Zeile unten ist weg.

In der Klick-Zuweisung saß „Aktuelles Profil" bei x = 5 statt 16 und hatte
5 statt 25 Punkte Rand nach unten -- gefunden vom erweiterten Blockparser
in `reiter_dry.lua`, der jetzt auch relativ und von unten verankerte Blöcke
auflöst.

## m1.7.0

f1.41.0 übernommen -- und das ist die Fassung, auf der der Fehler gemeldet
wurde.

Gemeldet war, die Zauber-Kennungen stimmten nicht: „Machtwort: Schild" und
„Gebet der Besserung" lösten beide das Gebet aus und zeigten beide dessen
Symbol. Gemessen war `C_Spell.GetOverrideSpell(17) = 33076` -- das Spiel
**ersetzt** auf diesem Priester den einen Zauber durch den anderen. Die
gespeicherten Kennungen waren richtig; ein Makro wirkt über den Namen, und
ein Name löst die Ersetzung laut Blizzards Dokumentation immer mit auf.

Daran ändert Cell nichts (eine Ersetzung ist genau das), aber es sagt es
jetzt: `F.GetSpellInfo` liefert `originalIconID`, damit Symbol und Name
zusammenpassen, und hinter dem Zauber steht in Grau „→ Gebet der Besserung"
-- in der Belegungsliste und schon in der Auswahl.

Dazu: `I.GetForeverSpellIds` wirkt nur noch auf Forever. Die Tabelle trägt
Kennungen ab 1200000, und dieser Bereich ist auf Midnight echter Inhalt
(die Schlachtzug-Zauber liegen zwischen 1201553 und 1287702) -- der
Aurencontainer sammelte dort Fremdes unter den Namen der Defensiven ein.

## m1.8.0

f1.42.0 übernommen -- die eigentliche Antwort auf „die Zauber-Kennungen
stimmen nicht".

Eine Kennung stand tatsächlich falsch: Machtwort: Schild (17) führte Cell
unter `common`, also für alle drei Priester-Spezialisierungen. Laut
Warcraft Wiki, Patch 12.0.0 vom 20.01.2026, ersetzt Gebet der Besserung es
auf Heilig („now a level 11 Holy ability ... and replaces [Power Word:
Shield]"); seitdem ist es Diszi-eigen. Es steht jetzt unter `[256]`.

Wichtiger ist der allgemeine Teil: die Auswahlliste fragt bei jedem Eintrag
nach, ob ein Talent ihn ersetzt, und **tauscht** ihn dann gegen den Ersatz,
Doppelte fallen raus. Damit taucht ein ersetzter Zauber gar nicht mehr auf
-- für jede Klasse und jeden Talentaufbau, ohne gepflegte Liste.

Bereits gespeicherte Belegungen bleiben, wie sie sind, und tragen weiter
den grauen Pfeil „→ <Ersatz>" aus m1.7.0. Eine Belegung auf einen Zauber,
den dein Aufbau ersetzt, lohnt sich nicht mehr -- die kannst du neu vergeben.

## m1.9.0

f1.43.0 übernommen — zwei Fehler im Buff-Tracker, beide nur hier sichtbar.

**Keine Symbole zum Abwählen.** Vier Stellen standen hinter einer
Forever-Wache: die Symbolzeile in `RaidTools.lua`, `GetBuffTrackerDefaults`,
`EnsureBuffToggles` und das Beachten der gesetzten Haken. Auf Midnight blieb
die Zeile deshalb leer, obwohl der Tracker dort sechs Buffs führt
(Ausdauer, Vielseitigkeit, Meisterschaft, Intelligenz, Angriffskraft,
Bewegungstempo). Jetzt erscheinen die Symbole, und was du abwählst, bleibt
abgewählt.

**Die neuen Spezialisierungen.** 12.0 hat je Klasse eine „Standard"-Spez
eingeführt — in deinen SavedVariables stehen sie längst drin (Druide 1447,
Magier 1449, Mönch 1450, Priester 1452, Schamane 1444, Hexenmeister 1454).
`Libs/LibSpecData.lua` kennt alle dreizehn, die Tabelle `requiredBuffs` im
Buff-Tracker keine einzige: für diese Spieler wurde der Klassenbuff nie
eingefordert. Nebenbei fehlte auch Augmentation (Rufer, 1473) seit 10.1.5.

Augmentation ist nachgetragen, und für alles Unbekannte gibt es jetzt einen
Rückfall über die Klasse — für die neun Klassen, deren Stat eindeutig ist.
Druide, Schamane, Mönch und Paladin bleiben bewusst draußen: dort entscheidet
die Spezialisierung, und eine falsche Forderung wäre schlechter als keine.

## m1.9.1

f1.43.1 übernommen — der Lua-Fehler beim Satzwechsel.

`Indicators.lua:2486: attempt to index local 'i' (a nil value)`, ausgelöst
vom Umschalten auf „Ziel" in der Klick-Zuweisung. Der Indikatoren-Reiter zog
nach (die Wahl gilt seit f1.39.0 im ganzen Fenster) und baute Vorschau und
Liste neu auf, obwohl er gar nicht offen war. `UpdateIndicators` steigt bei
verborgenem Reiter aber sofort aus: die Vorschau behielt die Indikatoren des
alten Satzes, während die Liste schon den neuen zeigte — und der Klick auf
den ersten Eintrag suchte einen Indikator, den es dort nicht gab.

Jetzt wird nur gemerkt und beim nächsten Öffnen nachgeholt. Dazu prüfen
beide Rückrufe der Knopfgruppe, ob der Indikator überhaupt vorhanden ist.

## m1.9.2

f1.43.2 übernommen — die Hinweiszeile in der Klick-Zuweisung.

Sie stand bei 152, die beiden ausgegrauten Blöcke („Immer anvisieren",
„Smarte Wiederbelebung") reichen von 119 bis 169 — der Satz lag also
mittendrin, quer über deren Auswahlfeldern. Was im Bild nach mehreren Texten
aussah, war der Hinweis über den beiden „Deaktiviert".

Jetzt steht er bei 180, in der Lücke darunter. Die ist dafür 40 statt 25
breit und der Reiter 685 statt 670 hoch; im Gruppensatz bleibt sie leer,
damit beim Umschalten nichts nachrückt.

## m1.10.0

f1.44.0 übernommen: im Zielsatz der Klick-Zuweisung sind „Profile", „Immer
anvisieren" und „Smarte Wiederbelebung" jetzt ganz weg statt ausgegraut —
und damit auch die Hinweiszeile, die sich darüberlegte.

Ein Loch bleibt nicht stehen: die Belegungsliste hängt an der Unterkante des
Reiters, und der meldet seine Höhe je Satz. Im Zielsatz beginnt die Liste
direkt unter „Bearbeiten:", das Fenster ist 520 statt 685 hoch.

## m1.10.1

f1.44.1 übernommen: die kleinen Zielrahmen der Mitglieder klebten nach einem
Umsortieren am falschen Knopf.

Gemessen in einer Begleiter-Instanz: der eigene Gruppenknopf trug einen
Zielrahmen mit der Einheit `party4target` — zeigte also das Ziel eines
anderen. Der sichere Gruppen-Header verteilt die Einheiten beim Umsortieren
neu, feuert dabei aber kein `GROUP_ROSTER_UPDATE`; die Rahmen behielten die
Einheit ihres vorigen Besitzers. Der Takt suchte bis dahin nur nach
**fehlenden** Rahmen und sah das nicht.

Er vergleicht jetzt auch die Einheit jedes vorhandenen Rahmens mit der, die
er haben müsste, und zieht nach — spätestens eine Viertelsekunde später
stimmt es wieder.

## m1.11.0

f1.45.0 übernommen: der große Zielrahmen kann jetzt am **eigenen**
Gruppenrahmen hängen.

Der Rahmen, der beim Anvisieren oben neben der ersten Zeile auftauchte, war
nicht der eines Mitglieds, sondern der große Zielrahmen — der hing bisher
immer am Gruppenblock, also oben rechts an der Gruppe. In Layouts → Ziel
gibt es bei „Seite an der Gruppe" nun den Eintrag **Am eigenen Rahmen**:
damit sitzt er neben der eigenen Zeile und wandert mit, wenn die Sortierung
sie verschiebt.

Die vier alten Seiten bleiben unverändert; ohne sichtbaren eigenen
Gruppenknopf fällt er auf die Verankerung am Block zurück.

## m1.20.0

Übernahme von **f1.54.0**: Rahmen-Indikatoren folgen den abgerundeten Ecken.

Cells Auren-Rahmen ist längst ein Ring aus zwei Flächen -- der farbigen und
einer schwarzen darunter --, deren Mitte je eine Maske ausschneidet; eckig
ist daran nur die Maske. Für runde Ecken bekommt jede Fläche stattdessen
zwei eigene Masken aus `Media/Rund`: `Rund` schneidet die Außenecken ab,
`Loch` das Innere. Farbe, schwarze Innenkante und das Ein- und Ausblenden
über `SetAlphaFromBoolean` bleiben unberührt. Das gilt für jeden
Rahmen-Indikator, also auch für den grünen Rahmen von „Zauber bereit“.

Einzelheiten und die Prüfungen des Trockenlaufs stehen im
Forever-Changelog unter f1.54.0.

## m1.21.0

Übernahme von **f1.55.0**: Haken **Allein ausblenden** für eigene
Indikatoren.

Ist er gesetzt, gilt der Indikator nur in Gruppe und Schlachtzug. Er nimmt
die Einstellung **Aktiv** nicht zurück, sondern entscheidet nur, ob der
Indikator gerade gelten soll; beim Wechsel der Gruppenart wird neu bewertet
und versteckt, was nicht mehr gelten soll. Der Zielsatz ist dabei, die
Vorschau im Einstellungsfenster bleibt sichtbar.

Einzelheiten und die Prüfungen der Trockenläufe stehen im Forever-Changelog
unter f1.55.0.

## m1.21.1

Übernahme von **f1.55.1**: Der Haken **Allein ausblenden** griff beim
Indikatortyp „Zauber bereit“ nicht.

Dieser Typ hat einen eigenen Takt und lief über `t["enabled"]` -- Cells
`enabledIndicators`, wo der Haken greift, sieht er nie. Der Rahmen wurde beim
Gruppenwechsel also versteckt und 0,25 s später vom eigenen Takt
zurückgeholt. Dieselbe Lücke hatten die nativen Aurencontainer. Beide fragen
jetzt die Regel, die weiterhin nur in `Utils.lua` steht.

## m1.22.0

Übernahme von **f1.56.0**: neuer eingebauter Indikator **Kopfleiste**.

Eine Fläche in voller Breite des Rahmens, auf der Name, Stufe und Art stehen
können -- am Zielrahmen also die schwarze Leiste oben. Einstellbar sind Farbe
mit Deckkraft, Höhe, Position und Ebene; die Vorgabe ist aus, schwarz mit
80 % Deckkraft, Ebene 1, damit die Texte darauf liegen. Verfügbar in beiden
Sätzen, getrennt einstellbar.

Die Anzahl der eingebauten Indikatoren steigt damit von 33 auf 34;
gespeicherte Layouts bekommen den Eintrag beim ersten Start nachgereicht.
Einzelheiten im Forever-Changelog unter f1.56.0.

## m1.22.1

### Die Kopfleiste fehlte in beiden Ladedateien

      UnitButton.lua:5424: attempt to call a nil value

Mein Fehler beim Merge. Die beiden `.toc` kollidieren bei jeder Übernahme --
sie tragen verschiedene Versionszeilen -- und ich löse das seit jeher mit
`git checkout --ours`, also mit dem Midnight-Stand. Das geht gut, solange
sich nur die Version unterscheidet. f1.56.0 hat aber eine **neue Datei**
eingetragen: `Indicators\Kopfleiste.lua`. Die Datei kam mit dem Merge
herüber, ihr Eintrag in den Ladedateien nicht.

Damit war `I.CreateKopfleiste` nicht vorhanden, und der Aufruf brach das
Anlegen **jedes** Knopfes ab. Alle Indikatoren danach -- `healthThresholds`,
`targetedSpells`, `srIcon`, `drText` -- fehlten, daher die Folgefehler in
`UpdateLayout`, `UpdateIndicators`, `UpdateRequests` und
`UpdatePixelPerfect`.

Beide Ladedateien haben den Eintrag jetzt. Geprüft ist es mit einem
Vergleich, der ab sofort zu jeder Übernahme gehört: beide `.toc` beider
Zweige, ohne die Versionszeile, müssen Zeile für Zeile gleich sein.

## m1.23.0

Übernahme von **f1.57.0**: Zusammenspiel mit dem Zusatzmodul
**Cell_UnitFrames** (CUF).

Das Modul flickt Cell für Midnight -- es umwickelt `F.IsInRange` und
schreibt mit `debug.setupvalue` in Cells Closures. Beides lässt es weg, wenn
der Kern sich als gepatcht ausweist. Der Fork setzt dafür jetzt
`Cell.vars.cufForkVersion` und bietet `Cell.__cufUnitButtonUpdateInRange`
an -- dieselbe Funktion, die unser eigener Takt ruft.

Dazu war die Zusage erst zu decken: `F.IsInRange` reichte an fünf Stellen
Rohwerte des Clients durch, die auf Midnight geheim sein können, und
`UnitButton_UpdateInRange` vergleicht das Ergebnis mit `nil`. Der Rumpf
heißt jetzt `IsInRangeIntern`, der Mantel darüber prüft erst die
Lesbarkeit und liefert immer einen klaren Wahrheitswert; unklar heißt „in
Reichweite“.

Einzelheiten im Forever-Changelog unter f1.57.0.

## m1.24.0

Übernahme von **f1.58.0**: eigene **Einheitenrahmen** für Spieler, Fokus und
Ziel des Ziels.

Drei einzelne Rahmen, gebaut wie der Zielrahmen -- damit greifen alle
Indikatoren unverändert, auch Kopfleiste, „Zauber bereit“, die nativen
Aurencontainer und die runden Ecken. Sie teilen sich einen dritten
Indikatorensatz (`unitIndicators`) neben Gruppe und Ziel.

Bedienung vorläufig über `/cell einheiten` (Stand, Umschalten,
Verschiebemodus); die Seite im Layouts-Reiter folgt im nächsten Schritt.

Einzelheiten im Forever-Changelog unter f1.58.0.

## m1.25.0

Übernahme von **f1.59.0**: Oberfläche für die Einheitenrahmen.

**Layouts > Einheiten** stellt Rahmen, Größe, Ressourcenhöhe und Position
ein (mit Verschiebemodus), **Indikatoren > Einheiten** den dritten Satz.
Der Slash-Befehl `/cell einheiten` bleibt, wird aber nicht mehr gebraucht.

Einzelheiten im Forever-Changelog unter f1.59.0.

## m1.25.1

Übernahme von **f1.59.1**: Der Spielerrahmen erschien nicht.

Drei Lücken in derselben Kette: Der Verteiler `KonfigFuer` kannte den
dritten Satz nicht, die Rahmen standen nicht in `Cell.unitButtons` (damit
erreichte sie keine der Routinen, die über alle Knöpfe laufen), und ihre
Anmeldung kam vor dem ersten Layout. Dazu zwei Nachbesserungen an der neuen
Seite.

Einzelheiten im Forever-Changelog unter f1.59.1.

## m1.26.0

Übernahme von **f1.60.0**: vier Rahmen-Einstellungen aus Cell_UnitFrames.

In **Layouts > Einheiten** je Rahmen: **Klick-Zaubern** (abschaltbar),
**Sichtbarkeit** als Makro-Bedingung, **Leisten Ausrichtung** und eine
eigene **Textur**. Vier weitere Einstellungen des Moduls (Farbtypen,
getrennte Texturen, umgekehrte Füllrichtung) folgen als eigener Schritt.

Einzelheiten im Forever-Changelog unter f1.60.0.

## m1.27.0

Übernahme von f1.61.0.

### Die Standardrahmen ersetzen

Das **Ziel** ist jetzt ein vierter Einheitenrahmen: freie Position,
eigene Größe, Indikatoren aus dem Einheitensatz. Er steht neben dem
älteren Zielrahmen am Gruppenblock, der den Zielsatz benutzt -- beide
haben ihren eigenen Haken.

Neu ist der Haken **Standardrahmen ausblenden** je Rahmen (Vorgabe an)
unter **Layouts > Einheiten**. Er blendet Blizzards Spieler-, Ziel-,
Ziel-des-Ziels- und Fokusrahmen aus, solange der Cell-Rahmen wirklich
steht. Kein `Hide()` auf einem geschützten Rahmen -- stattdessen
Zustandstreiber und Umhängen an einen versteckten Halter, im Kampf
aufgeschoben.

Der Fokusrahmen baut jetzt beim Fokuswechsel neu auf; vorher blieb der
alte Inhalt stehen.

Einzelheiten im Forever-Changelog unter f1.61.0.

## m1.27.1

Übernahme von f1.61.1.

### Verschieben der Einheitenrahmen

Der Knopf **Verschieben** tat nichts. Der Halter hatte kein
`BackdropTemplate`, darum warf `Cell.StylizeFrame` und der Modus brach
im ersten Rahmen ab; und der Unit-Knopf füllt den Halter aus und nahm
die Maus entgegen, sodass das Ziehen den Halter nie erreichte. Jetzt
liegt im Verschiebemodus ein eigener Ziehgriff darüber, mit der
Rückfallebene aus `MainFrame.lua` für ein abgelehntes `StartMoving`.

Einzelheiten im Forever-Changelog unter f1.61.1.

## m1.28.0

Übernahme von f1.62.0.

### Porträt: der Kopf der Einheit im Rahmen

Der 35. eingebaute Indikator, zu finden unter **Indikatoren** im Satz
*Gruppe*, *Ziel* oder *Einheiten* als **Porträt**. Einstellbar sind Art,
Größe, Lage und Ebene.

Zwei Arten: das Bild der Einheit (`SetPortraitTexture`) oder das runde
Klassensymbol. Ist die Klassenmarke im Kampf ein Geheimwert, fällt das
Symbol auf das Einheitenbild zurück, statt leer zu bleiben.

Einzelheiten im Forever-Changelog unter f1.62.0.

## m1.29.0

Übernahme von f1.63.0.

### Begleiter als fünfter Einheitenrahmen

Spieler, Ziel, Ziel des Ziels, **Begleiter** und Fokus -- der Bereich
der Einheitenrahmen ist damit beisammen. Der Begleiterrahmen hat alles,
was die anderen vier haben, und der Haken *Standardrahmen ausblenden*
kennt jetzt auch Blizzards `PetFrame`.

Der Begleiterblock unter *Layouts > Begleiter* (die Begleiter der
Gruppe) bleibt davon unberührt.

Einzelheiten im Forever-Changelog unter f1.63.0.
