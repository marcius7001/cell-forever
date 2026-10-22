local _, Cell = ...
local F = Cell.funcs
local I = Cell.iFuncs

--[[
Stufe, Art und Einstufung (Forever)

Zwei Indikatoren, die vor allem am Zielrahmen etwas sagen:

  unitInfo        "62 Daemon" -- Stufe und Art, beides einzeln abschaltbar,
                  die Stufe wahlweise in der Schwierigkeitsfarbe.
  classification  Abzeichen fuer Elite, Selten-Elite, Selten und Boss.

Geheime Werte
  Mit der Stufe wird gerechnet (Schwierigkeitsfarbe), sie muss also lesbar
  sein -- ist sie geheim, bleibt sie weg. Die Art wird nur weitergereicht
  und darf geheim sein; ob es sie ueberhaupt gibt, fragt type(). Die
  Einstufung wird verglichen und deshalb nur benutzt, wenn sie als
  schlichter Text ankommt.

Vorbild auf diesem Client: ForeverUnitFrames, Elements/Texts.lua (Stufe und
Art) und Elements/Classification.lua (Abzeichen samt Atlasnamen).
]]

-- Nur lesbare Zahlen
local function Zahl(wert)
    if not F.IsValueNonSecret(wert) then return nil end
    if type(wert) ~= "number" then return nil end
    return wert
end

-------------------------------------------------
-- Schwierigkeitsfarbe der Stufe
-------------------------------------------------
local SCHWER = {
    unmoeglich = {1, 0.1, 0.1},
    schwer     = {1, 0.5, 0.25},
    knapp      = {1, 1, 0},
    normal     = {0.25, 0.75, 0.25},
    trivial    = {0.6, 0.6, 0.6},
}

-- Ab welcher Stufe ein Gegner grau wird (Blizzards Staffelung).
local function GrauAb(eigene)
    if eigene <= 5 then return 0 end
    if eigene <= 39 then return eigene - math.floor(eigene / 10) - 5 end
    if eigene <= 59 then return eigene - math.floor(eigene / 5) - 1 end
    return eigene - 9
end

local function Schwierigkeit(stufe)
    local eigene = Zahl(UnitLevel("player")) or stufe
    local f
    if stufe <= 0 then
        f = SCHWER.unmoeglich
    else
        local d = stufe - eigene
        if d >= 5 then f = SCHWER.unmoeglich
        elseif d >= 3 then f = SCHWER.schwer
        elseif d >= -2 then f = SCHWER.knapp
        elseif stufe > GrauAb(eigene) then f = SCHWER.normal
        else f = SCHWER.trivial end
    end
    return f[1], f[2], f[3]
end

-------------------------------------------------
-- Stufe und Art
-------------------------------------------------
function I.CreateUnitInfo(parent)
    local b = CreateFrame("Frame", parent:GetName().."UnitInfo", parent.widgets.indicatorFrame)
    parent.indicators.unitInfo = b
    b.parent = parent
    b:SetSize(1, 1)
    b:Hide()

    b.text = b:CreateFontString(nil, "OVERLAY", "CELL_FONT_WIDGET")
    b.text:SetPoint("CENTER")

    -- Der Rahmen ist nur ein Punkt (1x1); die Schrift haengt an derselben
    -- Ecke, an der der Indikator sitzt, und waechst von dort weg. Sonst
    -- stuende der Text mittig ueber seinem Ankerpunkt.
    function b:Ausrichten()
        local p = b.configs and b.configs["position"] and b.configs["position"][1]
        p = type(p) == "string" and p or "CENTER"
        b.text:ClearAllPoints()
        b.text:SetPoint(p)
        if strfind(p, "LEFT") then
            b.text:SetJustifyH("LEFT")
        elseif strfind(p, "RIGHT") then
            b.text:SetJustifyH("RIGHT")
        else
            b.text:SetJustifyH("CENTER")
        end
    end

    function b:SetFont(font, size, outline, shadow)
        b:Ausrichten()
        local schrift = F.GetFont(font)
        if outline == "None" then
            b.text:SetFont(schrift, size, "")
        elseif outline == "Outline" then
            b.text:SetFont(schrift, size, "OUTLINE")
        else
            b.text:SetFont(schrift, size, "OUTLINE, MONOCHROME")
        end
        b.text:SetShadowOffset(shadow and 1 or 0, shadow and -1 or 0)
        b.text:SetShadowColor(0, 0, 0, shadow and 1 or 0)
    end

    function b:SetColor(r, g, bl, a)
        b.text:SetTextColor(r, g, bl, a or 1)
    end

    function b:Setzen(stufenText, art, hatArt)
        if stufenText and hatArt then
            b.text:SetFormattedText("%s %s", stufenText, art)
        elseif stufenText then
            b.text:SetText(stufenText)
        elseif hatArt then
            b.text:SetText(art)
        else
            b.text:SetText("")
        end
    end

    function b:Aktualisieren(unit)
        local t = b.configs
        local zeigeStufe = not t or t["showLevel"] ~= false
        local zeigeArt = not t or t["showType"] ~= false
        local farbig = t and t["levelDifficultyColor"]

        local stufenText
        if zeigeStufe then
            local stufe = Zahl(UnitLevel(unit))
            if stufe then
                stufenText = stufe <= 0 and "??" or tostring(stufe)
                if farbig then
                    local r, g, bl = Schwierigkeit(stufe)
                    stufenText = ("|cff%02x%02x%02x%s|r"):format(r * 255, g * 255, bl * 255, stufenText)
                end
            end
        end

        -- Die Art darf geheim sein: gelesen wird sie nicht, sie geht nur an
        -- SetFormattedText -- und Text-Setter nehmen Geheimwerte an, der
        -- Client zeichnet dann den richtigen Namen. type() liefert auch auf
        -- einem Geheimwert den echten Typ, damit laesst sich pruefen, ob es
        -- ueberhaupt eine Angabe gibt.
        --
        -- Frueher stand hier, der Client zeichne stattdessen einen Platzhalter
        -- ("eine Spinne erschien als Humanoid"). Das war eine Fehldeutung: der
        -- Rahmen frischte damals gar nicht mehr auf und zeigte den Text des
        -- vorigen Ziels -- eines Spielers, und Spieler sind Humanoide.
        local art, hatArt
        if zeigeArt then
            art = UnitCreatureType(unit)
            hatArt = type(art) ~= "nil"
        end

        b:Setzen(stufenText, art, hatArt)
    end

    function b:Vorschau()
        local t = b.configs
        local stufenText
        if not t or t["showLevel"] ~= false then
            stufenText = "62"
            if t and t["levelDifficultyColor"] then
                local r, g, bl = Schwierigkeit(62)
                stufenText = ("|cff%02x%02x%02x%s|r"):format(r * 255, g * 255, bl * 255, stufenText)
            end
        end
        local art, hatArt
        if not t or t["showType"] ~= false then
            art, hatArt = Cell.L["Demon"], true
        end
        b:Setzen(stufenText, art, hatArt)
    end

    b:SetScript("OnShow", function()
        if b.parent.isPreview then b:Vorschau() end
    end)

    return b
end

-------------------------------------------------
-- Abzeichen: Elite, Selten-Elite, Selten, Boss
-------------------------------------------------
-- Atlasnamen wie Blizzards Namensplaketten sie benutzen.
local ABZEICHEN = {
    ["boss"] = {"UI-HUD-UnitFrame-Target-HighLevelTarget_Icon", "nameplates-icon-elite-gold"},
    ["elite"] = {"nameplates-icon-elite-gold"},
    ["rareelite"] = {"nameplates-icon-elite-silver"},
    ["rare"] = {"UI-HUD-UnitFrame-Target-PortraitOn-Boss-Rare-Star"},
}

local function AtlasDa(name)
    if not (C_Texture and C_Texture.GetAtlasInfo) then return true end
    local ok, info = pcall(C_Texture.GetAtlasInfo, name)
    return ok and info ~= nil
end

-- "boss", "elite", "rareelite", "rare" oder nil
local function Einstufung(unit)
    if UnitIsBossMob then
        local ok, boss = pcall(UnitIsBossMob, unit)
        if ok and F.IsValueNonSecret(boss) and boss == true then return "boss" end
    end
    local ok, wert = pcall(UnitClassification, unit)
    if not ok or not F.IsValueNonSecret(wert) or type(wert) ~= "string" then return nil end
    if ABZEICHEN[wert] then return wert end
    return nil
end

function I.CreateClassification(parent)
    local b = CreateFrame("Frame", parent:GetName().."Classification", parent.widgets.indicatorFrame)
    parent.indicators.classification = b
    b.parent = parent
    b:Hide()

    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetAllPoints(b)

    function b:Abzeichen(art)
        local eintrag = ABZEICHEN[art]
        if not eintrag then return false end
        local name = eintrag[1]
        if not AtlasDa(name) then name = eintrag[2] end
        if not (name and AtlasDa(name)) then return false end
        b.tex:SetAtlas(name)
        return true
    end

    function b:Aktualisieren(unit)
        local art = Einstufung(unit)
        if art and b:Abzeichen(art) then
            b:Show()
        else
            b:Hide()
        end
    end

    -- Setzt nur das Abzeichen; angezeigt wird der Indikator von der
    -- Vorschauverwaltung. (Ein Show() hier riefe ueber OnShow wieder
    -- Vorschau auf.)
    function b:Vorschau()
        b:Abzeichen("rareelite")
    end

    b:SetScript("OnShow", function()
        if b.parent.isPreview then b:Vorschau() end
    end)

    return b
end

-------------------------------------------------
-- Auffrischen (aus UnitButton_UpdateAll und den Ereignissen)
-------------------------------------------------
local function Auffrischen(knopf, name)
    local i = knopf.indicators and knopf.indicators[name]
    if not i then return end
    if knopf.isPreview then return end

    if not (I.IndikatorAktiv and I.IndikatorAktiv(knopf, name)) then
        i:Hide()
        return
    end

    local unit = knopf.states and knopf.states.displayedUnit
    if not unit then
        i:Hide()
        return
    end

    i:Aktualisieren(unit)
    if name == "unitInfo" then i:Show() end
end

function I.UpdateUnitInfo(knopf)
    Auffrischen(knopf, "unitInfo")
end

function I.UpdateClassification(knopf)
    Auffrischen(knopf, "classification")
end
