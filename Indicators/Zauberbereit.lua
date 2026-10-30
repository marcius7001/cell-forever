-- Cell: Rahmen "Zauber bereit" (Forever/Midnight)
--
-- Der Indikatortyp spellReady haengt nicht an Auren, sondern an der
-- Abklingzeit EINES Zaubers des Spielers.
--
-- Warum nicht einfach F.IsSpellReady lesen: Im Kampf ist der Wert geheim
-- (gemessen: issecretvalue(d:IsZero()) == true), und F.IsSpellReady gibt
-- dann bewusst "bereit" zurueck -- der Rahmen stuende also dauerhaft an.
-- Blizzards Weg dafuer ist SetAlphaFromBoolean: den geheimen Wahrheitswert
-- gibt man der Engine, statt ihn zu lesen.
--
-- Darum auch nur EIN Zauber je Indikator: Ueber geheime Wahrheitswerte
-- laesst sich kein ODER bilden.
--
-- Der Cooldown gehoert dem Spieler, nicht der Einheit. Er wird einmal je
-- Durchlauf geholt und auf alle Knoepfe verteilt -- nicht je Rahmen
-- abgefragt.

local _, Cell = ...
local F = Cell.funcs
local P = Cell.pixelPerfectFuncs

local Z = {}
Cell.zauberBereit = Z

local TAKT = 0.25

--- Die Bedingung: ist dieser Zauber bereit? Rueckgabe darf GEHEIM sein --
--- sie wird nicht gelesen, nur weitergereicht.
local function Bereit(id)
    if not id or id == 0 then return nil end
    local CS = _G.C_Spell
    if not (CS and CS.GetSpellCooldownDuration) then return nil end
    local ok, dauer = pcall(CS.GetSpellCooldownDuration, id)
    if not ok or not dauer then return nil end
    local okZ, fertig = pcall(dauer.IsZero, dauer)
    if not okZ then return nil end
    return fertig
end
Z.Bereit = Bereit

--- Einen Rahmen stellen. "bereit" darf geheim sein.
local function RahmenSetzen(rahmen, t, bereit)
    if not rahmen then return end
    if bereit == nil then
        -- Keine Auskunft (kein Zauber eingetragen, API fehlt): nichts zeigen.
        rahmen:Hide()
        return
    end
    local farbe = t["color"] or {0.2, 1, 0.2, 1}
    if rahmen.tex then
        rahmen.tex:SetVertexColor(farbe[1], farbe[2], farbe[3], farbe[4] or 1)
    end
    -- Erst zeigen, dann die Durchsichtigkeit aus dem Wahrheitswert setzen:
    -- Show/Hide mit einem geheimen Wert waere ein Lesezugriff.
    rahmen:Show()
    if rahmen.SetAlphaFromBoolean then
        rahmen:SetAlphaFromBoolean(bereit, farbe[4] or 1, 0)
    elseif F.IsValueNonSecret(bereit) then
        rahmen:SetAlpha(bereit and (farbe[4] or 1) or 0)
    else
        -- Weder das eine noch das andere: lieber nichts zeigen als
        -- dauerhaft einen falschen Rahmen.
        rahmen:Hide()
    end
end
Z.RahmenSetzen = RahmenSetzen

--- Alle Rahmen dieses Typs stellen.
local function Durchgehen()
    local lay = Cell.vars.currentLayoutTable
    if not lay or type(lay.indicators) ~= "table" then return end

    -- Je Zauber nur einmal fragen.
    local zwischen = {}
    -- "offen" zaehlt JEDEN Indikator dieses Typs, nicht nur die
    -- eingeschalteten: Wer gerade ausgeschaltet wurde, muss im
    -- Durchlauf versteckt werden -- sonst bliebe sein Rahmen stehen.
    local offen = false
    for _, t in ipairs(lay.indicators) do
        if t["type"] == "spellReady" then
            offen = true
            if t["enabled"] then
                local id = tonumber(t["spell"]) or 0
                if id ~= 0 and zwischen[id] == nil then
                    zwischen[id] = Bereit(id)
                end
            end
        end
    end
    if not offen then return end

    F.IterateAllUnitButtons(function(b)
        if not (b and b.indicators) then return end
        for _, t in ipairs(lay.indicators) do
            if t["type"] == "spellReady" then
                local rahmen = b.indicators[t["indicatorName"]]
                if rahmen then
                    if t["enabled"] then
                        RahmenSetzen(rahmen, t, zwischen[tonumber(t["spell"]) or 0])
                    else
                        rahmen:Hide()
                    end
                end
            end
        end
    end, true)
end
Z.Durchgehen = Durchgehen

-------------------------------------------------
-- Takt und Ereignisse
-------------------------------------------------
-- SPELL_UPDATE_COOLDOWN meldet Anfang und Ende; der Takt faengt ab, was
-- dabei durchrutscht (Formwechsel, Zuruecksetzen durch Talente). Beides ist
-- billig, weil die Abklingzeit nur EINMAL je Durchlauf geholt wird.
local wache = CreateFrame("Frame")
local seit = 0

wache:SetScript("OnUpdate", function(_, verstrichen)
    seit = seit + verstrichen
    if seit < TAKT then return end
    seit = 0
    pcall(Durchgehen)
end)

wache:SetScript("OnEvent", function()
    pcall(Durchgehen)
end)

if C_EventUtils and C_EventUtils.IsEventValid then
    for _, e in ipairs({"SPELL_UPDATE_COOLDOWN", "PLAYER_ENTERING_WORLD"}) do
        if C_EventUtils.IsEventValid(e) then
            pcall(wache.RegisterEvent, wache, e)
        end
    end
else
    pcall(wache.RegisterEvent, wache, "SPELL_UPDATE_COOLDOWN")
end

-- Nach jeder Aenderung im Optionsfenster: Dicke und Ebene neu setzen und
-- sofort stellen, damit nichts erst beim naechsten Takt wirkt.
local function Anwenden()
    local lay = Cell.vars.currentLayoutTable
    if not lay or type(lay.indicators) ~= "table" then return end
    F.IterateAllUnitButtons(function(b)
        if not (b and b.indicators) then return end
        for _, t in ipairs(lay.indicators) do
            if t["type"] == "spellReady" then
                local rahmen = b.indicators[t["indicatorName"]]
                if rahmen then
                    if rahmen.SetThickness and t["thickness"] then
                        pcall(rahmen.SetThickness, rahmen, t["thickness"])
                    end
                    if t["frameLevel"] then
                        pcall(rahmen.SetFrameLevel, rahmen, b:GetFrameLevel() + t["frameLevel"])
                    end
                end
            end
        end
    end, true)
    pcall(Durchgehen)
end
Z.Anwenden = Anwenden

Cell.RegisterCallback("UpdateIndicators", "Zauberbereit_UpdateIndicators", Anwenden)
Cell.RegisterCallback("UpdateLayout", "Zauberbereit_UpdateLayout", Anwenden)
