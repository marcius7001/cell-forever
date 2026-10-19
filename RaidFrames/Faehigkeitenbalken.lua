local _, Cell = ...
local F = Cell.funcs
local P = Cell.pixelPerfectFuncs

--[[
Faehigkeitenbalken des Ziels (Forever)

Zeigt, was das Ziel gerade wirkt -- Zauber ebenso wie Faehigkeiten von
Gegnern (der Wolf beisst, der Baer bruellt). Fuer den Client ist beides
dasselbe: UnitCastingInfo und UnitChannelInfo liefern es gleichermassen.

Geheime Werte
  Auf diesem Client koennen Name, Symbol, Anfang und Ende eines fremden
  Zaubers geheim sein. Sie werden deshalb nur an Widgets weitergereicht:
  der Balken bekommt Anfang und Ende als Bereich, sein Wert ist die Uhr --
  gerechnet wird nichts. Ob ueberhaupt gewirkt wird, fragt type(), niemals
  eine Wahrheitspruefung: ein Geheimwert laesst sich nicht testen.

  Auch "nicht unterbrechbar" kann geheim sein. Statt es zu lesen, faerbt
  SetVertexColorFromBoolean den Balken danach ein -- derselbe Weg, den
  BetterBlizzFrames auf diesem Client geht.

Ein Stopp-Ereignis beendet den Balken erst, nachdem der Client gefragt
wurde, was die Einheit jetzt tut: ein spaeter Stopp eines frueheren Zaubers
darf einen neuen nicht loeschen.

Der Rahmen haengt an CellParent, nicht am Zielrahmen: dessen Eltern stammen
aus SecureFrameTemplate, und ein Ein- oder Ausblenden im Kampf waere dort
verboten -- genau dann wird der Balken aber gebraucht.
]]

local ZAUBER = {1, 0.7, 0}          -- gewirkt
local KANAL = {0.3, 0.8, 0.3}       -- kanalisiert
local FEST = {0.6, 0.6, 0.65}       -- nicht unterbrechbar

local farbeFest = CreateColor and CreateColor(FEST[1], FEST[2], FEST[3], 1)
local farbeZauber = CreateColor and CreateColor(ZAUBER[1], ZAUBER[2], ZAUBER[3], 1)
local farbeKanal = CreateColor and CreateColor(KANAL[1], KANAL[2], KANAL[3], 1)

local function Jetzt() return GetTime() * 1000 end

-------------------------------------------------
-- Aufbau
-------------------------------------------------
local rahmen = CreateFrame("Frame", "CellTargetCastBar", CellParent, "BackdropTemplate")
Cell.frames.targetCastBar = rahmen
rahmen:Hide()
Cell.StylizeFrame(rahmen, {0.08, 0.09, 0.11, 0.9}, {0, 0, 0, 1})
Cell.RundMachen(rahmen, 4)

local symbol = rahmen:CreateTexture(nil, "ARTWORK")
symbol:SetPoint("TOPLEFT", P.Scale(1), -P.Scale(1))
symbol:SetTexCoord(0.12, 0.88, 0.12, 0.88)

local balken = CreateFrame("StatusBar", nil, rahmen)
balken:SetStatusBarTexture(Cell.vars.whiteTexture or "Interface\\Buttons\\WHITE8X8")
balken:SetPoint("TOPLEFT", symbol, "TOPRIGHT", P.Scale(1), 0)
balken:SetPoint("BOTTOMRIGHT", rahmen, "BOTTOMRIGHT", -P.Scale(1), P.Scale(1))

local hintergrund = balken:CreateTexture(nil, "BACKGROUND")
hintergrund:SetAllPoints(balken)
hintergrund:SetColorTexture(0, 0, 0, 0.5)

local name = balken:CreateFontString(nil, "OVERLAY", "CELL_FONT_WIDGET")
name:SetPoint("LEFT", P.Scale(3), 0)
name:SetJustifyH("LEFT")

local zeit = balken:CreateFontString(nil, "OVERLAY", "CELL_FONT_WIDGET")
zeit:SetPoint("RIGHT", -P.Scale(3), 0)
zeit:SetJustifyH("RIGHT")
name:SetPoint("RIGHT", zeit, "LEFT", -P.Scale(3), 0)

-------------------------------------------------
-- Lesen
-------------------------------------------------
local lauf  -- {kanal = bool, ende = Wert, dauer = Objekt}

local function Lesen(kanal)
    if kanal then return {UnitChannelInfo("target")} end
    return {UnitCastingInfo("target")}
end

-- Das Dauer-Objekt des Clients, wenn es eines gibt: damit laesst sich die
-- Restzeit auch bei geheimem Ende anzeigen.
local function DauerObjekt(kanal)
    local fn = kanal and UnitChannelDuration or UnitCastingDuration
    if not fn then return nil end
    local ok, dauer = pcall(fn, "target")
    if ok then return dauer end
    return nil
end

local function ZeitZeigen(jetzt)
    if not lauf then return end
    if F.IsValueNonSecret(lauf.ende) and type(lauf.ende) == "number" then
        zeit:SetFormattedText("%.1f", math.max(0, (lauf.ende - (jetzt or Jetzt())) / 1000))
        return
    end
    if type(lauf.dauer) ~= "nil" then
        local ok = pcall(function()
            zeit:SetFormattedText("%.1f", lauf.dauer:GetRemainingDuration())
        end)
        if ok then return end
        lauf.dauer = nil  -- einmal abgelehnt, nicht jeden Durchlauf erneut fragen
    end
    zeit:SetText("")
end

-------------------------------------------------
-- Faerben
-------------------------------------------------
local function Faerben(kanal, nichtUnterbrechbar)
    local grund = kanal and KANAL or ZAUBER
    local tex = balken:GetStatusBarTexture()
    -- "nicht unterbrechbar" kann geheim sein: dann entscheidet der Client
    -- ueber die Farbe, ohne dass der Wert gelesen wird.
    if nichtUnterbrechbar ~= nil and tex and tex.SetVertexColorFromBoolean and farbeFest then
        balken:SetStatusBarColor(1, 1, 1, 1)
        tex:SetVertexColorFromBoolean(nichtUnterbrechbar, farbeFest, kanal and farbeKanal or farbeZauber)
    else
        balken:SetStatusBarColor(grund[1], grund[2], grund[3], 1)
    end
end

-------------------------------------------------
-- Starten und Beenden
-------------------------------------------------
local function Beenden()
    lauf = nil
    rahmen:Hide()
end

local function Starten(kanal)
    local info = Lesen(kanal)
    if type(info[1]) == "nil" then return false end

    lauf = {kanal = kanal, ende = info[5], dauer = DauerObjekt(kanal)}

    balken:SetMinMaxValues(info[4], info[5])
    balken:SetValue(Jetzt())
    balken:SetReverseFill(kanal and true or false)

    name:SetText(info[1])
    symbol:SetTexture(info[3])
    -- Beim Wirken steht "nicht unterbrechbar" an achter, beim Kanalisieren
    -- an siebter Stelle (wie in Dominos_Cast und BetterBlizzFrames).
    Faerben(kanal, kanal and info[7] or info[8])
    ZeitZeigen()
    rahmen:Show()
    return true
end

-- Was die Einheit jetzt tut -- wirken, kanalisieren oder nichts.
local function Auffrischen()
    if not rahmen.aktiv or not UnitExists("target") then
        Beenden()
        return
    end
    if not Starten(false) and not Starten(true) then
        Beenden()
    end
end

rahmen:SetScript("OnUpdate", function()
    if not lauf then return end
    local jetzt = Jetzt()
    balken:SetValue(jetzt)
    if F.IsValueNonSecret(lauf.ende) and type(lauf.ende) == "number" and jetzt >= lauf.ende then
        -- Das Stopp-Ereignis ist ausgeblieben; ein lesbares Ende genuegt als Beleg.
        Beenden()
        return
    end
    ZeitZeigen(jetzt)
end)

-------------------------------------------------
-- Ereignisse
-------------------------------------------------
local lauscher = CreateFrame("Frame")
local EREIGNISSE = {
    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
    "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED",
    "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_UPDATE",
    "UNIT_SPELLCAST_CHANNEL_STOP",
}

lauscher:SetScript("OnEvent", function(_, ereignis)
    if ereignis == "PLAYER_TARGET_CHANGED" then
        Auffrischen()
        return
    end
    -- Auch bei Stopp-Ereignissen wird nachgefragt: ein spaeter Stopp eines
    -- frueheren Zaubers darf einen laufenden neuen nicht loeschen.
    Auffrischen()
end)

local function Lauschen(an)
    lauscher:UnregisterAllEvents()
    if not an then return end
    lauscher:RegisterEvent("PLAYER_TARGET_CHANGED")
    for _, e in ipairs(EREIGNISSE) do
        -- RegisterUnitEvent filtert bereits auf das Ziel
        local ok = pcall(lauscher.RegisterUnitEvent, lauscher, e, "target")
        if not ok then lauscher:RegisterEvent(e) end
    end
end

-------------------------------------------------
-- Groesse und Layout
-------------------------------------------------
local function Anordnen(hoehe)
    local ziel = Cell.frames.targetFrame
    if not ziel then return end
    P.Size(rahmen, ziel.width or 160, hoehe)
    P.Size(symbol, hoehe - 2, hoehe - 2)
    P.ClearPoints(rahmen)
    P.Point(rahmen, "TOPLEFT", ziel, "BOTTOMLEFT", 0, -2)
end

local function UpdateLayout(layout, which)
    layout = Cell.vars.currentLayoutTable
    local t = layout and layout["target"]
    if not t then return end
    local b = t["castbar"]
    if type(b) ~= "table" then return end

    rahmen.aktiv = t["enabled"] and b["enabled"] and not Cell.vars.isHidden
    Anordnen(b["height"] or 16)
    Lauschen(rahmen.aktiv)
    Auffrischen()
end
Cell.RegisterCallback("UpdateLayout", "TargetCastBar_UpdateLayout", UpdateLayout)

local function UpdatePixelPerfect()
    P.Resize(rahmen)
    P.Resize(symbol)
    UpdateLayout()
end
Cell.RegisterCallback("UpdatePixelPerfect", "TargetCastBar_UpdatePixelPerfect", UpdatePixelPerfect)

local function UpdateAppearance(which)
    if which and which ~= "rundung" and which ~= "reset" then return end
    Cell.RundRadius(rahmen, 4)
end
Cell.RegisterCallback("UpdateAppearance", "TargetCastBar_UpdateAppearance", UpdateAppearance)
