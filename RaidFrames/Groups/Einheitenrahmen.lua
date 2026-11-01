--[[
Einheitenrahmen (Forever): Spieler, Ziel, Ziel des Ziels, Begleiter
und Fokus.

Jeder ist ein einzelner Unit-Knopf aus CellUnitButtonTemplate -- gebaut wie
der Zielrahmen, damit alle Indikatoren, Aussehens- und Layouteinstellungen
unveraendert greifen. Die Indikatoren kommen aus einer eigenen Liste
(["unitIndicators"]), die sich die drei teilen; die Knoepfe tragen dafuer
satzName = "einheiten" (RaidFrames/UnitButton.lua).

Sichtbarkeit uebernimmt RegisterUnitWatch: ein Lua-Show/Hide auf einem
geschuetzten Knopf waere im Kampf verboten.

Position: frei im Bild, je Rahmen im Layout unter ["unitFrames"][<rahmen>]
["position"]. Zum Verschieben gibt es vorerst "/cell einheiten frei"; die
Seite im Layouts-Reiter folgt.

Fokus gibt es nicht auf jedem Client (Forever kennt ihn nicht) -- darum wird
zur Laufzeit geprueft, ob das Ereignis gueltig ist, statt aus der Version zu
schliessen.
]]
local _, Cell = ...
local F = Cell.funcs
local B = Cell.bFuncs
local P = Cell.pixelPerfectFuncs

-------------------------------------------------
-- Welche Rahmen es gibt
-------------------------------------------------
local function FokusMoeglich()
    if C_EventUtils and C_EventUtils.IsEventValid then
        return C_EventUtils.IsEventValid("PLAYER_FOCUS_CHANGED") and true or false
    end
    -- Kein Pruefwerkzeug: dann entscheidet, ob es den Befehl gibt.
    return type(_G.FocusUnit) == "function"
end

local RAHMEN = {
    {schluessel = "player",       einheit = "player",       name = "Player"},
    {schluessel = "target",       einheit = "target",       name = "Target",
        zielWechsel = true},
    {schluessel = "targettarget", einheit = "targettarget", name = "TargetTarget",
        zielWechsel = true},
    -- Der Begleiter braucht kein eigenes Ereignis: die Einheitenwache
    -- blendet ihn aus, sobald es keinen gibt, und beim Rufen wieder ein --
    -- OnShow baut den Rahmen dann ohnehin neu auf.
    {schluessel = "pet",          einheit = "pet",          name = "Pet"},
}
if FokusMoeglich() then
    tinsert(RAHMEN, {schluessel = "focus", einheit = "focus", name = "Focus",
        fokusWechsel = true})
end

local rahmen = {}   -- schluessel -> {halter, knopf}
Cell.einheitenRahmen = rahmen

-------------------------------------------------
-- Anlegen
-------------------------------------------------
local function Anlegen(eintrag)
    -- BackdropTemplate ist noetig: Cell.StylizeFrame ruft SetBackdrop, und
    -- das gibt es nur mit dieser Vorlage. Ohne sie brach das Verschieben
    -- gleich im ersten Rahmen ab.
    local halter = CreateFrame("Frame", "CellUnitFrame" .. eintrag.name,
        Cell.frames.mainFrame, "SecureFrameTemplate,BackdropTemplate")
    halter:SetMovable(true)
    halter:SetClampedToScreen(true)
    P.Size(halter, 160, 46)
    PixelUtil.SetPoint(halter, "CENTER", CellParent, "CENTER", 0, 0)
    halter:Hide()

    local knopf = CreateFrame("Button", "CellUnitFrame" .. eintrag.name .. "UnitButton",
        halter, "CellUnitButtonTemplate")
    knopf:SetAllPoints(halter)
    -- wie Zielrahmen und Spotlight: die Zuordnung guid/name -> unit gehoert
    -- den Gruppenknoepfen, dieser Knopf darf sie nicht ueberschreiben
    knopf.isSpotlight = true
    -- Ohne Eintrag hier erreicht ihn F.IterateAllUnitButtons nicht -- und
    -- damit weder Aussehen noch Schrift noch Textur.
    Cell.unitButtons.einheiten[eintrag.schluessel] = knopf
    B.EinheitenKnopfAnmelden(knopf)
    knopf:SetAttribute("unit", eintrag.einheit)
    -- Wessen Inhalt sich beim Zielwechsel aendert, muss neu aufgebaut
    -- werden -- sonst bliebe die Stufe des alten Ziels stehen.
    if eintrag.zielWechsel then
        knopf:SetAttribute("updateOnTargetChanged", true)
    end
    if eintrag.fokusWechsel then
        knopf:SetAttribute("updateOnFocusChanged", true)
    end

    local t = {halter = halter, knopf = knopf, eintrag = eintrag}
    rahmen[eintrag.schluessel] = t
    return t
end

for _, eintrag in ipairs(RAHMEN) do Anlegen(eintrag) end

-------------------------------------------------
-- Layout anwenden
-------------------------------------------------
local function Einstellung(schluessel)
    local layout = Cell.vars.currentLayoutTable
    local alle = layout and layout["unitFrames"]
    return type(alle) == "table" and alle[schluessel] or nil
end

local function RahmenAnwenden(t, which)
    local e = Einstellung(t.eintrag.schluessel)
    if not e then return end

    if not which or strfind(which, "size$") then
        local w, h = unpack(e["size"])
        P.Size(t.halter, w, h)
    end

    -- Eigene Ausrichtung schlaegt die des Layouts; leer heisst "wie das
    -- Layout".
    if not which or which == "barOrientation" or strfind(which or "", "unitFrames") then
        local o = Cell.vars.currentLayoutTable["barOrientation"]
        local eigen = e["barOrientation"]
        if eigen and eigen ~= "" then
            B.SetOrientation(t.knopf, eigen, o and o[2] or false)
        elseif o then
            B.SetOrientation(t.knopf, o[1], o[2])
        end
    end

    -- Eigene Balkentextur; ohne Haken gilt die des Aussehens.
    if not which or strfind(which or "", "unitFrames") or which == "texture" then
        local tex = Cell.vars.texture
        if e["useTexture"] and e["texture"] then
            local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
            local eigene = LSM and LSM:Fetch("statusbar", e["texture"], true)
            if eigene then tex = eigene end
        end
        if tex then B.SetTexture(t.knopf, tex) end
    end

    if not which or strfind(which, "power$") or which == "barOrientation" or which == "powerFilter" then
        B.SetPowerSize(t.knopf, e["powerSize"])
    end

    if not which or which == "position" then
        if type(e["position"]) == "table" and #e["position"] > 0 then
            P.LoadPosition(t.halter, e["position"])
        end
    end

    if Cell.vars.isHidden or not e["enabled"] then
        UnregisterAttributeDriver(t.knopf, "state-visibility")
        UnregisterUnitWatch(t.knopf)
        t.knopf:Hide()
        t.halter:Hide()
    else
        t.halter:Show()
        -- Eigene Sichtbarkeitsregel (Makro-Bedingung) schlaegt die
        -- Einheitenwache. Die Wache selbst bleibt die Vorgabe: sichtbar,
        -- solange es die Einheit gibt. Bei gesetzter Regel wird die
        -- Nichtexistenz vorangestellt, damit kein leerer Rahmen stehen
        -- bleibt -- so macht es auch Cell_UnitFrames.
        local regel = e["visibility"]
        if type(regel) == "string" and regel ~= "" then
            UnregisterUnitWatch(t.knopf)
            RegisterAttributeDriver(t.knopf, "state-visibility",
                "[@" .. t.eintrag.einheit .. ",noexists]hide;" .. regel)
        else
            UnregisterAttributeDriver(t.knopf, "state-visibility")
            RegisterUnitWatch(t.knopf)
        end
    end

    -- Der Standardrahmen von Blizzard verschwindet nur, solange dieser
    -- Rahmen wirklich steht -- sonst bliebe fuer die Einheit gar keiner
    -- uebrig.
    if F.BlizzardEinheitenrahmen then
        local aus = not Cell.vars.isHidden and e["enabled"]
            and e["hideBlizzard"] ~= false
        F.BlizzardEinheitenrahmen(t.eintrag.schluessel, aus and true or false)
    end
end

local function UpdateLayout(_, which)
    if type(Cell.vars.currentLayoutTable) ~= "table" then return end
    for _, t in pairs(rahmen) do RahmenAnwenden(t, which) end
    -- Die Rahmen entstehen beim Laden der Datei, lange vor dem ersten
    -- Layout. Erst hier gibt es eine Liste, aus der sie sich versorgen
    -- koennen -- ohne das bleiben sie leer.
    if B.EinheitenNeuAufbauen then B.EinheitenNeuAufbauen() end
end
Cell.RegisterCallback("UpdateLayout", "Einheitenrahmen_UpdateLayout", UpdateLayout)

local function UpdatePixelPerfect()
    for _, t in pairs(rahmen) do
        P.Resize(t.halter)
        P.Repoint(t.halter)
    end
end
Cell.RegisterCallback("UpdatePixelPerfect", "Einheitenrahmen_UpdatePixelPerfect", UpdatePixelPerfect)

-------------------------------------------------
-- Verschieben
-------------------------------------------------
--[[
Zwei Dinge standen dem im Weg:

  * Der Unit-Knopf fuellt den Halter vollstaendig aus und nimmt die Maus
    entgegen -- ein RegisterForDrag auf dem Halter erreichte den Zeiger
    nie. Darum liegt beim Verschieben ein eigener Ziehgriff darueber, so
    wie der unsichtbare Knopf ueber dem Anker des Begleiterblocks.
  * StartMoving ist eine geschuetzte Methode. Wird sie abgelehnt, bewegt
    sich nichts und es gibt keinen Lua-Fehler -- der Rahmen klebt fest.
    Deshalb pcall plus dieselbe Rueckfallebene wie beim Hauptanker
    (RaidFrames/MainFrame.lua): der Halter haengt sich an den Cursor.
]]
local frei = false

local function ZieherAnlegen(t)
    if t.zieher then return t.zieher end
    local z = CreateFrame("Button", nil, t.halter)
    z:SetAllPoints(t.halter)
    z:SetFrameStrata("HIGH")
    z:SetFrameLevel(t.knopf:GetFrameLevel() + 10)
    z:RegisterForDrag("LeftButton")
    z:Hide()
    t.zieher = z
    return z
end

local function ZiehenStarten(t)
    if InCombatLockdown() then return end

    if pcall(t.halter.StartMoving, t.halter) and t.halter:IsMovable() then
        t.ueberAPI = true
        return
    end

    local scale = t.halter:GetEffectiveScale()
    local left, top = t.halter:GetLeft(), t.halter:GetTop()
    if not left or not top or scale == 0 then return end

    local cx, cy = GetCursorPosition()
    local dx, dy = cx / scale - left, cy / scale - top

    t.handZug = true
    t.halter:SetScript("OnUpdate", function(self)
        local nx, ny = GetCursorPosition()
        self:ClearAllPoints()
        self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT",
            nx / scale - dx, ny / scale - dy)
    end)
end

local function ZiehenBeenden(t)
    if InCombatLockdown() then return end

    if t.handZug then
        t.halter:SetScript("OnUpdate", nil)
        t.handZug = nil
    elseif t.ueberAPI then
        pcall(t.halter.StopMovingOrSizing, t.halter)
        t.ueberAPI = nil
    else
        return
    end

    local e = Einstellung(t.eintrag.schluessel)
    if e then
        e["position"] = e["position"] or {}
        P.SavePosition(t.halter, e["position"])
    end
end

function Cell.EinheitenVerschieben(an)
    if InCombatLockdown() then return frei end
    frei = an and true or false
    for _, t in pairs(rahmen) do
        local z = ZieherAnlegen(t)
        if frei then
            t.halter:Show()
            z:SetScript("OnDragStart", function() ZiehenStarten(t) end)
            z:SetScript("OnDragStop", function() ZiehenBeenden(t) end)
            z:Show()
            Cell.StylizeFrame(t.halter, {0.1, 0.5, 0.9, 0.4})
        else
            z:Hide()
            z:SetScript("OnDragStart", nil)
            z:SetScript("OnDragStop", nil)
            if t.halter.SetBackdrop then t.halter:SetBackdrop(nil) end
            RahmenAnwenden(t)
        end
    end
    return frei
end

-- Ein- und Ausschalten aus dem Slash-Befehl; die Seite im Layouts-Reiter
-- kommt spaeter und setzt dieselben Werte.
function Cell.EinheitenSchalten(schluessel, an)
    local e = Einstellung(schluessel)
    if not e then return nil end
    e["enabled"] = an and true or false
    local t = rahmen[schluessel]
    if t then RahmenAnwenden(t) end
    return e["enabled"]
end

function Cell.EinheitenListe()
    local namen = {}
    for _, eintrag in ipairs(RAHMEN) do namen[#namen + 1] = eintrag.schluessel end
    return namen
end
