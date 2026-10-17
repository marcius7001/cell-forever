--[[
Charakterbezogene Profile (Forever).

Ein Profil umfasst alle Einstellungen von Cell (die ganze Tabelle CellDB).
Jeder Charakter hat ein Profil; vorgegeben ist "Standard" -- das sind die
Einstellungen von vor den Profilen. Gespeichert in CellProfiles (accountweit):
    inCellDB     Name des Profils, das gerade in CellDB steht
    profiles     [Name] = Einstellungen aller anderen Profile
    characters   ["Name - Realm"] = Profilname

Cell arbeitet weiter nur mit CellDB. Profile.Laden laeuft in Core.lua zu
Beginn von ADDON_LOADED, bevor Cell CellDB liest: Will der Charakter ein
anderes Profil als das in CellDB, wandert CellDB nach profiles und das
gewuenschte Profil nach CellDB. So steht jedes Profil genau einmal in der
Datei, und beim Ausloggen muss nichts getauscht werden. Ein Wechsel braucht
deshalb /reload -- Cell baut beim Laden alles aus CellDB auf.

Muster wie in DandersFrames (Core/Profile.lua): Daten accountweit, pro
Charakter nur der Name des Profils.
]]
local _, Cell = ...
---@type CellFuncs
local F = Cell.funcs

local Profile = {}
Cell.Profile = Profile

Profile.STANDARD = "Standard"
local STANDARD = Profile.STANDARD

local function Charakter()
    return UnitName("player") .. " - " .. GetRealmName()
end

-- Aus Core.lua (ADDON_LOADED), bevor CellDB gelesen wird.
function Profile.Laden()
    if type(CellProfiles) ~= "table" then CellProfiles = {} end
    local db = CellProfiles
    if type(db.profiles) ~= "table" then db.profiles = {} end
    if type(db.characters) ~= "table" then db.characters = {} end
    if type(db.inCellDB) ~= "string" then db.inCellDB = STANDARD end

    local gewuenscht = db.characters[Charakter()] or STANDARD
    -- geloeschtes Profil: zurueck auf Standard
    if gewuenscht ~= db.inCellDB and type(db.profiles[gewuenscht]) ~= "table" then
        gewuenscht = STANDARD
    end

    if gewuenscht ~= db.inCellDB then
        db.profiles[db.inCellDB] = type(CellDB) == "table" and CellDB or {}
        CellDB = db.profiles[gewuenscht] or {}
        db.profiles[gewuenscht] = nil
        db.inCellDB = gewuenscht
    end
    db.characters[Charakter()] = gewuenscht
end

function Profile.Aktiv()
    return CellProfiles.inCellDB
end

-- Alle Profilnamen, "Standard" zuerst, der Rest alphabetisch.
function Profile.Namen()
    local namen = {}
    for name in pairs(CellProfiles.profiles) do
        if name ~= STANDARD then namen[#namen + 1] = name end
    end
    if CellProfiles.inCellDB ~= STANDARD then namen[#namen + 1] = CellProfiles.inCellDB end
    table.sort(namen, function(a, b) return a:lower() < b:lower() end)
    table.insert(namen, 1, STANDARD)
    return namen
end

-- Charaktere, die ein Profil nutzen, alphabetisch.
function Profile.Nutzer(name)
    local liste = {}
    for charakter, profil in pairs(CellProfiles.characters) do
        if profil == name then liste[#liste + 1] = charakter end
    end
    table.sort(liste)
    return liste
end

local function Vorhanden(name)
    return name == CellProfiles.inCellDB or CellProfiles.profiles[name] ~= nil
end

function Profile.NameGueltig(name)
    return type(name) == "string" and name ~= "" and #name <= 32 and not Vorhanden(name)
end

-- Fuer diesen Charakter merken und neu laden.
function Profile.Wechseln(name)
    if not Vorhanden(name) then return end
    CellProfiles.characters[Charakter()] = name
    ReloadUI()
end

-- Neues Profil, leer (Cells Vorgaben) oder als Kopie von vorlage; danach
-- wechselt der Charakter hinein.
function Profile.Neu(name, vorlage)
    if not Profile.NameGueltig(name) then return false end
    local daten = {}
    if vorlage == CellProfiles.inCellDB then
        daten = F.Copy(CellDB)
    elseif vorlage and CellProfiles.profiles[vorlage] then
        daten = F.Copy(CellProfiles.profiles[vorlage])
    end
    CellProfiles.profiles[name] = daten
    Profile.Wechseln(name)
    return true
end

-- Weder Standard noch das aktive Profil. Charaktere, die es nutzen, fallen
-- beim naechsten Laden auf Standard zurueck.
function Profile.Loeschen(name)
    if name == STANDARD or name == CellProfiles.inCellDB or not CellProfiles.profiles[name] then
        return false
    end
    CellProfiles.profiles[name] = nil
    for charakter, profil in pairs(CellProfiles.characters) do
        if profil == name then CellProfiles.characters[charakter] = nil end
    end
    return true
end

-------------------------------------------------
-- Forever: Profile in der Gilde teilen (Comm/Comm.lua)
-------------------------------------------------
-- Weitergegeben wird nur das aktive Profil und nur, nachdem es in dieser
-- Sitzung geteilt wurde. Code-Schnipsel laufen beim Laden automatisch und
-- werden deshalb beim Senden UND beim Empfangen entfernt, ebenso
-- Persoenliches (Klick-Zauber, Spitznamen). Der Empfaenger behaelt dafuer
-- seine eigenen. Uebernommen wird immer als neues Profil.
local PERSOENLICH = {"snippets", "clickCastings", "nicknames"}
local geteilt = {}

-- Aktives Profil zum Teilen freigeben; liefert seinen Namen.
function Profile.Teilen()
    local name = Profile.Aktiv()
    geteilt[name] = true
    return name
end

-- Daten zum Versenden, nur fuer das freigegebene aktive Profil.
function Profile.Weitergabe(name)
    if not geteilt[name] or name ~= Profile.Aktiv() then return end
    local daten = F.Copy(CellDB)
    for _, k in ipairs(PERSOENLICH) do daten[k] = nil end
    return daten
end

-- Empfangenes Profil als neues Profil ablegen (kein Wechsel). Liefert den
-- vergebenen Namen: "<Profil> (<Absender>)", bei Bedarf mit Nummer.
function Profile.Uebernehmen(name, daten, von)
    if type(name) ~= "string" or type(daten) ~= "table" or type(daten["layouts"]) ~= "table" then return end
    for _, k in ipairs(PERSOENLICH) do
        daten[k] = CellDB[k] ~= nil and F.Copy(CellDB[k]) or nil
    end
    -- Vorname des Absenders anhaengen; ist es zu lang, kuerzt der Profilname
    -- (auf Bytes, ohne ein Umlaut-Zeichen zu zerschneiden)
    local zusatz = (" (%s)"):format(tostring(von):match("^[^%-%s]+") or "?")
    local kopf = name
    if #kopf + #zusatz > 28 then
        kopf = kopf:sub(1, math.max(1, 28 - #zusatz)):gsub("[\192-\255][\128-\191]*$", "")
    end
    local basis = kopf .. zusatz
    local neu, i = basis, 2
    while not Profile.NameGueltig(neu) do
        neu = ("%s %d"):format(basis, i)
        i = i + 1
        if i > 99 then return end
    end
    CellProfiles.profiles[neu] = daten
    return neu
end
