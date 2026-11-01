# Offen bis zum Forever-Release (4. November 2026)

Die Beta ist seit dem 25.10.2026 nicht mehr erreichbar; bis zum Release lässt
sich auf Forever nichts prüfen. Getestet wird in der Zwischenzeit nur auf
Midnight (`_retail_`). Gemeinsame Korrekturen gehen weiter auf `master` und von
dort nach `midnight` — nur eben ungeprüft, was Forever angeht.

Diese Liste ist zum Abarbeiten am ersten Spieltag nach dem Release gedacht.

**Sie wächst weiter.** Jede Änderung, die bis zum 4.11. entsteht und nur auf
Midnight geprüft werden konnte, wird hier als Punkt eingetragen — mit dem, was
man sieht, wenn es klappt, und dem, was es bedeutet, wenn nicht. Neue Einträge
kommen unter „Nach dem 25.10. dazugekommen" ans Ende.

## 1. Zuerst: Was ist überhaupt noch wie vorher?

Der Release bringt einen neuen Build und womöglich eine neue Interface-Version.
Alles, was diese Woche gemessen wurde, galt für Build 1.60.1.70338 /
Interface 16001.

- `/cell ziel` auf ein Ziel draußen und eines in einer Instanz. Vergleichen,
  welche Werte dort **GEHEIM** sind — vor allem `UnitReaction`,
  `UnitSelectionType`, `UnitClass`, `UnitGUID`, `UnitIsUnit`.
- Weicht das von der Beta ab, sind die Vorgaben in `F.KlarerBool`-Aufrufen neu
  zu bewerten: Sie wurden danach gewählt, was in der Beta lesbar war.
- Eine Instanz spielen, danach ausloggen und `!BugGrabber.lua` ansehen. Die
  gelaufene Version steht in `Cell.lua` unter `["revise"]`.

## 2. Fähigkeitenbalken (f1.36.0)

Der Balken wird seither vom Client selbst gefüllt, wenn er es kann.

- **Gibt es `SetTimerDuration` auf Forever?** Läuft der Balken flüssig, ja.
  Springt er in sichtbaren Stufen, greift der alte Weg — das ist kein Fehler,
  nur eine andere Stufe.
- **Richtung bei Kanalzaubern.** Das Dauer-Objekt trägt seine Richtung selbst,
  deshalb setzt der Engine-Weg kein eigenes `SetReverseFill`. Läuft ein
  Kanalzauber (z. B. Arkane Geschosse) **vorwärts** statt rückwärts, fehlt
  genau diese Zeile in `Indicators/Faehigkeitenbalken.lua`, Funktion `Starten`.
- **Ereignisse.** Startet der Balken bei fremden Zielen sofort oder erst nach
  bis zu einer Sekunde? Spät heißt: `UNIT_SPELLCAST_*` trägt dort nicht, der
  Wächter hat ihn aufgenommen.

## 3. Einzeltasten-Assistent (f1.37.0, entfernt in f1.48.0)

**Erledigt.** Der Assistent ist seit f1.48.0 ganz entfernt, und
`C_ActionBar.FindAssistedCombatActionButtons` steht entgegen der
Annahme sehr wohl im Forever-Quellcode
(`ActionBarFrameDocumentation.lua`). Zu prüfen bleibt nur, dass der
Eintrag nirgends mehr auftaucht und gespeicherte Belegungen beim Laden
ausgeräumt werden.

Ursprüngliche Annahme (hinfällig): Der Assistent dürfte auf Forever
nicht existieren.

- Klick-Zuweisung öffnen, Liste der allgemeinen Aktionen ansehen: Der Eintrag
  **Einzeltasten-Assistent** soll dort **fehlen**. Steht er da, meldet
  `C_ActionBar.FindAssistedCombatActionButtons` eine Funktion, die es nicht
  geben sollte — dann prüfen, ob eine Bindung darauf wirklich etwas auslöst.

## 4. Gesinnungsfarbe (f1.37.4)

Auf Midnight bestätigt: Ein neutrales Ziel wird rot, sobald es gegen uns
kämpft.

- Ein neutrales Wildtier draußen angreifen. Wird der Rahmen rot?
- Falls nicht: `/cell ziel` zeigt `UnitThreatSituation` sowie beide
  `UnitAffectingCombat`-Werte. Ist die Bedrohungslage `nil` **und** einer der
  Kampfzustände `false`, greift keine der beiden Stufen — dann brauchen wir
  für Forever eine dritte Quelle.

## 5. Kreaturenart (f1.31.7)

Seit Langem offen: Die geheime Art wird durchgereicht statt gelesen.

- In einer Instanz prüfen, ob der Indikator **Stufe & Art** etwas anzeigt und
  ob es stimmt. In der Beta war `UnitCreatureType` dort geheim.

## 6. Begleiter (f1.35.0 / f1.36.1)

- Mit Begleitern am Gruppenrahmen spielen: Überlappen Begleiterknöpfe und
  Mitglieder-Zielrahmen? Der feste Platz aus f1.36.1 ist für die Zielrahmen
  eingerechnet, nicht für die Begleiter.
- Wandert der große Zielrahmen noch, wenn Gruppenmitglieder ihr Ziel wechseln?
  `/cell ziel` nennt den gemessenen Gruppenblock.

## 7. Auren (f1.38.0)

Die Suche läuft jetzt über `C_UnitAuras` statt `AuraUtil.FindAura`.

- Seelenstein auf ein Gruppenmitglied legen (oder legen lassen): Erscheint das
  Statussymbol? In der Beta erschien es nie, weil der alte Weg intern kaputt
  war und der Fehler seit f1.34.6 abgefangen wurde.


## Nach dem 25.10. dazugekommen

Alles hier ist auf Midnight entstanden und dort geprüft; auf Forever ist es
ungetestet.

*(noch keine Einträge)*

### Zielseite im Layouts-Reiter (f1.39.1)

- Layouts, Seite Ziel: Stehen beide Kästchen („Ziele der Mitglieder",
  „Ziele der Begleiter") vollständig im Fenster? Endet die rechte
  Reglerspalte vor dem Rand?

### Allgemein und Aussehen (f1.39.2)

- Allgemein: Stehen alle sechs Blöcke in einer Flucht? Bleiben die Knöpfe
  „Eigene Spitznamen", „Nickname Blockliste" und „Haupt" innerhalb ihres
  Blocks?
- Aussehen: Steht „Freundlich" unter der Linie statt auf ihr? Hat
  „Krankheiten" Abstand zum Magie-Wähler? Steht „Blutung" vollständig im
  Block?

### Aussehen zweispaltig (f1.40.0)

- Aussehen öffnen: Ist das Fenster breiter als bei den anderen Reitern, und
  springt es beim Wechsel zu einem anderen Reiter wieder auf die alte Breite?
- Stehen die Vorschauen rechts neben dem Fenster noch richtig?
- Steht „Überschild Textur" vollständig in seinem Block?

### Raster in Allgemein und Aussehen (f1.40.1, f1.40.2)

- Allgemein: Gleiche Lücke zwischen allen Blöcken? Steht „Raid Manager
  ausblenden" frei, nicht auf der Kante? Liegt „Nickname Blockliste" im
  Block? Enden „Position" und „Tooltips" auf gleicher Höhe?
- Aussehen: Sind „Cell" und „Effekte" gleich hoch?

### Layout Setup wächst mit der Seite (f1.40.3)

- Layouts öffnen und alle fünf Seiten durchklicken: Hat die Karte „Layout
  Setup" auf jeder Seite denselben Rand unter dem letzten Regler?
- Begleiter: Stehen „Power Größe", „Abstand X" und „Abstand Y" vollständig
  **innerhalb** der Karte? (Vorher hingen sie 16 Punkte heraus.)
- Ziel: Ist die Karte sichtbar kürzer als auf der Begleiterseite, ohne dass
  etwas abgeschnitten wird?
- Rücken „Leisten Ausrichtung" und „Verschiedenes" beim Seitenwechsel
  **nicht** mit, sondern bleiben stehen?
- Hat der Abstand über und unter „Layout Setup" (auf der Begleiterseite)
  dieselbe Größe?

### Gleiche Abstände im Reiter (f1.40.4)

- Layouts, Indikatoren, Klick-Zuweisung öffnen: Hat die Zeile „Bearbeiten:"
  sichtbar Luft zum ersten Block, etwa so viel wie zwischen zwei Blöcken?
- Layouts, alle fünf Seiten durchklicken: Ist der Abstand über „Layout
  Setup" genauso groß wie der darunter? Rücken „Leisten Ausrichtung" und
  „Verschiedenes" mit, und wird das Fenster auf kurzen Seiten kürzer?
- Springt das Fenster beim Seitenwechsel sauber, ohne Flackern oder
  verrutschte Bildlaufleiste?
- Ist die Tipp-Zeile unten im Layouts-Reiter verschwunden?
- Klick-Zuweisung: Steht „Aktuelles Profil" jetzt in einer Flucht mit
  „Profile" darüber, mit gleichem Rand links und rechts?

### Ersetzte Zauber (f1.41.0)

- Klickzauber öffnen: Passt bei jeder Zeile das Symbol zum Namen? (Vorher
  zeigte ein ersetzter Zauber das Symbol seines Ersatzes.)
- Hat Forever überhaupt Zauber-Ersetzungen? Wenn ja: Steht in der
  Belegungs- und in der Auswahlliste der graue Pfeil „→ <Ersatz>" dahinter?
  Wenn nein: Bleibt alles so wie bisher, ohne Pfeil und ohne Fehler?
- Indikatoren: Werden Defensive, Externe und Massenkontrolle auf Forever
  weiter über alle Rang-Kennungen erkannt? (Die Tabelle gilt dort
  unverändert -- `Cell.hasSpellRanks` muss auf Forever wahr sein.)

### Klickzauber-Liste und Ersetzungen (f1.42.0)

- Klickzauber, Zauber auswählen: Steht in der Liste ein Zauber, den dein
  Talentaufbau ersetzt? Dann ist etwas durchgerutscht -- es sollte der
  Ersatz dastehen, und zwar nur einmal.
- Hat Forever überhaupt Ersetzungen? Wenn nicht, muss die Liste unverändert
  aussehen wie vor f1.42.0 (gleiche Zauber, gleiche Reihenfolge).
- Priester auf Forever: Machtwort: Schild steht jetzt unter Diszi. Auf einem
  Forever-Priester ohne Spezialisierungen greift der Zusammenführungs-Zweig
  in `GetClickCastingSpellList` -- taucht Machtwort: Schild dort weiterhin
  auf?

### Buff-Tracker (f1.43.0)

- Werkzeuge öffnen: Steht neben dem Größenfeld eine Reihe Buff-Symbole? Lässt
  sich ein Buff anklicken, wird er blass, und verschwindet er daraufhin aus
  der Tracker-Leiste?
- Nach einem Neustart: sind die Haken noch so, wie du sie gesetzt hast?
- Forever: Die Buff-Tabelle und die Zuordnung nach Klasse sind dort
  unverändert (`Cell.hasSpellRanks`). Verhält sich der Tracker wie vor
  f1.43.0 -- dieselben Buffs, dieselben Symbole?

### Satzwechsel zwischen den Reitern (f1.43.1)

- Fenster öffnen, **ohne** den Indikatoren-Reiter anzusehen: in der
  Klick-Zuweisung (oder in den Layouts) auf Ziel umstellen. Kommt ein
  Lua-Fehler? (Vorher kam einer.)
- Danach den Indikatoren-Reiter öffnen: Steht er auf Ziel, zeigt die
  Vorschau den Zielrahmen, und ist der erste Listeneintrag gewählt?
- Beim Umschalten im offenen Indikatoren-Reiter muss alles bleiben wie
  bisher -- sofortiger Wechsel, kein Verzug.

### Hinweiszeile in der Klick-Zuweisung (f1.43.2)

- Klick-Zuweisung, auf Ziel umschalten: Steht der graue Satz („Der
  Zielrahmen kennt keine Profile …") **unter** den beiden ausgegrauten
  Blöcken, in einer Zeile für sich, und überdeckt er nichts?
- Mehrfach zwischen Gruppe und Ziel hin und her: bleibt die Zeile sauber,
  und rückt sonst nichts?
- Gruppensatz: ist die Zeile weg und die Lücke einfach leer?

### Zielsatz ohne Profile-Blöcke (f1.44.0)

- Klick-Zuweisung, auf Ziel umschalten: Sind „Profile", „Immer anvisieren"
  und „Smarte Wiederbelebung" verschwunden, beginnt die Belegungsliste
  direkt unter „Bearbeiten:", und wird das Fenster kürzer?
- Zurück auf Gruppe: sind alle drei wieder da und das Fenster wieder hoch?
- Mehrfach hin und her: bleibt es sauber, ohne Flackern oder verrutschte
  Bildlaufleiste?
- Fenster schließen, während Ziel gewählt ist, und neu öffnen: steht der
  Reiter gleich in der kurzen Fassung da?

### Zielrahmen der Mitglieder nach Umsortieren (f1.44.1)

- Gruppe sortieren lassen (Rolle/Name umstellen) oder die eigene Position
  ändern: Hängt danach jeder kleine Zielrahmen am richtigen Mitglied?
- Prüfen lässt es sich ohne Hinsehen:
  `/run for i=1,5 do local b=_G["CellPartyFrameHeaderUnitButton"..i] local z=b and _G[b:GetName().."Target"] print(i, b and b.states and b.states.unit, z and z:GetAttribute("unit") or "-") end`
  Jede Zeile muss ein Paar ergeben (`party2`/`party2target`), beim eigenen
  Knopf `player`/`target`.
- Dauert die Berichtigung spürbar lange? Sie läuft im Takt, also höchstens
  eine Viertelsekunde — springt dabei etwas sichtbar?

### Zielrahmen am eigenen Rahmen (f1.45.0)

- Layouts → Ziel → „Seite an der Gruppe" auf **Am eigenen Rahmen** stellen:
  Steht der Zielrahmen danach neben der eigenen Zeile?
- Sortierung ändern, sodass die eigene Zeile an eine andere Stelle rutscht:
  Wandert er mit? (Höchstens eine Viertelsekunde Verzug.)
- Seite der Mitglieder-Zielrahmen umstellen (links/oben/unten): Folgt der
  große Rahmen auf dieselbe Seite?
- Im Kampf die Gruppe verändern: Bleibt die Meldung „geschützte Funktion"
  aus, und sitzt er nach dem Kampf richtig?
- Die vier alten Seiten müssen sich verhalten wie vorher.

### Snippet-Weiche misst statt zu fragen (f1.49.0)

Bis f1.48.2 hängte alles an `loadstring_untainted ~= nil`. Jetzt führt
`F.SnippetsMoeglich()` ein Snippet aus und liest ein gesetztes Attribut
zurück.

**Nachgelesen im Forever-Quellcode (31.10.2026)** -- Blizzards eigener
Interface-Code liegt je Client auf GitHub gespiegelt
(`Ketho/wow-ui-source-forever`, Build 1.60.1). Dort steht:

      RestrictedExecution.lua:22   local loadstring_untainted = loadstring_untainted;
      RestrictedExecution.lua:79   local def, err = loadstring_untainted(...)
      EnvironmentCleanup.lua:279   loadstring_untainted = nil;

Blizzard bindet die Funktion also **lokal** und entfernt sie danach aus
der Addon-Umgebung. Dass sie als globale fehlt, ist Absicht und gilt für
**jeden** Client -- es sagt nichts darüber, ob Snippets laufen. Der alte
Merker war nie ein Beleg, auch nicht auf Forever.

Damit ist die Erwartung umgekehrt: **Wahrscheinlich kommt auch auf
Forever `gewirkt: ja` heraus.** Die Spur zu Bartender4 #303 betraf dann
einen anderen Fehler oder einen früheren Build.

- `/cell klick` ganz oben lesen: `Snippet uebersetzt`, `Snippet gewirkt`,
  `Tastenbindung im Snippet`.
- Steht dort dreimal `ja`, sind Mausrad, Tastatur und Klick-Wirken per
  Mouseover auch auf Forever nutzbar -- dann sind die Begründungen in
  `ClickCastings.lua`, `NPCFrame.lua`, `PartyFrame.lua` und
  `SpotlightFrame.lua` zu berichtigen (der Code selbst nicht: die Weiche
  misst bereits).
- Steht `gewirkt: nein`, bleibt alles wie es ist -- dann ist der Grund
  ein anderer als die fehlende Globale, und er gehört gesucht.
- Klick-Zuweisung öffnen: Sind Mausrad- und Tastatureinträge ausgegraut und
  mit `*` markiert? Das ist der sichtbare Teil derselben Entscheidung.

### Native Aurenanzeige in beiden Ladedateien (f1.51.0)

`RaidFrames\AuraNative.lua` stand bis dahin nur in `Cell_Camelot.toc`. Jetzt
laden sie beide, und `A.Moeglich()` fragt nicht mehr nach dem Client,
sondern probiert `CustomAuraContainerTemplate`. Auf Forever war das bisher
der einzige Weg, im Kampf überhaupt Auren zu zeigen -- hier darf sich also
**nichts** verschlechtern.

- `/cell auren` in der Gruppe: Container für `debuffs`, `dispels`, die
  Cooldown-Reihen und die eigenen Indikatoren müssen dastehen, mit Einheit
  und Kennungszahl.
- Im Kampf: Wandern Auren mit? Notfalls `/cell nativ aus` -- dann zeichnet
  Cells eigene Anzeige wieder.
- Zeigt `/cell auren` ALTLAST-Zeilen, hängen dort Belegungen aus einem
  anderen Satz.

### Ersetzte Zauber in den Einschlusslisten (f1.46.0 / f1.50.0)

Auf Forever hat jeder Rang eine eigene Kennung, und Ersetzungen gibt es
dort womöglich gar nicht.

- `F.ErsetzenderZauber(17)` sollte auf Forever `nil` liefern
  (`C_Spell.GetOverrideSpell` fehlt oder meldet nichts). Dann ändert sich
  an den Listen nichts -- das ist der Sollzustand.
- `/cell auren 17`: Die Kennungszahl eines eigenen Indikators muss gleich
  der Zahl der eingetragenen Zauber sein, nicht größer.

### Knopf „Klassenbuffs“ an der Zauberliste (f1.52.0)

`F.KlassenbuffIds()` liest die Tabelle des Buff-Trackers, die je Client
gesetzt wird. Auf Forever stehen dort die Classic-Buffs.

- Indikator anlegen, Knopf drücken: Kommen die Kennungen **dieses** Clients
  hinein (nicht 21562/1459/6673 aus Retail)?
- Zweimal drücken darf nichts doppeln.

### Indikator „Zauber bereit“ (f1.53.0)

Der Typ hängt an zwei Dingen, die auf Forever beide fehlen können:
`C_Spell.GetSpellCooldownDuration` und `SetAlphaFromBoolean`. Beides wird
zur Laufzeit geprüft -- fehlt eines, bleibt der Rahmen aus, statt falsch zu
leuchten.

- Indikator vom Typ **Zauber bereit** anlegen, Kennung eines Zaubers mit
  spürbarer Abklingzeit eintragen. Leuchtet der Rahmen, wenn der Zauber
  bereit ist, und geht er beim Wirken aus?
- Bleibt er dauerhaft aus, fehlt eine der beiden APIs. Prüfen mit:
  `/run local d=C_Spell.GetSpellCooldownDuration and C_Spell.GetSpellCooldownDuration(585) print(d, d and d.IsZero ~= nil, CellParent.SetAlphaFromBoolean ~= nil)`
- Auf Forever dürfte die Abklingzeit **nicht** geheim sein. Dann greift der
  Rückfall auf `SetAlpha` -- der Rahmen muss sich trotzdem gleich verhalten.
- Zauberränge beachten: Dort hat jeder Rang eine eigene Kennung. Ein
  Indikator auf Rang 1 sagt nichts über Rang 5.

### Runde Ecken an Rahmen-Indikatoren (f1.54.0)

Die Rundung hängt an `SetTextureSliceMargins`/`SetTextureSliceMode` auf
**Maskentexturen** und an mehreren Masken gleichzeitig auf einer Fläche.
Beides nutzt `RaidFrames/Rundung.lua` für die Knöpfe schon seit Langem, aber
nachgemessen ist es auf Midnight.

- **Aussehen > Effekte > Abgerundete Ecken** an, einen Rahmen-Indikator
  anlegen (Auren-Rahmen genügt). Folgt die Rundung des Rahmens der des
  Knopfes, und bleibt die schwarze Innenkante erhalten?
- Eckradius-Regler verschieben und Rahmenstärke ändern: zieht der Rahmen
  mit, ohne Neuladen?
- Schalter aus: wird der Rahmen wieder genau eckig wie zuvor -- keine
  halbdurchsichtigen Ecken, keine verschwundene Innenkante?
- Bleiben die Ecken eckig, obwohl die Knöpfe rund sind, hat die Fläche die
  zweite Maske nicht angenommen. Prüfen mit:
  `/run local t=UIParent:CreateTexture() local a,b=UIParent:CreateMaskTexture(),UIParent:CreateMaskTexture() t:AddMaskTexture(a) t:AddMaskTexture(b) print(pcall(a.SetTextureSliceMargins,a,4,4,4,4))`

### Haken „Allein ausblenden“ (f1.55.0)

Der Haken hängt an `Cell.vars.groupType` und am Callback
`GroupTypeChanged` -- beides Cells eigene Mechanik, auf Forever aber nicht
nachgemessen.

- Bei einem eigenen Indikator **Allein ausblenden** setzen, allein sein: ist
  er aus? Dann in eine Gruppe eintreten, ohne neu zu laden: kommt er von
  selbst wieder?
- Gruppe verlassen: verschwindet er wieder, auch wenn er gerade sichtbar war?
  Bleibt ein Rahmen stehen, hat `I.SoloNeuBewerten` nicht gegriffen.
- Prüfen, was der Client meldet:
  `/run print(Cell.vars.groupType, IsInGroup(), IsInRaid())`
- Gilt auch für den Typ **Zauber bereit** (eigener Takt) und für die nativen
  Aurencontainer -- beide hingen zuerst daran vorbei (f1.55.1).

### Kopfleiste (f1.56.0)

Ein neuer eingebauter Indikator erhöht `builtIns` von 33 auf 34. Gespeicherte
Layouts bekommen den Eintrag über `Revise.lua` nachgereicht -- das läuft nur,
wenn `CellDB["revise"]` von der Addon-Version abweicht, und ist auf Forever
mit einem gewachsenen Profil nicht nachgemessen.

- Erscheint **Kopfleiste** in der Indikatorliste, in beiden Sätzen, ohne dass
  ein Layout neu angelegt werden musste?
- Einschalten: liegt die Fläche in voller Breite des Rahmens, und liegen
  Name und „Stufe und Art“ darauf (ihre Ebene ist höher)?
- Rahmenbreite im Layout ändern: zieht die Leiste mit?
- Fehlt sie in der Liste, hat die Nachrüstung nicht gegriffen. Prüfen mit:
  `/run print(#Cell.vars.currentLayoutTable.indicators, Cell.defaults.builtIns, CellDB.revise, Cell.version)`

### Reichweite und das Zusatzmodul (f1.57.0)

`F.IsInRange` liefert jetzt immer einen klaren Wahrheitswert; die Vorgabe
für unklare Fälle ist „in Reichweite“. Auf Forever sind die Werte
voraussichtlich lesbar, der Mantel fällt dort also nie ein -- geprüft ist
das nicht.

- Mit einem Gruppenmitglied außer Reichweite laufen: wird der Rahmen noch
  ausgeblendet (Aussehen > Deckkraft außer Reichweite)?
- Bleiben Rahmen dauerhaft hell, obwohl jemand weit weg ist, fällt der
  Mantel zu oft auf „in Reichweite“ zurück. Prüfen mit:
  `/run local r = Cell.funcs.IsInRange("party1") print(type(r), r)`
  -- `boolean` muss stehen, nicht `nil` und nichts anderes.
- Das Zusatzmodul Cell_UnitFrames gibt es für Forever nicht; die beiden
  angebotenen Namen stören dort niemanden, sie werden nur nicht gelesen.

### Einheitenrahmen (f1.58.0)

Drei neue Rahmen auf feste Einheiten, ein dritter Indikatorensatz und eine
neue Layout-Struktur (`unitFrames`, `unitIndicators`) -- alles nur auf
Midnight gesehen.

- `/cell einheiten player` einschalten: erscheint der Rahmen, zeigt er
  Leben, Namen und die Indikatoren des dritten Satzes?
- `/cell einheiten frei`: lässt er sich ziehen, und steht er nach
  `/reload` noch an derselben Stelle?
- **Fokus**: Forever kennt ihn nicht. `/cell einheiten` darf ihn gar nicht
  erst auflisten. Tut es das doch, ist die Prüfung zu großzügig:
  `/run print(C_EventUtils and C_EventUtils.IsEventValid("PLAYER_FOCUS_CHANGED"))`
- Gespeicherte Layouts bekommen die neuen Abschnitte über `Revise.lua`
  nachgereicht -- prüfen, ob das auch bei einem gewachsenen Profil greift.

### Oberfläche der Einheitenrahmen (f1.59.0)

Zwei neue Knöpfe in den Satzleisten und eine neue Seite im Layouts-Reiter --
auf Forever ungeprüft.

- **Layouts > Einheiten**: erscheint die Seite, und stehen keine Regler der
  Gruppenseite mehr darauf?
- Rahmen umschalten, Breite und Höhe ziehen: wirkt es sofort am Rahmen?
- **Indikatoren > Einheiten**: lässt sich der dritte Satz wählen, und
  erscheint das Eingestellte an den Rahmen statt an der Gruppe?
- Auf Forever fehlt der Fokus: das Auswahlfeld darf ihn nicht anbieten.

### Rahmen-Einstellungen der Einheitenrahmen (f1.60.0)

Vier neue Einstellungen je Rahmen, nur auf Midnight gesehen.

- **Sichtbarkeit**: `[petbattle] hide;show` eintragen und ein Haustierduell
  beginnen -- verschwindet der Rahmen? Leert man das Feld, muss er wieder
  der Einheitenwache folgen.
- **Leisten Ausrichtung** auf senkrecht: dreht sich der Balken nur an
  diesem Rahmen?
- **Textur**: Haken setzen und eine andere wählen -- ändert sich nur dieser
  Rahmen, nicht die Gruppe?
- **Klick-Zaubern** abwählen: bleibt ein Klick auf den Rahmen wirkungslos,
  ohne dass die Gruppenrahmen etwas verlieren?

### Standardrahmen ersetzen (f1.61.0)

Auf Forever ungeprüft: das Ausblenden greift in geschützte Rahmen ein.

- **Layouts > Einheiten**, Rahmen *Ziel* aktivieren: steht ein freier
  Zielrahmen da, und zeigt er die Indikatoren des Einheitensatzes (nicht
  die des Zielsatzes)?
- Haken **Standardrahmen ausblenden** gesetzt lassen: verschwinden
  Blizzards Spieler-, Ziel-, Ziel-des-Ziels- und Fokusrahmen?
- Haken abwählen: kommen sie zurück, ohne Neuladen?
- Im Kampf den Haken umlegen: bleibt alles stehen, und greift es direkt
  nach Kampfende?
- Nach Kampfbeginn in `!BugGrabber` nachsehen: kommt ein
  `ADDON_ACTION_BLOCKED` aus `SecureAuraHeader_Update`? Dann ist das
  Ausblenden doch zu nah an den Aurenköpfen.
- Fokus setzen und wechseln, während der Fokusrahmen steht: ändert sich
  der Inhalt mit, oder bleibt der alte stehen?

### Verschieben der Einheitenrahmen (f1.61.1)

- **Layouts > Einheiten**, Knopf *Verschieben*: lassen sich alle vier
  Rahmen mit der linken Maustaste ziehen, auch die eingeschalteten (über
  denen der Unit-Knopf liegt)?
- Nach *Fertig* und einem Neuladen: stehen sie noch dort?
- Im Kampf *Verschieben* drücken: bleibt die Beschriftung stehen und
  passiert nichts?

### Porträt (f1.62.0)

- **Indikatoren > Einheiten > Porträt** einschalten, Spielerrahmen an:
  erscheint das Gesicht links im Rahmen?
- Art auf *Klassensymbol* umstellen: kommt der runde Klassenkreis?
- Dasselbe am Zielrahmen mit einem NSC (hat keine Klasse): fällt es auf
  das Bild der Einheit zurück, statt leer zu bleiben?
- Im Kampf ein Ziel anvisieren, dessen Klasse geheim ist: bleibt das
  Bild stehen statt zu flackern?
- Ziel wechseln: wechselt das Bild mit?

### Begleiterrahmen (f1.63.0)

- **Layouts > Einheiten**, Rahmen *Begleiter* aktivieren: erscheint er,
  sobald ein Begleiter da ist, und verschwindet er beim Entlassen?
- Haken **Standardrahmen ausblenden**: ist Blizzards Begleiterrahmen
  weg?
- Neuen Begleiter rufen: zeigt der Rahmen den neuen, nicht den alten?
- In einer Gruppe: bleibt der Begleiterblock (Layouts > Begleiter)
  davon unberührt?

## Was der Forever-Quellcode schon beantwortet

Blizzards Interface-Code liegt je Client auf GitHub gespiegelt; für
Forever unter `Ketho/wow-ui-source-forever` (Build 1.60.1). Damit lassen
sich API-Fragen **vor** dem Release klären -- nicht, ob etwas *wirkt*,
aber ob es überhaupt existiert.

Nachgesehen am 31.10.2026, alles **vorhanden**:

| Gesucht | Gefunden in |
|---|---|
| `C_Spell.GetSpellCooldownDuration` | `SpellDocumentation.lua` |
| `C_Spell.GetOverrideSpell` | `SpellDocumentation.lua` |
| `C_UnitAuras.GetUnitAuraBySpellID` | `UnitAuraDocumentation.lua` |
| `C_UnitAuras.GetAuraApplicationDisplayCount` | `UnitAuraDocumentation.lua` |
| `C_Secrets.ShouldAurasBeSecret` | `SecretPredicateAPIDocumentation.lua` |
| `issecretvalue` | `FrameScriptDocumentation.lua` |
| `SetAlphaFromBoolean` / `SetVertexColorFromBoolean` | `SimpleRegionAPIDocumentation.lua` |
| `CustomAuraContainerTemplate`, `AddAuraGroup` | `Blizzard_AuraContainer/` |

Forever läuft also auf derselben Engine mit denselben Geheimwerten und
demselben Aurencontainer. Was auf Midnight gemessen wurde, ist dort
**plausibel**, aber weiterhin ungeprüft -- vorhanden heißt nicht
funktionsfähig. Die Punkte oben bleiben abzuarbeiten.
