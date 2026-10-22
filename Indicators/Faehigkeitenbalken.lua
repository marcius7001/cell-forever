local _, Cell = ...
local F = Cell.funcs
local I = Cell.iFuncs

--[[
Faehigkeitenbalken als Indikator (Forever)

Zeigt auf dem Knopf, was die Einheit gerade wirkt -- Zauber ebenso wie
Faehigkeiten von Gegnern (der Wolf beisst, der Baer bruellt). Fuer den Client
ist beides dasselbe: UnitCastingInfo und UnitChannelInfo liefern es gleich.

Geheime Werte
  Name, Symbol, Anfang und Ende koennen auf diesem Client geheim sein. Sie
  werden nur an Widgets weitergereicht: der Balken bekommt Anfang und Ende
  als Bereich, sein Wert ist die Uhr -- gerechnet wird nichts. Ob ueberhaupt
  gewirkt wird, fragt type(), nie eine Wahrheitspruefung.
  Auch "nicht unterbrechbar" kann geheim sein; SetVertexColorFromBoolean
  faerbt danach ein, ohne den Wert zu lesen.

Statt auf die UNIT_SPELLCAST-Ereignisse zu lauschen (die muessten bei jedem
Einheitenwechsel neu angemeldet werden) fragt der Balken zehnmal je Sekunde
nach -- und nur, solange sein Knopf sichtbar ist.
]]

local JE_SEKUNDE = 0.1

-- Vorgabefarben: wirken, kanalisieren, nicht unterbrechbar, Text
local FARBEN = {
    {1, 0.7, 0, 1},
    {0.3, 0.8, 0.3, 1},
    {0.6, 0.6, 0.65, 1},
    {1, 1, 1, 1},
}

local function Jetzt() return GetTime() * 1000 end

local function Farbe(b, i)
    local f = b.farben and b.farben[i] or FARBEN[i]
    return f[1], f[2], f[3], f[4] or 1
end

-------------------------------------------------
-- Entzauberbares am Ziel
-------------------------------------------------
-- Traegt die Einheit gerade etwas, das DU entfernen kannst? Freundliche:
-- ein Schwaechungszauber, den deine Klasse entzaubern kann -- das hat Cell
-- schon ausgerechnet (_debuffs_dispel). Feindliche: eine Staerkung, die als
-- stehlbar oder magisch gemeldet wird.
local function Entzauberbar(knopf, unit)
    local gefunden = false

    local dispel = knopf._debuffs_dispel
    if type(dispel) == "table" then
        for _, kann in pairs(dispel) do
            if kann == true then return true end
        end
    end

    if UnitCanAttack("player", unit) and Cell.ledger and Cell.ledger.ForEach then
        pcall(Cell.ledger.ForEach, unit, "HELPFUL", function(a)
            if gefunden then return end
            if F.IsValueNonSecret(a.isStealable) and a.isStealable == true then
                gefunden = true
            elseif F.IsValueNonSecret(a.dispelName) and a.dispelName == "Magic" then
                gefunden = true
            end
        end)
    end

    return gefunden
end

-------------------------------------------------
-- Aufbau
-------------------------------------------------
function I.CreateCastBar(parent)
    local b = CreateFrame("Frame", parent:GetName() .. "CastBar", parent)
    parent.indicators.castBar = b
    b.parent = parent
    b:Hide()

    -- Der Rahmen selbst bleibt leer: sichtbar wird der Koerper. So kann der
    -- Rahmen stehen bleiben, solange der Indikator eingeschaltet ist -- sonst
    -- liefe sein OnUpdate nicht und der Balken kaeme nie wieder.
    b.koerper = CreateFrame("Frame", nil, b)
    b.koerper:SetAllPoints(b)
    b.koerper:Hide()

    b.hintergrund = b.koerper:CreateTexture(nil, "BACKGROUND")
    b.hintergrund:SetAllPoints(b.koerper)
    b.hintergrund:SetColorTexture(0, 0, 0, 0.6)

    b.symbol = b.koerper:CreateTexture(nil, "ARTWORK")
    b.symbol:SetPoint("TOPLEFT")
    b.symbol:SetPoint("BOTTOMLEFT")
    b.symbol:SetTexCoord(0.12, 0.88, 0.12, 0.88)

    b.balken = CreateFrame("StatusBar", nil, b.koerper)
    b.balken:SetStatusBarTexture(Cell.vars.whiteTexture or "Interface\\Buttons\\WHITE8X8")
    b.balken:SetPoint("TOPLEFT", b.symbol, "TOPRIGHT", 1, 0)
    b.balken:SetPoint("BOTTOMRIGHT")

    b.name = b.balken:CreateFontString(nil, "OVERLAY", "CELL_FONT_WIDGET")
    b.name:SetPoint("LEFT", 2, 0)
    b.name:SetJustifyH("LEFT")

    b.zeit = b.balken:CreateFontString(nil, "OVERLAY", "CELL_FONT_WIDGET")
    b.zeit:SetPoint("RIGHT", -2, 0)
    b.zeit:SetJustifyH("RIGHT")
    b.name:SetPoint("RIGHT", b.zeit, "LEFT", -2, 0)

    -- Marke: die Einheit traegt etwas Entzauberbares
    b.marke = b.balken:CreateTexture(nil, "OVERLAY")
    b.marke:SetTexture("Interface\\AddOns\\Cell\\Media\\Debuffs\\Magic")
    b.marke:SetPoint("TOPRIGHT", -1, -1)
    b.marke:Hide()

    -------------------------------------------------
    -- Einstellungen (von HandleIndicators aufgerufen)
    -------------------------------------------------
    function b:SetFont(font, size, outline, shadow)
        local schrift = F.GetFont(font)
        for _, fs in pairs({b.name, b.zeit}) do
            if outline == "None" then
                fs:SetFont(schrift, size, "")
            elseif outline == "Outline" then
                fs:SetFont(schrift, size, "OUTLINE")
            else
                fs:SetFont(schrift, size, "OUTLINE, MONOCHROME")
            end
            fs:SetShadowOffset(shadow and 1 or 0, shadow and -1 or 0)
            fs:SetShadowColor(0, 0, 0, shadow and 1 or 0)
        end
        b:Streichen()
    end

    function b:SetColors(farben)
        b.farben = farben
        b:Streichen()
    end

    function b:ShowDuration(zeigen)
        b.zeitZeigen = zeigen and true or false
        b.zeit:SetShown(b.zeitZeigen)
        b.name:SetPoint("RIGHT", b.zeitZeigen and b.zeit or b.balken, b.zeitZeigen and "LEFT" or "RIGHT", -2, 0)
    end

    -------------------------------------------------
    -- Zeichnen
    -------------------------------------------------
    function b:Streichen()
        local hoehe = b:GetHeight()
        b.symbol:SetSize(hoehe, hoehe)
        b.marke:SetSize(hoehe * 0.6, hoehe * 0.6)

        -- Ohne Symbol nimmt der Balken die ganze Breite ein. Der Anker wird
        -- jedes Mal gesetzt: Streichen laeuft nur beim Start eines Zaubers
        -- und wenn sich eine Einstellung aendert, nicht je Bild.
        local zeigeSymbol = not b.configs or b.configs["showIcon"] ~= false
        b.symbol:SetShown(zeigeSymbol)
        b.balken:ClearAllPoints()
        if zeigeSymbol then
            b.balken:SetPoint("TOPLEFT", b.symbol, "TOPRIGHT", 1, 0)
        else
            b.balken:SetPoint("TOPLEFT")
        end
        b.balken:SetPoint("BOTTOMRIGHT")
        b.name:SetTextColor(Farbe(b, 4))
        b.zeit:SetTextColor(Farbe(b, 4))

        local kanal = b.lauf and b.lauf.kanal
        local tex = b.balken:GetStatusBarTexture()
        local fest = b.lauf and b.lauf.fest
        local zeigeFest = not b.configs or b.configs["showInterruptible"] ~= false

        if zeigeFest and fest ~= nil and tex and tex.SetVertexColorFromBoolean then
            -- "nicht unterbrechbar" kann geheim sein: der Client entscheidet
            -- ueber die Farbe, ohne dass der Wert gelesen wird.
            local r1, g1, b1, a1 = Farbe(b, 3)
            local r2, g2, b2, a2 = Farbe(b, kanal and 2 or 1)
            b.balken:SetStatusBarColor(1, 1, 1, 1)
            tex:SetVertexColorFromBoolean(fest,
                CreateColor(r1, g1, b1, a1), CreateColor(r2, g2, b2, a2))
        else
            b.balken:SetStatusBarColor(Farbe(b, kanal and 2 or 1))
        end

        if b.parent.isPreview then
            b.marke:SetShown(b.configs and b.configs["showDispellable"] or false)
        end
    end

    function b:Beenden()
        b.lauf = nil
        b.koerper:Hide()
    end

    local function Lesen(unit, kanal)
        if kanal then return {UnitChannelInfo(unit)} end
        return {UnitCastingInfo(unit)}
    end

    local function DauerObjekt(unit, kanal)
        local fn = kanal and UnitChannelDuration or UnitCastingDuration
        if not fn then return nil end
        local ok, dauer = pcall(fn, unit)
        if ok then return dauer end
        return nil
    end

    function b:ZeitZeigen(jetzt)
        if not (b.lauf and b.zeitZeigen) then return end
        if F.IsValueNonSecret(b.lauf.ende) and type(b.lauf.ende) == "number" then
            b.zeit:SetFormattedText("%.1f", math.max(0, (b.lauf.ende - (jetzt or Jetzt())) / 1000))
            return
        end
        if type(b.lauf.dauer) ~= "nil" then
            local ok = pcall(function()
                b.zeit:SetFormattedText("%.1f", b.lauf.dauer:GetRemainingDuration())
            end)
            if ok then return end
            b.lauf.dauer = nil
        end
        b.zeit:SetText("")
    end

    function b:Starten(unit, kanal)
        local info = Lesen(unit, kanal)
        if type(info[1]) == "nil" then return false end

        -- "nicht unterbrechbar" steht beim Wirken an achter, beim
        -- Kanalisieren an siebter Stelle. Das Kurzschreiben
        -- "kanal and info[7] or info[8]" wertet info[7] als Wahrheitswert
        -- aus -- und der kann geheim sein, dann wirft es. Getroffen hat das
        -- nur das Kanalisieren: beim Wirken ist kanal falsch, da wird info[7]
        -- gar nicht angefasst. So blieb der Balken bei Kanalzaubern leer
        -- (gemessen im Fehlerspeicher, 65 Mal in einer Sitzung).
        -- Hier wird nur zugewiesen, nicht geprueft.
        local fest
        if kanal then fest = info[7] else fest = info[8] end

        b.lauf = {
            kanal = kanal,
            ende = info[5],
            dauer = DauerObjekt(unit, kanal),
            fest = fest,
        }
        b.balken:SetMinMaxValues(info[4], info[5])
        b.balken:SetValue(Jetzt())
        b.balken:SetReverseFill(kanal and true or false)
        b.name:SetText(info[1])
        b.symbol:SetTexture(info[3])
        b:Streichen()
        b:ZeitZeigen()

        local zeigeEntzauber = b.configs and b.configs["showDispellable"]
        b.marke:SetShown(zeigeEntzauber and Entzauberbar(b.parent, unit) or false)

        b.koerper:Show()
        return true
    end

    -- Vorschau im Einstellungsfenster: ein stehendes Beispiel
    function b:Vorschau()
        b.lauf = {kanal = false, ende = nil, fest = false}
        b.balken:SetMinMaxValues(0, 1)
        b.balken:SetValue(0.6)
        b.balken:SetReverseFill(false)
        b.name:SetText(Cell.L["Cast Bar"])
        b.symbol:SetTexture("Interface\\Icons\\Spell_Nature_TimeStop")
        b.zeit:SetText("1.4")
        b:Streichen()
        b.koerper:Show()
    end

    local seit = 0
    b:SetScript("OnUpdate", function(_, elapsed)
        if b.parent.isPreview then return end

        local unit = b.parent.states and b.parent.states.displayedUnit
        if not unit then b:Beenden() return end

        if b.lauf then
            local jetzt = Jetzt()
            b.balken:SetValue(jetzt)
            if F.IsValueNonSecret(b.lauf.ende) and type(b.lauf.ende) == "number"
                and jetzt >= b.lauf.ende then
                -- Das Ende ist lesbar und erreicht -- Beleg genug.
                b:Beenden()
                return
            end
            b:ZeitZeigen(jetzt)
        end

        seit = seit + elapsed
        if seit < JE_SEKUNDE then return end
        seit = 0

        if not b:Starten(unit, false) and not b:Starten(unit, true) then
            b:Beenden()
        end
    end)

    b:SetScript("OnShow", function()
        if b.parent.isPreview then b:Vorschau() end
    end)

    -- Groesse geaendert: Symbol und Marke haengen an der Hoehe.
    b:SetScript("OnSizeChanged", function()
        b:Streichen()
    end)

    return b
end
