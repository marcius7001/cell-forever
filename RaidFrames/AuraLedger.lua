-- Cell: Auren-Buchfuehrung fuer Forever (Classic-Plus auf Midnight-Unterbau)
--
-- Warum es das gibt -- alles gemessen mit /fdiag neu:
--
--   vor dem Kampf            Auren-API offen
--   Kampfbeginn, sofort      NOCH OFFEN, vollstaendig, samt Restzeiten
--   Kampf + 2 s              gesperrt
--   nach Kampfende           wieder offen
--
-- Im gesperrten Zustand werfen GetAuraSlots, GetAuraDataByIndex,
-- GetUnitAuraInstanceIDs und GetDebuffDataByIndex. GetUnitAuraBySpellID wirft
-- zwar nicht (es traegt AllowedWhenTainted), liefert aber nil, obwohl die Aura
-- nachweislich liegt -- "nicht drauf" und "darfst du nicht wissen" sind damit
-- ununterscheidbar. Ein Waechter, der ehrlich wirft, bleibt noetig; das ist
-- AurasReadable in UnitButton.lua.
--
-- Das Kampflog faellt als Quelle aus: COMBAT_LOG_EVENT_UNFILTERED wirft in 12.0
-- schon beim Registrieren. Was bleibt, sind UNIT_SPELLCAST_SENT (Zielname,
-- Cast-Kennung, Zauber) und UNIT_SPELLCAST_SUCCEEDED (Cast-Kennung, Zauber) --
-- beide im Kampf vollstaendig klar, kein Geheimwert.
--
-- Daraus dieses Modul:
--   1. Bei Kampfbeginn den echten Zustand erfassen (da ist die API noch offen).
--   2. Im Kampf nur noch herunterzaehlen und eigene Zauber mitbuchen.
--   3. Bei Kampfende gegen die echte API abgleichen -- Fehler koennen sich
--      damit nie ueber einen Kampf hinaus fortpflanzen.
--
-- Die Eintraege sind absichtlich formgleich mit AuraData, damit UnitButton.lua
-- dieselbe HandleBuff/HandleDebuff-Logik darauf anwenden kann.

local _, Cell = ...
local F = Cell.funcs
local L = {}
Cell.ledger = L

local GetTime = GetTime
local UnitName = UnitName
local UnitExists = UnitExists
local CUA = C_UnitAuras

local buch = {}          -- buch[unit] = { [kennung] = eintrag }
local dauern = {}        -- dauern[spellId] = Sekunden, aus echten Auren gelernt
local gesendet = {}      -- gesendet[castGUID] = {ziel = Name, zeit = }
local eigeneKennung = 0  -- negative Kennungen fuer gebuchte Auren
local imKampf = false
local aktiv = false      -- nur auf Forever

local FILTER = {"HELPFUL", "HARMFUL"}

-- Gemessen mit /fdiag wann (10 Messungen je Sekunde): die Sperre haengt exakt
-- an InCombatLockdown(). Auren=ZU faellt ausnahmslos mit lockdown=true
-- zusammen, innerhalb einer Zehntelsekunde -- nicht am Kampfzustand selbst
-- (UnitAffectingCombat ist da laengst true) und nicht an einer geheimen Aura
-- (kein einziger der 16551 Zauber dieses Clients ist als solche eingestuft).
--
-- Entscheidend fuer den Schnappschuss: im PLAYER_REGEN_DISABLED-Handler ist
-- der Lockdown noch NICHT gesetzt. Blizzard setzt ihn erst nach den Handlern.
-- Das Lesefenster dort ist also strukturell garantiert, kein Glueckstreffer.
local ShouldAurasBeSecret = C_Secrets and C_Secrets.ShouldAurasBeSecret

-- Absorb-Zauber werden bei gesperrter API NICHT hochgerechnet. Ein gebrochener
-- Schild ist im Kampf nicht erkennbar: der Absorb-Wert ist geheim und damit
-- nicht vergleichbar, das Kampflog ist in 12.0 zu, und eine Lebendpruefung pro
-- Aura gibt es nicht (gemessen mit /fdiag leben: auch DoesAuraHaveExpirationTime
-- wirft im gesperrten Zustand). Ein angezeigter Schild, der laengst gebrochen
-- ist, verleitet zum Nichtheilen -- das ist die gefaehrlichere Richtung.
-- Gematcht wird ueber den Namen, damit alle Raenge erfasst sind.
local ABSORB_BASIS = {
    17,     -- Machtwort: Schild
    1463,   -- Manaschild
    11426,  -- Eisbarriere
    6229,   -- Schattenzauberschutz
    7812,   -- Opferung
}
local absorbNamen = {}

local function AbsorbNamenLernen()
    for _, id in ipairs(ABSORB_BASIS) do
        local n = F.GetSpellInfo(id)
        if n then absorbNamen[n] = true end
    end
    -- Eigene Ergaenzungen aus der Datenbank, falls Forever weitere mitbringt
    local extra = CellDB and CellDB["foreverAbsorbSpells"]
    if type(extra) == "table" then
        for _, id in ipairs(extra) do
            local n = F.GetSpellInfo(id)
            if n then absorbNamen[n] = true end
        end
    end
end

function L.IstAbsorb(e)
    return (e.name and absorbNamen[e.name]) and true or false
end

function L.AbsorbNamen()
    return absorbNamen
end

--- Seit 03.10.2026 nur noch eine Weiterleitung: dieselbe Logik stand hier,
--- in Utils.lua und in UnitButton.lua dreimal nebeneinander. Quelle ist jetzt
--- F.AurenGesperrt in Utils.lua, das frueher geladen wird.
local function Gesperrt()
    if F and F.AurenGesperrt then return F.AurenGesperrt() end
    if not ShouldAurasBeSecret then return false end
    local ok, geheim = pcall(ShouldAurasBeSecret)
    return ok and geheim
end
L.Gesperrt = Gesperrt

-- Fuer einen Zauber, dessen Dauer noch nie echt gelesen wurde. Lieber ein
-- Symbol, das zu frueh verschwindet, als eines, das bis Kampfende stehen
-- bleibt und behauptet, der Schild laege noch.
local NOTDAUER = 12

-------------------------------------------------
-- Hilfen
-------------------------------------------------

local function UnitFuerName(name)
    -- Forever: der Name kann ein Geheimwert sein. Dann laesst er sich weder
    -- auf "" pruefen noch vergleichen -- beides wirft. Der Vergleich gegen nil
    -- ist dagegen erlaubt und muss deshalb zuerst kommen.
    if name == nil then return nil end
    if not F.IsValueNonSecret(name) then return nil end
    if name == "" then return nil end

    local eigener = UnitName("player")
    if F.IsValueNonSecret(eigener) and eigener == name then return "player" end

    for unit in F.IterateGroupMembers() do
        local n = UnitName(unit)
        if F.IsValueNonSecret(n) and n == name then return unit end
    end
    return nil
end

--- Nur nicht-geheime Auren wandern ins Buch. Eine geheime koennte man ohnehin
--- weder anzeigen noch vergleichen.
local function Kopie(a)
    if not a then return nil end
    if F.IsAuraNonSecret and not F.IsAuraNonSecret(a) then return nil end

    local e = {
        auraInstanceID          = a.auraInstanceID,
        name                    = a.name,
        icon                    = a.icon,
        applications            = a.applications,
        duration                = a.duration,
        expirationTime          = a.expirationTime,
        sourceUnit              = a.sourceUnit,
        spellId                 = a.spellId,
        isHelpful               = a.isHelpful,
        isHarmful               = a.isHarmful,
        isRaid                  = a.isRaid,
        isStealable             = a.isStealable,
        dispelName              = a.dispelName,
        isFromPlayerOrPlayerPet = a.isFromPlayerOrPlayerPet,
        points                  = a.points,
    }

    -- Dauer lernen: das ist die einzige verlaessliche Quelle dafuer
    if e.spellId and type(e.duration) == "number" and e.duration > 0 then
        dauern[e.spellId] = e.duration
    end
    return e
end

-------------------------------------------------
-- Erfassen
-------------------------------------------------

local function EinheitErfassen(unit)
    if not UnitExists(unit) then return end
    local t = {}
    for _, filter in ipairs(FILTER) do
        for i = 1, 40 do
            local ok, a = pcall(CUA.GetAuraDataByIndex, unit, i, filter)
            if not ok or not a then break end
            local e = Kopie(a)
            if e and e.auraInstanceID then t[e.auraInstanceID] = e end
        end
    end
    buch[unit] = t
end

--- Vollstaendige Aufnahme. Wirkt nur, solange die API offen ist -- bei
--- Kampfbeginn ist sie das noch, danach nicht mehr.
function L.Snapshot()
    if not aktiv then return end
    if Gesperrt() then return end   -- sonst wuerde das Buch geleert statt gefuellt
    wipe(buch)
    for unit in F.IterateGroupMembers() do
        EinheitErfassen(unit)
    end
    if not buch["player"] then EinheitErfassen("player") end
end

--- Nach Kampfende: neu aufnehmen. Damit ist jeder Buchungsfehler wieder weg.
function L.Reconcile()
    L.Snapshot()
end

-------------------------------------------------
-- Mitbuchen
-------------------------------------------------

--- Einen eigenen Zauber auf eine Einheit buchen.
function L.Note(unit, spellId)
    if not aktiv or not unit or not spellId then return end

    local t = buch[unit]
    if not t then t = {}; buch[unit] = t end

    -- Erst nachsehen, ob die API gerade doch offen ist. GetUnitAuraBySpellID
    -- traegt AllowedWhenTainted und wirft nie -- im gesperrten Zustand liefert
    -- es aber nil, weshalb der Rueckgabewert geprueft werden muss.
    local ok, echt = pcall(CUA.GetUnitAuraBySpellID, unit, spellId)
    if ok and echt then
        local e = Kopie(echt)
        if e and e.auraInstanceID then
            t[e.auraInstanceID] = e
            return
        end
    end

    local dauer = dauern[spellId]
    local geschaetzt = not dauer
    dauer = dauer or NOTDAUER
    local name, icon = F.GetSpellInfo(spellId)

    -- Liegt der Zauber schon? Dann auffrischen statt doppelt buchen.
    for _, e in pairs(t) do
        if e.spellId == spellId then
            e.expirationTime = GetTime() + dauer
            e.duration = dauer
            e.gebucht = true
            e.geschaetzt = geschaetzt
            return
        end
    end

    eigeneKennung = eigeneKennung - 1
    t[eigeneKennung] = {
        auraInstanceID          = eigeneKennung,
        name                    = name,
        icon                    = icon,
        applications            = 0,
        duration                = dauer,
        expirationTime          = GetTime() + dauer,
        sourceUnit              = "player",
        spellId                 = spellId,
        isHelpful               = true,
        isHarmful               = false,
        isRaid                  = false,
        isFromPlayerOrPlayerPet = true,
        gebucht                 = true,
        geschaetzt              = geschaetzt,
    }
end

-------------------------------------------------
-- Abfragen
-------------------------------------------------

--- Formgleich mit ForEachAura in UnitButton.lua: ruft func(eintrag) auf.
--- Abgelaufenes wird dabei ausgetragen -- ein stehender Timer waere fuer
--- einen Heiler schlimmer als gar keine Anzeige.
function L.ForEach(unit, filter, func)
    if not aktiv then return 0 end
    local t = buch[unit]
    if not t then return 0 end

    local jetzt = GetTime()
    local gesperrt = Gesperrt()
    local n = 0
    for kennung, e in pairs(t) do
        if type(e.expirationTime) == "number" and e.expirationTime > 0
           and e.expirationTime <= jetzt then
            t[kennung] = nil
        elseif gesperrt and L.IstAbsorb(e) then
            -- Schild bewusst nicht melden: ob er im Kampf schon gebrochen ist,
            -- laesst sich nicht feststellen (Begruendung bei ABSORB_BASIS).
        else
            local passt = (filter == "HELPFUL" and e.isHelpful)
                       or (filter == "HARMFUL" and e.isHarmful)
            if passt then
                e.refreshing = false
                n = n + 1
                func(e)
            end
        end
    end
    return n
end

function L.Count(unit)
    local t = buch[unit]
    if not t then return 0 end
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end

function L.Dump()
    return buch, dauern
end

function L.LearnedCount()
    local n = 0
    for _ in pairs(dauern) do n = n + 1 end
    return n
end

-------------------------------------------------
-- Ereignisse
-------------------------------------------------

local f = CreateFrame("Frame")

f:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_LOGIN" then
        -- Nur auf Forever: ueberall sonst ist die Auren-API im Kampf offen.
        aktiv = Cell.hasSpellRanks and true or false
        if not aktiv then f:UnregisterAllEvents() return end

        CellDB = CellDB or {}
        if type(CellDB["foreverAuraDurations"]) == "table" then
            dauern = CellDB["foreverAuraDurations"]
        else
            CellDB["foreverAuraDurations"] = dauern
        end
        AbsorbNamenLernen()
        L.Snapshot()

    elseif event == "PLAYER_LOGOUT" then
        if aktiv then CellDB["foreverAuraDurations"] = dauern end

    elseif event == "PLAYER_REGEN_DISABLED" then
        -- Der entscheidende Moment: der Lockdown wird erst nach den Handlern
        -- gesetzt, hier ist die API also garantiert noch offen.
        imKampf = true
        wipe(gesendet)
        L.Snapshot()

    elseif event == "PLAYER_REGEN_ENABLED" then
        imKampf = false
        wipe(gesendet)
        L.Reconcile()

    elseif event == "UNIT_SPELLCAST_SENT" then
        local unit, ziel, castGUID = ...
        if unit ~= "player" or not castGUID then return end
        -- Gemessen: SENT feuert nicht fuer alles (8 SENT gegen 20 SUCCEEDED).
        -- Deshalb wird ein Ziel nur gebucht, wenn beide dieselbe Kennung tragen.
        gesendet[castGUID] = {ziel = ziel, zeit = GetTime()}

    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        local unit, castGUID, spellId = ...
        if unit ~= "player" or not castGUID or not spellId then return end
        local g = gesendet[castGUID]
        gesendet[castGUID] = nil
        if not g then return end                       -- kein Ziel bekannt
        if GetTime() - g.zeit > 10 then return end     -- zu alt, nicht raten
        local ziel = UnitFuerName(g.ziel)
        if ziel then L.Note(ziel, spellId) end

    elseif event == "UNIT_AURA" then
        -- UNIT_AURA feuert auch im Kampf (gemessen: 46 mal in einem Gefecht).
        -- Man erfaehrt zwar nicht, WAS sich geaendert hat, aber sobald die
        -- Sperre faellt, kann sofort wieder echt gelesen werden -- statt bis
        -- zum Kampfende weiter hochzurechnen.
        local unit = ...
        -- Nur Einheiten, die schon im Buch stehen: UNIT_AURA feuert auch fuer
        -- Ziel, Fokus und Namensplaketten, die hier nichts zu suchen haben.
        if unit and buch[unit] and not Gesperrt() then
            EinheitErfassen(unit)
        end

    elseif event == "GROUP_ROSTER_UPDATE" then
        if not imKampf then L.Snapshot() end
    end
end)

f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("PLAYER_LOGOUT")
f:RegisterEvent("PLAYER_REGEN_DISABLED")
f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:RegisterEvent("UNIT_SPELLCAST_SENT")
f:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
f:RegisterEvent("UNIT_AURA")
f:RegisterEvent("GROUP_ROSTER_UPDATE")
