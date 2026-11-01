-- Erzeugt von ForeverChangelog_erzeugen.py aus CHANGELOG-Forever.md --
-- nicht von Hand bearbeiten.
local _, Cell = ...

Cell.FOREVER_CHANGELOG = [[
        <h1>Cell auf Forever</h1>
        <p>Grundlage: Cell r277-beta von enderneko. Forever = Classic-Plus auf der Midnight-Engine (12.x), Client-Build 1.60.1.70338, Interface 16001, WOW_PROJECT_CAMELOT.</p>
        <p><a href="recent">Änderungen des Original-Cell anzeigen</a></p>
        <br/>
        <h1>f1.63.0</h1>
        <p>### Begleiter als fünfter Einheitenrahmen</p>
        <p>Damit ist der Bereich der Einheitenrahmen beisammen: Spieler, Ziel, Ziel des Ziels, Begleiter und Fokus. Was es bisher gab, war etwas anderes -- der Begleiter klebte allein stehend neben dem Spielerknopf des Solo-Rahmens und steckte in Gruppe und Schlachtzug im Begleiterblock. Ein frei platzierbarer Rahmen mit eigenen Indikatoren war das nicht.</p>
        <p>Er ist ein Eintrag mehr in derselben Liste, mit allem, was die anderen vier haben: Größe, freie Position, Klick-Zaubern, Sichtbarkeitsregel, Ausrichtung, Textur und dem Haken Standardrahmen ausblenden, der jetzt auch Blizzards PetFrame kennt.</p>
        <p>Ein eigenes Ereignis braucht er nicht: die Einheitenwache blendet ihn aus, sobald es keinen Begleiter gibt, und beim Rufen wieder ein -- der Rahmen baut beim Zeigen ohnehin neu auf. Das Merkmal zielWechsel trägt er bewusst nicht; sonst würde er bei jedem Zielwechsel sinnlos neu aufbauen.</p>
        <p>### Was damit abgedeckt ist</p>
        <p>Das Zusatzmodul kennt sechs Einheiten. Fünf davon sind jetzt hier eingebaut, die sechste (boss) deckt der NSC-Rahmen ab. Bei den Widgets fehlen noch vier Bausteine (Klassenressourcenleiste, eigene Textmarken, Kampftext, zweite Ressourcenleiste), zwei Verhaltensteile (Fader, Totems) und zwölf Statussymbole.</p>
        <p>### Trockenlauf</p>
        <p>einheitenrahmen_dry.lua prüft den Begleiter in der Rahmenliste und in den Vorgaben, dass er kein zielWechsel trägt, und dass alle fünf Standardrahmen von Blizzard in der Zuordnung stehen.</p>
        <p>Vier Gegenproben schlagen fehl: Begleiter nicht in der Rahmenliste, Begleiter mit zielWechsel, PetFrame nicht zugeordnet, Vorgabe fehlt.</p>
        <br/>
        <h1>f1.62.0</h1>
        <p>### Porträt: der Kopf der Einheit im Rahmen</p>
        <p>Der 35. eingebaute Indikator. Er zeigt das Bild der Einheit -- den Kopf, den Blizzards Standardrahmen oben links trägt.</p>
        <p>Als Indikator, nicht als Baustein eines einzelnen Rahmens: so ist er in jedem der drei Sätze getrennt einstellbar (am Spielerrahmen an, in der Gruppe aus) und nimmt Lage, Größe und Ebene aus der gewohnten Oberfläche. Das ist derselbe Weg wie bei der Kopfleiste und spart eine zweite Einstellwelt.</p>
        <p>Zwei Arten, wie im Zusatzmodul:</p>
        <p>• Bild der Einheit (SetPortraitTexture) -- das Gesicht. Gibt es den Aufruf auf dem Client nicht oder wirft er bei einer unbekannten Einheit, bleibt die Rückfalltextur stehen, die vorher gesetzt wird.</p>
        <p>• Klassensymbol -- der runde Klassenkreis. Die Klassenmarke kann im Kampf ein Geheimwert sein; der Knopf führt in states.class nur mit, was lesbar war. Fehlt sie, fällt das Porträt auf das Einheitenbild zurück, statt leer zu bleiben.</p>
        <p>Es ist eine Textur, kein 3D-Modell. Ein PlayerModel wäre ein eigener Rahmentyp mit eigenem Takt; für einen Kopf im Rahmen reicht die Textur und kostet nichts.</p>
        <p>UNIT_PORTRAIT_UPDATE war längst angemeldet (Cell nutzte es bisher nur für weit entfernte Begleiter) -- jetzt frischt es auch das Bild auf. Ein- und Ausschalten wirkt sofort, wie bei der Kopfleiste, weil der Indikator an keinem eigenen Takt hängt.</p>
        <p>### Zu finden unter</p>
        <p>Indikatoren, Satz Gruppe / Ziel / Einheiten, Eintrag Porträt. Einstellbar: Art, Größe (quadratisch), Lage und Ebene.</p>
        <p>### Trockenlauf</p>
        <p>Neu: portrait_dry.lua (46 Durchläufe insgesamt). Er prüft die Einbindung -- Zähler builtIns, Index, Vorgabeeintrag, die drei Einstellungslisten, der Wähler für die Art, die fünf Stellen in UnitButton.lua -- und das Verhalten an Attrappen: aus heißt versteckt, keine Einheit heißt versteckt, das Bild folgt der angezeigten Einheit, das Klassensymbol kommt nur mit lesbarer Marke und fällt sonst zurück, die Vorschau nimmt den Spieler.</p>
        <p>Sechs Gegenproben schlagen fehl: Aktiv-Prüfung entfernt, Rückfall ohne Klassenmarke entfernt, Vorschau ohne Spieler, Ereignis ungenutzt, builtIns nicht hochgezählt, Art beim Auslegen nicht übernommen.</p>
        <p>kopfleiste_dry.lua prüfte bisher builtIns == 34. Die feste Zahl war die eigentliche Aussage nicht -- sie lautet: die Kopfleiste ist die 34, und Zähler, höchster Index und Anzahl passen zusammen. Genau das prüft er jetzt, und er bleibt beim nächsten neuen Indikator stehen.</p>
        <br/>
        <h1>f1.61.1</h1>
        <p>### Verschieben der Einheitenrahmen</p>
        <p>Der Knopf Verschieben tat nichts. Zwei Gründe, beide inzwischen im Fork schon einmal dagewesen:</p>
        <p>1. Cell.StylizeFrame ruft SetBackdrop, und das gibt es nur auf einem Rahmen mit BackdropTemplate. Der Halter war mit "SecureFrameTemplate" allein angelegt -- der Aufruf warf, und der Verschiebemodus brach gleich im ersten Rahmen ab. Jetzt "SecureFrameTemplate,BackdropTemplate". 2. Der Unit-Knopf füllt den Halter vollständig aus und nimmt die Maus entgegen. RegisterForDrag auf dem Halter erreichte den Zeiger also nie. Jetzt liegt im Verschiebemodus ein eigener Ziehgriff darüber -- derselbe Kniff wie der unsichtbare Knopf über dem Anker des Begleiterblocks (RaidFrames/Groups/PetFrame.lua).</p>
        <p>Dazu die Rückfallebene aus RaidFrames/MainFrame.lua: StartMoving ist eine geschützte Methode. Wird sie abgelehnt, bewegt sich nichts und es gibt keinen Lua-Fehler -- der Rahmen klebt einfach fest. Darum pcall, und wenn es nicht greift, hängt sich der Halter über OnUpdate selbst an den Cursor. Gespeichert wird in beiden Fällen über P.SavePosition.</p>
        <p>Im Kampf wird der Modus nicht mehr umgestellt; Verschieben gibt dann den bisherigen Zustand zurück, damit die Beschriftung des Knopfes nicht auseinanderläuft.</p>
        <p>### Trockenlauf</p>
        <p>Abschnitt 10 in einheitenrahmen_dry.lua fährt den Verschiebemodus an Attrappen: Griff angelegt, sichtbar, auf der linken Maustaste und über dem Unit-Knopf; Ziehen ruft StartMoving, Loslassen speichert; wird StartMoving abgelehnt, greift der Rückfall und speichert ebenfalls; Abschalten räumt Griff, Skripte und Hintergrund ab; im Kampf geschieht nichts.</p>
        <p>Fünf Gegenproben schlagen fehl: ohne BackdropTemplate, Griff unter dem Knopf, Rückfall entfernt, Kampfsperre entfernt, Position nicht gespeichert.</p>
        <br/>
        <h1>f1.61.0</h1>
        <p>### Die Standardrahmen ersetzen</p>
        <p>Bisher waren die Einheitenrahmen eine Zugabe neben dem, was Blizzard anzeigt. Jetzt sind sie das, wofür sie gedacht waren: der Ersatz für Spieler-, Ziel-, Ziel-des-Ziels- und Fokusrahmen.</p>
        <p>#### Das Ziel als vierter Rahmen</p>
        <p>RAHMEN in RaidFrames/Groups/Einheitenrahmen.lua kennt jetzt vier Einträge. Der neue heißt target und ist ein freier Rahmen wie die anderen drei -- eigene Position, eigene Größe, Indikatoren aus ["unitIndicators"].</p>
        <p>Er tritt neben den älteren Zielrahmen aus RaidFrames/Groups/TargetFrame.lua, der am Gruppenblock hängt und den Zielsatz der Indikatoren benutzt. Beide haben ihren eigenen Haken; wer den neuen nimmt, lässt den alten aus. Zusammengelegt wurden sie nicht: der alte versorgt auch die Zielrahmen der Gruppenmitglieder, und der hängt an einer anderen Ankerlogik.</p>
        <p>Wessen Inhalt sich beim Zielwechsel ändert, muss neu aufbauen. Das stand bisher an der Einheit (einheit == "targettarget"), jetzt an einem Merkmal des Eintrags (zielWechsel) -- Ziel und Ziel des Ziels tragen es. Dasselbe für den Fokus: fokusWechsel setzt updateOnFocusChanged, und UnitButton.lua meldet dafür PLAYER_FOCUS_CHANGED an -- aber nur, wenn C_EventUtils.IsEventValid das Ereignis auf diesem Client kennt. Vorher blieb ein stehender Fokusrahmen beim Wechsel auf dem alten Inhalt.</p>
        <p>#### Haken „Standardrahmen ausblenden“</p>
        <p>Je Rahmen, Vorgabe an, unter Layouts &gt; Einheiten. Er wirkt nur, solange der Cell-Rahmen wirklich steht: ist der Rahmen aus oder die Oberfläche versteckt, kommt der Blizzard-Rahmen zurück. Sonst stünde für die Einheit gar keiner mehr da.</p>
        <p>Das Ausblenden steht in HideBlizzard.lua neben dem, was Cell schon für Gruppe und Schlachtzug tut, und nimmt den Weg, den Cell_UnitFrames geht:</p>
        <p>• **kein frame:Hide()** -- ein Lua-Hide auf einem geschützten Rahmen verdirbt den Rahmenbaum, und die geschützten Aurenköpfe melden dann beim Kampfbeginn ADDON_ACTION_BLOCKED;</p>
        <p>• RegisterStateDriver(... "visibility", "hide") als sicherer Weg;</p>
        <p>• SetParent auf den versteckten Halter, damit es auch dann wirkt, wenn Blizzard den Rahmen selbst wieder zeigt, plus hooksecurefunc auf SetParent, damit er dort bleibt.</p>
        <p>Beides ist im Kampf verboten. Darum wird aufgeschoben und bei PLAYER_REGEN_ENABLED nachgeholt.</p>
        <p>Umkehrbar ist es, weil die Ereignisse des Rahmens angemeldet bleiben (kein UnregisterAllEvents): zum Zurückholen genügen der alte Elternrahmen und Show().</p>
        <p>### Trockenlauf</p>
        <p>einheitenrahmen_dry.lua ist um zwei Abschnitte gewachsen. 5c prüft die Rahmenliste und die beiden Merkmale samt Gegenstück in UnitButton.lua. 9 schneidet den neuen Abschnitt aus HideBlizzard.lua und fährt ihn an Attrappen: ausblenden hängt an den versteckten Halter und setzt den Zustandstreiber, zurückholen stellt den alten Elternrahmen wieder her, ein zweiter Durchgang hängt keinen zweiten Haken, im Kampf geschieht nichts und danach das Aufgeschobene. Dazu die Weiche im Rahmen selbst: Rahmen an und Haken an -&gt; aus, Haken ab, Rahmen aus oder Oberfläche versteckt -&gt; zurück.</p>
        <p>Acht Gegenproben schlagen fehl: Kampfaufschub entfernt, Hide() statt Zustandstreiber, Haken-Sperre weg, doppeltes Ausblenden merkt den falschen Elternrahmen, hideBlizzard in der Bedingung ignoriert, Ziel nicht in der Rahmenliste, Haken wird beim Seitenwechsel nicht geladen, Weiche gar nicht gerufen.</p>
        <br/>
        <h1>f1.60.0</h1>
        <p>### Rahmen-Einstellungen aus dem Zusatzmodul übernommen</p>
        <p>Das Modul Cell_UnitFrames kennt acht Einstellungen je Rahmen, die über Größe und Position hinausgehen. Vier davon sind jetzt da, und zwar an der Stelle, an der sie bei uns hingehören -- Layouts &gt; Einheiten:</p>
        <p>• Klick-Zaubern (Haken): Der Rahmen nimmt den Klickzauber-Satz der Gruppe. Das lief schon von selbst, seit die Rahmen in Cell.unitButtons stehen -- neu ist, dass man es abschalten kann und der Rahmen dann eine reine Anzeige ist.</p>
        <p>• Sichtbarkeit: eine Makro-Bedingung wie [petbattle] hide;show. Ist sie gesetzt, tritt ein state-visibility-Treiber an die Stelle der Einheitenwache. Davor steht immer [@&lt;einheit&gt;,noexists]hide -- sonst bliebe ein leerer Rahmen stehen, wenn es die Einheit gar nicht gibt. So macht es das Modul auch.</p>
        <p>• Leisten Ausrichtung je Rahmen: leer heißt „wie das Layout“, andernfalls gilt die eigene Wahl.</p>
        <p>• Textur je Rahmen (Haken plus Auswahl): ohne Haken gilt die aus Aussehen. Die Liste kommt aus LibSharedMedia, wie die Texturauswahl im Aussehen-Reiter.</p>
        <p>Vier weitere hat das Modul noch: Farbtyp für Lebensbalken und Verlust, eigene Texturen getrennt für Verlust und Ressource und die umgekehrte Füllrichtung. Die hängen an Cells Farb- und Balkenlogik, die bisher für alle Knöpfe gemeinsam gilt -- das wird ein eigener Schritt, kein Anhängsel.</p>
        <p>### Trockenlauf</p>
        <p>einheitenrahmen_dry.lua prüft die vier an Attrappen: die eigene Ausrichtung schlägt die des Layouts und eine leere fällt darauf zurück, die Textur nur mit Haken, eine gesetzte Sichtbarkeitsregel schaltet auf den Treiber um (mit vorangestelltem noexists) und eine leere zurück auf die Einheitenwache, und die Klickzauber-Verteilung liest den Haken.</p>
        <p>Vier Gegenproben schlagen fehl: noexists weggelassen, eigene Ausrichtung ignoriert, Regel gar nicht ausgewertet, Haken nicht gelesen.</p>
        <br/>
        <h1>f1.59.1</h1>
        <p>### Der Spielerrahmen erschien nicht</p>
        <p>Gemeldet mit Bild: Die Seite Layouts &gt; Einheiten war da, der Haken ließ sich setzen -- es kam kein Rahmen.</p>
        <p>Drei Dinge fehlten, und alle drei liegen in derselben Kette: wie ein Knopf versorgt wird.</p>
        <p>• Der Verteiler kannte den dritten Satz nicht. KonfigFuer(b) in UnitButton.lua entscheidet, aus welcher Liste ein Knopf seine Indikatoren nimmt -- er fragte nur istZielSatz. Die Einheitenrahmen bekamen damit die Gruppenliste. Jetzt kennt er satzName == "einheiten" und liest ["unitIndicators"].</p>
        <p>• **Die Rahmen standen nicht in Cell.unitButtons.** Ohne Eintrag dort erreicht F.IterateAllUnitButtons sie nicht -- und damit weder Aussehen noch Schrift noch Textur. Genau dieselbe Lehre stand schon im Kommentar bei den Zielrahmen der Mitglieder; ich habe sie beim Bauen übersehen.</p>
        <p>• Die Anmeldung kam zu früh. Die Rahmen entstehen beim Laden der Datei, lange vor dem ersten Layout. B.EinheitenKnopfAnmelden stellte den Knopf sofort in die Warteschlange, wo der Verteiler auf ein Layout zugriff, das es noch nicht gab. Die Anmeldung trägt jetzt nur ein; versorgt werden die Rahmen beim ersten UpdateLayout über B.EinheitenNeuAufbauen.</p>
        <p>Dazu ist KonfigFuer nil-sicher geworden: kein Layout, keine Liste.</p>
        <p>### Oberfläche</p>
        <p>Das Auswahlfeld saß zu hoch -- seine Beschriftung lief in die Überschrift der Karte. Und „Position zurücksetzen“ passte nicht auf den Knopf; die Beschriftung heißt jetzt „Zurücksetzen“.</p>
        <p>### Was der Trockenlauf nicht gesehen hat</p>
        <p>Er prüfte, dass die Rahmen angelegt werden -- nicht, dass sie versorgt werden. Fünf Prüfungen mehr, die genau diese Kette abdecken: der Verteiler kennt den dritten Satz und liest die richtige Liste, er fängt ein fehlendes Layout ab, Cell.unitButtons hat ein Fach, die Iteration geht es durch, die Rahmen tragen sich ein, die Anmeldung stellt nichts in die Warteschlange, und nach dem Layout wird neu aufgebaut.</p>
        <p>Vier Gegenproben schlagen fehl, darunter der gemeldete Fehler selbst.</p>
        <br/>
        <h1>f1.59.0</h1>
        <p>### Die Einheitenrahmen haben jetzt eine Oberfläche</p>
        <p>Der Slash-Befehl bleibt, gebraucht wird er nicht mehr.</p>
        <p>Layouts &gt; Einheiten (neuer Knopf in der Satzleiste): ein Auswahlfeld für den Rahmen -- Spieler, Ziel des Ziels, auf passenden Clients auch Fokus --, darunter Anzeigen, Breite, Höhe und Ressourcenhöhe, rechts daneben Verschieben und Position zurücksetzen. Der Verschiebemodus blendet alle Rahmen ein und lässt sie ziehen; beim Loslassen wird die Position im Layout gespeichert.</p>
        <p>Drei eigene Seiten (eine je Rahmen) wären in der Satzleiste zu breit geworden, darum das Auswahlfeld. Die Seite liest ihre Werte selbst: LoadPageDB steigt für sie aus, weil die Werte unter ["unitFrames"][&lt;rahmen&gt;] stehen und nicht wie bei den anderen Seiten direkt unter dem Seitennamen.</p>
        <p>Indikatoren &gt; Einheiten: der dritte Satz ist dort auswählbar. Damit stellst du ein, was die drei Rahmen zeigen -- unabhängig von Gruppe und Zielrahmen. Eigene Indikatoren bekommen in diesem Satz den Namensraum uindicatorN, damit sie den beiden anderen nicht in die Quere kommen; Custom.lua erkennt ihn mit.</p>
        <p>Geändert wird dort über einen eigenen Meldeweg (UpdateUnitIndicators), der nur die Einheitenrahmen neu aufbaut -- die gemeinsame Verteilung hängt an den Gruppenrahmen und hätte alles andere mitgerissen.</p>
        <p>### Ein Vertrag, der sich prüfen lässt</p>
        <p>Die Bausteine der Karte „Layout Setup“ -- Haken, Regler, Auswahlfelder -- liegen nicht in den Seiten, sondern auf der Karte selbst; sie werden je Seite ein- und ausgeblendet. Auf der Einheitenseite müssen sie von Hand verschwinden, sonst stehen sie dort herum.</p>
        <p>Darum stehen sie in einer Liste GEMEINSAM, und der Trockenlauf prüft deren Vollständigkeit: jeder Baustein, den SeiteWaehlen irgendwo mit :Show() zeigt, muss darin vorkommen. Fehlt einer, meldet der Lauf ihn namentlich. Die Prüfung sucht nach ganzen Wörtern -- die erste Fassung fiel auf Teilzeichenketten herein (w steckt in widthSlider) und hätte die Lücke durchgelassen.</p>
        <p>### Trockenlauf</p>
        <p>einheitenrahmen_dry.lua deckt jetzt auch die Oberfläche ab: Satzleisten in beiden Reitern, SEITEN_HOEHE, der Ausstieg in LoadPageDB, die Liste GEMEINSAM, die Listenwahl und der Meldeweg im Indikatoren-Reiter, der Namensraum uindicator an beiden Stellen in Custom.lua und der Empfänger von UpdateUnitIndicators. Vier Gegenproben schlagen fehl: Baustein aus GEMEINSAM entfernt, LoadPageDB steigt nicht aus, Meldung weggelassen, Namensraum zurückgedreht.</p>
        <br/>
        <h1>f1.58.0</h1>
        <p>### Einheitenrahmen: Spieler, Fokus und Ziel des Ziels</p>
        <p>Erster Schritt der eigenen Unit-Frames. Drei einzelne Rahmen, gebaut wie der Zielrahmen: ein Unit-Knopf aus CellUnitButtonTemplate, Sichtbarkeit über RegisterUnitWatch (ein Lua-Show/Hide auf einem geschützten Knopf wäre im Kampf verboten), frei im Bild positionierbar, Größe und Ressourcenhöhe je Rahmen.</p>
        <p>Damit greifen alle Indikatoren unverändert -- auch Kopfleiste, „Zauber bereit“, die nativen Aurencontainer und die runden Ecken. Das ist der Grund, warum das ohne ein eigenes Widget-System auskommt.</p>
        <p>Fokus gibt es nicht auf jedem Client. Statt aus der Version zu schließen, fragt die Datei C_EventUtils.IsEventValid("PLAYER_FOCUS_CHANGED") und legt den Rahmen nur an, wenn der Client ihn kennt.</p>
        <p>### Ein dritter Indikatorensatz</p>
        <p>Die drei teilen sich eine eigene Liste, ["unitIndicators"], neben Gruppe und Ziel. Ihre Knöpfe tragen dafür satzName = "einheiten".</p>
        <p>Die Einleseroutine des Zielsatzes war dafür zu verallgemeinern: aus ZielWerteLesen wurde B._SatzWerteLesen(listenName, …) mit zwei dünnen Aufrufern. Aktiv, Schalter, Farben und Eigene kennen jetzt drei Sätze. Die Regel von f1.56.0 gilt weiter: was ein Rahmen anzeigt, sagt seine eigene Liste, nicht enabledIndicators -- das ist die Vereinigung aller Sätze.</p>
        <p>### Die 200-Locals-Grenze</p>
        <p>Die neuen Namen in RaidFrames/UnitButton.lua sind Felder, keine Locals. Grund: Eine Lua-Datei darf im Hauptteil nur 200 lokale Namen haben, und diese Datei stand schon dicht davor. Mit vier weiteren Locals brach luac5.1 -p mit „main function has more than 200 local variables“ ab -- das Addon hätte gar nicht geladen. Gefunden hat es die Syntaxprüfung über den ganzen Baum, bevor etwas ausgeliefert wurde.</p>
        <p>### Bedienung -- vorläufig über einen Befehl</p>
        <p>Die Seite im Layouts-Reiter kommt im nächsten Schritt. Bis dahin:</p>
        <p>/cell einheiten            zeigt, welcher Rahmen an ist /cell einheiten player     schaltet diesen Rahmen um /cell einheiten frei       Verschiebemodus an und aus</p>
        <p>Im Verschiebemodus werden alle Rahmen eingeblendet und lassen sich ziehen; beim Loslassen wird die Position im Layout gespeichert. Die Indikatoren stellst du unter Indikatoren ein, sobald der dritte Satz dort auswählbar ist -- auch das kommt im nächsten Schritt.</p>
        <p>### Trockenlauf</p>
        <p>einheitenrahmen_dry.lua prüft die Ladereihenfolge in beiden .toc (die Datei legt ihre Knöpfe im Hauptteil an und braucht UnitButton.lua vorher), den dritten Satz an allen vier Stellen, dass jeder Aufruf von ZielWerteLesen von dem des dritten Satzes begleitet wird, dass in UnitButton.lua keine neuen Locals dazukommen, die Vorgaben (drei Rahmen, alle aus, mit Größe, Ressourcenhöhe und Position), die Nachrüstung in Revise.lua und den Slash-Befehl. Dazu das Verhalten an Attrappen: aus versteckt Halter und Knopf und nimmt UnitWatch ab, an zeigt und registriert, Größe und Ressourcenhöhe kommen aus dem Layout, eine leere Position wird nicht geladen, eine gespeicherte schon, eine versteckte Oberfläche schaltet alles ab, ein unbekannter Rahmen stürzt nicht ab.</p>
        <p>Fünf Gegenproben schlagen fehl: Satz bei den Farben entfernt, Einlesen an einer Stelle weggelassen, Ladereihenfolge vertauscht, ein Rahmen in der Vorgabe eingeschaltet, Verstecken beim Ausschalten ausgelassen. Die zweite davon hat zuerst nicht angeschlagen -- die Prüfung zählte nur Aufrufe, statt sie einander zuzuordnen. Sie ist jetzt genau.</p>
        <br/>
        <h1>f1.57.0</h1>
        <p>### Zusammenspiel mit dem Zusatzmodul Cell_UnitFrames</p>
        <p>Das Modul (CUF) bringt eine eigene Flickschicht mit, die Cell für Midnight nachrüstet -- und sie greift tief: sie umwickelt F.IsInRange, ersetzt die Taktfunktion der Reichweite und schreibt dafür mit debug.setupvalue in Cells Closures. Nötig ist das beim unveränderten Cell; bei uns kommt es zu den Umbauten hinzu, die wir an denselben Stellen längst gemacht haben.</p>
        <p>CUF prüft selbst, ob der Kern die Fälle schon abfängt, und lässt seine Flicken dann weg. Es fragt zwei Namen ab (CUF v1.6.11, Util/Compat.lua):</p>
        <p>• Cell.vars.cufForkVersion -- der Marker. Ist er gesetzt, bleibt F.IsInRange unangetastet.</p>
        <p>• Cell.__cufUnitButtonUpdateInRange -- eine Funktion, die CUF im eigenen Takt ruft, statt eine Nachbildung zu benutzen.</p>
        <p>Beides bietet der Fork jetzt an. Der Marker trägt unsere Version aus der Ladedatei, die Funktion ist dieselbe, die unser eigener Takt ruft -- kein zweiter Nachbau, der beim nächsten Umbau auseinanderläuft.</p>
        <p>### Die Zusage dahinter: F.IsInRange liefert einen klaren Wahrheitswert</p>
        <p>Der Marker ist ein Versprechen, und das war vorher nicht gedeckt. F.IsInRange sichert zwar jede einzelne Abfrage ab, reicht aber an fünf Stellen durch, was der Client liefert (UnitInRange, UnitInSpellRange, CheckInteractDistance, IsItemInRange). Auf Midnight kann das ein Geheimwert sein -- und UnitButton_UpdateInRange vergleicht das Ergebnis mit nil und testet es dann boolesch. Beides wirft. Eine latente Lücke, unabhängig vom Zusatzmodul.</p>
        <p>Der Rumpf heißt jetzt IsInRangeIntern und bleibt unverändert; F.IsInRange ist ein Mantel darüber:</p>
        <p>• pcall um den Rumpf -- wirft er, gilt „in Reichweite“.</p>
        <p>• Erst F.IsValueNonSecret, dann der Test: auf einem geheimen Wert wirft schon der Vergleich mit nil.</p>
        <p>• Geheim oder fehlend &gt; „in Reichweite“. Ein grauer Rahmen ohne Not ist schlimmer als eine Anzeige, die einmal zu wohlwollend ist.</p>
        <p>• false bleibt false: die Vorgabe gilt nur für unklare Fälle.</p>
        <p>Die erste Fassung des Mantels führte das Ergebnis durch F.KlarerBool(wert, true) -- und KlarerBool(nil, true) liefert false, weil nil lesbar ist. Ein fehlendes Ergebnis hätte damit ausgeblendet. Der Trockenlauf hat das vor der Auslieferung gefunden.</p>
        <p>### Trockenläufe</p>
        <p>cufschnitt_dry.lua ist neu und bewacht die Schnittstelle: der Marker wird im Hauptteil von Utils.lua gesetzt und hat einen Rückfall; die Zuweisung von Cell.__cufUnitButtonUpdateInRange steht hinter der Funktion (davor wäre sie nil); unser Takt ruft dieselbe Funktion; der Mantel ruft den Rumpf über pcall und prüft die Lesbarkeit vor jedem Test. Dazu das Verhalten an Attrappen: true, false, nil, geheim, werfender Rumpf, und dass immer ein Wahrheitswert herauskommt. Vier Gegenproben schlagen fehl -- Marker entfernt, Zuweisung vor die Funktion geschoben, Lesbarkeitsprüfung hinter den nil-Test gesetzt, Mantel entfernt.</p>
        <p>reichweite_dry.lua war nachzuziehen (der Rumpf heißt jetzt anders) und prüft zusätzlich den Mantel: vier Fälle auf „immer ein klarer Wahrheitswert“, false bleibt false, werfender Rumpf ergibt true.</p>
        <br/>
        <h1>f1.56.0</h1>
        <p>### Kopfleiste: ein Hintergrundstreifen für Name, Stufe und Art</p>
        <p>Neuer eingebauter Indikator Kopfleiste. Er zeichnet eine Fläche in voller Breite des Rahmens, auf der Name, Stufe und Art stehen können -- am Zielrahmen also die schwarze Leiste oben, in der alles beisammen steht.</p>
        <p>• Einstellbar sind Farbe mit Deckkraft (derselbe Wähler wie beim Schildbalken), Höhe, Position und Ebene.</p>
        <p>• Die Ebene ist der Kniff: die Leiste steht mit Vorgabe auf 1, Namenstext und „Stufe und Art“ auf 10 -- damit liegen die Texte darauf. Wer die Leiste höher setzt als einen Text, deckt ihn zu.</p>
        <p>• Sie steht in beiden Sätzen zur Verfügung, getrennt einstellbar: am Zielrahmen an, in der Gruppe wie alles andere aus, bis man sie einschaltet.</p>
        <p>• Vorgabe ist aus, schwarz mit 80 % Deckkraft, 14 Einheiten hoch, oben links am Rahmen.</p>
        <p>Ein gemeinsamer Streifen statt eines Hintergrunds je Text: zwei Textindikatoren hätten zwei eigene Flächen, und bei Deckkraft unter 100 % wäre die Überlappung dunkler als der Rest.</p>
        <p>Die Breite folgt dem Rahmen, kann aber kein zweiter Anker sein: Cells Auslegeschleife ruft P.ClearPoints und dann genau ein P.Point aus ["position"] -- ein Anker für die Breite wäre danach weg. Darum SetWidth, nachgezogen an OnSizeChanged des Knopfes.</p>
        <p>Gezeigt wird sie über I.IndikatorAktiv(knopf, "headerBar"), also nach der Liste dieses Rahmens. enabledIndicators ist die Vereinigung beider Sätze und hätte sie am Zielrahmen erscheinen lassen, sobald sie in der Gruppe an ist -- derselbe Fehler, der schon für „Stufe und Art“ gemeldet war. Beim Umschalten im Optionsfenster frischt ein eigener Zweig sie sofort auf; sie hängt an keinem Spielereignis, das das sonst nachholen würde.</p>
        <p>### Trockenlauf</p>
        <p>kopfleiste_dry.lua prüft zuerst, was bei einem neuen eingebauten Indikator auseinanderlaufen kann: Zähler builtIns, höchster Index, Anzahl der Indizes und die Nummer des letzten Vorgabeeintrags müssen alle 34 sein -- weicht eines ab, schiebt Revise.lua gespeicherte Layouts durcheinander. Dazu die Vorgabe selbst (aus, Ebene 1, Farbe mit vier Werten), die Einstellungsliste in allen drei Client-Blöcken, beide Ladedateien, Erzeugung und Auffrischen in UnitButton.lua und der Umschalt-Zweig.</p>
        <p>Dann das Verhalten an Attrappen: Textur im Hintergrund, Breite vom Knopf, Nachziehen bei Größenänderung, Breite 0 wird ignoriert, Deckkraft übernommen, gezeigt nur nach der eigenen Liste, in der Vorschau immer, kein Absturz ohne Leiste, und ohne I.IndikatorAktiv bleibt sie aus statt überall zu erscheinen.</p>
        <p>Sechs Gegenproben schlagen fehl: Zähler nicht erhöht, Breite nicht nachgezogen, Vereinigung statt eigener Liste gefragt, Deckkraft verschluckt, Einstellungsliste nur in einem Block, Umschalt-Zweig entfernt.</p>
        <br/>
        <h1>f1.55.1</h1>
        <p>### Der Haken griff beim Typ „Zauber bereit“ nicht</p>
        <p>Gemeldet: der Indikator blieb allein sichtbar und verschwand nur während des Wirkens -- also genau sein normales Abklingzeit-Verhalten, der Haken wirkte gar nicht.</p>
        <p>Der Grund: dieser Typ hat einen eigenen Takt (Indicators/Zauberbereit.lua, alle 0,25 s plus SPELL_UPDATE_COOLDOWN). Er läuft über die Layout-Liste und fragte dort t["enabled"] -- Cells enabledIndicators, wo der Haken greift, sieht er nie. I.SoloNeuBewerten versteckte den Rahmen beim Gruppenwechsel also korrekt, und 0,25 s später holte ihn der eigene Takt zurück.</p>
        <p>• Beide Stellen im Takt fragen jetzt F.IndikatorAktiv(t).</p>
        <p>• Dieselbe Lücke hatten die nativen Aurencontainer (RaidFrames/AuraNative.lua): ihre Schranke steht auf t["enabled"] == false, weil sie fehlende Felder durchlassen muss. Sie fragt jetzt zusätzlich F.SoloVersteckt(t).</p>
        <p>• Dafür ist die Regel aufgeteilt: F.SoloVersteckt(t) beantwortet allein „greift der Haken gerade?“, und F.IndikatorAktiv(t) stützt sich darauf. So steht die Gruppenart-Prüfung weiterhin an einer Stelle, auch dort, wo nur die halbe Antwort gebraucht wird.</p>
        <p>### Was der Trockenlauf nicht gesehen hat</p>
        <p>solo_dry.lua prüfte, dass keine Schranke mehr direkt an enabled hängt -- aber nur an den Stellen, die enabledIndicators füllen. Ein eigener Takt, der diese Tabelle gar nicht benutzt, fiel durch das Raster. Drei Prüfungen mehr:</p>
        <p>• In Zauberbereit.lua darf t["enabled"] nicht mehr vorkommen, und F.IndikatorAktiv muss vorkommen.</p>
        <p>• AuraNative.lua muss F.SoloVersteckt fragen.</p>
        <p>• **Keine Datei außer Utils.lua darf groupType == "solo" selbst prüfen** -- das fängt künftig jede weitere Stelle, die die Regel nachbaut.</p>
        <p>zauberbereit_dry.lua prüft den Fall jetzt am Verhalten: mit Haken und allein versteckt der Durchlauf den Rahmen und stellt ihn nicht; in der Gruppe stellt er ihn; ohne Haken bleibt alles wie zuvor. Die Gegenprobe -- der Takt filtert wieder über enabled -- lässt beide Läufe fehlschlagen.</p>
        <p>aktiv_dry.lua schneidet jetzt beide Helfer aus Utils.lua.</p>
        <br/>
        <h1>f1.55.0</h1>
        <p>### Haken „Allein ausblenden“ für eigene Indikatoren</p>
        <p>Jeder selbst angelegte Indikator hat jetzt unter Indikatoren einen Haken Allein ausblenden. Ist er gesetzt, gilt der Indikator nur in Gruppe und Schlachtzug; solange man allein unterwegs ist, bleibt er aus. Vorbild sind Cells eigene Haken „Im Kampf ausblenden“ und „Nur wenn ich nicht im Kampf bin“ -- gleicher Weg, gleiche Mechanik.</p>
        <p>• Der Haken nimmt die Einstellung Aktiv nicht zurück. Er entscheidet allein darüber, ob der Indikator gerade gelten soll; wer ihn abwählt, hat seinen Indikator unverändert zurück.</p>
        <p>• F.IndikatorAktiv(t) in Utils.lua ist die einzige Stelle, die die Regel kennt: aktiv heißt enabled und nicht (hideSolo und Cell.vars.groupType == "solo"). Die drei Schranken, die enabledIndicators füllen, fragen sie -- zwei in UnitButton.lua, eine in Custom.lua. Eingebaute Indikatoren haben das Feld nicht und verhalten sich unverändert.</p>
        <p>• Angelegt werden die Indikatoren wie bisher unabhängig davon; enabledIndicators ist die Schranke, die bestimmt, was die Durchläufe überhaupt anfassen. Darum ändert der Haken auch keine Aurentabelle.</p>
        <p>• Beim Wechsel der Gruppenart bewertet I.SoloNeuBewerten die betroffenen Indikatoren neu und versteckt, was nicht mehr gelten soll -- sonst bliebe ein Rahmen stehen, weil ihn niemand mehr aktualisiert. Das ist die Lehre aus f1.53.0. Cell lädt beim Gruppenwechsel nur dann ein anderes Layout, wenn eines zugeordnet ist; auf ein Neuauslegen ist kein Verlass.</p>
        <p>• Der Zielsatz (tindicatorN) ist mit dabei.</p>
        <p>• In der Vorschau des Einstellungsfensters bleibt der Indikator sichtbar, auch wenn der Haken gesetzt ist -- sonst ließe er sich nicht mehr einstellen.</p>
        <p>### Trockenläufe</p>
        <p>solo_dry.lua prüft die Einbindung -- F.IndikatorAktiv als einzige Schranke (kein nacktes enabled mehr davor), der eigene Dispatch-Zweig vor dem allgemeinen checkbutton-Zweig, der GroupTypeChanged-Callback, der Eintrag in der Einstellungsliste, die Beschriftung in beiden Sprachdateien -- und das Verhalten an Attrappen: alle drei Gruppenarten, ein Indikator ohne Haken bleibt unberührt, der Zielsatz wird mitgenommen, ein zweiter Lauf fasst nichts mehr an, ein ausgeschalteter Indikator bleibt aus, ohne Layout kein Absturz, und was unterhalb von builtIns liegt, wird übersprungen. Vier Gegenproben schlagen fehl: Gruppenart verwechselt, Verstecken ausgelassen, Dispatch-Zweig entfernt, Schranke wieder direkt an enabled.</p>
        <p>aktiv_dry.lua war nachzuziehen: die Zielsatz-Auswertung fragt jetzt F.IndikatorAktiv. Der Lauf schneidet die echte Funktion aus Utils.lua, statt sie nachzubilden -- eine Attrappe, die dasselbe erraten müsste, wäre die zweite Stelle mit derselben Regel.</p>
        <br/>
        <h1>f1.54.0</h1>
        <p>### Rahmen-Indikatoren folgen den abgerundeten Ecken</p>
        <p>Bisher blieb jeder Rahmen-Indikator eckig, auch wenn Aussehen &gt; Effekte &gt; Abgerundete Ecken an war -- der grüne Rahmen des neuen Indikators „Zauber bereit“ saß also mit spitzen Ecken auf einem runden Knopf.</p>
        <p>Neu zu bauen war dafür wenig. Cells Auren-Rahmen (I.CreateAura_Border) ist längst ein Ring aus zwei Flächen -- der farbigen und einer schwarzen darunter, die um die Rahmenstärke breiter ist --, deren Mitte je eine Maske ausschneidet. Eckig ist daran nur die Maske (empty.tga mit CLAMPTOWHITE). Für runde Ecken bekommt jede Fläche stattdessen zwei eigene Masken aus Media/Rund: Rund schneidet die Außenecken ab, Loch das Innere. Farbe, schwarze Innenkante und das Ein- und Ausblenden über SetAlphaFromBoolean bleiben unberührt, weil nur die Masken getauscht werden.</p>
        <p>• Der Außenradius ist der Eckradius des Knopfes minus der Rahmenstärke, denn der Indikator-Rahmen sitzt um diesen Betrag innerhalb des Knopfes.</p>
        <p>• Die eigenen Lochmasken hängen an Cells Masken und folgen damit der eingestellten Dicke von selbst; nur der Radius braucht sie, darum merkt sich der Rahmen die zuletzt gesetzte Dicke (Haken auf SetThickness).</p>
        <p>• Das gilt für jeden Rahmen-Indikator, nicht nur für „Zauber bereit“ -- also auch für Auren-Rahmen und für die Vorschau im Einstellungsfenster.</p>
        <p>• Solange Abgerundete Ecken aus ist, legt das Modul nichts an und der Rahmen bleibt genau wie bisher. Beim Umschalten im laufenden Spiel zieht der UpdateAppearance-Callback alle bekannten Rahmen nach.</p>
        <p>### Trockenlauf</p>
        <p>rahmenrund_dry.lua prüft die Einbindung -- umwickeltes I.CreateAura_Border, Haken auf SetThickness, Eintrag im UpdateAppearance-Callback, Ladereihenfolge in beiden .toc -- und das Verhalten an Attrappen: welche Maske nach dem Umschalten an welcher Fläche hängt, welche Datei sie bekommt, dass eine Dicke größer als der Radius diesen auf 0 klemmt statt negativ zu werden, und dass jede verlangte Maskendatei wirklich in Media/Rund liegt. Drei Gegenproben schlagen fehl: Cells Maske nicht zurückgehängt, Dicke beim Innenradius vergessen, Umwicklung entfernt.</p>
        <br/>
        <h1>f1.53.1</h1>
        <p>### Der neue Indikator brach beim Anlegen</p>
        <p>Indicators.lua:1091: attempt to call a nil value UnitButton.lua:1329: attempt to call a nil value Custom.lua:130: attempt to perform indexed assignment on field '?'</p>
        <p>Mein Fehler: Der Trockenlauf zu f1.53.0 prüfte die Logik des neuen Typs, nicht seine Einbindung. Drei Stellen im Addon fassen jeden Indikator an und kannten ihn nicht:</p>
        <p>• Die allgemeine Schleife (in UnitButton.lua und noch einmal für die Vorschau in Indicators.lua) ruft zu jedem bekannten Feld eine Methode. Zur Einstellung color gehört indicator:SetColor(...) -- die der Rahmen nicht hat, weil ein Auren-Rahmen seine Farbe aus der Aura bekommt. Der Rahmen bekommt sie jetzt nachgerüstet, statt die Schleife aufzubohren.</p>
        <p>• I.RemoveIndicator schrieb customIndicators[auraType][name] = nil. Der neue Typ hat keinen auraType -- beim Löschen und beim Layoutwechsel war das ein Zugriff auf nil. Jetzt mit Wache.</p>
        <p>### Der Trockenlauf prüft jetzt die Einbindung</p>
        <p>Zwei Prüfungen mehr, die genau diese Klasse Fehler finden:</p>
        <p>• Jedes Feld der Vorlage, das die allgemeine Schleife behandelt, muss der Rahmen können. Der Lauf liest die Vorlage, sucht jedes Feld in UnitButton.lua und meldet, wenn eines blind gerufen würde. Damit fällt künftig jedes neue Feld auf, bevor es im Spiel bricht.</p>
        <p>• **Entfernen ohne auraType darf nicht werfen** -- geprüft, indem I.RemoveIndicator wirklich ausgeführt wird.</p>
        <p>Beide Gegenproben schlagen fehl.</p>
        <br/>
        <h1>f1.53.0</h1>
        <p>### Neuer Indikator: „Zauber bereit“</p>
        <p>Gewünscht war ein Rahmen auf den Gruppenrahmen, der zeigt, wann Gebet der Besserung wieder bereit ist. Zwei Messungen haben den Bau bestimmt.</p>
        <p>Erstens, was nicht geht: „Rahmen nur dort, wo die Aura fehlt“ lässt sich im Kampf nicht bauen. Dort liest das Addon keine Auren -- gezeichnet werden sie vom nativen Container, dessen Inhalt Cell nicht kennt --, und eine Prädikat-API „hat diese Einheit Zauber X?“ gibt es in 12.0 nicht; GetAuraApplicationDisplayCount liefert eine Zeichenkette für Textfelder, keinen Wahrheitswert. Der Rahmen würde im Kampf einfrieren, also genau dort, wo er gebraucht wird.</p>
        <p>Zweitens, wie die Bedingung aussehen muss. Gemessen im Kampf:</p>
        <p>issecretvalue(C_Spell.GetSpellCooldownDuration(33076):IsZero())  -&gt;  true</p>
        <p>Die Abklingzeit ist dort geheim, und F.IsSpellReady gibt in dem Fall bewusst „bereit“ zurück -- ein Rahmen, der sie liest, stünde im Kampf dauerhaft an. Blizzards Weg dafür ist SetAlphaFromBoolean(bool, wahr, falsch): Den geheimen Wahrheitswert gibt man der Engine, statt ihn zu lesen. Daraus folgt auch die Begrenzung auf einen Zauber je Indikator -- über geheime Wahrheitswerte lässt sich kein ODER bilden. Wer zwei Zauber beobachten will, legt zwei Indikatoren an.</p>
        <p>Der Typ steht in der Auswahl beim Anlegen („Zauber bereit“) und hat vier Einstellungen: Zauber-Kennung (mit dem Namen daneben, damit ein Vertipper sofort auffällt), Farbe, Stärke, Ebene. Gezeichnet wird mit demselben Rahmen-Widget wie der Auren-Rahmen.</p>
        <p>Indicators/Zauberbereit.lua holt die Abklingzeit einmal je Durchlauf und verteilt sie auf alle Knöpfe -- sie gehört dem Spieler, nicht der Einheit. Nachgezogen wird auf SPELL_UPDATE_COOLDOWN und in einem Takt von 0,25 s, der abfängt, was dabei durchrutscht. Der Typ bleibt aus den Aurentabellen heraus (Custom.lua steigt für ihn früh aus), sonst würde ihn jeder Aurendurchlauf wieder verstecken.</p>
        <p>### Neuer Trockenlauf</p>
        <p>zauberbereit_dry.lua prüft zwölf Fälle mit einem Geheimwert, der bei jedem Lesezugriff wirft: Wert wird durchgereicht statt gelesen, Rahmen über den Wahrheitswert gestellt, keine Auskunft -&gt; versteckt, Rückfall nur bei lesbarem Wert, jeder Knopf gestellt, ausgeschalteter Indikator versteckt, ohne Zauber passiert nichts, Abklingzeit nur einmal geholt, dazu Vorlage, Auswahl, Einstellungsseite, Ladereihenfolge und Beschriftungen.</p>
        <p>Der Lauf hat beim ersten Durchgang einen echten Fehler gefunden: Ein ausgeschalteter Indikator ließ die Schleife vorzeitig aussteigen, sein Rahmen wäre stehen geblieben.</p>
        <br/>
        <h1>f1.52.0</h1>
        <p>### Knopf „Klassenbuffs“ an der Zauberliste</p>
        <p>Gemeldet: Ausdauer und Intelligenz erscheinen nicht auf den Gruppenrahmen, obwohl „alle“ eingestellt sei. Nachgesehen in den gespeicherten Daten:</p>
        <p>indicator1 "Healers"  typ=icons  auraType=buff  castBy=anyone  auren=70</p>
        <p>Die Umstellung war angekommen -- nur bewirkt castBy etwas anderes als erwartet: Es sagt, von wem ein Buff stammen muss, nicht welche Buffs gezeigt werden. Welche Zauber erscheinen, entscheidet allein die Zauberliste, und in den 70 Kennungen stehen Heil- und Schutzzauber, keine Klassenbuffs. Kein Fehler also -- aber eine Luecke in der Bedienung: Die sechs Kennungen von Hand abzutippen ist Arbeit, und sie stehen ohnehin schon im Addon.</p>
        <p>Jede Zauberliste eines Indikators hat jetzt neben Importieren, Exportieren und Leeren einen vierten Knopf, der die Klassenbuffs dieses Clients einträgt -- auf Midnight sind das Machtwort: Seelenstärke (21562), Mal der Wildnis (1126), Himmelszorn (462854), Arkane Brillanz (1459), Schlachtruf (6673) und Segen der Bronze (364342), in der Reihenfolge der Buff-Tracker-Leiste.</p>
        <p>Die Kennungen werden nicht abgeschrieben: F.KlassenbuffIds() liest die Tabelle des Buff-Trackers, die je Client gesetzt wird. Ein zweiter Ort mit denselben Zahlen wäre ein Ort, der veraltet. Was schon in der Liste steht, kommt nicht doppelt hinein -- auch nicht, wenn es dort als Zeichenkette ("21562S") steht; Listen mit Farbe bekommen {id, farbe}, die übrigen nur die Kennung.</p>
        <p>Hinweis zur Benutzung: Die sechs sind Dauerbuffs und würden in einer gemeinsamen Reihe die Heil-Auren verdrängen (ein Indikator zeigt höchstens num Symbole). Ein eigener kleiner Indikator an einer anderen Ecke des Knopfes zeigt dafür auf einen Blick, wem einer fehlt.</p>
        <p>### Neuer Trockenlauf</p>
        <p>klassenbuffs_dry.lua schneidet F.KlassenbuffIds und den Knopf aus den echten Dateien und prüft elf Fälle: alle sechs in der Reihenfolge der Leiste, mehrere Quellen je Buff (Classic), dieselbe Kennung aus zwei Buffs nur einmal, leere Tabelle, Einträge ohne Quelle -- und am Knopf: Anhängen, keine Dopplung, nichts tun wenn alles drinsteht, Form mit Farbe, Kennung als Zeichenkette, Beschriftungen. Beide Gegenproben schlagen fehl.</p>
        <br/>
        <h1>f1.51.1</h1>
        <p>### /cell auren verdeckte genau das Interessante</p>
        <p>Die erste Messung auf Midnight zeigte Container für boss2, boss3, boss7, boss8, player und mehrere ohne Einheit -- dann brach die Ausgabe bei zwölf ab. Ob die Gruppenmitglieder einen Container haben, war damit nicht zu sehen; und HARMFUL|RAID kam als HARMFULAID an, weil der Chat |R als Ende einer Farbe liest.</p>
        <p>Die Ausgabe ist jetzt nach Nutzen sortiert:</p>
        <p>• Container mit Einheit zuerst, nach Einheit sortiert -- nur die zeichnen gerade etwas. Rahmen auf Vorrat (ohne Einheit) werden nur gezählt, nicht gedruckt.</p>
        <p>• Am Ende zwei Zeilen Zusammenfassung: Container gesamt (davon ohne Einheit) und wie viele je Art.</p>
        <p>• Eine gesuchte Kennung wird nicht nur als „drin“ gemeldet, sondern auch ausdrücklich als FEHLT -- das Fehlen war vorher nur am Ausbleiben der Meldung zu erkennen.</p>
        <p>• Ein zweites Wort grenzt auf eine Art ein: /cell auren 33076 indicator1.</p>
        <p>• Jeder Filterstring wird maskiert (| zu ||), damit er lesbar ankommt.</p>
        <p>aurendiagnose_dry.lua prueft das mit: Container ohne Einheit werden nur gezählt, FEHLT wird gemeldet, die Eingrenzung blendet andere Arten aus, und der Filterstring kommt maskiert durch. Beide Gegenproben schlagen fehl.</p>
        <br/>
        <h1>f1.51.0</h1>
        <p>### Die native Aurenanzeige gilt jetzt auch auf Midnight</p>
        <p>/cell auren meldete auf dem Midnight-Client</p>
        <p>Kein nativer Aurencontainer auf diesem Client.</p>
        <p>Und das stimmte: RaidFrames\AuraNative.lua stand nur in Cell_Camelot.toc. In Cell.toc wurde die Datei gar nicht geladen, und selbst dann haette sie sich gesperrt -- A.Moeglich() begann mit if not Cell.hasSpellRanks, also „nur auf Forever“.</p>
        <p>Damit zeichnete auf Midnight im Kampf niemand: Cells eigener Abgleich fragt vorher C_Secrets.ShouldAurasBeSecret(), bekommt im Kampf „geheim“ und liest nichts mehr -- die Anzeige blieb auf dem letzten Stand stehen. Gebet der Besserung fehlte also nicht, es wanderte nur nicht mit; und das galt für jede Aure, nicht nur für diese. Dass Entzauberungen weiter aktualisierten, heißt nur, dass deren Weg ohne Aurenlesen auskommt.</p>
        <p>Gemessen auf dem Midnight-Client:</p>
        <p>CreateFrame("AuraContainer", nil, UIParent, "CustomAuraContainerTemplate") -&gt; true   AddAuraGroup: function   SetUnit: function</p>
        <p>Der Client kennt das Template also. Darum wird AuraNative.lua jetzt in beiden Ladedateien geladen, und A.Moeglich() fragt nicht mehr nach dem Client, sondern probiert das Template -- dieselbe Regel wie bei der Snippet-Weiche in f1.49.0: Fähigkeiten ausprobieren, nicht an Merkmalen ablesen. Kennt ein Client das Template nicht, schaltet sich die Anzeige von selbst ab.</p>
        <p>### Notschalter /cell nativ an|aus</p>
        <p>Die native Anzeige greift tief ein: Sie legt sich über Cells eigene Indikatoren und schaltet diese stumm. Falls auf Midnight etwas falsch gezeichnet wird, holt /cell nativ aus Cells eigene Anzeige zurück, ohne Neuladen und ohne dass ich eine Version schieben muss. A.Aktiv() gab es schon, aufgerufen hat sie nur niemand.</p>
        <p>### Neuer Trockenlauf</p>
        <p>nativaktiv_dry.lua prueft, dass beide .toc die Datei laden und zwar vor UnitButton.lua, dass in A.Moeglich keine Client-Wache mehr steht, und fuehrt die Messung selbst aus: beide Methoden vorhanden, je eine fehlt, Template wirft, im Kampf kein Urteil, Ergebnis wird gemerkt. Dazu der Notschalter. Beide Gegenproben schlagen fehl.</p>
        <br/>
        <h1>f1.50.1</h1>
        <p>### /cell auren -- was der Container wirklich bekommen hat</p>
        <p>f1.50.0 hat die Ersetzung in die Einschlussliste eingetragen, und Gebet der Besserung fehlt im Kampf weiterhin. Bevor ich die naechste Vermutung einbaue, muss sichtbar sein, was der Container tatsaechlich bekommen hat -- /fdiag container gehoert einem anderen Addon, Cell hatte dafuer nichts.</p>
        <p>Jeder Container merkt sich jetzt die Kennungsmenge und den Filterstring, mit denen er angemeldet wurde (c._cellIds, c._cellFilter), an beiden Stellen: beim Anlegen und beim spaeteren Setzen der Filter. /cell auren druckt sie:</p>
        <p>&lt;art&gt;  &lt;einheit&gt;  Filter=&lt;string&gt;  Kennungen=&lt;n&gt;  &lt;ids&gt;</p>
        <p>/cell auren 17 markiert zusaetzlich, in welchen Containern diese Kennung steht, und nennt oben, was C_Spell.GetOverrideSpell gerade dazu sagt. Das trennt die drei moeglichen Ursachen:</p>
        <p>• steht 33076 nicht in der Liste, kam die Ersetzung beim Bauen der Liste noch nicht aus der API (Zeitpunkt),</p>
        <p>• steht sie drin und es wird trotzdem nichts gezeigt, filtert der Container anders als gedacht (Filterstring, castBy),</p>
        <p>• gibt es gar keinen Container, zeichnet Cells eigener Weg -- der im Kampf nichts sehen kann.</p>
        <p>aurendiagnose_dry.lua prueft acht Faelle: Kennungen und Filter in der Ausgabe, Treffer markiert, kein falscher Treffer, gemeldete Ersetzung mit und ohne API-Antwort, kein Container, kein nativer Container, und das Kuerzen langer Listen mit sichtbarer Gesamtzahl. Gegengeprueft.</p>
        <br/>
        <h1>f1.50.0</h1>
        <p>### Ersetzte Zauber fehlten dem nativen Aurencontainer</p>
        <p>Gemeldet: Gebet der Besserung wandert im Kampf von einem zum anderen, der Gruppenrahmen zeigt es aber nicht.</p>
        <p>f1.46.0 hatte die Ersetzung nur an einer Stelle aufgeloest: in F.ConvertSpellTable, aus der Cells eigener Aurenabgleich seine Nachschlagetabelle baut. Im Kampf laeuft dieser Weg aber gar nicht -- dort wirft jeder Auren-Lesezugriff fuer getainteten Code, und Cell laesst stattdessen Blizzards CustomAuraContainerTemplate zeichnen (RaidFrames/AuraNative.lua). Der Container filtert nach Kennung (candidateFilters.includeSpellIDs), und diese Liste wurde aus den rohen gespeicherten Kennungen gebaut. Dort stand 17 (Machtwort: Schild) -- auf der Einheit liegt aber 33076 (Gebet der Besserung). Also: ausserhalb des Kampfes sichtbar, im Kampf leer. Genau das Bild, das gemeldet wurde.</p>
        <p>Neu in Utils.lua: F.ErsetzungenErgaenzen(menge) erweitert eine Kennungsmenge um die Ersaetze -- erst sammeln, dann eintragen, weil Lua das Schreiben in eine Tabelle waehrend pairs() nicht zulaesst. Angewandt wird sie an den beiden Stellen, die Einschlusslisten bauen: ZauberMenge (eigene Indikatoren) und ReihenIds (die eingebauten Reihen aus Cells ID-Mengen).</p>
        <p>Beim Spezwechsel kann sich aendern, welcher Zauber welchen ersetzt. Der Hoerer aus f1.46.0 baute nur Cells eigene Tabellen neu; jetzt feuert er UpdateIndicators, damit auch die Container ihren Filter neu bekommen.</p>
        <p>### Neuer Trockenlauf</p>
        <p>nativeersatz_dry.lua schneidet F.ErsetzungenErgaenzen und ZauberMenge aus den echten Dateien und prueft acht Faelle: Ersatz kommt dazu, keine Dopplung wenn er schon drinsteht, ohne Ersetzung bleibt alles gleich, Kennungen als Zeichenkette ("17S"), leere Liste bleibt nil (heisst: der Container zeigt nichts), kein Fehler beim Erweitern mehrerer Eintraege, und dass beide Stellen in AuraNative.lua die Erweiterung benutzen. Beide Gegenproben schlagen fehl.</p>
        <br/>
        <h1>f1.49.0</h1>
        <p>### Mausrad, Tastatur und Mouseover-Wirken kehren zurueck -- wo der Client sie kann</p>
        <p>Die strenge Messung auf dem Midnight-Client:</p>
        <p>loadstring_untainted       fehlt Snippet uebersetzt         ja Snippet gewirkt            ja Tastenbindung im Snippet   ja</p>
        <p>Das Snippet wird also nicht nur angenommen, es wirkt -- das gesetzte Attribut steht danach da -- und SetBindingClick laeuft darin durch. Der Merker loadstring_untainted, an dem Cell die Sperre aufgehaengt hatte, beschreibt diesen Client schlicht falsch.</p>
        <p>Darum fragt Cell nicht mehr nach dem Merker, sondern misst: F.SnippetsMoeglich() fuehrt einmal ein Snippet aus, das ein Attribut setzt, und liest es wieder. Nur wenn es dasteht, gilt der Client als faehig. Das trifft genau die Forever-Falle, in der ein Snippet angenommen wird und trotzdem nichts bewirkt. Gemessen wird einmal, das Ergebnis gemerkt.</p>
        <p>Alle vier Weichen haengen jetzt daran: ClickCastings (Mausrad, Tastatur, Klick-Wirken per Mouseover, die beiden Zustandstreiber), NPCFrame, PartyFrame und SpotlightFrame. Auf dem Midnight-Client sind sie damit offen; auf Forever bleiben sie zu, solange die Messung dort „nein“ sagt -- ohne dass irgendwo eine Client-Abfrage steht. ImportExport.lua benutzt den Merker weiter, dort geht es um das Reload-Verhalten, nicht um Snippets.</p>
        <p>### Der Testknopf brauchte einen Namen</p>
        <p>Die Bindungsprobe aus f1.48.2 warf beim Messen</p>
        <p>RestrictedFrames.lua:554: Invalid click target name</p>
        <p>SetBindingClick nimmt den Namen des Klickziels, und der Probeknopf hatte keinen. Ein Fehler des Tests, nicht des Clients; der Knopf heisst jetzt CellSnippetProbeButton und wird einmal angelegt statt bei jedem Aufruf neu.</p>
        <p>### Neuer Trockenlauf</p>
        <p>snippets_dry.lua schneidet F.SnippetsMoeglich aus Utils.lua und prueft vier Lagen: laeuft und wirkt, angenommen ohne Wirkung (Forever), scheitert sofort, keine API -- dazu, dass nur einmal gemessen wird, dass alle vier Weichen die Messung benutzen und den Merker nicht mehr nennen, und dass der Probeknopf einen Namen hat. Zwei Gegenproben: ohne die Attributpruefung geht der Forever-Fall faelschlich als faehig durch, und eine auf den Merker zurueckgestellte Weiche faellt auf.</p>
        <br/>
        <h1>f1.48.2</h1>
        <p>### Der Snippet-Test misst jetzt die Wirkung, nicht nur den Aufruf</p>
        <p>Die erste Messung auf dem Midnight-Client:</p>
        <p>loadstring_untainted       fehlt Snippet uebersetzt         ja Mausrad/Tastatur belegbar  nein -- Cell sperrt sie</p>
        <p>Der Merker, an dem die Sperre haengt, behauptet also das Gegenteil von dem, was der Client tut. Bevor die Sperre faellt, muss der Test aber strenger werden: Dass SecureHandlerExecute ohne Fehler zurueckkommt, heisst noch nicht, dass das Snippet gewirkt hat -- genau das ist die Forever-Falle. Dort nimmt der Client das Snippet an, und alles, was es spaeter ausloest, scheitert in RestrictedExecution.lua.</p>
        <p>/cell klick prueft darum in drei Stufen:</p>
        <p>• uebersetzt -- der Aufruf kommt ohne Fehler zurueck</p>
        <p>• gewirkt -- ein im Snippet gesetztes Attribut steht danach wirklich am Rahmen (self:SetAttribute("cellProbe", 42), dann nachgelesen)</p>
        <p>• Tastenbindung -- SetBindingClick im Snippet laeuft durch; genau das braucht das Mausrad. Im Kampf lassen sich Bindungen grundsaetzlich nicht setzen, dort meldet die Zeile „nicht pruefbar“ statt eines falschen Nein.</p>
        <p>Stehen auf einem Client alle drei auf ja, kann die Sperre dort fallen. Entschieden wird das erst mit den Messwerten beider Clients -- der Forever-Test steht noch aus.</p>
        <p>klickdiagnose_dry.lua prueft vier Lagen, darunter ausdruecklich den Forever-Fall „angenommen, aber ohne Wirkung“. Gegengeprueft: nimmt man die Attributpruefung heraus, faellt genau dieser Fall durch.</p>
        <br/>
        <h1>f1.48.1</h1>
        <p>### /cell klick sagt, ob Mausrad und Tastatur belegbar sind</p>
        <p>Nachgefragt, ob Mausradbelegungen wirklich nicht mehr gehen. Die Sperre in Cell haengt gar nicht am Mausrad, sondern an einer Zeile:</p>
        <p>local canUseSnippets = _G.loadstring_untainted ~= nil</p>
        <p>Fehlt die Funktion, kann der Client sichere Snippets nicht uebersetzen -- und ohne Snippets gibt es weder Mausrad- noch Tastaturbelegungen noch Klick-Wirken per Mouseover (Bartender4 #303). Das war fuer Forever belegt; ob es auf dem Midnight-Client genauso ist, stand nie fest, denn derselbe Merker entscheidet dort ueber dieselben vier Weichen (ClickCastings, NPCFrame, PartyFrame, SpotlightFrame).</p>
        <p>Die 12.0-Notizen sprechen eher dagegen, dass Retail ohne Snippets auskommen muss: die Restricted Environment wird dort aktiv gepflegt (strsplit/strjoin/strconcat wieder aufgenommen, ipairs-Fehler behoben, unpack um Bereichsparameter erweitert), und mit SimulateMouseWheel kommt sogar eine neue Mausrad-API dazu.</p>
        <p>Statt das weiter zu vermuten, misst /cell klick es jetzt:</p>
        <p>• ob loadstring_untainted vorhanden ist,</p>
        <p>• ob ein leeres Snippet auf einem eigenen SecureHandlerBaseTemplate tatsaechlich uebersetzt wird (SecureHandlerExecute in pcall),</p>
        <p>• und was daraus fuer Mausrad und Tastatur folgt.</p>
        <p>Steht dort „vorhanden / ja / ja“, ist die Sperre auf diesem Client falsch und kann fallen. klickdiagnose_dry.lua prueft beide Lagen, gegengeprueft.</p>
        <br/>
        <h1>f1.48.0</h1>
        <p>### Einzeltasten-Assistent wieder entfernt</p>
        <p>Auf Wunsch raus. Der Grund, warum er nicht taugt, ist nicht die Technik -- die Belegung kam nachweislich richtig am Knopf an (type1 = action, action = 61) -- sondern was der Assistent tut: Er wirkt immer auf das aktuelle Ziel, nie auf die Einheit unter dem Mauszeiger. Auf den Gruppenrahmen, wo Cell mit /cast [@mouseover] arbeitet, ist er damit wertlos; dafuer muesste der jeweils empfohlene Zauber laufend in einen Makrotext geschrieben werden, was im Kampf verboten ist. Bleibt der Zielrahmen -- zu wenig fuer den Aufwand.</p>
        <p>Entfernt sind: AssistentMoeglich, AssistentenPlatz samt F.AssistentenPlatz/F.AssistentMoeglich, der assistedcombat-Zweig in ApplyClickCastings, die Ereigniswache, die den Leistenplatz nachzog (ACTIONBAR_SLOT_CHANGED und drei weitere Ereignisse), der Eintrag im Auswahlmenue samt seinem Filter, die drei Zeilen in /cell klick und die beiden Uebersetzungen. 110 Zeilen weniger in ClickCastings.lua.</p>
        <p>Gespeicherte Belegungen werden beim Laden ausgeraeumt. Das ist kein Beiwerk: assistedcombat ist Cells eigener Name, kein Typ, den Blizzards sicherer Knopf kennt. Bliebe er in der Datenbank stehen, stuende er nach dem Entfernen roh im Attribut und jeder Klick auf diese Taste braeche mit attempt to call a nil value. Core.lua geht darum beim Laden alle Gruppensaetze und den Zielsatz durch und entfernt solche Eintraege.</p>
        <p>### Trockenlaeufe</p>
        <p>assistent_dry.lua ist weg, neu ist assistent_weg_dry.lua: Es prueft, dass weder ClickCastings.lua, Zieldiagnose.lua, Utils.lua noch deDE.lua das Wort noch kennen, dass Core.lua es nur im Ausraeumen nennt, und fuehrt das Ausraeumen selbst aus: Eintraege verschwinden, die uebrigen ruecken nach, Listen ohne Assistenten bleiben unveraendert, und fremde Tabellen (alwaysTargeting haelt Zeichenketten) bleiben unberuehrt. klickdiagnose_dry.lua prueft dieselben Faelle jetzt mit einer gewoehn- lichen Aktion. Gegengeprueft.</p>
        <br/>
        <h1>f1.47.0</h1>
        <p>### Alte Belegungen blieben am Knopf stehen</p>
        <p>Die Messung mit /cell klick zeigte: am Zielrahmen ist der Assistent richtig gesetzt --</p>
        <p>Zielrahmen  type1  gespeichert=assistedcombat  Attribut type1=action  action=61 Assistenten-Platz 61   GetActionInfo(61) = spell / 585 / assistedcombat</p>
        <p>Der Fehler kam dann beim Mittelklick: button = "MiddleButton", also type3 -- eine Taste, die im Zielsatz gar nicht vorkommt. Sie hing trotzdem am Knopf.</p>
        <p>Grund: ClearClickCastings bekam je Knopf nur den eigenen vorherigen Satz. Der grosse Zielrahmen und die Zielrahmen der Mitglieder trugen aber frueher den Gruppensatz (bevor es den Zielsatz gab, f1.44.0). Jede Taste, die nur dort vorkam, wurde nie geloescht und loeste weiter aus -- mit einem Typ, den Blizzards sicherer Knopf nicht mehr erwartet, und genau dann mit attempt to call a nil value in handler.</p>
        <p>Jetzt sammelt UpdateClickCastings die Tasten beider Saetze -- die vorherigen und die neuen -- und loescht diese eine Liste auf jedem Knopf, bevor er seinen Satz bekommt. Altlasten koennen damit nicht entstehen und werden beim naechsten Anwenden entfernt.</p>
        <p>### /cell klick zeigt Altlasten</p>
        <p>Die Diagnose nannte bisher nur Tasten, die im Satz stehen -- die eine, die den Fehler ausloeste, war darum unsichtbar. Sie geht jetzt zusaetzlich alle Maustasten durch (type1..type5 mit allen Modifikator-Kombinationen) und meldet jede gesetzte Taste, die in keinem Satz steht, als ALTLAST.</p>
        <p>### Trockenlaeufe</p>
        <p>Neu klickaltlast_dry.lua: schneidet das Sammeln aus ClickCastings.lua und prueft, dass beide vorherigen und beide neuen Saetze eingehen, dass die Eintraege die Form haben, die ClearClickCastings liest, dass leere Saetze keine Fehler geben, und dass beide Durchlaeufe dieselbe Liste benutzen. klickdiagnose_dry.lua prueft die Altlast-Meldung mit. Beide gegengeprueft.</p>
        <br/>
        <h1>f1.46.2</h1>
        <p>### /cell klick lief gar nicht -- meine Datei war halb</p>
        <p>Zieldiagnose.lua:48: attempt to call a nil value in function 'Klickdiagnose'</p>
        <p>Mein Fehler beim Ausliefern von f1.46.1, nicht im Spiel: Ein Skript, das die neue Diagnose anhängen sollte, lief auf einen Typfehler -- aber erst, nachdem es die Datei zum Schreiben geöffnet und damit geleert hatte. Der zweite Anlauf las dann die leere Datei und schrieb nur den neuen Teil. Damit fehlten Sagen, Zeile und die ganze Zieldiagnose; /cell klick brach in seiner ersten Zeile ab, und /cell ziel hätte es auch getan.</p>
        <p>Die Datei ist aus dem Stand vor f1.46.1 wiederhergestellt und trägt beide Diagnosen; 217 Zeilen waren weg und sind wieder da.</p>
        <p>klickdiagnose_dry.lua prüft jetzt zusätzlich, dass die Datei beide Diagnosen und ihre gemeinsamen Helfer enthält und dass die Helfer davor stehen. Die kaputte Fassung von f1.46.1 fällt damit durch -- gegengeprüft mit genau dieser Fassung.</p>
        <br/>
        <h1>f1.46.1</h1>
        <p>### /cell klick -- Diagnose statt Messbefehl</p>
        <p>Gemeldet: der Einzeltasten-Assistent tut auf dem Zielrahmen nichts, und beim Linksklick darauf kam</p>
        <p>SecureTemplates.lua:342: attempt to call a nil value self = CellTargetFrameUnitButton, unit = "target", button = "LeftButton"</p>
        <p>Blizzards sicherer Knopf sucht zum gesetzten type einen Behandler; findet er keinen, ist dieser nil und der Aufruf bricht genau so ab. Es steht also ein Typ im Attribut, den das Spiel nicht kennt -- assistedcombat ist Cells eigener Name und darf dort nie landen, der Knopf braucht action und den Platz auf der Aktionsleiste.</p>
        <p>Nachsehen ging bisher nur mit /run, und die Chat-Eingabe schneidet dort bei 255 Zeichen ab -- schon der zweite abgebrochene Messbefehl in diesem Projekt. Darum gibt es jetzt /cell klick. Die Ausgabe nennt</p>
        <p>• ob der Assistent auf dieser Version ueberhaupt moeglich ist,</p>
        <p>• auf welchem Platz der Aktionsleiste er liegt und was GetActionInfo dort meldet,</p>
        <p>• welcher Gruppensatz gilt (common oder die Spezialisierung),</p>
        <p>• und je Taste beider Saetze die gespeicherte Belegung neben dem tatsaechlich gesetzten Attribut samt spell/action/macrotext/item.</p>
        <p>Damit ist in einer Zeile zu sehen, ob die Belegung am Knopf ankommt oder ob der Rohtyp dort steht.</p>
        <p>### Neuer Trockenlauf</p>
        <p>klickdiagnose_dry.lua schneidet die vier Funktionen aus Zieldiagnose.lua und prueft sieben Faelle mit gestellten Knoepfen: Assistent mit Platz, Assistent ohne Platz, der Fehlerfall mit dem Rohtyp im Attribut, ein gewoehnlicher Zauber, eine Modifikatortaste (type-shiftR -&gt; spell-shiftR), eine Klasse ohne Zielsatz und der Befehl in Core.lua. Gegengeprueft.</p>
        <br/>
        <h1>f1.46.0</h1>
        <p>### Indikatoren finden ersetzte Zauber</p>
        <p>Gemeldet: man sieht im Kampf nicht, wie Gebet der Besserung von einem zum anderen springt.</p>
        <p>Nachgesehen in den gespeicherten Daten (CellDB.layouts.default.indicators): Der eigene Indikator führt 70 Auren mit castBy = "me", darunter 17 (Machtwort: Schild) -- 33076 (Gebet der Besserung) steht nicht darin. Auf diesem Heilig-Priester ersetzt das Spiel 17 durch 33076 (GetOverrideSpell, belegt in f1.41.0). Gewirkt wird also der Ersatz, und auf der Einheit liegt dessen Aura -- unter dessen Kennung und dessen Namen. Die Liste suchte nach 17 und fand nie etwas; auch „nach Namen verfolgen“ half nicht, weil die Aura wie der gewirkte Zauber heißt.</p>
        <p>Dieselbe Lösung wie bei den Klickzaubern (f1.42.0), nur eine Ebene tiefer: F.ConvertSpellTable und F.ConvertSpellTable_WithColor -- die beiden Funktionen, aus denen jede Aurenliste eines Indikators ihre Nachschlagetabelle baut -- tragen zu jeder Kennung auch deren Ersatz ein, mit demselben Rang und derselben Farbe. Steht der Ersatz schon selbst in der Liste, behält er seinen eigenen Rang. Das gilt für alle eigenen Indikatoren, auch die des Zielrahmens, und in beiden Betriebsarten (nach Kennung und nach Namen).</p>
        <p>Beim Spezwechsel kann sich ändern, welcher Zauber welchen ersetzt. Darum baut Indicators/Custom.lua die Aurentabellen bei SpecChanged neu.</p>
        <p>Wer 33076 lieber selbst einträgt, kann das weiterhin tun -- der eigene Eintrag gewinnt.</p>
        <p>### Neuer Trockenlauf</p>
        <p>aurenersatz_dry.lua schneidet beide Umwandlungsfunktionen aus Utils.lua und prüft sieben Fälle: Ersatz kommt dazu, eigener Eintrag hat Vorrang, ohne Ersetzung bleibt alles wie es war, Namensliste, Farbliste nach Kennung und nach Namen, und der Neuaufbau beim Spezwechsel. Beide Gegenproben schlagen fehl.</p>
        <br/>
        <h1>f1.45.2</h1>
        <p>### Die Ziehpille über dem Zielrahmen ist weg</p>
        <p>Das kleine Kästchen über dem Zielrahmen (CellTargetFrameAnchor mit dem Zielkreuz-Symbol) hatte seit der neuen Verankerung keinen Zweck mehr: Beim Loslassen rechnete VersatzSichern die Lage gegen den Gruppenblock zurück, was bei attachTo = "PLAYER" -- jetzt die Voreinstellung -- gar nicht mehr stimmt. Ziehen hätte den Rahmen also verstellt statt verschoben.</p>
        <p>Entfernt sind damit: der Ankerrahmen, der Hover-Rahmen samt Verblassen, der Verschiebeknopf mit Tooltip, VersatzSichern und die beiden Ziehskripte, dazu UpdateMenu (es tat nur noch das Sperren und Verblassen der Pille) und die Zeile Cell.MenuePille = MenueKnopf in MainFrame.lua, die niemand mehr braucht. Der Tooltip am Haken „Zielrahmen anzeigen“ nennt kein Links-Ziehen mehr.</p>
        <p>Position einstellen geht weiterhin in Layouts &gt; Ziel: Seite und die beiden Versatzregler. Eine freie Position gab es ohnehin nie.</p>
        <p>### Trockenläufe</p>
        <p>zielanker_dry.lua prüft jetzt, dass UpdatePosition nur noch einen Rahmen stellt und dass weder anchorFrame noch mover in der Datei vorkommen; kampf_dry.lua zählt entsprechend eine statt zwei Stellungen. Gegengeprüft: ein wieder eingefügter Ankerrahmen fällt durch.</p>
        <br/>
        <h1>f1.45.1</h1>
        <p>### „Am eigenen Rahmen“ ist jetzt die Voreinstellung</p>
        <p>Begründung des Nutzers: es gibt keinen Grund, das eigene Ziel irgendwo anders in der Gruppe zu platzieren als neben der eigenen Zeile. Also steht attachTo in Layout_Defaults nicht mehr auf "BOTTOM", sondern auf "PLAYER".</p>
        <p>Das gilt für neu angelegte Layouts. Bereits gespeicherte Layouts behalten ihre Einstellung -- gespeicherte Werte werden nicht überschrieben; dort ist der Eintrag in Layouts &gt; Ziel &gt; „Seite an der Gruppe“ umzustellen.</p>
        <p>### Vorschau eines fremden Layouts</p>
        <p>Beim Bearbeiten eines Layouts, das gerade nicht benutzt wird, zeichnet die Vorschau den Zielrahmen selbst, weil es keinen echten Rahmen zum Nachzeichnen gibt. Diese Rechnung kannte "PLAYER" nicht und fiel auf „unten“ zurück -- mit der neuen Voreinstellung wäre das der Regelfall gewesen. Sie benutzt bei "PLAYER" jetzt die Mitgliedsseite: der erste Knopf der Vorschau sitzt an derselben Ecke wie der eigene, also dieselbe Rechnung.</p>
        <p>### Trockenlauf</p>
        <p>zielanker_dry.lua prüft jetzt zwölf Fälle: dazu den Vorgabewert in Layout_Defaults und drei Fälle der Vorschaurechnung (PLAYER rechts, PLAYER links, BOTTOM unverändert). Beide Gegenproben schlagen fehl, wenn man die Änderung zurücknimmt.</p>
        <br/>
        <h1>f1.45.0</h1>
        <p>### Der Zielrahmen kann am eigenen Gruppenrahmen hängen</p>
        <p>Gemeldet: beim Anvisieren der eigenen Person erscheine der Zielrahmen nicht am eigenen Gruppenrahmen, sondern oben bei der ersten Zeile.</p>
        <p>Nachgelesen in den gespeicherten Daten -- diesmal mit Lua statt mit Textsuche, nachdem ich die Datei zweimal falsch gelesen hatte:</p>
        <p>layouts.default.target: enabled = true, attachTo = "RIGHT", offset = -85/-5, size = 160x60 memberTargets = true, petTargets = true, memberSide = "RIGHT"</p>
        <p>Der Rahmen oben ist also der große Zielrahmen. Er hing bisher immer am Gruppenblock: UpdatePosition setzt ihn an die obere linke Ecke von mainFrame, um die Gruppenbreite nach rechts versetzt -- also oben rechts an der Gruppe, und damit neben der ersten Zeile. Daran ändert sich nichts durch Umsortieren; der Block bleibt der Block.</p>
        <p>Die Ankerwahl in Layouts &gt; Ziel kennt jetzt einen fünften Eintrag: „Am eigenen Rahmen" (attachTo = "PLAYER"). Damit hängt der große Zielrahmen nicht mehr am Block, sondern am eigenen Gruppenknopf -- auf derselben Seite wie die Zielrahmen der Mitglieder, damit alle in einer Flucht liegen. Er wandert mit, wenn die Sortierung die eigene Zeile verschiebt: der Takt vergleicht, an welchem Knopf er zuletzt hing, und stellt ihn bei einem Wechsel neu.</p>
        <p>Findet sich kein eigener sichtbarer Gruppenknopf -- etwa im Fahrzeug oder während die Rahmen versteckt sind -- fällt er auf die bisherige Verankerung am Block zurück, statt irgendwo zu landen.</p>
        <p>Die vier alten Einträge (Oben, Unten, Links, Rechts) verhalten sich unverändert.</p>
        <p>### Neuer Trockenlauf</p>
        <p>zielanker_dry.lua schneidet EigenerKnopf und UpdatePosition aus der echten Datei und prüft zehn Fälle: alle vier Seiten mit ihren Ankerpunkten und Vorzeichen, die Ziehpille, der Rückfall ohne eigenen Knopf, ein verborgener eigener Knopf, die alten Seiten am Block, Kampfsperre, und dass weder der große Rahmen selbst noch ein Zielrahmen eines Mitglieds als „eigener Knopf" durchgeht. Dreimal gegengeprüft.</p>
        <br/>
        <h1>f1.44.1</h1>
        <p>### Zielrahmen der Mitglieder klebten nach einem Umsortieren am falschen Knopf</p>
        <p>Gemeldet mit Video: in einer Begleiter-Instanz zeigte der kleine Zielrahmen neben dem ersten Mitglied das eigene Ziel — beim Umschalten auf ein anderes Ziel wechselte er mit. Gemessen auf dem Client:</p>
        <p>1 party1 party1target     richtig 2 party3 party3target     richtig 3 party4 party4target     richtig 4 party2 party2target     richtig 5 player party4target     &lt;- eigener Knopf, fremde Einheit</p>
        <p>Der Nutzer hatte die Reihenfolge der Gruppe geändert und zuvor ganz oben gestanden. Genau da liegt es: der sichere Gruppen-Header verteilt die Einheiten neu auf die Knöpfe, dabei feuert aber kein GROUP_ROSTER_UPDATE. MitgliederNachziehen lief also nicht — und selbst wenn es läuft, liest es direkt nach dem Ereignis noch den alten Stand, weil der Header die Zuordnung erst danach setzt.</p>
        <p>Der Zielrahmen behielt dadurch die Einheit des Mitglieds, das vorher auf diesem Knopf stand. Aufgefallen ist es nicht, weil der Takt bisher nur nach fehlenden Rahmen suchte (not mitglieder[gk]) — ein vorhandener mit veralteter Einheit war für ihn in Ordnung.</p>
        <p>Er vergleicht jetzt zusätzlich die Einheit jedes vorhandenen Rahmens mit der, die er haben müsste, und zieht nach. Das heilt jede Ursache, auch die, für die es gar kein Ereignis gibt: Umsortieren, Rollenwechsel, ein Mitglied, das den Platz wechselt. Spätestens eine Vierteltakt-Sekunde später stimmt es wieder; die bestehende Zwei-Sekunden-Sperre verhindert weiterhin, dass der Takt sich an etwas dauerhaft Unerzeugbarem festläuft.</p>
        <p>### Neuer Trockenlauf</p>
        <p>mitgliedsziel_dry.lua schneidet IstMitglied, ZielEinheit und die Taktprüfung aus der echten Datei und fährt neun Fälle: sauber, der gemessene Fall (eigener Knopf mit party4target), der umgekehrte, ein fehlender Rahmen, abgeschaltet, versteckt, großer Zielrahmen an, Begleiter mit und ohne Wunsch, verborgener Knopf. Zweimal gegengeprüft — mit entfernter Einheitsprüfung fallen genau die beiden neuen Fälle durch, mit entfernter Fehlt-Prüfung die beiden alten.</p>
        <br/>
        <h1>f1.44.0</h1>
        <p>### Zielsatz der Klick-Zuweisung: drei Blöcke weniger</p>
        <p>Auf Wunsch umgedreht. In f1.39.0 hatte ich entschieden, Profile, „Immer anvisieren" und „Smarte Wiederbelebung" im Zielsatz auszugrauen statt auszublenden -- mit der Begründung, sonst halte man den Reiter für kaputt und die Höhe springe. Der Hinweissatz daneben sollte das erklären.</p>
        <p>Jetzt sind die drei Blöcke im Zielsatz ganz weg, und der Hinweis mit ihnen.</p>
        <p>Dass kein Loch stehen bleibt, kostet keine Akrobatik: die Liste hängt ohnehin an der Unterkante des Reiters, und der meldet seine Höhe seit f1.40.4 selbst (Cell.ReiterHoeheSetzen). Also rückt die Liste nach oben und das Fenster wird kürzer:</p>
        <p>Gruppe: 44 Profile · 119 die beiden Blöcke · 209 Liste · 685 hoch Ziel:   44 Liste · 520 hoch</p>
        <p>Mitgegangen sind BereichSperren (das Ausgrauen, jetzt ungenutzt), die Hinweiszeile und ihre deutsche Übersetzung.</p>
        <p>Zwei Prüfungen im Trockenlauf standen auf der alten Entscheidung („Bereiche bleiben stehen", „Bereiche werden gesperrt") -- die sagen jetzt das Gegenteil. Dazu zwei neue, die die beiden Reiterhöhen nicht abschreiben, sondern nachrechnen: die Gruppenhöhe muss zu tabHeight in OptionsFrame passen, und im Zielsatz muss die Liste genau auf dem Platz beginnen, den die Satzleiste freilässt. Dreimal gegengeprüft.</p>
        <br/>
        <h1>f1.43.2</h1>
        <p>### Der Hinweis in der Klick-Zuweisung lag quer über zwei Blöcken</p>
        <p>Gemeldet mit Bild: beim Umschalten zwischen Gruppe und Ziel erscheint Text im Hintergrund, mitten in „Immer anvisieren" und „Smarte Wiederbelebung", quer über deren Auswahlfeldern.</p>
        <p>Es war genau ein Satz, nicht mehrere -- die Zeile wird einmal angelegt und nur ein- und ausgeblendet. Sie saß nur an der falschen Stelle: bei 152, während die beiden Blöcke von 119 bis 169 reichen. Also mittendrin. Was wie drei Texte aussah, waren der Hinweis und die beiden „Deaktiviert" der gesperrten Auswahlfelder übereinander.</p>
        <p>Entstanden ist das in zwei Schritten: angelegt wurde die Zeile bei 152, als die Blöcke noch bei 109 bis 159 lagen -- da überlappte sie schon um sieben Punkte, was im Gruppensatz niemandem auffällt, weil sie dort ausgeblendet ist. Mit f1.40.4 rückten die Blöcke auf 119 bis 169, und damit lag sie vollständig darin.</p>
        <p>Die Zeile steht jetzt bei 180, in der Lücke unter den beiden Blöcken. Dafür ist diese Lücke breiter als die übrigen (40 statt 25) und der Reiter 685 statt 670 hoch. Im Gruppensatz bleibt die Lücke leer -- beim Umschalten rückt weiterhin nichts nach, das war der Sinn der Sache.</p>
        <p>### Der Trockenlauf prüft jetzt auch lose Beschriftungen</p>
        <p>Dass das durchgerutscht ist, lag an einer Lücke im Prüfer: reiter_dry.lua kannte nur Blöcke. Ein FontString, der direkt am Reiter hängt, war für ihn unsichtbar -- auch einer, der quer über zwei Blöcken liegt.</p>
        <p>Er sammelt sie jetzt mit: Name, Anker und Schrifthöhe, letztere aus den CreateFont-Aufrufen in Widgets.lua statt abgeschrieben. Steht ein TOPRIGHT-Anker daneben, ist auch die Breite bekannt. Das Rechteck wird gegen jeden Block geprüft. Gegengeprüft: mit der Zeile zurück auf 152 meldet er beide Blöcke, mit ihr auf 215 den Block darunter.</p>
        <br/>
        <h1>f1.43.1</h1>
        <p>### Satzwechsel aus einem anderen Reiter warf einen Fehler</p>
        <p>Gemeldet mit vollständigem Fehlerbericht:</p>
        <p>Indicators.lua:2486: attempt to index local 'i' (a nil value) ... Widgets.lua:992 ... Indicators.lua:1176 ... Utils.lua:3273 SatzMerken ... ClickCastings.lua:890</p>
        <p>Die Kette liest sich rückwärts: In der Klick-Zuweisung wurde der Satz umgestellt, das meldete F.SatzMerken, und der Indikatoren-Reiter zog nach (seit f1.39.0 gilt die Wahl im ganzen Fenster). SatzWaehlen baute dort Vorschau, Liste und Einstellungen neu auf -- obwohl der Reiter gar nicht offen war.</p>
        <p>Und genau das geht nicht: UpdateIndicators steigt in seiner ersten Zeile aus, wenn der Reiter verborgen ist. Die Vorschau behielt also die Indikatoren des alten Satzes, während Liste() schon den neuen meldete. Der anschließende Klick auf den ersten Listeneintrag ruft über die Knopfgruppe für jeden anderen Eintrag einen Rückruf -- und der sucht previewButton.indicators[Name]. Für einen Indikator, den die Vorschau nicht kennt, kam nil zurück. Im Fehlerbericht steht es wörtlich: id=34, i=nil.</p>
        <p>SatzWaehlen merkt sich den neuen Satz jetzt nur und holt den Aufbau beim nächsten Öffnen des Reiters nach -- dasselbe Muster, das F.ReloadIndicatorList für genau diesen Fall schon benutzt. Dazu prüfen beide Rückrufe der Knopfgruppe jetzt, ob es den Indikator überhaupt gibt: für einen, den die Vorschau nicht führt, gibt es nichts zu zeigen und nichts zu verbergen.</p>
        <p>Die Klick-Zuweisung hat dieselbe Bauform, ist aber nicht betroffen -- ihr SwitchSet fasst nur Bedienelemente an, die es nach dem ersten Öffnen dauerhaft gibt, und lädt seine Liste selbst neu.</p>
        <p>### Neuer Trockenlauf</p>
        <p>satzwechsel_dry.lua schneidet SatzWaehlen aus der echten Datei und fährt es zweimal: bei offenem Reiter muss sofort neu aufgebaut werden, bei verborgenem darf nichts angefasst werden -- nur der Satz gemerkt und ein OnShow gesetzt, das beim Öffnen genau einmal nachzieht. Dazu, dass ein von außen angestoßener Wechsel nicht zurückmeldet (sonst drehen sich die Reiter im Kreis). Gegengeprüft; die erste Gegenprobe stellt den alten Zustand her und meldet prompt fünf Fehler.</p>
        <br/>
        <h1>f1.43.0</h1>
        <p>### Buff-Tracker: Symbole auch auf Midnight, und die neuen Spezialisierungen</p>
        <p>Gemeldet: der Buff-Tracker arbeite im Midnight-Zweig nicht richtig, und es seien keine Symbole da, um die zu verfolgenden Buffs einzustellen. Beides stimmte, aus zwei verschiedenen Gründen.</p>
        <p>Die fehlenden Symbole. In RaidTools.lua stand die Zeile mit den Buff-Symbolen hinter if Cell.isVanilla or Cell.isTBC or Cell.isWrath or Cell.isCata or Cell.hasSpellRanks. Auf Midnight trifft nichts davon zu -- also keine Symbole, obwohl BuffTracker.lua dort sechs Buffs mit Symbol und Bezeichnung führt. Dazu passend gab U.GetBuffTrackerDefaults() außerhalb von Forever eine leere Tabelle zurück, EnsureBuffToggles() stieg sofort aus, und abgewählte Buffs wurden nur auf Forever beachtet. Vier Stellen, dieselbe Wache -- alle vier gelten jetzt für jeden Client, der überhaupt eine Buff-Tabelle geladen hat.</p>
        <p>Die kaputte Zuordnung. 12.0 hat je Klasse eine „Standard"-Spezialisierung eingeführt. Gemessen in den SavedVariables dieses Kontos -- Cell selbst hat sie dort hineingeschrieben:</p>
        <p>DRUID 1447 · MAGE 1449 · MONK 1450 · PRIEST 1452 · SHAMAN 1444 · WARLOCK 1454</p>
        <p>Libs/LibSpecData.lua, das mit dem Addon ausgeliefert wird, kennt alle dreizehn (1444–1456 und 1465 für den Rufer) -- requiredBuffs im Buff-Tracker keine einzige. Wer in so einer Spezialisierung steckt, bekam deshalb nur requiredByEveryone; der Klassenbuff (Intelligenz oder Angriffskraft) wurde für ihn nie eingefordert. Dabei fiel noch auf, dass auch Augmentation (Rufer, 1473) seit 10.1.5 fehlt -- eine ganz normale Raid-Spezialisierung.</p>
        <p>Augmentation steht jetzt in der Tabelle. Für alles Unbekannte gibt es einen Rückfall über die Klasse:</p>
        <p>MAGE · WARLOCK · PRIEST · EVOKER                    -&gt; intellect WARRIOR · ROGUE · DEATHKNIGHT · DEMONHUNTER · HUNTER -&gt; attackPower</p>
        <p>Druide, Schamane, Mönch und Paladin stehen bewusst nicht darin: dort entscheidet die Spezialisierung, und eine falsche Forderung ist schlechter als keine. Dass die neun anderen eindeutig sind, ist nicht geraten, sondern geprüft: für jede von ihnen steht jede bekannte Spezialisierung in requiredBuffs auf demselben Wert.</p>
        <p>### Neuer Trockenlauf</p>
        <p>bufftracker_dry.lua liest Libs/LibSpecData.lua und requiredBuffs gegeneinander: Steht jede Spezialisierung entweder in der Tabelle oder unter dem Rückfall? Ist der Rückfall je Klasse mit der Tabelle einig? Sind die vier zwiespältigen Klassen wirklich zwiespältig und bleiben draußen? Dazu die vier Wachen und Augmentation. Fünfmal gegengeprüft.</p>
        <p>Eine Spezialisierung bleibt offen: 1478 („Abenteurer") trägt classId 14 -- eine Klasse, die Cell sonst nirgends führt. Zur Laufzeit entscheidet UnitClassBase, und eine unbekannte Klasse bekommt bewusst keine Forderung.</p>
        <br/>
        <h1>f1.42.0</h1>
        <p>### Die Klickzauber-Liste kennt jetzt Ersetzungen</p>
        <p>f1.41.0 hat nur gesagt, dass etwas ersetzt wird. Richtig ist, es gar nicht erst anzubieten -- und ein Eintrag in der Liste war schlicht falsch.</p>
        <p>Der Datenfehler. Warcraft Wiki, Patch 12.0.0 vom 20.01.2026, zu Gebet der Besserung: „Now a level 11 Holy ability (was a row 2 class talent) and replaces [Power Word: Shield]." Machtwort: Schild ist seitdem Diszi-eigen (die Diszi-Kernpassive 1256903 führt es auf). In Cells Tabelle stand es aber unter common, also für alle drei Spezialisierungen -- und auf Heilig wirkte die Taste deshalb das Gebet. Es steht jetzt unter [256], mit der Quelle als Kommentar daneben.</p>
        <p>Der allgemeine Teil. Eine gepflegte Tabelle kann das nicht lösen: Ersetzungen hängen an Spezialisierung und Talenten, nicht an der Klasse, und sie ändern sich mit jedem Aufbau. F.GetClickCastingSpellList fragt deshalb jetzt bei jedem Eintrag F.ErsetzenderZauber (aus f1.41.0) und tauscht den Zauber gegen seinen Ersatz -- Kennung, Name und Symbol. Was dabei doppelt wird, fällt raus: Heilig sieht „Gebet der Besserung" einmal und Machtwort: Schild gar nicht, ohne dass jemand eine Liste pflegen muss. Das gilt für jede Klasse und jeden Talentaufbau.</p>
        <p>Der graue Pfeil aus f1.41.0 bleibt dort, wo er hingehört: an einer bereits gespeicherten Belegung. Eine bestehende Belegung wird nicht stillschweigend umgeschrieben -- sie steht mit „&gt; &lt;Ersatz&gt;" da, und man entscheidet selbst.</p>
        <p>Nebenbei aufgeräumt. Die Gültigkeitsprüfung sammelte Indizes und entfernte sie rückwärts mit tremove -- das setzt voraus, dass pairs über ein Feld aufsteigend läuft, was Lua nirgends zusichert. Jetzt wird die Liste in einem Durchgang neu aufgebaut: ohne Rohwerte, ohne Doppelte, ohne Annahme über die Reihenfolge.</p>
        <p>### Neuer Trockenlauf</p>
        <p>klickliste_dry.lua lädt die echte Datei gegen eine Attrappen-Umgebung und ruft F.GetClickCastingSpellList für Diszi, Heilig und Schatten: kein Machtwort: Schild auf Heilig und Schatten, eines auf Diszi, der Ersatz genau einmal. Dazu ein Fall, in dem ein Zauber einen anderen aus derselben Liste ersetzt -- erst der deckt Tausch und Doppeltenfilter wirklich ab. Die erste Fassung des Tests tat das nicht: beide Gegenproben liefen grün durch, weil nach dem Datenfix auf Heilig gar kein ersetzter Zauber mehr vorkam.</p>
        <br/>
        <h1>f1.41.0</h1>
        <p>### Ersetzte Zauber werden sichtbar, und die Forever-ID-Tabelle bleibt auf Forever</p>
        <p>Gemeldet: im Midnight-Zweig schienen die Zauber-Kennungen nicht zu stimmen -- „Machtwort: Schild" und „Gebet der Besserung" lösten beide das Gebet aus und zeigten beide dessen Symbol.</p>
        <p>Nachgemessen auf dem Client (/run ... C_Spell.GetOverrideSpell):</p>
        <p>17    F.GetSpellInfo "Machtwort: Schild"    Override 33076 33076 F.GetSpellInfo "Gebet der Besserung"  Override 33076 2061  F.GetSpellInfo "Blitzheilung"         Override 2061</p>
        <p>Die Kennungen in der Datenbank waren also richtig (17, 33076, 2061 standen genau so in den gespeicherten Belegungen). Das Spiel selbst ersetzt auf diesem Priester Machtwort: Schild durch Gebet der Besserung. Zwei Sätze aus Blizzards eigener Dokumentation zu C_Spell.GetSpellInfo erklären beide Hälften des Bildes:</p>
        <p>• „Using name will always check for an override on that spell" -- Cell baut seine Klickzauber als Makro (/cast [@mouseover,nodead] &lt;Name&gt;), und ein Name löst die Ersetzung immer mit auf. Beide Tasten wirken deshalb das Gebet. Daran lässt sich nichts ändern: eine Ersetzung ist genau das.</p>
        <p>• „iconID … may be the icon for the overriding spell; see originalIconID" -- Cell nahm iconID und zeigte damit das Symbol des ersetzenden Zaubers neben dem Namen des eigenen. Genau das sah nach einer falschen Kennung aus.</p>
        <p>Zwei Änderungen daraus:</p>
        <p>F.GetSpellInfo gibt jetzt originalIconID zurück. Bild und Beschriftung gehören zusammen -- wo „Machtwort: Schild" steht, steht künftig auch dessen Symbol.</p>
        <p>Und das Wichtigere: die Ersetzung wird benannt. In der Belegungsliste und schon in der Auswahlliste steht hinter dem Zauber in Grau, was statt seiner gewirkt wird:</p>
        <p>Machtwort: Schild &gt; Gebet der Besserung</p>
        <p>Dafür gibt es F.ErsetzenderZauber(id) in Utils.lua (C_Spell.GetOverrideSpell, in pcall, ohne die API schweigt es). Damit sieht man beim Belegen, dass die Taste etwas anderes tun wird, statt es im Kampf zu merken.</p>
        <p>### Nebenbefund: die Forever-ID-Tabelle wirkte auch auf Midnight</p>
        <p>Bei der Suche aufgefallen: Defaults/Indicator_ForeverSpellIds.lua wird über LoadDefaults.xml auf beiden Retail-Clients geladen. Die Tabelle ist aber auf dem Forever-Client gemessen -- klassische Rang-Kennungen (Vanilla bis Wrath) und 29 Forever-eigene ab 1200000. Und genau dieser hohe Bereich ist auf Midnight in Benutzung: die Schlachtzug-Zauber in RaidDebuffs_Midnight.lua liegen zwischen 1201553 und 1287702, der nächste Nachbar zu einer Forever-ID ist 25 Kennungen entfernt. Dort bedeuten dieselben Zahlen also andere Zauber, und der Aurencontainer sammelte Fremdes unter „Baumrinde" oder „Verwandlung" ein.</p>
        <p>I.GetForeverSpellIds gibt außerhalb von Forever jetzt nur noch die Kennung selbst zurück -- dieselbe Wache wie überall sonst, Cell.hasSpellRanks. Der Zähler in der Diagnose meldet dort entsprechend 0, weil er zeigen soll, was wirkt, nicht was in der Datei steht.</p>
        <p>### Neue Trockenläufe</p>
        <p>ersetzung_dry.lua (der Helfer gegen eine nachgebaute API, einschließlich einer, die wirft, plus die beiden Oberflächenstellen) und zauberids_dry.lua (die Tabelle wirkt auf Forever, nicht auf Midnight; die hohen Kennungen stehen in keiner Retail-Liste; geladen wird die Datei nur von LoadDefaults.xml). Beide gegengeprüft.</p>
        <br/>
        <h1>f1.40.4</h1>
        <p>### Gleiche Abstände im ganzen Reiter, und der Tipp ist weg</p>
        <p>Drei Punkte gemeldet: „Layout" und „Gruppenfilter" säßen zu eng an der Zeile „Bearbeiten:", „Layout Setup" habe oben weniger Abstand als unten, und die Tipp-Zeile könne ganz verschwinden.</p>
        <p>Die Satzleiste. Unter ihr lagen 12 Punkte bis zum ersten Block. Die Karte hinter einem Block ragt aber 8 Punkte über dessen Oberkante hinaus -- sichtbar blieben also 4, während zwischen zwei Karten 11 bleiben (25 minus 8 oben, 6 unten). Cell.LEISTE_UNTEN steht jetzt auf 19, womit auch unter der Leiste 11 sichtbar sind. Alle Blöcke der drei Reiter mit Satzleiste rücken um 7 nach unten, die Reiterhöhen mit ihnen.</p>
        <p>Der Abstand unter „Layout Setup". Seit f1.40.3 wächst die Karte mit der Seite -- die untere Reihe stand aber weiter auf ihrem festen Platz. Auf der Gruppenseite klafften dort 71 Punkte, über der Karte 25. „Leisten Ausrichtung" und „Verschiedenes" hängen jetzt an der Unterkante der Karte (25 darunter) und rücken mit, und der Reiter meldet seine Höhe je Seite:</p>
        <p>Gruppe 554 · Begleiter 600 · NPC 578 · Spotlight 578 · Ziel 539</p>
        <p>Dafür gibt es Cell.ReiterHoeheSetzen(reiter, hoehe) in OptionsFrame.lua -- dasselbe, was „Werkzeuge" schon für seine Unterseiten tat, jetzt als benannte Funktion. Damit bleibt unten kein leerer Streifen stehen, und keine Lücke ist größer als die anderen.</p>
        <p>Die Tipp-Zeile („Jedes Layout hat seine eigene Positionseinstellung") ist entfernt.</p>
        <p>Nebenbefund in der Klick-Zuweisung. Der neue Blockparser des Trockenlaufs löst jetzt auch Blöcke auf, die an einem anderen Block oder an der Unterkante des Reiters hängen -- und fand dabei „Aktuelles Profil": der Block saß bei x = 5 statt 16, also 11 Punkte weiter links als jeder andere, mit 5 statt 25 Punkten Abstand nach unten. Behoben; die beiden Blöcke darüber stehen jetzt ebenfalls im 25er-Raster. Der Reiter ist 670 hoch.</p>
        <p>Offen bleibt der Indikatoren-Reiter: dort steht die linke Spalte bewusst in einem 5er-Raster. Wenn das stören soll, gehört es in einen eigenen Schritt.</p>
        <br/>
        <h1>f1.40.3</h1>
        <p>### Die Karte "Layout Setup" passt sich der Seite an</p>
        <p>Gemeldet: der Layouts-Reiter solle ebenfalls aufgeräumt werden. Auf dem Bild war unter der letzten Reglerreihe ein leerer Streifen zu sehen, und der Abstand unter "Layout Setup" war sichtbar größer als der darüber.</p>
        <p>Nachgemessen (seitenhoehe_dry.lua, das die Ankerketten aus der echten Datei aufrollt) war es schlimmer als es aussah. Die Karte war auf allen fünf Seiten gleich hoch -- 290 Punkte --, der Inhalt aber nicht:</p>
        <p>Seite        Inhalt bis   Luft Gruppe          260        30 Begleiter       306       -16     &lt;- hing aus der Karte heraus NPC             284         6 Spotlight       284         6 Ziel            245        45</p>
        <p>Die Begleiterseite trägt zwei Haken mehr als die Gruppenseite ("Gleiche Größe wie Hauptrahmen" und "Gleiche Anordnung ..."), und die schieben die drei Regler um 46 Punkte nach unten. Dadurch standen die unteren Regler der Begleiterseite 16 Punkte außerhalb der Kartenfläche, während die Zielseite 45 Punkte leer stehen ließ. Eine einzige Höhe kann beides nicht.</p>
        <p>Die Karte wächst jetzt mit ihrem Inhalt: SEITEN_HOEHE hält je Seite die gemessene Tiefe plus 15 Punkte Luft, SeiteWaehlen setzt sie beim Wechsel. Alle fünf Seiten haben damit denselben Rand nach unten.</p>
        <p>Gruppe 275 · Begleiter 321 · NPC 299 · Spotlight 299 · Ziel 260</p>
        <p>Die untere Reihe ("Leisten Ausrichtung" und "Verschiedenes") rückt auf 488 und steht damit 25 Punkte unter der höchsten Karte -- derselbe Abstand wie zwischen allen anderen Blöcken des Reiters. Der Reiter ist 593 statt 582 hoch.</p>
        <p>Neu dazu: seitenhoehe_dry.lua. Bisher prüfte reiter_dry.lua nur die Blöcke gegeneinander, nicht den Inhalt innerhalb eines Blocks -- deshalb ist der Überhang der Begleiterseite nie aufgefallen. Der neue Trockenlauf löst die Ankerketten jedes Bausteins auf, nimmt die Bausteinhöhen aus Widgets.lua statt sie abzuschreiben, und meldet sowohl zu wenig als auch zu viel Luft. Gegengeprüft mit drei absichtlichen Fehlern.</p>
        <br/>
        <h1>f1.40.2</h1>
        <p>### Allgemein bekommt ein Raster</p>
        <p>Gemeldet: LibGetFrame klebe an den Bloecken darueber, die Anordnung sei unruhig, und in "Sichtbarkeit" sitze das unterste Kaestchen zu dicht am Rand.</p>
        <p>Nachgemessen stimmte alles drei. Die Luecken zwischen den Bloecken waren 35, 60, 25 und 10 Punkte -- vier verschiedene Abstaende in einem Reiter. "Sichtbarkeit" war mit 80 Punkten zu niedrig fuer seine drei Kaestchen (die brauchen 93), und "Spitzname" mit 140 zu niedrig fuer Eingabefeld, Kaestchen und zwei Knoepfe -- "Nickname Blockliste" lag auf der Kante.</p>
        <p>Das Raster jetzt, mit einer einzigen Luecke von 25:</p>
        <p>links                      rechts 5 - 110  Sichtbarkeit      5 - 275  Tooltips 135 - 275  Position 300 - 455  Spitzname       300 - 455  Verschiedenes 480 - 560  LibGetFrame (ueber beide Spalten)</p>
        <p>Damit enden "Position" und "Tooltips" auf derselben Hoehe, "Spitzname" und "Verschiedenes" beginnen und enden gemeinsam, und LibGetFrame hat denselben Abstand nach oben wie alle anderen. Der Reiter ist 585 statt 535 hoch.</p>
        <br/>
        <h1>f1.40.1</h1>
        <p>### Gleiche Hoehe in einer Reihe</p>
        <p>"Cell" und "Effekte" stehen nebeneinander, waren aber verschieden hoch (140 und 160) -- dadurch begann die zweite Reihe links und rechts auf verschiedener Hoehe. Beide sind jetzt 160 hoch, und die zweite Reihe beginnt beidseitig bei 190. "Cell" braucht die zusaetzlichen zwanzig Punkte nicht, sein Inhalt steht jetzt etwas luftiger -- das faellt weniger auf als ein Versatz zwischen den Spalten.</p>
        <p>Im Reiter "Allgemein" waren "Spitzname" (130) und "Verschiedenes" (140) ebenfalls knapp ungleich; beide stehen jetzt auf 140.</p>
        <p>reiter_dry.lua sieht sich Reihen jetzt an: Bloecke, die auf derselben Hoehe beginnen, sollten gleich hoch sein. Das ist allerdings kein Fehler, sondern ein Hinweis -- manchmal ist es gewollt, etwa im Aussehen-Reiter, wo links ein hoher Block steht und rechts zwei kurze untereinander. Der Trockenlauf zaehlt diese Faelle und nennt sie, bricht aber nicht ab; entscheiden muss das ein Blick auf den Bildschirm.</p>
        <p>Zwei Hinweise bleiben bewusst stehen:</p>
        <p>• Aussehen: "Einheit Taste Stil" (440) neben "Schwaechungsfarben" (85). Darunter steht rechts noch die Reichweitenpruefung; der Rest ist Luft.</p>
        <p>• Allgemein: "Sichtbarkeit" (80) neben "Tooltips" (270). Links folgen zwei weitere Bloecke, rechts einer -- die Spalten sind unterschiedlich gestaffelt.</p>
        <br/>
        <h1>f1.40.0</h1>
        <p>### Aussehen geht in die Breite</p>
        <p>Gemeldet: "Ueberschild Textur" stand auf der Unterkante seines Blocks, und der Reiter sei ohnehin sehr lang.</p>
        <p>Beides stimmte. Der Block "Einheit Taste Stil" war mit 410 Punkten zu niedrig fuer seine letzte Zeile -- jetzt 440. Und der ganze Reiter war mit ueber tausend Punkten so lang, dass er auf jedem Bildschirm scrollte.</p>
        <p>Das Fenster hat jetzt eine Breite je Reiter. Bisher waren es ueberall 500; tabWidth in OptionsFrame.lua traegt Ausnahmen, und Anordnen setzt sie beim Reiterwechsel -- Huelle, Kopfzeile und Seitenleiste haengen daran und gehen mit. Wer nichts eintraegt, bleibt bei 500; nur "Aussehen" steht auf 984, also zwei Spalten zu 468 plus Raender.</p>
        <p>Die Bloecke verteilen sich so:</p>
        <p>• links Cell und Einheit Taste Stil,</p>
        <p>• rechts Effekte, Schwaechungsfarben und Reichweitenpruefung.</p>
        <p>Aus 1045 Punkten Laenge werden 640. Der Reiter passt damit ohne Scrollen auf jeden gaengigen Bildschirm.</p>
        <p>reiter_dry.lua kennt die Breite jetzt auch: Sie wird aus tabWidth gelesen, die Randregel laesst in einem breiten Reiter die zweite Spalte bei 500 zu, und "ragt rechts hinaus" rechnet gegen die wirkliche Breite statt gegen feste 484. Gegenprobe gemacht: ein zu schmaler Reiter meldet drei Bloecke, ein zu niedriger den Block, der unten herausfaellt.</p>
        <br/>
        <h1>f1.39.2</h1>
        <p>### Positionsfehler in Allgemein und Aussehen</p>
        <p>Mit Bildern gemeldet. Vier Dinge, drei davon aelter als der Umbau von gestern.</p>
        <p>Allgemein: die unteren Bloecke standen 11 Punkte zu weit links. Oben 16 und 258, unten 5 und 256 -- deshalb ragten "Eigene Spitznamen", "Nickname Blockliste" und der Knopf in "LibGetFrame" links aus der Flucht. Alle vier auf 16 beziehungsweise 258.</p>
        <p>Aussehen, Reichweitenpruefung: die Beschriftung lag auf der Titellinie. SetLabel setzt den Text eines Auswahlfeldes ueber das Feld; bei y = -27 landete er auf der Linie der Flaeche, die bei -17 sitzt. Die beiden Reihen stehen jetzt auf -40 und -85.</p>
        <p>Aussehen, Schwaechungsfarben: "Krankheiten" stiess an den naechsten Waehler. Der Text eines Farbwaehlers zaehlt nicht zu seiner Breite, der Abstand von 95 reichte fuer die deutschen Woerter nicht. Jetzt 105. Dazu war die Flaeche mit 60 Punkten zu niedrig fuer ihre zwei Reihen -- "Blutung" ragte unten heraus; sie ist jetzt 85 hoch, und die Luecken zwischen allen Bloecken des Reiters sind einheitlich 25 (vorher 15 und dreimal 25).</p>
        <p>**Zwei Bloecke hiessen miscPane.** In General.lua trugen der Block "Verschiedenes" und der Block "LibGetFrame" denselben Namen. Beim Nachmessen wurden sie dadurch verwechselt. Der zweite heisst jetzt libGetFramePane.</p>
        <p>### Der Pruefer misst jetzt alle Reiter</p>
        <p>reiter_dry.lua kannte bisher nur Layouts, Indikatoren und Klick-Zuweisung. Jetzt auch Allgemein und Aussehen -- und er kennt drei Schreibweisen des Ankers statt zwei, sonst sieht er die Haelfte der Bloecke nicht. Neue Regel: Ein Auswahlfeld mit Beschriftung braucht mindestens 40 Punkte Abstand nach oben, sonst liegt sein Text auf der Titellinie.</p>
        <p>Gegenprobe gemacht, und sie hat sich gelohnt: Beim ersten Versuch meldete der Pruefer mit den alten, falschen Werten nichts -- seine Muster passten auf die tatsaechlichen Schreibweisen gar nicht. Erst nach der Korrektur meldet er beide Stellen namentlich und mit Zahlen. Ein Trockenlauf, der schweigt, ist kein Beweis; er muss den Fehler, den er finden soll, auch wirklich finden.</p>
        <br/>
        <h1>f1.39.1</h1>
        <p>### Die Zielseite ragte aus dem Fenster</p>
        <p>Gemeldet mit Bild: "Ziele der Mitglieder" und "Ziele der Begleiter" liefen samt Beschriftung ueber den rechten Rand.</p>
        <p>Mein Fehler, und zwar schon aus f1.35.0: Die Seite ist 468 breit, drei Reglerspalten zu 117 passen nur mit 5 / 180 / 345 hinein. Die dritte stand auf 355 -- die Dropdowns ragten damit um vier Bildpunkte hinaus, die beiden Kaestchen darueber um ein Vielfaches, weil eine Beschriftung wie "Ziele der Mitglieder" mehr als die restlichen 113 Bildpunkte braucht.</p>
        <p>• Die dritte Reglerspalte steht jetzt auf 345 (345 + 117 = 462).</p>
        <p>• Die beiden Kaestchen sitzen in der oberen Haelfte in einer zweiten, breiten Spalte bei 250; rechts davon sind bis zum Rand 213 Bildpunkte frei.</p>
        <p>reiter_dry.lua prueft das jetzt mit: Aus jedem CreateDropdown(flaeche, breite) und CreateSlider(text, flaeche, min, max, breite, ...) wird die Breite gelesen und gegen die Flaeche gerechnet -- wer rechts hinausragt, faellt auf. Fuer Kaestchen geht das nicht, ihre Beschriftung steht nirgends im Code; dort gilt die Faustregel aus dem gemessenen Fall: ab 300 bleibt fuer einen deutschen Text zu wenig uebrig.</p>
        <p>Gegenprobe gemacht: Mit den alten Werten meldet der Trockenlauf beide Stellen, mit den neuen keine.</p>
        <br/>
        <h1>f1.39.0</h1>
        <p>### Eine Frage, eine Stelle</p>
        <p>Drei Reiter fragen dasselbe -- welchen Rahmensatz bearbeite ich gerade? -- und jeder fragte es woanders: in den Layouts in der Kopfzeile eines Blocks ganz unten, in den Indikatoren mitten in der Vorschauflaeche, in der Klick-Zuweisung rechts in der Profilzeile. Dazu zwei Wortpaare fuer dieselbe Sache: "Haupt/Ziel" gegen "Gruppenrahmen/Zielrahmen".</p>
        <p>Die Satzleiste. Eine Zeile ganz oben im Reiter, linksbuendig, in allen drei gleich: Bearbeiten: und dahinter die Knoepfe. Gebaut von einer Funktion, Cell.CreateSatzLeiste in Widgets.lua -- deshalb koennen die drei Leisten gar nicht mehr auseinanderlaufen. Masse als Konstanten daneben: 5 oben, 20 hoch, 12 bis zum ersten Block. Der erste Block eines Reiters beginnt damit ueberall bei -37.</p>
        <p>In den Layouts stehen dort die fuenf Seiten (Gruppe, Begleiter, NPC, Spotlight, Ziel), in den anderen beiden die zwei Saetze. "Haupt" heisst jetzt "Gruppe" -- dasselbe Wort wie in den anderen Reitern. Geaendert hat sich nur die Beschriftung; der gespeicherte Schluessel bleibt main, niemand muss sein Layout neu einrichten.</p>
        <p>Nichts verschwindet mehr. In der Klick-Zuweisung wurden im Zielsatz Profilwahl, "immer anvisieren" und die kluge Wiederbelebung ausgeblendet -- wer sie suchte, hielt den Reiter fuer kaputt. Sie bleiben jetzt stehen, ausgegraut und ohne Mausfang, mit einer Zeile daneben, warum. Das haelt nebenbei die Hoehe des Reiters gleich: nichts rueckt nach, nichts springt.</p>
        <p>Die Wahl gilt im ganzen Fenster. Wer in den Layouts auf Ziel steht und zu den Indikatoren wechselt, bleibt beim Ziel. F.SatzMerken und F.GemerkterSatz in Utils.lua halten den Stand, Cell.Fire("SatzGewechselt") sagt es den anderen Reitern; der Reiter, der umgestellt hat, bekommt seine eigene Meldung nicht zurueck.</p>
        <p>Dazu zwei Kleinigkeiten, die dabei abfielen: Die Vorschau der Indikatoren sagt jetzt, was sie zeigt (Vorschau: Gruppe), und rechts in der Leiste steht, wie viele Indikatoren dieser Satz anhat -- die Zahl, die man sonst in der Liste zaehlen muss. Der Vorschaukopf wurde um die freigewordene Zeile flacher.</p>
        <p>Zu den Abstaenden. Alle Bloecke sind um genau den Platz der Leiste nach unten gerueckt (32), die Reiterhoehen in OptionsFrame.lua mit ihnen. Die Abstaende zwischen den Bloecken habe ich nicht angefasst, obwohl sie in den Layouts ungleich sind (25 und 45): Die Inhalte der Bloecke sind relativ zueinander verankert, ihre wirkliche Hoehe steht nirgends im Code. Wer die Luecken zusammenzieht, ohne sie zu sehen, erzeugt genau die Ueberdeckung, die vermieden werden soll. Das gehoert vor einen Bildschirm, nicht in eine Schaetzung.</p>
        <p>Neuer Trockenlauf reiter_dry.lua: Er liest die Bloecke aller drei Reiter samt Lage und Groesse aus dem Code und prueft, dass keiner in die Leiste ragt, keiner aus dem Reiter faellt, keiner den Rand verletzt und sich keine zwei ueberdecken -- dazu, dass jeder Reiter genau eine Leiste baut, die alten Umschalter verschwunden sind, nichts mehr versteckt statt gesperrt wird und alle drei den gemeinsamen Stand melden und auf ihn hoeren.</p>
        <br/>
        <h1>f1.38.0</h1>
        <p>### Auren-Suche ohne AuraUtil</p>
        <p>F.FindAuraById lief ueber AuraUtil.FindAura mit einem Praedikat auf select(13, ...) -- der alten UnitAura-Signatur. Dessen Innenleben ruft eine Funktion, die es auf diesem Client nicht gibt; seit f1.34.6 fing ein pcall den Fehler ab, aber gefunden wurde damit nie etwas.</p>
        <p>Jetzt direkt ueber C_UnitAuras -- die Grundlage, auf der auch AuraUtil arbeitet, nur ohne die FrameXML-Hilfen dazwischen: GetAuraSlots liefert Fortsetzungsmarke und Platznummern, GetAuraDataBySlot die Aura. Die Fortsetzung wird mitgefuehrt, sonst blieben Auren jenseits der ersten Ausgabe ungesehen. Eine geheime Zauberkennung wird uebersprungen statt verglichen -- der Vergleich wuerde werfen.</p>
        <p>Geaendertes Rueckgabeformat: Die Funktion gibt jetzt die Aura-Tabelle zurueck (duration, expirationTime, spellId ...), nicht mehr die alte UnitAura-Reihe. Der eine Aufrufer, der select(5, ...) benutzte (Kampfwiederbelebung in StatusIcon.lua), ist mitgezogen. Der zweite Rueckgabewert "gesperrt" bleibt, damit "liegt nicht an" und "darf ich nicht wissen" unterscheidbar sind.</p>
        <p>### F.IsSpellReady rechnete ungeschuetzt</p>
        <p>Beim Nachsehen fiel etwas auf, das nicht auf der Liste stand: F.GetSpellCooldown nutzt laengst C_Spell.GetSpellCooldown und faellt nur auf alten Clients auf die globale Funktion zurueck -- dort war nichts zu tun. **F.IsSpellReady dagegen** verglich die Rueckgaben ungeprueft (start == 0 or duration == 0, dann start + duration - GetTime()). Sind die Zeiten geheim, wirft schon der erste Vergleich.</p>
        <p>Jetzt zuerst C_Spell.GetSpellCooldownDuration: dessen IsZero ist ein Wahrheitswert, den man lesen darf, auch wenn die Zeiten selbst geheim sind. Der bisherige Weg bleibt darunter stehen, jetzt mit Pruefung -- ohne lesbare Zahlen gilt der Zauber als bereit. Eine falsche Sperre faellt mehr auf als ein Versuch, der ins Leere geht.</p>
        <p>Neuer Trockenlauf auren_dry.lua, 22 Faelle: Aura in der ersten und in einer spaeteren Ausgabe, nicht vorhanden, geheime Kennung, gesperrte Auren, eine werfende API -- dazu Dauer-Objekt mit und ohne Restzeit, geheimes IsZero, der Rueckfall auf Anfang und Dauer, die globale Abklingzeit und alle drei Faelle mit geheimen Zahlen.</p>
        <br/>
        <h1>f1.37.4</h1>
        <p>### Das Tier bleibt neutral -- auch waehrend es uns beisst</p>
        <p>Dritte Messung, dritte Erkenntnis. Mit UnitSelectionType in der Diagnose stand beim angegriffenen Wildtier bei 30% Leben:</p>
        <p>UnitSelectionType  2        UnitReaction  4 UnitIsFriend  false         UnitCanAttack  true</p>
        <p>Beide Quellen bleiben neutral, mitten im Kampf. Das Spiel meint mit "neutral" nicht "kaempft gerade nicht", sondern "greift nicht von sich aus an" -- und das bleibt wahr, auch wenn das Tier zurueckschlaegt. Die Gesinnung aendert sich hier also nie. Wer rot sehen will, muss den Kampf fragen, nicht die Gesinnung. Das war der Denkfehler in f1.37.1 bis f1.37.3.</p>
        <p>Gesinnung hat jetzt eine dritte Stufe: Wo sie NEUTRAL ergibt, wird geprueft, ob die Einheit gegen uns kaempft.</p>
        <p>1. UnitThreatSituation("player", unit) -- steht dort etwas, auch die 0, haben wir einen Platz auf ihrer Bedrohungsliste. Das ist der Beleg. 2. Sonst: Einheit angreifbar und beide im Kampf. Das ist eine Annahme, keine Messung, und sie trifft daneben, wenn in der Naehe ein angreifbares Wesen mit jemand anderem kaempft, waehrend wir selbst kaempfen. Ohne diese Stufe bliebe alles gelb, wo es keine Bedrohungstabelle gibt -- und genau dort stand der Fall.</p>
        <p>Freundliche und feindliche Ziele beruehrt das nicht: Die Stufe greift nur, wo die Gesinnung NEUTRAL lautet.</p>
        <p>/cell ziel zeigt jetzt auch Bedrohungslage und beide Kampfzustaende. Bleibt der Rahmen gelb, steht dort, welche der drei Stufen nicht getragen hat.</p>
        <p>gesinnung_dry.lua um elf Faelle erweitert: Bedrohungslage 0 und 1, nur eine Seite im Kampf, nicht angreifbar, derselbe Weg ueber die Reaktion ohne Auswahlart, und die Gegenprobe, dass ein freundliches Ziel freundlich bleibt.</p>
        <br/>
        <h1>f1.37.3</h1>
        <p>### Die Reaktion aendert sich beim Angriff gar nicht</p>
        <p>Die Diagnose hat es entschieden. Beim angegriffenen Wildtier stand dort:</p>
        <p>UnitSelectionType  --      UnitReaction  4 gemerkte Gesinnung  NEUTRAL UnitIsFriend  false        UnitCanAttack  true fehlende Ereignisse  keine</p>
        <p>Also kein verlorenes Ereignis und kein zu seltener Takt -- UnitReaction meldet schlicht weiterhin 4, auch wenn man das Tier angreift. Zwei Versionen lang habe ich den Melder gesucht, obwohl die Quelle selbst nichts zu melden hatte.</p>
        <p>Blizzards Rahmen wird trotzdem rot, weil er eine andere Quelle benutzt: UnitSelectionType -- dieselbe, aus der auch der Auswahlkreis am Boden seine Farbe nimmt. Die beruecksichtigt den Angriff. Sie steht auf beiden Clients zur Verfuegung (Forever seit 1.60.1, Midnight seit jeher).</p>
        <p>Gesinnung fragt jetzt zuerst dort nach: 0 und 1 feindlich, 2 neutral, 3 bis 8 sowie 13 und 16 freundlich. Was nichts ueber Freund oder Feind sagt -- Kommentator-Ansichten, die Housing-Modi -- wird weitergereicht an UnitReaction und, wenn auch das geheim ist, an UnitIsFriend. Die beiden bisherigen Stufen bleiben also unveraendert darunter stehen.</p>
        <p>/cell ziel zeigt die Auswahlart jetzt mit an, gleich ueber der Reaktion.</p>
        <p>gesinnung_dry.lua um zehn Faelle erweitert: alle Auswahlarten, der Fall um den es geht (Auswahl 0 bei Reaktion 4), und die drei Weiterreichungen bei unbrauchbarer, geheimer oder fehlender Auswahlart.</p>
        <br/>
        <h1>f1.37.2</h1>
        <p>### Die Umfaerbung kam nicht an</p>
        <p>Gemessen statt vermutet: Ein Wildtier draussen, angegriffen, Blizzards eigener Zielrahmen laengst rot -- der Cell-Rahmen blieb gelb. Der Weg aus f1.37.1 ueber UNIT_THREAT_LIST_UPDATE trug also nicht. Das Ereignis bezieht sich auf das Bedrohungssystem, und das laeuft draussen bei einem einzelnen Wildtier nicht; UNIT_FACTION meldet den Wechsel ohnehin nicht.</p>
        <p>Statt ein drittes Ereignis zu suchen, sieht jetzt der Takt nach. Der laeuft pro Knopf ohnehin alle halbe Sekunde: Er vergleicht die Gesinnung mit der gemerkten und faerbt nur, wenn sie eine andere ist. Kosten sind ein UnitReaction-Aufruf je Knopf und halber Sekunde -- und auch das nur fuer Knoepfe, die ueberhaupt eine Gesinnungsfarbe tragen. Alles mit Klassenfarbe hat keine gemerkte Gesinnung und faellt in der ersten Zeile heraus.</p>
        <p>Der Weg ueber die Bedrohungsliste bleibt daneben stehen: Wo er greift, faerbt er sofort statt nach bis zu einer halben Sekunde.</p>
        <p>/cell ziel nennt jetzt die gemerkte Gesinnung und ob UNIT_FACTION oder UNIT_THREAT_LIST_UPDATE auf diesem Client fehlen.</p>
        <p>gesinnung_dry.lua um vier Faelle erweitert: der Takt prueft, vergleicht, braucht eine Einheit und laesst Knoepfe ohne gemerkte Gesinnung aus.</p>
        <br/>
        <h1>f1.37.1</h1>
        <p>### Ein neutrales Ziel wird rot, sobald man es angreift</p>
        <p>Die Gesinnungsfarbe gab es schon -- gruen, gelb, rot aus UnitReaction --, aber sie wurde nach dem Zielwechsel kaum noch nachgerechnet. Greift man ein neutrales Ziel an, wird es feindlich; der Rahmen blieb gelb.</p>
        <p>Das zustaendige Ereignis waere UNIT_FACTION, und es ist auch registriert (Cell braucht es fuer Gedankenkontrolle). Verlassen kann man sich darauf nicht. Was sich beim Angriff dagegen zwangslaeufig aendert, ist die Bedrohungsliste der Einheit -- UNIT_THREAT_LIST_UPDATE wird ohnehin schon empfangen, bisher nur fuer die Bedrohungsanzeige.</p>
        <p>Dort wird jetzt die Gesinnung verglichen: Der Knopf merkt sie sich beim Faerben (self._gesinnung), und nur wenn sie beim Bedrohungswechsel eine andere ist, werden Balken und Name neu gefaerbt. Ohne diesen Vergleich liefe im Kampf bei jedem Knopf staendig eine Neuberechnung mit.</p>
        <p>Was das nicht aendert: In Instanzen ist UnitReaction auf Midnight geheim. Dort entscheidet weiterhin UnitIsFriend, und was nicht nachweislich befreundet ist, gilt als feindlich -- neutral und feindlich sehen dort also beide rot aus. Das ist die Entscheidung aus f1.31.x und bleibt richtig: Gruen war die schlechtere Annahme, genau so erschienen Elitegegner in Instanzen. Die Umfaerbung betrifft damit die Welt draussen, wo die Reaktion lesbar ist.</p>
        <p>Neuer Trockenlauf gesinnung_dry.lua, 18 Faelle: alle acht Reaktionsstufen, der Wechsel neutral -&gt; feindlich, geheime Reaktion mit und ohne nachweisbare Freundschaft, gar keine Auskunft, und die Bedingungen im Bedrohungszweig.</p>
        <br/>
        <h1>f1.37.0</h1>
        <p>### Einzeltasten-Assistent als Klickzauber</p>
        <p>Neue Wahl in der Liste der allgemeinen Aktionen, neben "Ziel", "Fokus" und "Unterstuetzen": Einzeltasten-Assistent.</p>
        <p>Der Assistent ist kein Zauber mit fester Kennung. Er ist ein Platz auf der Aktionsleiste: GetActionInfo meldet dort type = "spell" mit subType = "assistedcombat", und welcher Zauber dahintersteckt, schreibt das Spiel im Kampf laufend fort. Eine Kennung ins Attribut zu schreiben hilft also nicht -- und im Kampf waere es ohnehin verboten. Gebunden wird deshalb der Platz selbst: type = "action" mit der Nummer, die C_ActionBar.FindAssistedCombatActionButtons() nennt. Der Platz steht fest, sein Inhalt wechselt -- genau dafuer ist er gemacht.</p>
        <p>Zwei Voraussetzungen, beide werden geprueft statt vorausgesetzt:</p>
        <p>• Der Client muss die API kennen. Tut er es nicht, verschwindet der Eintrag aus dem Menue, statt eine Wahl anzubieten, die nichts ausloest.</p>
        <p>• Der Assistent muss auf einer Leiste liegen. Liegt er nirgends, bleibt die Taste unbelegt, statt auf einen leeren Platz zu zeigen.</p>
        <p>Zieht der Assistent um, zieht die Belegung nach: Eine Wache lauscht auf ACTIONBAR_SLOT_CHANGED, UPDATE_BONUS_ACTIONBAR, PLAYER_ENTERING_WORLD und PLAYER_REGEN_ENABLED -- gesiebt ueber C_EventUtils.IsEventValid -- und setzt die Belegungen neu, sobald der Platz ein anderer ist. Im Kampf merkt sie sich den neuen Platz nicht: Attribute liessen sich dort nicht setzen, und mit vermerktem Platz saehe PLAYER_REGEN_ENABLED danach keine Aenderung mehr -- das Nachziehen unterbliebe fuer immer.</p>
        <p>Zu beobachten: Blizzards Beschreibung zu type = "action" sagt, das unit-Attribut werde beruecksichtigt, "soweit moeglich". Ob der Assistent seinen Zauber damit auf den angeklickten Rahmen richtet oder weiter auf das eigene Ziel, steht nirgends. Fuer einen Klick auf den Zielrahmen ist beides dasselbe; bei einem Klick auf ein Gruppenmitglied ist es der Unterschied zwischen "heilt den Angeklickten" und "greift mein Ziel an". Das muss im Spiel gemessen werden.</p>
        <p>Neuer Trockenlauf assistent_dry.lua, 16 Faelle: Client ohne die API, API ohne Assistenten auf der Leiste, ein Platz, mehrere Plaetze, eine API die wirft oder Unsinn liefert, die Zuweisung des Platzes statt eines Zaubers, das Aufraeumen des Attributs und die Reihenfolge in der Wache.</p>
        <br/>
        <h1>f1.36.1</h1>
        <p>### Der grosse Zielrahmen wanderte nach aussen</p>
        <p>Gemeldet mit Bild: Der Zielrahmen stand weit rechts neben der Gruppe, mit einer Luecke von der Breite eines weiteren Rahmens.</p>
        <p>Die Ursache sass in BlockMasse. Die Funktion misst, wie weit der Gruppenblock reicht -- CellMainFrame ist nur so gross wie ein einzelner Knopf, die Knoepfe wachsen darueber hinaus --, und der grosse Rahmen haengt sich an diese Kante. Gemessen wurde aber jeder sichtbare Unit-Knopf, und seit den Mitglieder-Zielrahmen stehen deren Knoepfe mit in der Liste. Hatte also ein Gruppenmitglied ein Ziel, wuchs der gemessene Block um dessen Rahmenbreite, und der grosse Zielrahmen rueckte entsprechend nach aussen. Fiel das Ziel weg, blieb er dort stehen: Eine neue Messung gibt es nur bei einem Anlass, nicht bei jedem Zielwechsel in der Gruppe.</p>
        <p>Zwei Aenderungen, die zusammengehoeren:</p>
        <p>• BlockMasse ueberspringt die Zielrahmen. Sie gehoeren nicht zur Ausdehnung der Gruppe, sie haengen schon aussen dran. Begleiterknoepfe zaehlen weiter mit -- die gehoeren dazu.</p>
        <p>• Grundversatz rechnet den Platz der Mitglieder-Rahmen fest ein, wenn sie auf derselben Seite stehen wie der grosse Rahmen: Breite (oder Hoehe) aus dem Layout plus Grundabstand, unabhaengig davon, ob gerade jemand ein Ziel hat. Die Luecke steht damit auch dann, wenn niemand eines hat -- dafuer springt nichts mehr.</p>
        <p>/cell ziel nennt jetzt zusaetzlich den gemessenen Gruppenblock, die Lage des Zielrahmens zur Ecke des Hauptrahmens und die beiden eingestellten Seiten. Damit laesst sich beim naechsten Mal nachsehen statt vermuten.</p>
        <p>Neuer Trockenlauf zielpos_dry.lua, 18 Faelle: Messung mit und ohne sichtbare Mitglieder-Rahmen, Begleiter zaehlt mit, Platzberechnung fuer alle vier Seiten mit Haupt- und eigener Groesse, und der Grundversatz fuer rechts, links und unten -- auch fuer den Fall, dass Mitglieder und grosser Rahmen auf verschiedenen Seiten stehen.</p>
        <br/>
        <h1>f1.36.0</h1>
        <p>### Fähigkeitenbalken: der Client fuehrt ihn jetzt selbst</p>
        <p>Aus der API-Durchsicht. Der Balken hatte zwei Eigenbauten, fuer die es seit 12.0.0 fertige Wege gibt.</p>
        <p>Gefuellt wird er nicht mehr aus Lua. UnitCastingDuration und UnitChannelDuration liefern ein Dauer-Objekt, das auch dann weitergereicht werden darf, wenn es geheim ist; StatusBar:SetTimerDuration nimmt es entgegen und die Engine zeichnet Bild fuer Bild. Wir hatten das Objekt schon geholt -- aber nur fuer die Zahl rechts, waehrend der Balken selbst je Bild ein SetValue(GetTime()*1000) bekam.</p>
        <p>Das war nicht nur Aufwand, sondern ungenau: Ein StatusBar rechnet in einfacher Genauigkeit, und bei Zeitstempeln um eine Milliarde Millisekunden ist die kleinste darstellbare Stufe rund 60 ms. Der Balken sprang also in Stufen, und das war mit keinem OnUpdate zu beheben.</p>
        <p>Fehlt SetTimerDuration auf einem Client, greift unveraendert der bisherige Weg. Dasselbe, wenn der Aufruf das Objekt nicht annimmt.</p>
        <p>Gestartet wird er ueber Ereignisse. Bisher fragte jeder Knopf zehnmal je Sekunde UnitCastingInfo und UnitChannelInfo ab -- im Schlachtzug 400 Abfragen in der Sekunde. Jetzt melden die Knoepfe UNIT_SPELLCAST_START, _DELAYED, _CHANNEL_START, _CHANNEL_UPDATE, _STOP, _CHANNEL_STOP, _INTERRUPTED und _FAILED fuer ihre Einheit an, und beim Einheitenwechsel einmal neu. Welche Ereignisse der Client kennt, sagt C_EventUtils.IsEventValid -- RegisterUnitEvent wirft sonst bei einem unbekannten.</p>
        <p>Zwei Ausnahmen, beide notwendig:</p>
        <p>• Die Zielrahmen fragen weiter ab. Ihre Einheiten heissen party1target oder targettarget, und solche zusammengesetzten Token taugen nicht als Ereignisfilter -- angemeldet wird es, an kommt nichts. target und focus selbst sind echte Einheiten und bekommen ihre Ereignisse.</p>
        <p>• Ein Waechter sieht bei den uebrigen Knoepfen einmal je Sekunde nach, ob ueberhaupt noch etwas laeuft. Er faengt ein verlorenes Ereignis ab.</p>
        <p>Dazu eine neue Regel in Starten: Ein laufender Zauber wird nicht neu aufgesetzt, solange er nachweislich derselbe ist (gleiche Betriebsart, gleiches lesbares Ende). Ohne sie setzte die Abfrage den Engine-Balken zehnmal je Sekunde zurueck. Ereignisse erzwingen den Neubeginn, denn dort ist er belegt.</p>
        <p>Neuer Trockenlauf castbar_dry.lua (Ereignisliste, Siebung ueber IsEventValid, welche Einheiten abfragen statt lauschen, kein Nachfuehren im Engine-Zweig); kanal_dry.lua um fuenf Faelle erweitert: Engine-Weg fuer Wirken und Kanalisieren, Rueckfall ohne SetTimerDuration, Rueckfall wenn der Aufruf wirft, und der Nicht-Neustart bei gleichem Zauber.</p>
        <p>Zu beobachten: Das Dauer-Objekt traegt seine Richtung in sich -- Wirken laeuft vorwaerts, Kanalisieren rueckwaerts --, deshalb setzt der Engine-Weg kein eigenes SetReverseFill. So haelt es auch Platynator, dessen Castbar auf diesem Weg laeuft. Sollte ein Kanalzauber trotzdem vorwaerts laufen, ist genau das die Stelle.</p>
        <br/>
        <h1>f1.35.1</h1>
        <p>### Zielrahmen verblassten mit ihrem Besitzer</p>
        <p>Im ersten Lauf mit den Begleiter-Zielen fiel auf, dass der Zielrahmen des Begleiters blasser stand als der des Spielers -- obwohl beide dieselbe Einheit zeigten, denselben Mob, direkt nebeneinander.</p>
        <p>Die Ursache liegt nicht bei den Begleitern, sondern gilt fuer alle Mitglieder-Zielrahmen: Der Rahmen haengt als Kind am Knopf seines Besitzers und erbt dessen Durchsichtigkeit. War der Besitzer ausser Reichweite -- und ein Begleiter ist das staendig, er kaempft ja vorne --, dann verblasste mit ihm auch das Bild seines Ziels. Beide Alpha-Werte multiplizieren sich sogar, denn der Zielrahmen prueft seine eigene Reichweite ohnehin selbst.</p>
        <p>zk:SetIgnoreParentAlpha(true) beim Anlegen. Damit zeigt jeder Zielrahmen die Reichweite seiner Einheit, nicht die seines Besitzers. Blizzards eigener Begleiterknopf loest es an derselben Stelle genauso (PartyFrame.lua:120) -- nachgesehen statt ausgedacht.</p>
        <br/>
        <h1>f1.35.0</h1>
        <p>### Ziele der Begleiter</p>
        <p>Neue Option im Layout-Reiter, Seite "Ziel": Ziele der Begleiter. Sie steht unter "Ziele der Mitglieder" und ist standardmaessig aus.</p>
        <p>Bisher liess IstMitglied nur player, party1-4 und raid1-40 durch -- Begleiterknoepfe (pet, partypetN, raidpetN) fielen durch das Raster und bekamen keinen Zielrahmen. Ist die Option an, zaehlen sie mit. Die Zieleinheit ergibt sich wie bei allen anderen aus Einheit .. "target"; nachgesehen statt geraten: nach der UnitToken-Regel darf das Suffix target an jedes Token gehaengt werden, also sind pettarget, partypet1target und raidpet12target gueltig.</p>
        <p>Zwei Dinge begrenzen sich dabei von selbst, ohne zusaetzliche Einstellung:</p>
        <p>• Ein Zielrahmen haengt immer an einem Begleiterknopf. Zeigt das Layout keine Begleiter -- im Schlachtzug ist das die Voreinstellung --, gibt es nichts, woran er haengen koennte, und also auch keine vierzig neuen Rahmen.</p>
        <p>• Seite und Versatz teilen die Begleiter mit den Mitgliedern. Ein eigener Satz Regler waere eine Einstellung mehr fuer einen Fall, den es so noch nicht gibt.</p>
        <p>Der grosse Zielrahmen nimmt dem Spieler weiterhin seinen kleinen, damit dessen Ziel nicht doppelt steht -- den Begleitern nimmt er nichts, denn pettarget ist nicht target.</p>
        <p>Neuer Trockenlauf pettarget_dry.lua, 25 Faelle: Mitglieder mit und ohne Begleiter-Option, der Spieler mit und ohne grossen Rahmen, alle drei Begleiter-Token, und die Gegenprobe, dass die Zielknoepfe selbst (target, pettarget, party1target) nicht als Mitglieder gelten -- sonst haengt an jedem Zielrahmen wieder einer.</p>
        <br/>
        <h1>f1.34.6</h1>
        <p>Eine vollstaendig gespielte Instanz auf dem Midnight-Client brachte keinen einzigen Geheimwert-Fehler mehr. Zwei andere Dinge standen aber im Fehlerspeicher, beide je einmal -- und beide betreffen Forever genauso.</p>
        <p>### Der Zielrahmen wurde im Kampf verschoben</p>
        <p>[ADDON_ACTION_BLOCKED] AddOn 'Cell' hat versucht die geschuetzte Funktion 'CellTargetFrame:ClearAllPoints()' aufzurufen &lt;- PixelPerfect.lua:218 ClearPoints</p>
        <p>Der Zielrahmen traegt Unit-Knoepfe und gilt dem Spiel deshalb als geschuetzt: Seine Stellung darf im Kampf nicht geaendert werden. UpdatePosition wurde aber unter anderem aus GROUP_ROSTER_UPDATE gerufen -- und das feuert auch mitten im Kampf, wenn jemand stirbt oder die Gruppe verlaesst.</p>
        <p>UpdatePosition prueft das jetzt selbst, statt sich auf seine Aufrufer zu verlassen: im Kampf wird die Stellung vorgemerkt und nachgeholt, sobald der Kampf vorbei ist -- vom Takt, der ohnehin laeuft. Damit sind alle fuenf Aufrufstellen abgedeckt, auch kuenftige.</p>
        <p>### Eine Auren-API, die es nicht ueberall gibt</p>
        <p>Blizzard_FrameXMLUtil/AuraUtil.lua:28: attempt to call a nil value &lt;- Cell/Indicators/StatusIcon.lua:85  (Seelenstein-Erkennung)</p>
        <p>AuraUtil.FindAura ruft innerlich eine Funktion, die auf diesem Client nicht mehr existiert. Der Aufruf laeuft jetzt ueber pcall, und ein Fehlschlag gilt als "kein Urteil moeglich" -- genau wie eine gesperrte Aura. Dafuer gibt es den zweiten Rueckgabewert schon; der Aufrufer laesst den gemerkten Zustand dann stehen, statt ihn faelschlich zu loeschen.</p>
        <p>Neuer Trockenlauf kampf_dry.lua: ausserhalb des Kampfes wird gestellt, im Kampf nicht angefasst und vorgemerkt, danach nachgeholt und die Vormerkung geloescht -- dazu die Pruefung, dass der Takt das Nachholen wirklich enthaelt.</p>
        <br/>
        <h1>f1.34.5</h1>
        <p>Die Zielrahmen der Mitglieder loesten die Klickzauber der Gruppe aus.</p>
        <p>Der Zielrahmen hat seit f1.27 einen eigenen Satz Klickzauber. Verteilt wurde er aber nur an einen Knopf:</p>
        <p>local zielKnopf = Cell.unitButtons.target F.IterateAllUnitButtons(function(b) if b ~= zielKnopf then ... Gruppensatz ... end end) if zielKnopf then ... Zielsatz ... end</p>
        <p>Die Zielrahmen der Gruppenmitglieder sind eigene Knoepfe; sie stehen in Cell.unitButtons.memberTarget und sind damit nicht zielKnopf. Sie bekamen den Gruppensatz -- ein Klick auf das Ziel eines Mitglieds wirkte den Zauber, der fuer Gruppenrahmen eingestellt ist.</p>
        <p>Beide Satzzuweisungen gehen jetzt ueber istZielSatz, dasselbe Kennzeichen, an dem auch die Indikatoren, Farben und Schalter den Zielsatz erkennen.</p>
        <p>Dazu: frisch erzeugte Knoepfe bekamen gar keine Klickzauber. Die Verteilung laeuft bei bestimmten Anlaessen; ein Knopf, der dazwischen entsteht -- und seit f1.34.3 entstehen sie, sobald etwas fehlt --, blieb bis zum naechsten Anlass unversorgt. MitgliederNachziehen stoesst die Verteilung jetzt selbst an, wenn es neue Knoepfe angelegt hat. Im Kampf ist die Funktion ohnehin schon in ihrer ersten Zeile ausgestiegen; Attribute lassen sich dort nicht setzen, und das ist eine Regel des Spiels.</p>
        <p>Damit erklaert sich auch die Beobachtung "nach Kampfende und neuem Ziel hat es regulaer reagiert": nach dem Kampf lief das Nachziehen, und damit die Verteilung.</p>
        <p>Neuer Trockenlauf klickzauber_dry.lua gegen den echten Quelltext: fuenf Knoepfe -- zwei Gruppenrahmen, der grosse Zielrahmen, zwei Zielrahmen von Mitgliedern. Jeder bekommt genau einen Satz, und zwar den richtigen.</p>
        <br/>
        <h1>f1.34.4</h1>
        <p>Ein Rahmen, den es noch nicht gab. Gemeldet aus dem Spiel:</p>
        <p>Rueckruf UpdateIndicators / UnitButton_UpdateIndicators fehlgeschlagen: Libs/PixelPerfect.lua:218: attempt to index local 'frame' (a nil value)</p>
        <p>Zeile 218 ist P.ClearPoints(frame). Der Rahmen war nil, weil die Verteilung einer Einstellung einen Knopf traf, dessen Indikatoren noch nicht erzeugt waren: Ein Knopf steht in den Listen, sobald er angemeldet ist, aber HandleIndicators laeuft ueber eine Warteschlange und damit verzoegert.</p>
        <p>Das ist eine Nebenwirkung von f1.34.3. Seit der Takt fehlende Zielrahmen der Mitglieder nachzieht, koennen solche Knoepfe jederzeit entstehen -- auch waehrend das Optionsfenster offen ist und gerade eine Einstellung verteilt wird. Vorher entstanden sie nur bei Ereignissen, und die Luecke war schmal genug, um sie nie zu treffen.</p>
        <p>Behoben: Jede Verteilschleife steigt aus, wenn es den Indikator an diesem Knopf noch nicht gibt -- 20 Stellen mit einer lokalen Variablen und 31 direkte Zugriffe. Der Aufbau setzt den Knopf gleich darauf ohnehin vollstaendig, es geht also nichts verloren.</p>
        <p>Neuer Trockenlauf indikator_dry.lua, der den Quelltext Zeile fuer Zeile prueft: kein Zugriff auf b.indicators[indicatorName] ohne Pruefung davor, und P.ClearPoints(indicator) steht nirgends ohne Absicherung.</p>
        <p>Der Trockenlauf hat sich gleich bewaehrt: Mein erster Durchgang hatte zwei Stellen uebersprungen, weil die Pruefung "if indicator" als Teilzeichenkette suchte -- und if indicatorName == "statusText" enthaelt das. Eine davon war genau die gemeldete.</p>
        <br/>
        <h1>f1.34.3</h1>
        <p>Zwei Dinge aus demselben Lauf auf dem Midnight-Client.</p>
        <p>### F.UnitInGroup abgesichert</p>
        <p>Der naechste gemessene Fehler, 951 Mal in einer Sitzung, derselbe Pfad wie zuvor -- nur eine Ebene tiefer:</p>
        <p>Utils.lua:1801  in F.UnitInGroup  &lt;- F.IsInRange &lt;- UpdateInRange &lt;- OnTick &lt;- OnUpdate</p>
        <p>Dort stand eine oder-Kette:</p>
        <p>return UnitIsUnit(unit, "player") or UnitIsUnit(unit, "pet") or UnitPlayerOrPetInParty(unit) or ...</p>
        <p>Eine oder-Kette wertet jedes Glied als Wahrheitswert aus -- ein geheimer Wert wirft also schon beim Durchlaufen, ganz ohne if. Diese Form hat die Durchsicht in f1.31.6 nicht gesucht und f1.32.3 schon einmal getroffen (kanal and info[7] or info[8]). Jedes Glied laeuft jetzt einzeln ueber F.KlarerBool; ohne Nachweis gilt "nicht in der Gruppe", und die Aufrufer weichen auf die allgemeinen Pruefungen aus. F.GetTargetUnitID und F.GetTargetPetID daneben gleich mit.</p>
        <p>### Zielrahmen der Mitglieder erschienen verspaetet</p>
        <p>Gemeldet: nach dem Anmelden fehlen die Ziele der Gruppenmitglieder eine Weile. Eine absichtliche Verzoegerung gibt es nicht, aber zwei Bremsen:</p>
        <p>1. MitgliederNachziehen bricht in der ersten Zeile ab, wenn gerade gekaempft wird -- im Kampf lassen sich keine Attribute setzen, das ist eine Regel des Spiels, keine Entscheidung dieses Addons. 2. Beim Anmelden kann PLAYER_ENTERING_WORLD feuern, bevor die Gruppenrahmen ueberhaupt stehen. Dann findet die Funktion nichts, und bis zum naechsten Ereignis entsteht nichts.</p>
        <p>Statt einer festen Wartezeit prueft der ohnehin laufende Takt jetzt, ob etwas fehlt: gibt es einen sichtbaren Gruppenknopf, der einen Zielrahmen haben soll und keinen hat, wird nachgezogen. Das heilt beide Faelle und auch jeden spaeteren Gruppenwechsel.</p>
        <p>Zwei Vorsichtsmassnahmen dabei: Die Pruefung stellt dieselbe Frage wie das Nachziehen und liest die Einheit aus derselben Quelle -- sonst koennte etwas als fehlend gelten, das dort gar nicht erzeugt wird, und der Takt liefe endlos. Und zwischen zwei Versuchen liegen mindestens zwei Sekunden.</p>
        <p>Neuer Trockenlauf gruppe_dry.lua: zwoelf Faelle fuer F.UnitInGroup -- selbst, Begleiter, Gruppe, Schlachtzug, KI, mit und ohne ignorePets, einzeln geheim und alles geheim.</p>
        <br/>
        <h1>f1.34.2</h1>
        <p>**F.IsInRange durchgaengig abgesichert. Der erste gemessene Lauf auf dem Midnight-Client (Fehlerspeicher, eine Sitzung von fuenf Minuten) ergab genau einen Cell-Fehler -- aber 1197 Mal**:</p>
        <p>Utils.lua:2886: attempt to perform boolean test on a secret boolean value in F.IsInRange  &lt;- UnitButton_UpdateInRange &lt;- OnTick &lt;- OnUpdate</p>
        <p>Zeile 2886 war if UnitIsUnit("player", unit) then. Die Funktion laeuft bei jedem Takt fuer jeden Knopf, daher die Menge. UnitIsUnit aus f1.34.1 taucht nicht mehr auf -- die Absicherung dort wirkt.</p>
        <p>In derselben Funktion standen sechs weitere ungeschuetzte Abfragen, die nur deshalb nicht gemeldet wurden, weil Zeile 2886 vorher warf: UnitCanAssist, UnitIsConnected, UnitInSamePhase, UnitIsDead (zweimal), UnitIsUnit(unit, "pet") und UnitCanAttack. Sie waeren der naechste Lauf gewesen. Nach dem Grundsatz des Midnight-Zweigs ist deshalb die ganze Funktion abgesichert, nicht nur die gemeldete Zeile.</p>
        <p>Die Vorgaben sind so gewaehlt, dass im Zweifel nicht ausgeblendet wird. Ein grauer Rahmen ohne Not ist schlimmer als eine Reichweitenanzeige, die einmal zu wohlwollend ist -- dieselbe Richtung, die der Waechter auf UnitIsVisible schon vorgab.</p>
        <p>**KlarerBool ist jetzt F.KlarerBool** und steht in Utils.lua, damit beide Dateien dieselbe Fassung benutzen; UnitButton.lua uebernimmt sie in einer Zeile und alle bisherigen Aufrufstellen bleiben unveraendert.</p>
        <p>Neuer Trockenlauf reichweite_dry.lua gegen den echten Quelltext: 13 Faelle, jede einzelne Abfrage einmal geheim und einmal alle zusammen -- keiner wirft. Dazu die Zusage, auf die es ankommt, als eigene Pruefung: ein geheimer Wert blendet nie aus (sieben Faelle).</p>
        <br/>
        <h1>f1.34.1</h1>
        <p>**UnitIsUnit abgesichert.** Ein Lauf des Pakets auf dem Midnight-Client ergab eine Flut von</p>
        <p>UnitButton.lua:2460: attempt to perform boolean test on a secret boolean value   (ueber UpdateLayout / TargetFrame_UpdateLayout)</p>
        <p>Zeile 2460 war if UnitIsUnit(unit, "target") then in UnitButton_UpdateTarget -- die Stelle, die entscheidet, ob ein Knopf als aktuelles Ziel hervorgehoben wird. Sie laeuft bei jedem Layout ueber alle Knoepfe, daher die Menge.</p>
        <p>Auf Forever ist UnitIsUnit lesbar; bei der Durchsicht in f1.31.6 wurde die Stelle deshalb ausdruecklich stehen gelassen. Auf Midnight gilt das nicht. Jetzt laeuft sie ueber KlarerBool: ohne Nachweis keine Hervorhebung.</p>
        <p>KlarerBool selbst stand erst bei Zeile 3250 und damit weit hinter der ersten Verwendung; es ist an den Anfang der Datei gezogen. Der Kommentar dort haelt jetzt auch fest, dass die Antwort auf "ist dieser Wert geheim" vom Client abhaengt und ein Waechter deshalb nicht nach Client unterschieden wird.</p>
        <p>Der Trockenlauf grundfarbe_dry.lua schneidet seinen Quelltext an zwei Stellen statt an einer und laeuft weiter gegen die echte Datei.</p>
        <br/>
        <h1>f1.34.0</h1>
        <p>Gruppenueberschriften in den Indikator-Einstellungen -- der zweite Teil des UI-Umbaus. Die Einstellungen eines Indikators waren eine lange Reihe gleich aussehender Flaechen; jetzt gliedern sie sich in Verhalten, Farben, Inhalt, Groesse und Lage und Schriftart, jede mit einer schmalen Ueberschrift (11 Punkt, Versalien, Linie darunter, Hoehe 24 -- alles im Raster aus f1.33.0).</p>
        <p>Die Gliederung kommt nicht aus den Indikatorlisten, sondern aus dem Namen der Einstellung: eine Zuordnung an einer Stelle ordnet checkbutton* dem Verhalten zu, *Colors den Farben, size*/position/frameLevel der Lage und font* der Schrift. Damit bekommt jeder der rund 35 Indikatoren dieselbe Gliederung, ohne dass eine einzige Liste angefasst werden musste -- und ein neuer Indikator bekommt sie von selbst. "Aktiviert" und die Hinweiszeilen bleiben ohne Ueberschrift ganz oben.</p>
        <p>Der Haken, der dabei zu loesen war: die Verwaltung ordnete bisher jeder Flaeche ihre Einstellung ueber den Index in der Liste zu. Mit Ueberschriften dazwischen haette sie jeder Flaeche die falsche Einstellung gegeben -- eine Farbe haette eine Position verstellt. CreateIndicatorSettings gibt deshalb jetzt zusaetzlich zurueck, welche Einstellung zu welcher Flaeche gehoert; eine Ueberschrift traegt false und laeuft bei der Verwaltung ins Leere (ihre SetDBValue und SetFunc tun nichts). Die Liste wird ausserdem mit ipairs statt pairs durchlaufen -- die Reihenfolge ist jetzt Teil der Zusage, nicht Zufall.</p>
        <p>Trockenlauf gruppen_dry.lua gegen den echten Quelltext: 13 Namen richtig einsortiert; eine echte Liste aus 11 Einstellungen ergibt 15 Flaechen mit 4 Ueberschriften, und jede Flaeche traegt danach noch ihre eigene Einstellung -- genau der Punkt, an dem es haette brechen koennen; die Hinweiszeile und "Aktiviert" stehen ohne Ueberschrift oben; Ueberschriften vertragen die Aufrufe der Verwaltung.</p>
        <p>Nicht enthalten: Beschriftung links, Wert rechts. Cells Regler und Auswahlfelder tragen ihre Beschriftung ueber sich, und das steckt in der gemeinsamen Widget-Bibliothek -- eine Umstellung aendert die Hoehe jedes Feldes (50 auf 28) und damit jeden Reiter im Fenster. Das ist ein eigener Schritt, kein Nebenbei.</p>
        <br/>
        <h1>f1.33.0</h1>
        <p>Ein Raster fuer alle acht Reiter. Grundmass 4; jede Breite, Hoehe und jeder Abstand ist ein Vielfaches davon.</p>
        <p>Spalten, beide ergeben die 500 des Inhaltsbereichs:</p>
        <p>16 | 468 | 16                      ein Reiter ohne zweite Spalte 16 | 226 | 16 | 226 | 16           zwei gleiche Spalten 16 | 144 | 16 | 308 | 16           Indikatoren: Liste und Einstellungen</p>
        <p>Vorher standen die Flaechen auf 490 beziehungsweise 239 mit 5 Rand -- gleich breit, aber eng an der Kante, und die beiden Spalten des Indikatoren-Reiters (136 und 342) gingen mit ungleichen Abstaenden auf.</p>
        <p>Der eigentliche Fehler lag eine Ebene tiefer: jedes Einstellungsfeld war fest 240 breit und stand in einer Spalte von 342. Rechts blieben 102 Bildpunkte leer, waehrend sich links die Beschriftungen draengten -- so verdeckte "Nicht unterbrechbar" den Farbwaehler fuer den Text (f1.32.2), und zwei Regler nebeneinander brauchten 250 in einem Feld von 240.</p>
        <p>Jetzt sind die Masse Konstanten an einer Stelle:</p>
        <p>FELD   288    Breite eines Feldes (Spalte 308 minus 2 x 10) RAND     8    Innenrand SPALTE  12    Abstand zweier Steuerelemente nebeneinander HALB   130    zwei nebeneinander: 8 + 130 + 12 + 130 + 8 = 288</p>
        <p>Alle 65 Felder, 29 Regler und 72 Ankerpunkte folgen ihnen; der Abstand zwischen zwei Feldern ist 12 statt 10. Wer ein neues Feld baut, nimmt die Konstanten und sitzt im Raster.</p>
        <p>Geprueft mit raster_dry.lua gegen die echten Dateien: beide Spaltenformen gehen auf 500 auf, Rand links wie rechts, Luecke wie Rand, das Feld passt in seine Spalte, zwei Steuerelemente passen mit gleichem Rand nebeneinander, keine 240er Flaeche ist uebrig, und keiner der 28 Bereiche steht noch auf 490 oder 239.</p>
        <p>Der Entwurf dazu (Raster, Indikatoren-Reiter heute und im Raster, Layouts, Allgemein) wurde vorab als Zeichnung abgestimmt.</p>
        <br/>
        <h1>f1.32.3</h1>
        <p>Kanalisierte Zauber wurden nicht angezeigt -- "Arkane Geschosse" blieb am Balken leer, waehrend gewirkte Zauber erschienen.</p>
        <p>Belegt im Fehlerspeicher, 65 Mal in einer Sitzung:</p>
        <p>Faehigkeitenbalken.lua:223: attempt to perform boolean test on field '?' (a secret boolean value)   in function 'Starten'</p>
        <p>"Nicht unterbrechbar" steht beim Wirken an achter, beim Kanalisieren an siebter Stelle. Das Kurzschreiben</p>
        <p>fest = kanal and info[7] or info[8]</p>
        <p>wertet info[7] als Wahrheitswert aus -- und der kann auf diesem Client geheim sein, dann wirft es. Betroffen war deshalb nur das Kanalisieren: beim Wirken ist kanal falsch, da wird info[7] gar nicht angefasst. Starten brach ab, bevor der Balken gezeigt wurde.</p>
        <p>Jetzt wird der Wert zugewiesen, statt ihn zu pruefen -- das ist auf einem Geheimwert erlaubt, und weitergereicht wird er ohnehin nur an den Client (SetVertexColorFromBoolean entscheidet ueber die Farbe, ohne dass der Wert gelesen wird).</p>
        <p>Trockenlauf kanal_dry.lua gegen den echten Quelltext: Wirken und Kanalisieren, je mit unterbrechbar, nicht unterbrechbar und geheimem Wert, dazu der Fall ohne laufenden Zauber -- sieben Faelle, keiner wirft, und die Leiste laeuft beim Kanalisieren rueckwaerts.</p>
        <br/>
        <h1>f1.32.2</h1>
        <p>Die Schriftfarbe des Faehigkeitenbalkens war schwer zu treffen. Die vier Farbwaehler (Wirken, Kanalisieren, Nicht unterbrechbar, Text) standen in zwei Spalten. Die rechte beginnt bei 125 -- die Beschriftung links laeuft ab 24, und "Nicht unterbrechbar" endet bei rund 134, schiebt sich also ueber den Waehler fuer den Text. Jetzt stehen alle vier untereinander; das vertraegt jede Beschriftung in jeder Sprache.</p>
        <p>Der Weg vom Waehler in die Datenbank und zurueck in den Balken war in Ordnung und ist jetzt mit einem Trockenlauf festgehalten (castfarben_dry.lua): vier Waehler, eine Spalte, vier Hoehen; jeder zeigt den Wert aus der Datenbank, schreibt in sein eigenes Feld, ueberschreibt keinen anderen und meldet die Aenderung weiter.</p>
        <p>Nebenbei behoben: der Mauszeiger-Text am Groessengriff der Layout-Vorschau rief Seite(), bevor die Funktion deklariert war -- im Fehlerspeicher 33 Mal in einer Sitzung als "attempt to call a nil value". Die Funktion wird jetzt vorab bekannt gemacht.</p>
        <br/>
        <h1>f1.32.1</h1>
        <p>"Stufe und Art" erschien auch an den Gruppenrahmen, obwohl es nur in der Zielliste eingeschaltet war.</p>
        <p>enabledIndicators ist die Vereinigung beider Listen -- sie sorgt dafuer, dass ein Indikator, der nur am Zielrahmen an ist, trotzdem versorgt wird (Ereignisse, Aurenbeobachtung). Aktiv() las fuer Gruppenknoepfe aber genau diese Vereinigung, und damit galt am Gruppenrahmen als eingeschaltet, was nur am Ziel eingeschaltet war. Sichtbar wurde es bei den Indikatoren, die sich selbst anzeigen (Stufe und Art, Einstufung); die anderen haengen an Rahmen, die HandleIndicators aus der jeweiligen Liste ein- und ausblendet.</p>
        <p>Behoben: neben der Zielliste steht jetzt die reine Gruppenliste. Die Vereinigung entscheidet weiter, was gerechnet wird, die beiden Listen, was angezeigt wird. Auch der Rueckfall -- Zielrahmen ohne eigene Liste -- nimmt die reine Gruppenliste statt der Vereinigung.</p>
        <p>Der Trockenlauf aktiv_dry.lua prueft das jetzt in beide Richtungen: ein nur am Ziel eingeschalteter Indikator steht in der Vereinigung (wird versorgt), ist am Zielrahmen an und am Gruppenrahmen aus; umgekehrt bleibt die Gruppenliste unberuehrt.</p>
        <br/>
        <h1>f1.32.0</h1>
        <p>Das Symbol des Faehigkeitenbalkens laesst sich ausblenden. Neuer Schalter "Symbol anzeigen" in der Indikatorverwaltung, neben den drei vorhandenen. Ohne Symbol rueckt der Balken nach links und nimmt die volle Breite ein.</p>
        <p>Vorgabe ist an, und bestehende Layouts bekommen den Eintrag beim naechsten Start nachgetragen -- der Balken liest den Schalter zwar mit ~= false und haette das Symbol ohnehin weiter gezeigt, aber im Fenster staende das Haekchen sonst auf aus. Eine eigene Wahl wird dabei nicht ueberschrieben.</p>
        <p>Der Anker wird beim Zeichnen gesetzt, nicht je Bild: Streichen laeuft beim Start eines Zaubers und wenn sich eine Einstellung aendert. Das Umlegen im Fenster wirkt sofort, auch in der Vorschau.</p>
        <p>Trockenlauf symbol_dry.lua gegen die echten Dateien: Vorgabe vorhanden, Einstellung in allen drei Listen (Gruppe, Ziel, Schnellhilfe), Beschriftung in beiden Sprachen, die vier Zustaende des Schalters mit ihrem jeweiligen Anker, und der Nachtrag -- ergaenzt, ueberschreibt keine eigene Wahl, trifft keinen anderen Indikator und vertraegt fehlende Listen.</p>
        <br/>
        <h1>f1.31.7</h1>
        <p>Die Art wird jetzt durchgereicht, statt weggelassen zu werden. In Instanzen sind UnitCreatureType und UnitCreatureFamily geheim -- lesen laesst sich die Art also nicht. Anzeigen aber schon: Text-Setter nehmen Geheimwerte an, und der Client zeichnet damit den richtigen Namen. type() liefert auch auf einem Geheimwert den echten Typ, damit laesst sich pruefen, ob es ueberhaupt eine Angabe gibt.</p>
        <p>Bisher stand im Code die Begruendung, der Client zeichne stattdessen einen Platzhalter -- "eine Spinne erschien so als Humanoid". Das war eine Fehldeutung: der Rahmen frischte damals gar nicht mehr auf (die Kette aus f1.31.2 bis f1.31.5) und zeigte den Text des vorigen Ziels -- eines Spielers, und Spieler sind Humanoide. Ein Symptom war als API-Verhalten ausgelegt worden.</p>
        <p>Eine selbst gepflegte Liste waere kein Ersatz gewesen: zum Nachschlagen braeuchte es einen lesbaren Schluessel, und in der Instanz sind GUID und Name beide geheim -- eine Tabelle mit geheimem Schluessel anzusprechen ist ausdruecklich gesperrt.</p>
        <p>Trockenlauf angaben_dry.lua gegen den echten Quelltext: beides lesbar, Art geheim, Stufe geheim, beides geheim, Stufe &lt;= 0 und gar keine Art -- sechs Faelle, keiner wirft, und die geheime Art geht unveraendert an den Setter.</p>
        <br/>
        <h1>f1.31.6</h1>
        <p>Durchsicht auf dieselbe Fehlerklasse im ganzen Addon. Nachdem vier Abbrueche hintereinander denselben Grund hatten -- ein Wert, mit dem Cell rechnet, vergleicht, verkettet oder den es als Tabellenschluessel benutzt, ist auf diesem Client geheim --, wurden die 122 Dateien, die Cell_Camelot.toc wirklich laedt, systematisch danach durchsucht. Die Plattformzweige (UnitButton_Mists, _Cata_Wrath, _Vanilla) sind ausgenommen, sie laden hier nicht.</p>
        <p>Gewichtet wurde nach Nachweis, nicht nach Verdacht: gemessen geheim sind Name, GUID, Klassenmarke, Art und Familie, Lebenswerte, Aurendaten und die Gruppenrolle. Gemessen lesbar sind Stufe, Einstufung, Reaktion, Freund, angreifbar, Spieler, verbunden und markiert -- dort wurde nichts angefasst.</p>
        <p>Behoben, weil im Auffrischpfad der Rahmen</p>
        <p>• F.GetClassColor warf schon in der ersten Zeile: class ~= "" ist ein Vergleich, und RAID_CLASS_COLORS[class] ein Tabellenschluessel -- beides geht auf einer geheimen Marke nicht. Jetzt holt sie die Farbe wie KlassenFarbe ueber C_ClassColor; ohne diese API bleibt es bei weiss. Aufgerufen wird sie aus der Namens-, Lebens- und Energietextfarbe, also mitten aus UnitButton_UpdateAll -- mit eingeschaltetem Lebenstext haette der Zielrahmen in Instanzen erneut festgestanden.</p>
        <p>• F.GetClassColorStr gibt bei geheimer Marke neutrales Weiss zurueck; eine Farbzeichenkette laesst sich aus einer geheimen Farbe nicht bauen.</p>
        <p>• Rollensymbol: UnitGroupRolesAssigned kann eine geheime Zeichenkette liefern (belegt im Fehlerspeicher). Jeder der zehn Vergleiche in RoleIcon_SetRole haette geworfen -- ohne lesbare Rolle gibt es jetzt kein Symbol.</p>
        <p>• Lebenstext: die Breite wird ueber SafeTextWidth gesetzt. Schilde und Heilblocker koennen geheim sein, waehrend Leben und Hoechstwert lesbar sind -- dann traegt das Feld geheimen Text und seine Messung wirft.</p>
        <p>• Spotlight: die Suche nach Tanks und Heilern verglich die Rolle ungeprueft. Ohne lesbare Rolle zaehlt die Einheit nicht mit.</p>
        <p>• GUID als Tabellenschluessel: F.HandleUnitButton und F.GetUnitButtonByGUID steigen bei einer geheimen GUID (oder einem geheimen Namen) gleich aus. Cells Zuordnung GUID -&gt; Einheit haelt ohnehin nur lesbare Schluessel, eine geheime koennte dort nichts finden -- aber der Zugriff selbst warf.</p>
        <p>Geprueft und nicht angefasst: die Kampflog-Indikatoren. Auf Midnight gibt es COMBAT_LOG_EVENT_UNFILTERED nicht mehr, Cell registriert es dort gar nicht; TargetCounter und TargetedSpells pruefen ihre GUIDs bereits selbst.</p>
        <p>Neuer Trockenlauf klassenfarbe_dry.lua: lesbare Marke, unbekannte, leere, fehlende, geheime Marke, die Farbzeichenkette in beiden Faellen und der Weg ohne C_ClassColor -- acht Faelle, keiner wirft.</p>
        <br/>
        <h1>f1.31.5</h1>
        <p>Die gemessene Breite eines Schriftfelds bleibt geheim, auch nachdem ein lesbarer Text darin steht. Gemessen mit /cell ziel beim Wechsel vom Mob auf den eigenen Charakter -- dort war jeder einzelne Wert lesbar (Name "Ashia", Stufe 21, Art Humanoid, Reaktion 5), und trotzdem:</p>
        <p>Stand                Name Aufbaufehler         Utils.lua:1217: attempt to perform arithmetic on a secret number value Ereignisfehler       PLAYER_TARGET_CHANGED: dieselbe Stelle</p>
        <p>F.UpdateTextWidth kuerzt den Namen, bis er in den Rahmen passt, und teilt dafuer fs:GetWidth() durch den verfuegbaren Platz. Das Schriftfeld hatte eben noch den geheimen Namen des Mobs getragen; seine Messung blieb geheim. Die Division warf -- und zwar im zweiten Schritt von UnitButton_UpdateAll, also fiel wieder alles danach aus.</p>
        <p>Das ist dieselbe Ursache wie beim frueher beschriebenen Verhalten "nach Verlassen der Instanz sind die Zielrahmen wieder kaputt": nicht die Instanz macht die Daten geheim, sondern ein einziger geheimer Name hinterlaesst ein Schriftfeld, dessen Breite sich nicht mehr lesen laesst -- und ab da stand jeder weitere Zielwechsel still.</p>
        <p>Behoben: ist die gemessene Breite nicht lesbar, wird nicht gekuerzt. Der volle Text bleibt stehen, der naechste Durchlauf kuerzt ihn, sobald sich wieder messen laesst. Genauso haelt es ForeverUnitFrames (Elements/Texts.lua), wo jede Messung durch Secrets.Number geht und einen Ersatzweg hat.</p>
        <p>Neuer Trockenlauf textbreite_dry.lua gegen den echten Quelltext: lesbar und passend, lesbar und zu lang (kuerzt), geheime Messung, unbegrenzt, feste Laenge, geheimer Text -- sechs Faelle, keiner wirft.</p>
        <br/>
        <h1>f1.31.4</h1>
        <p>Der Vollaufbau laeuft in der Instanz jetzt durch (Stand fertig). Offen blieb: der eigene Spieler im Ziel bekommt einen roten Balken statt der Klassenfarbe.</p>
        <p>Zwei belegte Folgefehler behoben</p>
        <p>• Die gemerkte Klasse wurde mit einem Geheimwert ueberschrieben. UnitButton_UpdateName setzte states.class = UnitClassBase(unit) ohne Pruefung; in der Instanz ist die Marke geheim, und /cell ziel zeigte entsprechend states.class GEHEIM. Eine geheime Marke wirft als Tabellenschluessel, und F.GetClassColor faerbt damit weiss. Uebernommen wird jetzt nur eine lesbare Marke.</p>
        <p>• Beim Zielwechsel gilt die Klasse des vorigen Ziels nicht mehr. Sie wird bei PLAYER_TARGET_CHANGED geleert. In Instanzen entfaellt Cells sonstige Erkennung des Einheitenwechsels, weil sie GUIDs vergleicht -- und die sind dort geheim.</p>
        <p>**Messpunkt statt Vermutung: _farbQuelle.** Jede der sechs Weichen in Grundfarbe haelt fest, welcher Zweig gegriffen hat -- nicht verbunden, bezaubert, im Fahrzeug, Klassenfarbe (lesbar oder geheim), Begleiter, oder Gesinnung mit Angabe von feindlich/neutral/freundlich, bei einem Spieler ohne Klassenfarbe mit dem Zusatz, dass es ueber den Spielerzweig dorthin kam. /cell ziel gibt das als gewaehlter Zweig aus, dazu UnitIsUnit(.., player), UnitInParty, UnitInRaid und die eigene Klasse. Damit ist beim roten Balken ablesbar, ob der Spielerzweig gar nicht gegriffen hat (geheimes UnitIsPlayer) oder ob die Klassenfarbe nicht zu bekommen war.</p>
        <p>Neuer Trockenlauf grundfarbe_dry.lua gegen den echten Quelltext: 13 Faelle, alle sechs Zweige, geheime und lesbare Werte -- jeder liefert eine Farbe und den erwarteten Zweig.</p>
        <br/>
        <h1>f1.31.3</h1>
        <p>Zweiter Abbruch im selben Vollaufbau, eine Stufe weiter. Mit f1.31.2 kam UnitButton_UpdateAll bis zur Balkenfarbe (Stufe, Einstufung und Farbe stimmten damit wieder), warf dann aber:</p>
        <p>attempt to perform string conversion on a secret string value</p>
        <p>F.IsPlayer, F.IsPet, F.IsNPC und F.IsVehicle entscheiden mit string.find(guid, "^Player"). In einer Instanz ist die GUID einer Einheit geheim -- string.find wandelt sie dabei in eine Zeichenkette um und wirft. Aufgerufen werden sie aus ShouldShowPowerText und ShouldShowPowerBar, also aus dem Energieteil von UnitButton_UpdateAll; alles ab dort fiel aus (Zielsymbole, Schilde, Reichweite, Rolle, Bedrohung, Energie, Auren).</p>
        <p>Behoben</p>
        <p>• Alle vier Pruefungen verlangen jetzt eine lesbare GUID. Ohne sie gibt es keine Antwort: nil heisst "unbekannt", und die Aufrufer behandeln das genau wie eine fehlende GUID -- diesen Weg gibt es dort schon.</p>
        <p>• Die Einheitenkennung (unit) ist nie geheim. Wo sie vorliegt, entscheidet weiterhin sie (F.IsPet(guid, unit)).</p>
        <p>Geprueft mit einem Trockenlauf gegen den echten Quelltext: lesbare GUIDs aller vier Arten, geheime GUID, fehlende GUID und der Weg ueber die Einheitenkennung -- 13 Faelle, keiner wirft.</p>
        <p>**/cell ziel benennt den Stand jetzt feiner** -- jeder Schritt des Vollaufbaus bis hinunter zur Energieanzeige hat einen eigenen Namen. Damit sagt die Diagnose bei jedem weiteren Abbruch sofort, welcher Schritt es war, statt nur den Bereich.</p>
        <br/>
        <h1>f1.31.2</h1>
        <p>Der Zielrahmen blieb in Instanzen auf dem vorigen Ziel stehen -- Stufe, Art, Einstufung und Balkenfarbe gehoerten noch zum alten Ziel, waehrend Blizzards eigener Rahmen alles richtig zeigte.</p>
        <p>Gefunden im Fehlerspeicher (BugGrabber, Sitzung vom 22.10., 121 Mal):</p>
        <p>Indicators/Built-in.lua:1256: bad argument #1 to 'SetSize' (Secret values are only allowed during untainted execution) in function 'UpdateName'</p>
        <p>Steht in einem Schriftfeld ein geheimer Text -- und genau das ist der Einheitenname in einer Instanz --, ist auch seine gemessene Breite geheim. SetSize nimmt sie nicht an und wirft. Die Zeile stand am Ende von nameText:UpdateName(), und die wird mitten in UnitButton_UpdateAll aufgerufen: der Name war da schon gesetzt, alles danach fiel aus -- Namensfarbe, Stufe und Art, Einstufung, Balkenfarbe, Zielsymbole, Schilde. Von aussen sah es aus, als sei die API geheim; geheim war nur die Textbreite.</p>
        <p>Behoben</p>
        <p>• Jede Messung einer Schrift laeuft jetzt ueber einen Ersatzwert: ist die Breite geheim, gilt die Breite des Lebensbalkens, ist die Hoehe geheim, die Schriftgroesse. Vorbild ist ForeverUnitFrames (Elements/Texts.lua), wo jede solche Messung durch Secrets.Number geht.</p>
        <p>• Die Gruppennummer wird dem Namen vorangestellt -- eine Verkettung, die auf einem geheimen Namen ebenfalls geworfen haette. Sie greift nur noch bei lesbarem Text.</p>
        <p>• Ein werfender Indikator legt den Rahmen nicht mehr still. HandleIndicators setzt _indicatorsReady als letzte Zeile; wirft davor ein einzelner Indikator, blieb der Merker leer -- und der Takt baut einen solchen Rahmen nie wieder auf. Der Aufbau ist jetzt abgesichert und meldet danach trotzdem bereit, der naechste Durchlauf holt das Fehlende nach.</p>
        <p>• Dasselbe fuer die Ereignisse: ein werfender Behandler brach den Rest still ab. Er ist abgesichert, und der Fehler wird gemerkt.</p>
        <p>**/cell ziel sagt jetzt auch, ob der Vollaufbau laeuft**: Zahl der Durchlaeufe, wie weit der letzte kam (Schritt fuer Schritt benannt), wann der letzte vollstaendig war, wie oft er wegen eines unsichtbaren Rahmens abbrach, und der letzte Aufbau- und Ereignisfehler im Klartext. Dazu die gemerkten Werte des Knopfes (states.class, name, fullName, isPlayer, guid) mit Kennzeichnung, ob sie geheim sind.</p>
        <p>Zwei Trockenlaeufe waren veraltet und sind nachgezogen: die Namensfarbe prueft jetzt die beabsichtigte Regel (ohne lesbare Reaktion entscheidet allein UnitIsFriend, ohne Nachweis gilt feindlich), und der Schaltertest setzt istZielSatz, woran Aktiv() den Zielsatz erkennt.</p>
        <br/>
        <h1>f1.31.1</h1>
        <p>**Neuer Befehl /cell ziel** (auch /cell target) -- Messwerte zum Zielrahmen statt Mutmassungen.</p>
        <p>Er druckt in einem Durchlauf: welche Einheit der Zielrahmen-Knopf haelt und ob er sichtbar ist; was die Einheiten-API zu dieser Einheit herausgibt -- Name, Stufe, Art, Familie, Einstufung, Boss, Reaktion, Freund, angreifbar, Spieler, Klasse, verbunden, markiert -- und bei jedem Wert, ob er GEHEIM ist, ob die API fehlt oder ob sie einen FEHLER wirft; die Farbe, die tatsaechlich am Balken steht; wie viele Indikatoren in der Zielliste und in der Gruppenliste eingeschaltet sind und welche; und fuer Namenstext, Stufe und Art, Einstufung und Faehigkeitenbalken, ob sie sichtbar und aktiv sind und welchen Text sie tragen.</p>
        <p>Jede einzelne Abfrage ist abgesichert: eine fehlende oder werfende API unterbricht die Ausgabe nicht, sondern wird als solche benannt. Geprueft mit einem Trockenlauf, der genau diese Faelle mischt.</p>
        <p>Damit ist nachpruefbar, was bisher behauptet war -- etwa ob Stufe und Art in einer Instanz wirklich geheim sind oder ob der Rahmen nur nicht aufgefrischt wurde.</p>
        <br/>
        <h1>f1.31.0</h1>
        <p>Die Farbgebung des Lebensbalkens ist neu aufgebaut. Nach mehreren Einzelkorrekturen war klar, dass das Flicken nicht mehr traegt: die Funktion hatte ueber 110 Zeilen und elf Verzweigungen, weil Farbe und Lebensanteil verschraenkt waren.</p>
        <p>Zum Vergleich: ForeverUnitFrames (Elements/Health.lua) braucht fuer dasselbe rund 40 Zeilen und einen SetStatusBarColor. Es rechnet nie mit Werten -- selbst der Verlauf laeuft ueber eine Farbkurve, die der Client auswertet, und die Balkenwerte sind rohe UnitHealth/UnitHealthMax ohne Prozentrechnung. Genau daran ist das hier jetzt angelehnt.</p>
        <p>• Eine Stelle entscheidet die Farbe (Grundfarbe), in sechs Schritten: nicht verbunden -&gt; grau, bezaubert -&gt; lila, im Fahrzeug -&gt; gruen, Spieler -&gt; Klassenfarbe, Begleiter -&gt; blau, sonst Gesinnung.</p>
        <p>• **Jede Abfrage laeuft ueber KlarerBool.** Ein geheimer Wert belegt nichts und faellt auf die Annahme dahinter zurueck. Vorher stand ganz vorn ein rohes UnitIsPlayer(unit) -- ein geheimer Wert haette dort jede Einheit in den Spieler-Zweig geschickt.</p>
        <p>• Der Dauerschalter ist weg. kurvenFarbeOk konnte die Kurvenfaerbung nach einem einzigen Fehlschlag bis zum Neuladen abstellen. Jetzt wird jeder Durchlauf fuer sich abgesichert.</p>
        <p>• Die Farbmodi (Schwellen, dunkle Varianten, Vollgesundheitsfarbe) rechnen mit den Farbanteilen. Sie greifen deshalb nur, wenn die Farbe lesbar ist; bei einer geheimen Klassenfarbe wird sie unveraendert gesetzt und die Modi entfallen fuer diese eine Einheit -- das ist sichtbar nur dort, wo vorher gar nichts Richtiges herauskam.</p>
        <p>Geprueft mit einem Trockenlauf gegen den echten Quelltext: Reihenfolge der sechs Schritte, geheime Wahrheitswerte belegen nichts, ohne Klassenfarbe gilt die Gesinnung statt weiss, und alle 16 Kombinationen der Weichen liefern eine Farbe -- kein Zweig faellt durch.</p>
        <br/>
        <h1>f1.30.3</h1>
        <p>Nach einem Blick in ForeverUnitFrames (Elements/Health.lua) -- dort stimmt beides, und zwar anders als bei mir.</p>
        <p>• Der Rueckfall war genau verkehrt herum. Ist UnitReaction nicht lesbar, galt bisher freundlich. Deshalb erschienen Elitegegner in Instanzen gruen. Die Vorlage macht es umgekehrt: nicht nachweislich befreundet heisst feindlich, und UnitIsFriend ist der einzige Beleg fuer das Gegenteil. Genau so jetzt auch hier -- bewusst eine Quelle, denn eine zweite waere wieder eine Stelle, an der ein unklarer Wert alles auf gruen kippt.</p>
        <p>• Eine geheime Klassenmarke ist kein Verlust mehr. RAID_CLASS_COLORS laesst sich damit nicht ansprechen -- F.GetClassColor gibt dann weiss zurueck, und so sahen Spieler nach einer Instanz aus. C_ClassColor.GetClassColor nimmt die Marke dagegen so, wie sie ist. Ist die zurueckgegebene Farbe selbst geheim, wird sie unveraendert an den Balken durchgereicht statt damit zu rechnen; die Schwellenmodi entfallen dann fuer diese eine Einheit.</p>
        <p>• Gar keine Klassenfarbe heisst nicht mehr weiss, sondern die Farbe der Gesinnung.</p>
        <br/>
        <h1>f1.30.2</h1>
        <p>Zwei Fehler, die erst in Instanzen auftreten -- dort macht Midnight Werte geheim, die draussen lesbar sind -- und danach bestehen bleiben.</p>
        <p>• Weisse Rahmen. UpdateHealthColor setzte bedingungslos states.class = UnitClassBase(unit). Ist die Klasse gerade geheim oder leer, wurde die bereits gelesene damit ueberschrieben, und F.GetClassColor faerbt ohne Klasse weiss. Jetzt wird nur uebernommen, was lesbar ist; beim Einheitenwechsel raeumt OnAttributeChanged die Zustandstabelle ohnehin ab, es bleibt also nichts vom vorigen Ziel stehen.</p>
        <p>• Die Kurvenfaerbung schaltete sich dauerhaft ab. Der Merker kurvenFarbeOk steht auf Dateiebene und wurde beim ersten Fehlschlag auf false gesetzt -- fuer alle Rahmen und bis zum naechsten Neuladen. Eine Instanz mit geheimen Werten genuegte. Jetzt wird er bei PLAYER_ENTERING_WORLD und ZONE_CHANGED_NEW_AREA wieder freigegeben, es wird also nach jedem Zonenwechsel neu versucht.</p>
        <br/>
        <h1>f1.30.1</h1>
        <p>Nach einer Messung im Spiel (Spinne im Ziel: Reaktion 2, angreifbar true, Art GEHEIM, Einstufung elite) drei Berichtigungen.</p>
        <p>• Der Zielrahmen blieb beim Zielwechsel stehen. Stufe, Art und Balkenfarbe zeigten noch das vorherige Ziel. Ursache: bei PLAYER_TARGET_CHANGED wird UnitButton_UpdateAll unmittelbar gerufen, und das bricht in seiner ersten Zeile ab, wenn der Rahmen gerade nicht sichtbar ist -- was beim Zielwechsel vorkommt, weil der Unit-Watch ihn kurz ausblendet. Cell hat dafuer ein Netz, _updateRequired, das der Tick alle 0,25 s abarbeitet; es wurde nur nicht gesetzt. Jetzt schon -- ebenso bei den Mitglieder-Zielrahmen, wenn ein Mitglied sein Ziel wechselt.</p>
        <p>• Eine geheime Art wird nicht mehr angezeigt. Reicht man den Wert ungelesen an die Schrift weiter, zeichnet der Client einen Platzhalter -- eine Spinne erschien dadurch als "Humanoid". Keine Angabe ist besser als eine falsche.</p>
        <p>• Nicht lesbare Gesinnung heisst nicht mehr automatisch freundlich. Ist UnitReaction geheim oder fehlt sie, wird jetzt zusaetzlich UnitCanAttack gefragt: was man angreifen kann, wird nicht gruen. Das betrifft Lebensbalkenfarbe und Namensfarbe gleichermassen.</p>
        <br/>
        <h1>f1.30.0</h1>
        <p>Zwei neue Indikatoren: Stufe und Art, und ein Abzeichen fuer die Einstufung. Gedacht fuer den Zielrahmen, aber wie alles ueber die Indikatorenverwaltung einstellbar und fuer Gruppen- und Zielrahmen getrennt.</p>
        <p>Stufe und Art (Nr. 32) zeigt etwa 62 Daemon.</p>
        <p>• Stufe anzeigen und Art anzeigen einzeln abschaltbar.</p>
        <p>• Stufe in Schwierigkeitsfarbe - rot, orange, gelb, gruen oder grau, gerechnet gegen die eigene Stufe wie bei Blizzard. Ein Boss (Stufe -1) erscheint als ??.</p>
        <p>• Lage, Schriftart, -groesse, -umriss, -schatten und Textfarbe wie gewohnt. Die Schrift haengt an derselben Ecke wie der Indikator und waechst von dort weg, steht also nicht mittig ueber ihrem Ankerpunkt.</p>
        <p>Einstufung (Nr. 33) zeigt Blizzards Abzeichen: Gold fuer Elite, Silber fuer Selten-Elite, einen Stern fuer Selten und das Boss-Symbol fuer Bosse. Groesse, Lage und Rahmenebene sind einstellbar.</p>
        <p>Zu den geheimen Werten:</p>
        <p>• Mit der Stufe wird gerechnet (Schwierigkeitsfarbe), sie muss also lesbar sein - ist sie geheim, bleibt sie weg, der Rest der Zeile steht trotzdem.</p>
        <p>• Die Art wird nur weitergereicht und darf geheim sein; ob es sie gibt, fragt type(). Sie erscheint also auch dort, wo der Client sie verbirgt.</p>
        <p>• Die Einstufung wird verglichen und deshalb nur benutzt, wenn sie als schlichter Text ankommt; ein geheimer Wert zeigt kein Abzeichen, statt eines zu erfinden. Dasselbe gilt fuer die Boss-Abfrage.</p>
        <p>Vorbild auf diesem Client war ForeverUnitFrames (Elements/Texts.lua und Elements/Classification.lua), bis hin zu den Atlasnamen der Abzeichen.</p>
        <p>Nebenbei berichtigt: Aktiv() - die Abfrage, ob ein Indikator fuer einen Knopf eingeschaltet ist - verglich noch mit dem einen Zielrahmen statt das Merkmal istZielSatz zu lesen. Die kleinen Zielrahmen neben den Gruppenmitgliedern haben dadurch die Schalter der Gruppenliste benutzt.</p>
        <br/>
        <h1>f1.29.9</h1>
        <p>Alle Reiter auf die neue Fensterbreite nachgezogen. Seit f1.29.6 ist das Optionsfenster 500 statt 432 breit; bis auf den Layout-Reiter endeten die Flaechen aber weiter bei 427 und liessen rechts einen leeren Streifen.</p>
        <p>• Vollbreite Flaechen 422 -&gt; 490, halbbreite 205 -&gt; 239 (die rechte jeweils von x = 222 auf 256, verschachtelt von 217 auf 251). Die Indikator-Einstellungen wachsen von 274 auf 342.</p>
        <p>• Betroffen sind Allgemein, Aussehen, Indikatoren, Klick-Zaubern, Werkzeuge (Schnellhilfe, Schnellzauber, Schlachtzug-Werkzeuge, Entzauber- und Zauberanfrage) und Ueber -- 41 Flaechen in elf Dateien; alle enden jetzt bei 495 von 500, genau wie im Layout-Reiter.</p>
        <p>• Die Inhalte behalten ihre Groesse, sie stehen also linksbuendig in den breiteren Flaechen. Buendig sind jetzt die Raender.</p>
        <br/>
        <h1>f1.29.8</h1>
        <p>• Die mittlere Spalte der Zielseite sitzt jetzt mittig. Die Abstaende waren 78 nach links und 38 nach rechts; bei drei Spalten zu 117 in einer 490 breiten Flaeche ergibt sich Gleichstand bei x = 180, also beidseitig 58.</p>
        <p>• "Verankerung an der Gruppe" heisst jetzt "Seite an der Gruppe" -- als Gegenstueck zu "Seite am Mitglied" daneben. Die alte Beschriftung war so lang, dass sie in die rechte Spalte lief und dort mit deren Beschriftung verschmolz.</p>
        <br/>
        <h1>f1.29.7</h1>
        <p>Die Zielseite steht jetzt in einem festen Raster. Nach dem Verbreitern überdeckte sich zwar nichts mehr, aber die drei Spalten begannen auf drei verschiedenen Höhen und die Zeilen hatten unterschiedliche Abstände.</p>
        <p>• Spalten bei 5 / 200 / 355, Zeilen bei -110 / -165 / -220 — in allen drei Spalten gleich. Nebeneinander stehen damit: Breite · Verankerung an der Gruppe · Seite am Mitglied, darunter Höhe · X Versatz (Gruppe) · X Versatz (Mitglied), darunter Power Größe · Y Versatz (Gruppe) · Y Versatz (Mitglied).</p>
        <p>• Die beiden Kästchen oben (Zielrahmen anzeigen und Ziele der Mitglieder) stehen auf derselben Höhe.</p>
        <p>• Der Zeilenabstand ist überall 55 statt teils 45, teils 55.</p>
        <br/>
        <h1>f1.29.6</h1>
        <p>Das Optionsfenster ist breiter, die Zielseite hat jetzt drei saubere Spalten. Mit 432 Bildpunkten war die Fläche randvoll: die lange Beschriftung „Benutze die gleiche Größe wie im Hauptprofil" reichte bis in die zweite Spalte, und die dritte lief in den Rand.</p>
        <p>• Fenster 432 &gt; 500 Bildpunkte breit. Die Flächen des Layout-Reiters wachsen mit (Layout, Gruppenfilter, Leisten Ausrichtung, Verschiedenes von 205 auf 239; Layout Setup von 422 auf 490).</p>
        <p>• Die Zielseite steht jetzt in drei Spalten bei 5 / 200 / 355: links Ein/Aus und Größe, in der Mitte Verankerung und Versatz des großen Rahmens, rechts der ganze Block für die Ziele der Mitglieder — Kästchen, Seite und Versatz beisammen.</p>
        <p>• Die Beschriftung des Kästchens heißt jetzt „Gleiche Größe wie Hauptrahmen". Die alte reichte 43 Zeichen weit und überdeckte die Nachbarspalte.</p>
        <br/>
        <h1>f1.29.5</h1>
        <p>Die Zielseite im Layout-Reiter war nicht mehr eindeutig. Seit f1.29.0 standen dort zwei Paare identisch beschrifteter Regler — „X Versatz" und „Y Versatz" einmal für den großen Zielrahmen und einmal für die Mitglieder-Rahmen. Wer am falschen zog, sah nichts passieren.</p>
        <p>• Die Regler nennen jetzt ihren Bezugspunkt: „X/Y Versatz (Gruppe)" für den großen Rahmen, „X/Y Versatz (Mitglied)" für die kleinen.</p>
        <p>• Das Kästchen „Ziele der Mitglieder" steht bei den übrigen Kästchen in der linken Spalte, wo seine Beschriftung Platz hat; vorher stand es ganz rechts und lief in den Rand. Seite und Versatz der Mitglieder bleiben in der dritten Spalte beisammen.</p>
        <p>• Die Beschriftung „Seite am Mitglied" überdeckte das Kästchen darüber — die Auswahl hat jetzt Abstand und beginnt unterhalb der Seitenknöpfe.</p>
        <p>• Die Seitenknöpfe (Haupt … Ziel) schnitten den Titel „Layout Setup" ab. Sie sind jetzt schmaler, der Titel bleibt lesbar.</p>
        <br/>
        <h1>f1.29.4</h1>
        <p>• Die Layout-Vorschau des Zielrahmens lag nicht mehr auf dem Rahmen. Sie führte die Positionsrechnung aus TargetFrame.lua ein zweites Mal — und seit f1.29.2 misst der echte Rahmen den Gruppenblock, während die Vorschau weiter mit der Größe eines Knopfes rechnete. Beim Ziehen am X-Versatz erschien deshalb ein verschobener, zu großer Kasten.</p>
        <p>• Bearbeitest du das gerade benutzte Layout, zeichnet die Vorschau jetzt einfach den echten Rahmen nach (SetAllPoints). Sie kann damit gar nicht mehr danebenliegen — auch nicht, wenn sich an der Rechnung noch einmal etwas ändert.</p>
        <p>• Nur für ein anderes, gerade nicht benutztes Layout wird weiter gerechnet; dort gibt es keinen echten Rahmen zum Nachzeichnen.</p>
        <p>• Reihenfolge berichtigt: Kästchen, Seitenauswahl und die beiden Versatzregler haben die Vorschau bisher vor dem Anwenden erneuert — sie hätte sonst immer eine Reglerstellung hinterhergehinkt. Jetzt wird erst angewandt, dann gezeichnet.</p>
        <p>• Die Schalter für die Ziele der Mitglieder erneuern die Vorschau jetzt ebenfalls: die kleinen Rahmen gehören zum Gruppenblock, an dessen Außenkante der große hängt.</p>
        <br/>
        <h1>f1.29.3</h1>
        <p>• Das eigene Ziel stand zweimal da. Dein eigener Gruppenknopf bekam einen Mitglieder-Zielrahmen — und dessen Einheit ist target, genau die, die auch der große Zielrahmen zeigt. Allein in der Welt fiel es am deutlichsten auf: dein Rahmen und daneben zweimal dasselbe Ziel. Dein eigener Knopf bekommt jetzt nur dann einen, wenn der große Zielrahmen aus ist. So siehst du dein Ziel immer genau einmal — und verlierst es auch nicht, wenn du nur die kleinen benutzt. Schaltest du den großen wieder ein, verschwindet der eigene kleine von selbst.</p>
        <p>• Die beiden Schalter sind jetzt unabhängig. Bisher hingen die kleinen Rahmen am Schalter des großen: war „Zielrahmen aktivieren" aus, waren auch die Mitglieder-Ziele aus — anders, als es im Änderungsverlauf zu f1.29.0 stand. Jetzt gilt „Zielrahmen aktivieren" dem großen und „Ziele der Mitglieder" den kleinen, so wie die Beschriftungen es sagen.</p>
        <br/>
        <h1>f1.29.2</h1>
        <p>Drei Berichtigungen an den Ziel-Rahmen der Gruppenmitglieder.</p>
        <p>• Zuordnung konnte danebengehen. An den kleinen Rahmen standen zwei konkurrierende Angaben, welche Einheit gemeint ist: useparent-unit zusammen mit unitsuffix und das Attribut unit. Welche davon RegisterUnitWatch und der Klick gewinnen lassen, ist nicht festgelegt — dadurch konnte ein Rahmen das Mitglied statt dessen Ziel zeigen. Jetzt gibt es nur noch eine Quelle: das Attribut unit ("raid3target"), genau wie beim großen Zielrahmen, wo es seit jeher funktioniert. Wechselt ein Mitglied im Kampf seine Einheit, wird die Zuordnung danach nachgezogen.</p>
        <p>• Größenänderungen schlugen nicht auf Rahmen und Rundung durch. Ändert man die Größe des Zielrahmens, bekamen die kleinen zwar die neue Größe, aber Rand, Rundung und Schatten blieben auf dem alten Maß. Beides wird jetzt bei jeder Einrichtung neu berechnet.</p>
        <p>• Der große Zielrahmen lag auf der ersten Reihe. CellMainFrame ist nur so groß wie ein einzelner Knopf, und der Versatz wurde aus main.size gerechnet — deshalb landete der Rahmen immer neben dem ersten Gruppenknopf, bei eingeschalteten Mitglieder-Zielen also genau auf dessen Ziel. Jetzt wird die wirkliche Ausdehnung des Blocks aus den sichtbaren Knöpfen gemessen (die Mitglieder-Rahmen zählen mit, der große selbst nicht), und er hängt an deren Außenkante. Lässt sich nicht messen — zu früh, nichts sichtbar —, bleibt es beim bisherigen Verhalten. Neu gemessen wird nach Layout-Änderungen, nach Gruppenänderungen und nach dem Kampf.</p>
        <br/>
        <h1>f1.29.1</h1>
        <p>• Die Mitglieder-Zielrahmen bekamen das Aussehen nicht. Sie standen da, zeigten aber keinen Hintergrund, keinen Rand, keine Rundung, keinen Schatten und keine Glanzkante — das eingestellte Layout schien an ihnen vorbeizugehen.</p>
        <p>• Ursache: Cell verteilt das Aussehen über F.IterateAllUnitButtons, und frisch angelegte Knöpfe haben die bisherigen Ereignisse nie gesehen. Ein nachträgliches Cell.Fire("UpdateAppearance") reicht dafür nicht: ohne which lässt dieser Weg den Hintergrund aus, und genau daran hängt alles Vermisste — Rundung.lua setzt Rand, Rundung, Schatten und Glanzkante hinter B.UpdateBackdrop und B.SetTexture, und sein eigener Empfänger springt nur bei which == "rundung" oder "reset" an.</p>
        <p>• Jetzt wird das Aussehen für jeden neu angelegten Rahmen von Hand nachgeholt — Textur, Farben, Schilde, Animation, Hervorhebung, Rahmen und bildpunktgenaue Größen.</p>
        <p>• Die kleinen Rahmen stehen jetzt in Cell.unitButtons.memberTarget und werden von F.IterateAllUnitButtons und F.IterateSharedUnitButtons mitgenommen. Damit erreichen sie künftig auch alle späteren Änderungen an Aussehen, Textur und Schrift.</p>
        <br/>
        <h1>f1.29.0</h1>
        <p>Ziele der Gruppenmitglieder. Der Zielrahmen kann jetzt zweimal auftreten: einmal groß für das eigene Ziel wie bisher, und zusätzlich einer neben jedem Gruppenmitglied, der zeigt, wen dieses Mitglied gerade im Ziel hat. Damit sieht man auf einen Blick, wer was angreift.</p>
        <p>• Es ist derselbe Knopf: Größe, Aussehen und die ganze Indikatorenliste kommen aus den Einstellungen des Zielrahmens. Eigens einstellbar sind nur Ein/Aus, die Seite am Mitglied (rechts, links, oben, unten) und ein Versatz — alles auf der Zielrahmen-Seite des Layout-Reiters.</p>
        <p>• Den großen Zielrahmen kann man dabei abschalten, wenn man nur die kleinen will; ist der Zielrahmen ganz aus, sind auch die kleinen aus.</p>
        <p>• Nur echte Mitglieder bekommen einen — keine Begleiter, Bosse oder Arenarahmen.</p>
        <p>• Für den Spieler selbst ist die Einheit schlicht target, nicht playertarget.</p>
        <p>Technisch:</p>
        <p>• Die Einheit löst der geschützte Code selbst auf (useparent-unit zusammen mit unitsuffix), damit RegisterUnitWatch den Rahmen auch im Kampf richtig ein- und ausblendet, wenn der Header den Mitgliedern neue Einheiten gibt. Vorbild dafür ist Units/PartyTargets.lua aus ForeverUnitFrames, das auf diesem Client nachweislich läuft.</p>
        <p>• Anlegen, Ausrichten und Ein-/Ausblenden sind auf einem geschützten Knopf im Kampf verboten und geschehen deshalb nur außerhalb; nach dem Kampf wird es nachgeholt (PLAYER_REGEN_ENABLED).</p>
        <p>• Einheiten der Art raid3target bekommen keine eigenen Ereignisse. Deshalb ein Takt: der Lebensbalken alle 0,25 s und nur für sichtbare Rahmen, und ein vollständiges Auffrischen genau dann, wenn das Mitglied sein Ziel wechselt (UNIT_TARGET).</p>
        <p>• Die Erkennung „gehört zum Zielsatz" hängt nicht mehr am Vergleich mit dem einen Zielrahmen, sondern an einem Merkmal — so bekommen alle diese Rahmen dieselbe Indikatorenliste und dieselben getrennten Farben und Schalter.</p>
        <br/>
        <h1>f1.28.0</h1>
        <p>Eigene Namensfarbe jetzt auch je Gesinnung. Die Liste „Eigene Farbe je Klasse" beim Namenstext-Indikator hat drei Zeilen mehr: freundlich, neutral und feindlich. Sie greifen bei Einheiten ohne Klasse (NSC, Begleiter) — und damit vor allem im Zielrahmen, dessen Lebensbalken dort grün, gelb oder rot ist. Weiße Schrift auf dem gelben Balken eines neutralen Ziels war kaum zu lesen; jetzt lässt sich dafür eine dunkle Farbe setzen, ohne die Namensfarbe überall sonst anzufassen.</p>
        <p>• Bei Spielern gilt weiterhin die Klassenzeile; die Gesinnung kommt nur zum Zug, wenn es keine Klasse gibt.</p>
        <p>• Nicht angehakte Zeilen verhalten sich unverändert — es gilt die Farbe darüber.</p>
        <p>• Die Einteilung ist dieselbe, die der Lebensbalken für grün, gelb und rot verwendet (jetzt an einer Stelle statt zweimal). Ist die Gesinnung geheim oder nicht lesbar, gilt freundlich, genau wie beim Balken.</p>
        <p>• Wie alle Indikator-Werte getrennt für Gruppen- und Zielrahmen.</p>
        <br/>
        <h1>f1.27.0</h1>
        <p>Der Fähigkeitenbalken ist ein Indikator geworden. Bisher hing er fest unter dem Zielrahmen und kannte nur „an/aus" und eine Höhe. Jetzt steht er in der Indikatorenverwaltung wie jeder andere — und damit im Rahmen selbst, an der Stelle, die man ihm gibt.</p>
        <p>• Einstellbar: Ein/Aus, Größe (Länge und Höhe), Lage im Rahmen, Rahmenebene, Schriftart, -größe, -umriss und -schatten.</p>
        <p>• Vier Farben einzeln wählbar: Wirken, Kanalisieren, nicht unterbrechbar und die Schriftfarbe.</p>
        <p>• Laufzeit anzeigen — die Restzeit rechts im Balken, abschaltbar.</p>
        <p>• Unterbrechbarkeit anzeigen — nicht unterbrechbare Zauber erhalten die dritte Farbe. Der Client entscheidet darüber, ohne dass der Wert gelesen wird (SetVertexColorFromBoolean); geheime Angaben bleiben geheim.</p>
        <p>• Entzauberbares markieren — ein Zeichen oben rechts im Balken, wenn die Einheit gerade etwas trägt, das du entfernen kannst: bei Freundlichen eine Schwächung, die deine Klasse entzaubern kann (das rechnet Cell schon für die Entzauber-Anzeige aus), bei Gegnern eine stehlbare oder magische Stärkung.</p>
        <p>Weil es ein Indikator ist, gilt das alles für Gruppen- und Zielrahmen, jeweils getrennt eingestellt. In der Vorschau des Einstellungsfensters zeigt er ein stehendes Beispiel.</p>
        <p>Was sonst noch dazugehört:</p>
        <p>• Zauber und Fähigkeit sind für den Client dasselbe (UnitCastingInfo): der Wolf beißt und der Bär brüllt stehen im Balken wie ein Zauber.</p>
        <p>• Der Balken fragt zehnmal je Sekunde nach, und nur solange sein Knopf sichtbar ist — statt sich bei jedem Einheitenwechsel neu an die UNIT_SPELLCAST-Ereignisse zu hängen.</p>
        <p>• Gerechnet wird mit geheimen Werten nichts: Anfang und Ende gehen als Bereich an den Balken, sein Wert ist die Uhr. Ob überhaupt gewirkt wird, fragt type().</p>
        <p>• Umzug bestehender Einstellungen: War der angedockte Balken an, wird der Indikator des Zielrahmens eingeschaltet und auf die gespeicherte Höhe und die Breite des Zielrahmens gebracht. Die alte Angabe entfällt, ebenso das Kästchen und der Höhenregler auf der Layout-Seite.</p>
        <br/>
        <h1>f1.26.2</h1>
        <p>• Zielrahmen erbte Farben und Schalter der Gruppenrahmen. Gemeldet an der eigenen Farbe je Klasse (Namenstext) — die Ursache saß tiefer: Cell hält einige Indikator-Werte in Tabellen, die für alle Knöpfe gemeinsam gelten, und gefüllt wurden sie allein aus der Liste der Gruppenrahmen. Betroffen waren Namens- und Ressourcentext-Farbe, die eigene Farbe je Klasse, der Ressourcentext-Filter, die Entzauber-Filter sowie die Schalter „nur von mir entzauberbar“, „nur stärksten Glanz“, „im Kampf verbergen“, „nur außerhalb des Kampfes“ und „nur Überschilde“.</p>
        <p>• Der Zielrahmen hat dafür jetzt eigene Werte. Grundlage sind die der Gruppenrahmen — was in seiner Liste nicht gesetzt ist, verhält sich unverändert; was dort steht, gilt nur für ihn.</p>
        <p>• Sie werden neu eingelesen, wenn sich eine der beiden Listen ändert.</p>
        <p>• Geprüft war schon vorher sauber getrennt: Ein/Aus, Lage, Größe, Schriftart, Rahmenebene und die Zauberlisten eigener Indikatoren — die stehen am Knopf selbst. Bewusst gemeinsam bleibt nur, ob ein Indikator überhaupt versorgt wird (ist er in einer der beiden Listen an, läuft die Berechnung; sichtbar wird er trotzdem nur dort, wo seine Liste es sagt) und die Anzahl der Symbolplätze, die ein Indikator anlegt.</p>
        <br/>
        <h1>f1.26.1</h1>
        <p>• Umschalter Gruppenrahmen / Zielrahmen war kaum zu sehen. Er saß in der Überschriftzeile des Vorschaufensters, war zu schmal und wurde am Rand abgeschnitten („Ziel | Gruppen…“). Jetzt steht er in einer eigenen Zeile unter der Überschrift, mittig und breit genug für die ganze Beschriftung; das Vorschaufenster hat dafür eine Zeile mehr Kopf bekommen.</p>
        <br/>
        <h1>f1.26.0</h1>
        <p>• Eigene Indikatorenverwaltung für den Zielrahmen (Etappe 1 von 2). Was in der Gruppe sinnvoll ist, ist es auf einem Ziel selten — und umgekehrt. Der Zielrahmen hat deshalb jetzt seine eigene Indikatorenliste.</p>
        <p>• Im Reiter Indikatoren schaltet der Knopf über der Vorschau (Gruppenrahmen / Zielrahmen) nicht mehr nur die Vorschaugröße um, sondern die ganze Bearbeitung: Liste, Einstellungen und Vorschau gehören danach zum gewählten Satz.</p>
        <p>• Beim Zielrahmen ist alles aus. Was dort stehen soll, schaltet jeder selbst zu — mit eigener Lage, Größe, Schrift und Farbe, unabhängig von den Gruppenrahmen.</p>
        <p>• Eigene (selbst angelegte) Indikatoren gibt es in beiden Sätzen. Die des Zielrahmens heißen intern tindicatorN und stehen damit neben denen der Gruppe statt an ihrer Stelle; ihre Zauberlisten werden getrennt geführt.</p>
        <p>• Technisch: Jeder Knopf trug seine Einstellungen schon immer selbst (b._config) — nur gefüllt wurden sie alle aus derselben Liste. Jetzt entscheidet eine Stelle, welche Liste ein Knopf bekommt. Die Schalter, die für alle Knöpfe gemeinsam gelten (ob ein Indikator überhaupt versorgt wird), werden aus beiden Listen eingeschaltet; sichtbar wird ein Indikator trotzdem nur dort, wo seine eigene Liste es sagt.</p>
        <p>• Bestehende Layouts bekommen die zweite Liste beim Laden angelegt, Import ebenso. Noch nicht dabei: das Kopieren von Indikatoren zwischen Layouts (Kopieren) betrifft weiterhin nur die Gruppenrahmen.</p>
        <p>Als nächstes: der Fähigkeitenbalken als voll einstellbarer Indikator (Höhe, Länge, Schrift, Farbe, Laufzeit, unterbrechbar/entzauberbar).</p>
        <br/>
        <h1>f1.25.2</h1>
        <p>• Fehler beim Öffnen der Indikatoren behoben. Der neue Schalter Gruppenrahmen / Zielrahmen klickte sich beim Aufbau des Fensters selbst an, um die gespeicherte Wahl zu zeigen — zu diesem Zeitpunkt steht das Layout aber noch nicht, und der Zugriff lief ins Leere (attempt to index upvalue 'currentLayoutTable'). Er hebt die Wahl jetzt nur farblich hervor, ohne etwas auszulösen; die Vorschau stellt ShowTab gleich darauf. Zusätzlich steigt die Vorschau ohne Layout still aus, statt zu stolpern. Derselbe Klick beim Aufbau ist auch beim Umschalter der Klick-Zauber entfernt.</p>
        <br/>
        <h1>f1.25.1</h1>
        <p>• Vorschauknopf blieb beim Ziehen stehen. Der Griff veränderte den echten Rahmen, die Vorschau daneben aber nicht: UpdateSize frischte den großen Vorschauknopf nur auf der Seite Haupt auf — seit f1.25.0 zeigt er aber jede Seite. Er zieht jetzt bei jeder Größenänderung mit, ebenso beim Umschalten von „Größe der Hauptknöpfe übernehmen“ und beim Wechsel der Seite.</p>
        <br/>
        <h1>f1.25.0</h1>
        <p>• Vorschau für den Zielrahmen in beiden Reitern.</p>
        <p>• Layouts: Der große Vorschauknopf zeigt jetzt den Knopf der Seite, die gerade bearbeitet wird — auf der Seite Ziel also den Zielrahmen in seiner Größe, mit seinem Kraftbalken. In der Überschrift steht, welche Seite gemeint ist („Vorschau: Ziel“). Damit verändert der Griff auch sichtbar das, was daneben steht. Übernimmt eine Seite die Größe der Hauptknöpfe, zeigt die Vorschau diese.</p>
        <p>• Layouts: Der Kasten des Zielrahmens hängt jetzt am Vorschau-Schalter (Vorschau: Gruppe/Schlachtzug) wie die von NPC, Haustier und Spotlight und blendet mit ihnen aus; bisher erschien er nur beim Ändern einer Einstellung und blieb beim Abschalten stehen.</p>
        <p>• Indikatoren: Über der Vorschau sitzt ein Schalter Gruppenrahmen / Zielrahmen. Die Indikatoren sind für beide dieselben, aber der Zielrahmen ist anders geschnitten — eine Lage, die auf dem Gruppenknopf passt, sitzt dort schnell daneben. Die Wahl bleibt gespeichert.</p>
        <br/>
        <h1>f1.24.0</h1>
        <p>• Fähigkeitenbalken am Zielrahmen (Etappe 3 von 3). Zeigt, was das Ziel gerade wirkt — Zauber ebenso wie Fähigkeiten von Gegnern (der Wolf beißt, der Bär brüllt). Für den Client ist beides dasselbe; UnitCastingInfo und UnitChannelInfo liefern es gleichermaßen.</p>
        <p>• Angedockt unter dem Zielrahmen, mit Symbol, Name und Restzeit. Höhe einstellbar (8 bis 40) unter Layouts &gt; Ziel, abschaltbar.</p>
        <p>• Kanalisierte Zauber laufen rückwärts und in eigener Farbe.</p>
        <p>• Nicht unterbrechbar färbt den Balken grau. Dieser Wert kann auf diesem Client geheim sein und ließe sich dann nicht abfragen — gefärbt wird deshalb über SetVertexColorFromBoolean, das die Entscheidung dem Client überlässt, ohne den Wert zu lesen. Denselben Weg geht BetterBlizzFrames in seiner Forever-Fassung.</p>
        <p>• Auch Name, Symbol, Anfang und Ende können geheim sein. Sie werden nur an Widgets weitergereicht: der Balken bekommt Anfang und Ende als Bereich, sein Wert ist die Uhr — gerechnet wird nichts. Ob überhaupt gewirkt wird, fragt type(), nie eine Wahrheitsprüfung. Ist das Ende lesbar, steht die Restzeit da; sonst wird das Dauer-Objekt des Clients gefragt, und wenn es das auch nicht hergibt, bleibt das Feld leer statt zu raten.</p>
        <p>• Ein Stopp-Ereignis beendet den Balken erst, nachdem der Client gefragt wurde, was das Ziel jetzt tut: ein später Stopp eines früheren Zaubers darf einen neuen nicht löschen. Bleibt das Stopp-Ereignis aus, beendet ein lesbares Ende in der Vergangenheit den Balken.</p>
        <p>• Der Balken hängt an CellParent statt am Zielrahmen: dessen Eltern stammen aus SecureFrameTemplate, ein Ein- oder Ausblenden im Kampf wäre dort verboten — und genau dann wird er gebraucht.</p>
        <br/>
        <h1>f1.23.0</h1>
        <p>• Reichweitenprüfung mit selbst gewähltem Zauber. Unter Aussehen &gt; Reichweitenprüfung lässt sich für jede der vier Lagen ein Zauber aus dem eigenen Zauberbuch wählen, dessen Reichweite dann gemessen wird: freundlich, feindlich, tot (Wiederbelebung) und Begleiter. „Standard“ lässt Cell wie bisher entscheiden.</p>
        <p>• Hintergrund: Cell nimmt je Klasse einen festen Zauber — beim Priester etwa Schnellheilung. Wer auf größere Entfernung heilt oder den Zielrahmen für Schadenszauber nutzt, misst damit das Falsche.</p>
        <p>• Die Auswahl greift sofort, ohne Neuladen, und gilt für alle Rahmen einschließlich des Zielrahmens.</p>
        <p>• Ein Zauber, den der Charakter (noch) nicht kann, wird übergangen; Cell fällt dann auf seine übrigen Prüfungen zurück, statt stehen zu bleiben.</p>
        <p>• Umgesetzt über die Tabellen CELL_RANGE_CHECK_*, die Cell dafür schon vorsieht — die Prüfung selbst bleibt unverändert.</p>
        <br/>
        <h1>f1.22.0</h1>
        <p>• Eigene Klick-Zauber für den Zielrahmen (Etappe 2 von 3). Im Reiter Klick-Zaubern steht oben rechts ein Umschalter Gruppenrahmen / Zielrahmen. Beide Sätze werden getrennt gespeichert und getrennt angewandt: der Zielrahmen hört nur auf seinen eigenen Satz, die Gruppenrahmen bleiben unberührt.</p>
        <p>• Alle Zauber statt der kuratierten Liste: Für den Zielrahmen kommt die Auswahl aus dem Zauberbuch (C_SpellBook) — also auch Schadenszauber, nicht nur das, was auf freundliche Ziele passt. Je Zaubername ein Eintrag mit dem höchsten Rang; die übrigen Ränge stehen wie gewohnt im Untermenü. Passive Zauber und fremde Spezialisierungen bleiben draußen, sortiert wird alphabetisch.</p>
        <p>• Vorbelegt ist links anvisieren, rechts Einheitenmenü.</p>
        <p>• Beim Zielrahmen entfallen die Bereiche Profile, Immer anvisieren und Kluge Wiederbelebung — Spezialisierungen gibt es auf diesem Client nicht, und die beiden anderen ergeben auf einem feindlichen Ziel keinen Sinn.</p>
        <p>• Hintergrund: Forever meldet sich als Retail, deshalb schreibt Cell @mouseover in die Klick-Makros. Das läuft ohne sichere Snippets, die dieser Client nicht übersetzen kann — und damit greift es auf dem Zielrahmen genauso wie auf den Gruppenrahmen. Mausrad- und Tastaturbelegungen bleiben auch hier wirkungslos und sind weiter ausgegraut.</p>
        <p>Als nächstes: der Zauberbalken am Zielrahmen, danach eigene Indikatoren.</p>
        <br/>
        <h1>f1.21.0</h1>
        <p>• Zielrahmen hängt jetzt fest am Gruppenrahmen. Er sitzt an der Ecke, aus der die Gruppenknöpfe wachsen, und wandert mit ihnen — verschiebst du die Gruppe, kommt er mit. Eine eigene freie Position gibt es nicht mehr.</p>
        <p>• Unter Layouts &gt; Ziel ist die Seite wählbar (unten, oben, links, rechts, Vorgabe unten) und dazu ein Versatz in X und Y.</p>
        <p>• Die Pille bleibt: Ziehen verschiebt den Rahmen wie gewohnt mit der Maus, gespeichert wird aber der Versatz zur Gruppe — die Verankerung bleibt also erhalten. Beim Loslassen wandern die Regler mit.</p>
        <p>• Die Vorschau im Layout-Reiter rechnet genauso und zeigt den Rahmen an derselben Stelle; gezogen wird dort nichts mehr.</p>
        <p>• Der Bezugspunkt ist bewusst die Ankerecke der Gruppe und nicht die Kante des ganzen Blocks: so springt der Zielrahmen nicht, wenn aus fünf Spielern fünfundzwanzig werden.</p>
        <br/>
        <h1>f1.20.1</h1>
        <p>• Weißer Kasten auf dem Bildschirm behoben: Die Ziel-Vorschau im Layout-Reiter übergab Cell.RundungVorschau einen Rahmen statt einer Textur. Die Funktion legt ihre Hilfstexturen (Schatten, Glanzkante) am Elternrahmen ab — der ist beim Zielrahmen der Hauptrahmen, und dort blieben sie sichtbar stehen, auch nach dem Schließen des Reiters. Die Vorschau ist jetzt wie die von NPC, Haustier und Spotlight aufgebaut.</p>
        <p>• Ziel-Seite: Beschriftung „Ankerpunkt“ blieb ohne Auswahlliste stehen. Sie hängt jetzt an der Liste selbst und wird mit ihr ausgeblendet.</p>
        <p>• Größengriff greift nicht mehr daneben: Steht auf einer Seite „Größe der Hauptknöpfe übernehmen“, sind ihre Regler gesperrt — dann tut auch der Griff nichts mehr, statt heimlich die Hauptknöpfe zu verändern. Er ist in dem Fall abgeblendet und sagt es im Hinweisfenster.</p>
        <br/>
        <h1>f1.20.0</h1>
        <p>• Zielrahmen (Etappe 1 von 3): Ein eigener Rahmen für das aktuelle Ziel, unter Layouts &gt; Layout-Einrichtung &gt; Ziel einzuschalten. Er ist aus demselben Unit-Knopf gebaut wie die Gruppenrahmen — alle Indikatoren, Aussehens- und Layouteinstellungen von Cell greifen deshalb unverändert auch hier.</p>
        <p>• Größe, Kraftbalken-Stärke und „Größe der Hauptknöpfe übernehmen“ wie bei Haustier, NPC und Spotlight; die Größe lässt sich auch mit dem Griff an der Vorschau ziehen (der ändert jetzt die Größe der gewählten Seite statt immer der Hauptknöpfe).</p>
        <p>• Verschoben wird er an seiner Pille mit dem Zielkreuz (neue Grafik Ziel.tga), die wie das übrige Menü sperrbar ist und verblasst. Position und Größe stehen im Layout, jedes Layout hat also seinen eigenen Zielrahmen.</p>
        <p>• Die Vorschau im Layout-Reiter zeigt den Rahmen mit runden Ecken, Schatten und Glanzkante wie die echten Knöpfe.</p>
        <p>• Ein- und Ausblenden übernimmt RegisterUnitWatch; ein Show/Hide aus Lua wäre auf einem geschützten Knopf im Kampf verboten. Derselbe Weg wie beim NPC-Rahmen.</p>
        <p>• Lebensbalken feindlicher Einheiten nach Reaktion gefärbt: feindlich rot, neutral gelb, freundlich weiter grün. Bisher war jeder NPC grün — auf einem Zielrahmen (und an den Boss-Rahmen) war das irreführend.</p>
        <p>• „Left-Drag“ hieß auf Deutsch „Ziehen nach links“; gemeint ist das Ziehen mit der linken Maustaste, jetzt „Links ziehen“.</p>
        <p>Als nächstes: Zauberbalken am Zielrahmen (f1.21.0), eigene Klick-Zauber mit allen Zaubern aus dem Zauberbuch samt Rängen (f1.22.0), danach eigene Indikatoren für den Zielrahmen.</p>
        <br/>
        <h1>f1.19.0</h1>
        <p>• Sprache von Cell wählbar: Unter Allgemein &gt; Sonstiges steht ein Auswahlfeld „Sprache / Language“ (zweisprachig, damit man auch aus einer fremden Sprache zurückfindet). „Spielsprache“ übernimmt wie bisher die Sprache des Clients; sonst zählt die Auswahl. Sie gilt accountweit (CellProfiles.sprache) und bleibt beim Profilwechsel erhalten; nach der Umstellung fragt Cell nach einem Neuladen.</p>
        <p>• Angeboten werden Englisch, Deutsch, Spanisch (Spanien/Mexiko), Französisch, Italienisch, Portugiesisch und Russisch — alles, was die Schrift Inter darstellen kann. Chinesisch und Koreanisch bleiben über „Spielsprache“ erreichbar.</p>
        <p>• Dazu setzen die .toc-Dateien LoadSavedVariablesFirst, damit die Auswahl schon beim Laden der Sprachdateien bekannt ist (dasselbe Mittel nutzen Leatrix Plus und Questie auf Forever).</p>
        <p>• Zwei feste deutsche Meldungen übersetzbar gemacht (Profilimport ohne Neuladen, Schlachtzugsbrowser ohne Instanzen) und einen falschen Textschlüssel in den Klick-Zaubern berichtigt („Click Castings“ &gt; „Click-Castings“), der im Fenster unübersetzt erschien.</p>
        <br/>
        <h1>f1.18.1</h1>
        <p>• Buff-Tracker im neuen Stil: Die Symbole haben runde Ecken (Radius passend zur Symbolgröße), einen weichen Schatten und einen dünnen Ring; die Anzahl fehlender Spieler steht in einer roten Plakette oben rechts statt als nackte Zahl. Das Verschiebefenster ist abgerundet und in der Akzentfarbe. Funktion und Einstellungen unverändert.</p>
        <br/>
        <h1>f1.18.0</h1>
        <p>• Layout-Vorschau mit Effekten: Die Kästen der Vorschau (Gruppe, Schlachtzug, Begleiter, NPC, Spotlight) zeigen jetzt runde Ecken, Schlagschatten und Glanzkante wie die echten Knöpfe und ziehen bei Änderungen unter Aussehen &gt; Effekte sofort mit.</p>
        <p>• Knopfgröße per Maus: Unten links an der Einzelknopf-Vorschau im Layout-Reiter sitzt ein Griff. Ziehen nach links macht die Knöpfe breiter, nach unten höher; live wie die Regler Breite/Höhe, die mitwandern (Grenzen 20 bis 500, geändert wird die Größe der Hauptknöpfe).</p>
        <br/>
        <h1>f1.17.0</h1>
        <p>• Profile in der Gilde teilen: Unter Über &gt; Profile schreibt der neue Teilen-Knopf einen Link zum aktiven Profil in den Gildenchat („[Cell.Profile: Name - Spieler]“). Gildenmitglieder mit Cell klicken ihn an, fragen das Profil an und übernehmen es immer als neues Profil („Name (Absender)“); das eigene aktive Profil bleibt unberührt.</p>
        <p>• Code-Schnipsel werden beim Senden und beim Empfangen entfernt; Klick-Zauber und Spitznamen bleiben die des Empfängers.</p>
        <p>• Beantwortet wird nur das Profil, das in dieser Sitzung geteilt wurde.</p>
        <p>• Übertragung über den Gilden-Addonkanal (Spielernamen auf Forever mit Vor- und Nachnamen); noch nicht mit zwei Spielern im Spiel getestet.</p>
        <p>• Menü verblassen: „Menü ausblenden“ heißt jetzt „Menü verblassen“ — die Pillen gehen ohne Maus auf 25 % zurück statt ganz zu verschwinden und werden beim Zeigen schnell wieder voll sichtbar.</p>
        <br/>
        <h1>f1.16.0</h1>
        <p>• Menüknöpfe über den Rahmen neu: statt rotem und blauem Kästchen dunkle Pillen mit Symbol — Zahnrad (Optionen) und zwei Figuren (Schlachtzug); die gewohnte Farbe bleibt als Rand, beim Zeigen leuchtet die Pille darin auf. 24 × 12 statt 20 × 10 (hochkant 12 × 24), damit die Symbole lesbar sind. Klicks, Ziehen und Ausblenden unverändert. Neue Grafiken Zahnrad.tga und Gruppe.tga aus Media/Rund/Grafiken_erzeugen.py (neue Dateien: einmal das Spiel neu starten).</p>
        <p>• Aggro (blinken): Lauflicht senkrecht als weiterer Effekt — der Fleck gleitet oben und unten hin und her, für schmale hohe Leisten (z. B. 4 × 40).</p>
        <p>• Vorschau zeigt den vollen Namen: Indikatoren-, Layout- und Raid-Debuff-Vorschau nahmen nur UnitName (auf Forever nur der Vorname). Jetzt mit Nachname wie auf den echten Rahmen.</p>
        <br/>
        <h1>f1.15.0</h1>
        <p>• Indikatoren in der Vorschau ziehen: Den gewählten Indikator mit gedrückter linker Maustaste direkt auf dem Vorschauknopf verschieben. Es ändern sich die Versätze X/Y (beim Statustext nur Y), Anker und Bezug bleiben. Während des Ziehens folgt die Vorschau, beim Loslassen wird gespeichert — die Regler zeigen die neuen Werte, alle Rahmen übernehmen sie. Die Skalierung der Vorschau wird eingerechnet, Grenzen wie bei den Reglern (-150 bis 150).</p>
        <br/>
        <h1>f1.14.0</h1>
        <p>• Aggro (blinken) einstellbar: Indikatoren &gt; Aggro (blinken) hat jetzt Effekt und Tempo (25–300 %).</p>
        <p>• Blinken — Cells bisheriges Verhalten (Vorgabe).</p>
        <p>• Pulsieren — weiches Ein- und Ausblenden hin und zurück.</p>
        <p>• Lauflicht — wie das Auge der Zylonen: ein weich auslaufender Fleck gleitet in einer dunklen Leiste hin und her, beides in der Bedrohungsfarbe. Am besten breit und flach einstellen (z. B. 60 × 4). Gespeichert je Layout als aggroEffect; ohne Eintrag bleibt alles wie bisher. Animationen mit denselben Bausteinen wie Cells Aktionen.</p>
        <br/>
        <h1>f1.13.2</h1>
        <p>• Schnellhilfe / Schnellzauber: Der Hinweis oben lief über den Rand des Bereichs hinaus. Jetzt „Tasten für schnelles Zaubern und Buff-Überwachung“ und „Diese Einstellungen gelten je Spezialisierung“. Zweiter Prüflauf mit /fdiag texte: sonst keine abgeschnittenen oder überdeckten Texte mehr.</p>
        <br/>
        <h1>f1.13.1</h1>
        <p>• Entzauber-Symbole scharf: Cells Symbole für Magie, Fluch, Krankheit, Gift und Blutung waren nur 16 × 16 Pixel groß und wirkten vergrößert unscharf. Neu gezeichnet in 64 × 64 — gleiche Formen und Farben, mit schwarzem Rand und Farbverlauf wie bisher. Erzeugt von Media/Debuffs/Symbole_erzeugen.py; Dateinamen unverändert, damit alle Stellen (Rahmen, Debuff-Typ-Farben, Indikator-Einstellungen) sie nutzen.</p>
        <br/>
        <h1>f1.13.0</h1>
        <p>Neues Einstellungsfenster, Teil 1b: Bedienelemente.</p>
        <p>• Knöpfe, Eingabefelder, Auswahllisten und Bildlaufleisten mit runden Ecken und feinem 1-Pixel-Rand, Grund leicht bläulich passend zur Hülle. Gebaut zentral in Widgets/Widgets.lua mit denselben Masken wie die Einheitenknöpfe (Media/Rund); Cells Farbaufrufe (Hover, Auswahl, Gruppen) wirken weiter. Sichere Knöpfe bleiben unverändert.</p>
        <p>• Auswahllisten: ein einziges rundes Feld mit schlankem Pfeil statt Kasten mit Extra-Knopf; beim Zeigen leuchtet der Rand in Akzentfarbe.</p>
        <p>• Kontrollkästchen: angehakt in Akzentfarbe gefüllt mit weißem Haken.</p>
        <p>• Schieberegler: schmale runde Spur, der Teil bis zum Wert in Akzentfarbe, runder weißer Griff.</p>
        <p>• Neue Grafiken Haken.tga und Pfeil.tga, erzeugt von Media/Rund/Grafiken_erzeugen.py.</p>
        <p>Eigene Namensfarbe je Klasse. Indikatoren &gt; Namenstext &gt; „Eigene Farbe je Klasse“: für einzelne Klassen eine eigene Schriftfarbe, die Vorrang vor der normalen Farbe hat — etwa dunkle Schrift für Priester auf weißem Balken. Nur für Spieler; offline, bezaubert oder im Fahrzeug gilt weiter Cells Farbe. Gespeichert je Layout.</p>
        <p>Deutsche Texte vollständig lesbar. Gemessen im Spiel mit /fdiag texte (!ForeverDiag): Schriften, die gekürzt sind, über ihre Karte hinausragen oder andere Elemente überdecken.</p>
        <p>• Kürzere Übersetzungen, u. a. „Blizzard-Gruppe verbergen“, „Eigene Spitznamen“, „Abstand X/Y“, „Gruppenabstand“, „Schlachtzug Welt“, „Trennzeichen“, „Nur von mir bannbare Debuffs“, „Zeitlimit“, „Zurücksetzen“; Indikatorliste z. B. „LP-Schwellen“, „Externe CDs“, „Defensiv-CDs“, „Marker (Spieler)“, „Fehlende Buffs“; Zusammensetzungen wie „Kampfsymbol“, „Namenstext“. Tippfehler „Spezalisierung“ behoben.</p>
        <p>• Breiter, wo Kürzen nicht reichte: „Relativ zu“, „Ressourcenfarbe“, „Zurücksetzen“, „Hinzufügen“.</p>
        <p>• Entzauberungs-Hervorhebung: „Gesundheitsleiste“ steht einmal im Titel statt in jedem Eintrag.</p>
        <p>• Effekte-Regler ohne Grenzwerte — „200 %“ lag unter dem Wertfeld.</p>
        <br/>
        <h1>f1.12.1</h1>
        <p>• Layouts: Die Vorschau lag links neben dem Fenster — genau dort, wo jetzt die Seitenleiste sitzt. Sie steht jetzt links an der Seitenleiste vorbei, und der Scrollbereich lässt auch links Platz, damit sie beim Scrollen nicht abgeschnitten wird.</p>
        <br/>
        <h1>f1.12.0</h1>
        <p>Neues Einstellungsfenster, Teil 1a: Aufbau.</p>
        <p>• Seitenleiste links mit allen Bereichen (statt zwei Reihen Reiter oben); der aktive Bereich mit Akzentstrich. Oben „Cell“ und die Version, unten das aktive Profil — ein Klick darauf öffnet „Über“.</p>
        <p>• Kopfzeile mit Name und kurzer Beschreibung des Bereichs, Schließen rechts.</p>
        <p>• Hülle mit runden Ecken, feinem Rand und Schatten um Seitenleiste, Kopf und Inhalt.</p>
        <p>• Bereiche als Karten: jede Gruppe von Einstellungen liegt auf einer abgerundeten Fläche, Titel hell statt in Akzentfarbe, ohne Unterstrich.</p>
        <p>• Scrollen: Ist ein Bereich höher als der Bildschirm (bei 1440 Pixel Höhe z. B. „Aussehen“ und „Über“), begrenzt sich das Fenster und der Inhalt scrollt mit dem Mausrad; rechts zeigt ein schmaler Balken die Position. Vorschaufenster rechts neben dem Fenster bleiben sichtbar.</p>
        <p>• „Utilities“ heißt auf Deutsch jetzt „Werkzeuge“.</p>
        <p>Teil 1b (Schieber, Auswahlfelder, Häkchen und Knöpfe im neuen Look) folgt.</p>
        <br/>
        <h1>f1.11.0</h1>
        <p>• Kräftigere Effekte möglich: Schattenstärke und Glanzstärke gehen jetzt bis 200 % (vorher 100 %). Bis 100 % sieht alles aus wie bisher.</p>
        <p>• Schatten über 100 %: eine zweite Lage derselben Schattengrafik kommt dazu, der Schatten wird dichter (bei 200 % beide Lagen voll).</p>
        <p>• Glanz über 100 %: die helle Linie wird bis voll deckend, der Schimmer bis doppelt so stark.</p>
        <br/>
        <h1>f1.10.0</h1>
        <p>• Eingeprägte Namen. Der Schalter „Weicher Namensschatten“ ist jetzt die Auswahl Namensschatten (Aussehen &gt; Effekte): Standard, Weich oder Eingeprägt. Eingeprägt legt eine dunkle Kante über und eine helle unter die Schrift — sie wirkt wie in den Balken gedrückt, am deutlichsten auf dunklen Balken. Die helle Kante ist eine Kopie des Namens, die jedem SetText folgt (auch geheimen Namen und Cells Kürzung). Wirkt, wenn beim Namenstext „Schatten“ an ist. Wer bisher „Weich“ eingeschaltet hatte, behält es.</p>
        <p>• Effekte-Bereich neu geordnet: drei feste Spalten; die Beschriftungen überdeckten sich („Weicher Namensschatten“ lag über „Rahmenfarbe“, „Abgerundete Ecken“ stieß an „Schlagschatten“).</p>
        <br/>
        <h1>f1.9.0</h1>
        <p>Rahmenfarbe und Rahmenstärke einstellbar (Aussehen &gt; Effekte). Bisher gingen beide nur über die Code-Schnipsel (CELL_BORDER_COLOR, CELL_BORDER_SIZE).</p>
        <p>• Rahmenfarbe mit Deckkraft — wirkt sofort auf Rahmen, runde Ecken und die Trennlinie zwischen Lebens- und Ressourcenbalken.</p>
        <p>• Rahmenstärke 0–4 — wirkt nach dem Neuladen (Cell legt Balken und Symbole beim Aufbau danach aus); nach dem Verstellen wird gefragt.</p>
        <p>• Einmal eingestellt, ersetzen die Werte die aus den Code-Schnipseln. „Alles zurücksetzen“ kehrt zu den Schnipsel-Werten zurück.</p>
        <br/>
        <h1>f1.8.2</h1>
        <p>• Schärfere Aurensymbole. Die nativen Symbole (RaidFrames/AuraNative.lua) bekamen Größe, Abstand und Versatz in UI-Einheiten, der Rand lag 1 Einheit daneben. Liegt das zwischen zwei Bildschirmpixeln, verteilt der Client das Bild auf Nachbarpixel — sichtbar an einem Rand, der oben 2 und sonst 1 Pixel dick war. Jetzt wird alles auf ganze Pixel gerundet wie bei Cells eigenen Symbolen (P.Scale), der Rand ist genau 1 Pixel.</p>
        <p>• Zuschnitt der Symbole über Cells F.GetTexCoord: gleicher Rand wie bisher (12 %), aber bei nicht quadratischen Symbolen ohne Verzerrung.</p>
        <br/>
        <h1>f1.8.1</h1>
        <p>• Änderungsprotokoll: Umlaute repariert. Cell setzt den Fließtext dort in einer chinesischen Schrift, der ä, ö, „ und • fehlen. Jetzt nimmt das Fenster Cells Inter-Schrift; alle Sonderzeichen des Protokolls sind darin enthalten (geprüft an der Zeichentabelle der Schriftdatei).</p>
        <br/>
        <h1>f1.8.0</h1>
        <p>• Forever-Änderungen im Spiel: Das Fenster „Änderungsprotokoll“ (Über &gt; Änderungsprotokoll, erscheint auch nach jedem Update) zeigt zuerst diesen Verlauf, neueste Version oben. Ein Link führt zu den Änderungen des Original-Cell und von dort wieder zurück.</p>
        <p>• Die Anzeige erzeugt Modules/About/ForeverChangelog_erzeugen.py aus dieser Datei; nach Änderungen hier das Skript erneut ausführen.</p>
        <br/>
        <h1>f1.7.1</h1>
        <p>• AFK wird wieder angezeigt (Statustext). Cell hat AFK auf Forever bisher immer übersprungen, weil UnitIsAFK geheim sein kann. Das ist aber nur während Begegnungen so (Chat-Sperre); sonst ist der Wert lesbar. Jetzt zeigt Cell AFK, wenn der Wert lesbar ist — wie ForeverUnitFrames und DandersFrames.</p>
        <p>• Fehler aus dem Original behoben (Utilities/BuffTracker.lua): local fl function Reset machte Reset zu einer globalen Funktion, die mit anderen Addons kollidieren konnte. Jetzt lokal.</p>
        <p>• Aufgeräumt: 36 alte Sicherungsdateien *.vor-* aus dem Addon-Ordner nach AddOn-Backups/Cell-vor-Dateien verschoben (Git ersetzt sie).</p>
        <p>• Geprüft: „bei leer/voll ausblenden“ beim Lebens- und Ressourcentext kann keinen Fehler auslösen — bei geheimen Werten wird die Option übergangen (sie wirkt dann nur nicht).</p>
        <br/>
        <h1>f1.7.0</h1>
        <p>Charakterbezogene Profile (Über &gt; Profile). Ein Profil umfasst alle Einstellungen von Cell; jeder Charakter nutzt eines.</p>
        <p>• Deine bisherigen Einstellungen sind das Profil „Standard“ — nichts geht verloren, alle Charaktere starten darauf.</p>
        <p>• Neu: Name eingeben, Vorlage wählen — Cell-Vorgaben (wie eine frische Installation) oder Kopie von einem vorhandenen Profil. Der Charakter wechselt sofort hinein.</p>
        <p>• Wechseln: Profil im Auswahlfeld wählen.</p>
        <p>• Löschen: nicht „Standard“ und nicht das aktive Profil; die Zahl in Klammern zeigt, wie viele Charaktere es nutzen — sie fallen auf „Standard“ zurück.</p>
        <p>• Wechseln und Neuanlegen laden die Oberfläche neu, weil Cell beim Laden alles aus den Einstellungen aufbaut.</p>
        <p>Technik (Profile.lua): neue accountweite SavedVariable CellProfiles. Cell arbeitet weiter mit CellDB; beim Laden (Core.lua, ADDON_LOADED) wird das Profil des Charakters nach CellDB getauscht. Jedes Profil steht genau einmal in der Datei, beim Ausloggen wird nichts getauscht. Import und Sicherung wiederherstellen wirken auf das aktive Profil.</p>
        <br/>
        <h1>f1.6.0</h1>
        <p>Schrift Inter für Namen und andere Texte. Die Schriften Inter und Inter Medium lagen schon in Media/Fonts (bisher nur für die Einstellungsfenster) und stehen jetzt in jeder Schriftauswahl, z. B. Indikatoren &gt; Namenstext. Lizenz: SIL OFL 1.1, Angaben in den Schriftdateien.</p>
        <p>Weicher Namensschatten (Aussehen &gt; Effekte, Vorgabe aus): Der Schatten des Namens ist schwächer (60 %) und liegt gerade unter der Schrift statt hart schräg. Wirkt, wenn beim Namenstext „Schatten“ eingeschaltet ist.</p>
        <p>Der Bereich „Rahmen-Effekte“ heißt jetzt „Effekte“.</p>
        <br/>
        <h1>f1.5.0</h1>
        <p>Rahmen-Effekte einstellbar. Unter jedem Schalter im Bereich „Rahmen-Effekte“ sitzt jetzt ein Regler; er ist nur bei eingeschaltetem Effekt bedienbar:</p>
        <p>• Eckenradius 2–10 (Vorgabe 6)</p>
        <p>• Schattenstärke 10–100 % (Vorgabe 90 %, entspricht dem bisherigen Schatten)</p>
        <p>• Glanzstärke 10–100 % (Vorgabe 50 %, entspricht der bisherigen Glanzkante)</p>
        <p>Damit der Schatten jeder Rundung folgt, gibt es je Radius eine eigene Schattendatei (SchattenRund02–10.tga, 48 × 48, volle Deckkraft; die Stärke setzt Rundung.lua). Masken jetzt bis Radius 16 (Hervorhebung bei Radius 10 und Größe 5). Ältere Profile ohne die neuen Werte nutzen die Vorgaben.</p>
        <br/>
        <h1>f1.4.0</h1>
        <p>Neu: Glanzkante — eine 1 Pixel helle Linie an der Oberkante des Lebensbalkens und darunter ein Schimmer, der zur Mitte hin ausläuft. Mit runden Ecken folgt sie der Rundung.</p>
        <p>Eigener Bereich „Rahmen-Effekte“ unter dem Einheitenknopf-Stil mit allen drei Schaltern (Abgerundete Ecken, Schlagschatten, Glanzkante). Vorher standen zwei davon unter „Highlight Größe“ — bei Balken- oder Verlustfarbe „Farbschwellen“ wächst die linke Spalte dort aber um bis zu 50 Pixel und die Schalter wären über „Debuff Typ Farbe“ gerutscht.</p>
        <br/>
        <h1>f1.3.0</h1>
        <p>Weich gleitende Balken. Balkenanimation „Smooth“ (Aussehen &gt; Einheitenknopf-Stil) wirkt jetzt auch auf Forever: Lebens- und Ressourcenbalken gleiten zum neuen Wert. Der Client erledigt das selbst (StatusBar:SetValue mit Enum.StatusBarInterpolation.ExponentialEaseOut, nimmt geheime Werte an; so auch in DandersFrames und BetterBlizzFrames). Bisher war „Smooth“ hier wirkungslos, weil Cells eigener Weg in Lua rechnet. Bei Vollaktualisierung (z. B. Einheitenwechsel) springt der Balken, damit nichts vom alten Wert herübergleitet.</p>
        <p>Neue Balkentextur „Cell Modern“: fast flach, nach unten hin leicht dunkler (Media/Rund/Balken.tga, erzeugt von Grafiken_erzeugen.py). Ganz flach bleibt „Solid“.</p>
        <br/>
        <h1>f1.2.1</h1>
        <p>• Einstellungen: Die Schalter Abgerundete Ecken und Schlagschatten überdeckten unten rechts Überschild-Textur. Sie stehen jetzt links unter „Highlight Größe“; der Bereich hat wieder seine ursprüngliche Höhe.</p>
        <br/>
        <h1>f1.2.0</h1>
        <p>Neu: abgerundete Ecken und Schlagschatten — zwei Schalter unter Aussehen &gt; Einheitenknopf-Stil (links unter „Highlight Größe“), beide aus als Vorgabe.</p>
        <p>• Abgerundete Ecken: Rahmen, Hintergrund, Balken, Schilde, Leuchten, Aggro- und Debuff-Hervorhebung sowie Ziel- und Mouseover-Hervorhebung bekommen runde Ecken (Radius 6). Rahmenfarbe und -stärke bleiben die aus den Code-Schnipseln (CELL_BORDER_COLOR, CELL_BORDER_SIZE).</p>
        <p>• Schlagschatten: weicher, leicht nach unten versetzter Schatten unter jedem Knopf; er liegt eine Ebene unter den Knöpfen, Nachbarn überdecken ihn also. Funktioniert mit und ohne runde Ecken.</p>
        <p>Technik wie in ForeverUnitFrames und DandersUI (Masken und Texturen als Neun-Teile-Grafik); die Grafiken sind selbst erzeugt (Media/Rund/Grafiken_erzeugen.py). Neues Modul RaidFrames/Rundung.lua hängt sich hinter Cells eigene Funktionen, Cells Code bleibt unverändert. Sind beide Schalter aus, legt es nichts an.</p>
        <br/>
        <h1>f1.1.2</h1>
        <p>**Schildleiste repariert — und damit alles, was in UpdateAll danach kommt.**</p>
        <p>Die Schildleiste (Indikator) bekam auf Forever den geheimen Absorbwert und rechnete in Lua damit (Built-in.lua: attempt to compare local 'percent', 145-mal in BugGrabber). Weil das mitten in UnitButton_UpdateAll passiert, fiel bei jedem Frame mit Schild alles danach aus: Reichweite, Rolle, Anführer, Bereitschaftscheck, Aggro, Wiederbelebung, Ressource und Auren.</p>
        <p>Jetzt füllt eine StatusBar die Leiste; sie nimmt geheime Werte an und rechnet in C. Sichtbarer Unterschied zum klassischen Pfad: die Leiste spannt die volle Breite des Lebensbalkens auf, die Füllung zeigt den Anteil, und sie hat keinen Rahmen und keine Mindestbreite — beides bräuchte einen Vergleich auf dem geheimen Wert.</p>
        <p>Aufräumen nach der Code-Prüfung (kein geändertes Verhalten)</p>
        <p>• Zeilenenden: acht Dateien zurück auf CRLF wie im Original.</p>
        <p>• Locales: sechs globale Diagnose-Marken entfernt; enUS.lua ist wieder byte-identisch mit dem Original.</p>
        <p>• Core.lua: globales _ in UpdateSpecVars jetzt lokal; ExpansionData_*: ~= statt not (x == y).</p>
        <p>• Kommentare: Verweise auf Zeilennummern durch Funktions- und Dateinamen ersetzt (mehrere stimmten schon nicht mehr), Vorgeschichte durch „was und warum" ersetzt. Bei allen Kommentaränderungen ist der ausführbare Code nachweislich identisch.</p>
        <br/>
        <h1>f1.1.1</h1>
        <p>Fehler aus f1.1.0 behoben — Balken weiß, Namen weg.</p>
        <p>UnitButton_UpdateHealthColor rief F.GetHealthBarColor(…, F.GetClassColor(class), gErmittelt). F.GetClassColor liefert drei Werte, aber Lua übergibt alle drei nur, wenn der Aufruf an letzter Stelle der Argumentliste steht. Durch das angehängte gErmittelt kam nur der Rotanteil an, g wurde zum Bool, und GetHealthBarColor warf beim Rechnen damit (Utils.lua:1575). Das riss UpdateHealthColor bei jedem Spieler-Frame — und was danach kam, gleich mit.</p>
        <p>Betroffen waren alle Einstellungen, nicht nur die Schwellenwert-Modi: der Fehler saß im Aufruf, nicht in den Kurven.</p>
        <p>• Klassenfarbe erst in drei Locals auffangen, dann übergeben.</p>
        <p>• Die Kurvenanwendung läuft jetzt abgesichert in KurvenFarbeAnwenden unter pcall; scheitert sie einmal, bleibt es bei den berechneten Farben, statt dass die Funktion reißt.</p>
        <p>Warum die Prüfung von f1.1.0 das nicht fand: Der Kurvenbauer wurde für sich gegen die Originalfunktionen getestet, die Aufrufstelle nicht. Jetzt gibt es einen Integrationstest, der UnitButton_UpdateHealthColor und F.GetHealthBarColor gemeinsam aus den echten Dateien lädt und mit den gespeicherten Einstellungen fährt. Gegenprobe: mit der Zeile aus f1.1.0 reproduziert er genau die Meldung aus BugGrabber.</p>
        <br/>
        <h1>f1.1.0</h1>
        <p>Die losen Enden aus der Bestandsaufnahme vom 14.10.2026 — Stellen, an denen das Optionsfenster etwas anbot, was im Spiel nichts tat.</p>
        <p>Wiederhergestellt</p>
        <p>• Schwellenwertfarben und Vollgesundheitsfarbe (threshold1/2/3, „volle Gesundheit", auch für den Verlustteil). Sie rechneten mit dem Prozentwert, der bei Geheimhaltung auf 0 gesetzt wird — der Balken zeigte dauerhaft die Farbe für 0 %. Jetzt über Farbkurven, die UnitHealthPercent(unit, true, kurve) in C auswertet. Zahlenvergleich gegen die Originalfunktionen: 0 Abweichungen über 1001 Stützstellen in sieben Konfigurationen.</p>
        <p>• Überschild: Der Glanz hing an „irgendein Schild liegt an" und war damit praktisch immer zu sehen; die Checkbox „Nur Überschilde anzeigen" wurde ignoriert. Beide nutzen jetzt den geheimen Bool clamped aus einem eigenen Rechner mit SetDamageAbsorbClampMode(MissingHealth). Die Überlaufmenge selbst bleibt unbestimmbar, das Ob nicht.</p>
        <p>• Seelenstein-Statussymbol: Der Midnight-Pfad rief F.FindAuraByName — eine Funktion, die es nicht gibt. Durch das vorangestellte and blieb der Fehler stumm, das Symbol erschien nie. Jetzt F.FindAuraById(unit, "BUFF", 20707).</p>
        <p>Ehrlich gemacht statt stillschweigend kaputt</p>
        <p>• Klick-Zauber: Mausrad- und Tastaturbelegungen können ohne kompilierbare Snippets nichts auslösen. Neue werden abgelehnt (mit Meldung), bereits gespeicherte erscheinen ausgegraut und mit Stern.</p>
        <p>• AoE-Heilung: Die Quelle (Kampflog) ist weg, und aus UNIT_SPELLCAST_SENT/SUCCEEDED lässt sich nicht ableiten, wen eine Flächenheilung getroffen hat. Der Indikator ist im Fenster als „Auf diesem Client nicht verfügbar" gekennzeichnet. Die Zeichenlogik bleibt vollständig; sobald es eine taugliche API gibt, sind nur I.EnableAoEHealing und der Hinweisblock in Modules/Indicators/Indicators.lua anzufassen.</p>
        <p>Entfernt</p>
        <p>• B.UpdateHealthColorCurve und widgets.healthColorCurve: pro Button angelegt, Funktion definiert, nie aufgerufen — ein festverdrahteter rot-gelb-grün Verlauf mit TODO. Durch die echte Umsetzung ersetzt.</p>
        <p>Geprüft</p>
        <p>• Jeder Eingriff mit luac5.1 -p und luacheck (0 Fehler), Logik-Trockenläufe in lua5.1 gegen einen Platzhalter, der bei Indexzugriff, Rechnung, Vergleich und Gleichheit wirft.</p>
        <p>• Addon-weites Audit: alle 450 Methodenaufrufe gegen die vorhandenen Definitionen, Restmenge gegen die anderen installierten Addons abgeglichen. Kein undefinierter Aufruf mehr vom Typ CheckThresholdMidnight.</p>
        <br/>
        <h1>f1.0.0</h1>
        <p>Ausgangsstand. Alles, was bis zum 13.10.2026 angepasst wurde:</p>
        <p>• Typografie des Optionsfensters auf Inter umgestellt</p>
        <p>• Geheimwert-Wächter in F.IsInRange, F.UpdateTextWidth, Indicator_DefaultSpells</p>
        <p>• Namensfarbe gegen geheime Bools abgesichert (UnitButton_UpdateNameTextColor)</p>
        <p>• AuraLedger: Namensvergleich gegen geheime Namen abgesichert</p>
        <p>• Nachname wird angezeigt (GetUnitName statt UnitName)</p>
        <p>• healthThresholds:CheckThresholdMidnight implementiert — der Aufruf stand im Code, die Methode fehlte</p>
        <br/>
]]
