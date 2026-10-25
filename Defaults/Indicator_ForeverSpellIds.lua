-- Cell: alle Zauber-IDs je Name -- auf DIESEM Client gemessen
--
-- WOZU
-- Cell verfolgt Defensive, Externe und Massenkontrolle nach NAMEN
-- (`trackByName = true` in Indicator_DefaultSpells.lua). Blizzards
-- Aurencontainer kennt dagegen nur IDs (`includeSpellIDs`) -- und genau der
-- ist auf diesem Client die einzige Quelle, die im Kampf FREMDE Neuauflagen
-- sieht. Diese Tabelle schlaegt die Bruecke: zu jeder ID aus Cells Tabellen
-- stehen hier alle weiteren IDs, die denselben Namen tragen.
--
-- HERKUNFT
-- `/fdiag zaubersuche`, zwei Laeufe vom 04.10.2026: IDs 1-80000 (Vanilla bis
-- Wrath) und 1200000-1400000 (Forever-eigene Inhalte).
-- 45 Eintraege aus Cells drei Tabellen, 256 IDs insgesamt, davon 29 aus dem
-- Forever-eigenen Bereich.
-- Nicht abgetippt und NICHT aus einer externen Datenbank: jede Zeile hat
-- `C_Spell.GetSpellName` auf diesem Client beantwortet.
-- (Tools\\Forever-Zauberraenge.csv taugt dafuer ausdruecklich nicht -- sie ist
-- englisch bei deutschem Client, kam also von aussen.)
--
-- WAS DRIN STEHT
-- Alles, was den Namen traegt: Zauberraenge UND die gleichnamigen Fassungen
-- von Gegnern. **Gemessen: der Rangzusatz taugt nicht zum Trennen.**
-- `C_Spell.GetSpellSubtext` liefert ihn nur fuer die Raenge, die der eigene
-- Charakter erreichen kann -- von 227 Treffern des ersten Laufs hatten 4
-- einen. Beispiel "Verzweifeltes Gebet": alle sechs Rang-IDs gefunden, kein
-- einziger Rangzusatz.
-- Die fremden Fassungen stoeren nicht: ein Gegner legt keinen Schildwall auf
-- ein Gruppenmitglied, und bei Massenkontrolle ist die Gegnerfassung sogar
-- die, die man sehen will.
--
-- DER WICHTIGE TEIL SIND DIE HOHEN IDs
-- Forever hat eigene Fassungen mehrerer dieser Zauber: Baumrinde 1289128,
-- Goettlicher Schutz 1213300, Verblassen 1292765, Schildwall 1277424. Ohne
-- den zweiten Lauf haette die Tabelle genau die gefehlt, die auf diesem
-- Client tatsaechlich gewirkt werden.
--
-- WAS FEHLT
-- Forever-eigene Zauber mit NEUEM Namen findet dieser Weg nicht -- das ist
-- eine Inhaltsfrage, keine Messfrage. Sichtbar daran, dass Magier, Schamane,
-- Hexenmeister, Moench, Todesritter, Daemonenjaeger und Rufer in Cells
-- Defensivliste gar keinen Eintrag haben.
--
-- NEU ERZEUGEN
-- `/fdiag zaubersuche start` und `/fdiag zaubersuche start 1200000 1400000`,
-- ausloggen, aus `ForeverDiagLog.zaubersuche` neu bauen.

local _, Cell = ...
local I = Cell.iFuncs

--- Weitere IDs mit demselben Namen. Eintraege ohne Zwilling fehlen hier --
--- fuer die liefert GetForeverSpellIds einfach die ID selbst zurueck.
local gleicherName = {
    -- defensives
    [22812] = {20655, 1289128},  -- Baumrinde (DRUID)
    [22842] = {22845},  -- Rasende Regeneration (DRUID)
    [498] = {5573, 13007, 27778, 27779, 1213300},  -- Göttlicher Schutz (PALADIN)
    [642] = {659, 1020, 13874},  -- Gottesschild (PALADIN)
    [20925] = {9800, 20927, 20928},  -- Heiliger Schild (PALADIN)
    [586] = {5543, 9578, 9579, 9592, 10941, 10942, 12685, 20672, 1292765},  -- Verblassen (PRIEST)
    [19236] = {13908, 19238, 19240, 19241, 19242, 19243, 19338},  -- Verzweifeltes Gebet (PRIEST)
    [27827] = {20711, 27792, 27795},  -- Geist der Erlösung (PRIEST)
    [1966] = {6768, 8637, 11303, 25302, 25976},  -- Finte (ROGUE)
    [5277] = {4086, 5941, 5942, 5943, 15087},  -- Entrinnen (ROGUE)
    [871] = {15062, 29061, 1277424},  -- Schildwall (WARRIOR)
    [12975] = {12976},  -- Letztes Gefecht (WARRIOR)
    [23920] = {9941, 9943, 10074, 11818, 21118},  -- Zauberreflexion (WARRIOR)

    -- externals
    [1022] = {5599, 10278},  -- Segen des Schutzes (PALADIN)
    [6940] = {20729},  -- Segen der Opferung (PALADIN)
    [19752] = {19753},  -- Göttliches Eingreifen (PALADIN)
    [8178] = {8177},  -- Totem der Erdung (SHAMAN)

    -- crowdControls
    [99] = {1735, 9490, 9747, 9898, 10968, 15727, 15971, 20753, 27551},  -- Demoralisierendes Gebrüll (DRUID)
    [2637] = {18657, 18658},  -- Winterschlaf (DRUID)
    [5211] = {6798, 8983, 8984, 25515},  -- Hieb (DRUID)
    [1513] = {14326, 14327},  -- Wildtier ängstigen (HUNTER)
    [3355] = {1499, 14308, 14309, 14310, 14311, 27753, 1285994, 1288849, 1288851, 1288852, 1294351, 1294353, 1294444},  -- Eiskältefalle (HUNTER)
    [24394] = {7093, 19577},  -- Einschüchterung (HUNTER)
    [118] = {12824, 12825, 12826, 13323, 14621, 15534, 27760, 28271, 28272, 28533, 29124, 29848, 1236174, 1236290, 1320379},  -- Verwandlung (MAGE)
    [853] = {5588, 5589, 10308, 13005, 1213301},  -- Hammer der Gerechtigkeit (PALADIN)
    [10326] = {2878, 5627, 19725},  -- Untote vertreiben (PALADIN)
    [605] = {627, 10911, 10912, 11446, 15690, 1213332},  -- Gedankenkontrolle (PRIEST)
    [8122] = {8124, 10888, 10890, 13704, 15398, 22884, 26042, 27610},  -- Psychischer Schrei (PRIEST)
    [9484] = {1425, 9485, 10955, 11444},  -- Untote fesseln (PRIEST)
    [15487] = {6726, 8988, 12528, 18278, 18327, 22666, 23207, 26069, 27559, 29943, 30225, 1214273, 1224125, 1293654, 1304401},  -- Stille (PRIEST)
    [408] = {8643, 8644, 27615},  -- Nierenhieb (ROGUE)
    [1776] = {1777, 8629, 11285, 11286, 12540, 13579, 24698, 28456},  -- Solarplexus (ROGUE)
    [1833] = {6409, 14902},  -- Fieser Trick (ROGUE)
    [2094] = {21060, 1303286, 1305855},  -- Blenden (ROGUE)
    [6770] = {2070, 6730, 11297, 11650, 25788},  -- Kopfnuss (ROGUE)
    [20549] = {45, 11876, 15593, 16727, 16740, 19482, 24375, 25188, 27757, 27758, 28125, 28725, 1323209},  -- Kriegsdonner (UNCATEGORIZED)
    [710] = {8994, 18647, 24466, 27565},  -- Verbannen (WARLOCK)
    [5484] = {17928},  -- Schreckensgeheul (WARLOCK)
    [5782] = {663, 6213, 6215, 12096, 12542, 22678, 26070, 26580, 27641, 27990, 29168, 30001, 30002, 1213452, 1222563, 1247087, 1271593},  -- Furcht (WARLOCK)
    [6358] = {6359, 20407},  -- Verführung (WARLOCK)
    [6789] = {17925, 17926, 28412},  -- Todesmantel (WARLOCK)
    [5246] = {19134, 20511, 29544, 1213465, 1270811},  -- Drohruf (WARRIOR)
}

--- Alle IDs, die auf diesem Client denselben Namen tragen wie `id`,
--- einschliesslich `id` selbst. Schreibt in `ziel`, wenn eins mitkommt,
--- damit sich eine Menge ueber viele Aufrufe aufbauen laesst.
function I.GetForeverSpellIds(id, ziel)
    ziel = ziel or {}
    ziel[id] = true
    -- NUR auf dem Forever-Client. Die Tabelle besteht aus klassischen
    -- Rang-IDs (Vanilla bis Wrath) und Forever-eigenen IDs ab 1200000 --
    -- und genau dieser hohe Bereich ist auf Midnight gerade in Benutzung:
    -- die Schlachtzug-Zauber in RaidDebuffs_Midnight.lua liegen zwischen
    -- 1201553 und 1287702, also mitten zwischen den 29 Forever-IDs hier.
    -- Dort bedeuten dieselben Zahlen also andere Zauber, und der
    -- Aurencontainer wuerde Fremdes unter "Baumrinde" oder "Verwandlung"
    -- einsammeln. Dieselbe Wache wie ueberall sonst: Cell.hasSpellRanks.
    if not Cell.hasSpellRanks then return ziel end
    local weitere = gleicherName[id]
    if weitere then
        for i = 1, #weitere do ziel[weitere[i]] = true end
    end
    return ziel
end

--- Nur zur Anzeige in der Diagnose: wie viele Zwillinge sind in Kraft?
--- Ausserhalb von Forever keine -- die Diagnose soll zeigen, was wirkt,
--- nicht was in der Datei steht.
function I.GetForeverSpellIdCount()
    if not Cell.hasSpellRanks then return 0, 0 end
    local namen, ids = 0, 0
    for _, w in pairs(gleicherName) do namen = namen + 1; ids = ids + #w end
    return namen, ids
end
