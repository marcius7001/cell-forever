--[[
Abgerundete Ecken, Schlagschatten und Glanzkante fuer die Einheitenknoepfe.

Drei Schalter unter Aussehen > Effekte, alle aus als Vorgabe, je mit
einem Regler darunter:
    CellDB["appearance"]["roundedCorners"]   Ecken runden
        ["cornerRadius"]                     Eckradius 2-10 UI-Einheiten
    CellDB["appearance"]["frameShadow"]      weicher Schatten unter jedem Knopf
        ["shadowStrength"]                   Staerke 10-200 %
    CellDB["appearance"]["glossEdge"]        helle Kante oben am Lebensbalken
        ["glossStrength"]                    Staerke 10-200 %
Der vierte Schalter dort, ["softTextShadow"], gehoert zum Namenstext
(Indicators/Built-in.lua, nameText:UpdateShadow); hier wird er beim Umschalten
nur an alle Knoepfe weitergereicht.

Technik wie in ForeverUnitFrames (Core/Corners.lua) und DandersUI
(Round.lua), die beide auf diesem Client laufen: Masken und Texturen als
Neun-Teile-Grafik (SetTextureSliceMargins, gedehnt). Der Client zeichnet eine
Eckzelle so viele UI-Einheiten gross, wie der Rand in Texeln angibt -- daher
eine Datei je Radius (auch fuer den Schatten, damit er der Rundung folgt). Die
Grafiken in Media/Rund erzeugt Media/Rund/Grafiken_erzeugen.py; RADIUS_MAX,
KNOPF_RADIUS_MIN/-MAX, SCHATTEN und VERSATZ hier muessen zu den Werten dort
passen.

Cells eigener Code bleibt unveraendert. Dieses Modul haengt sich hinter
B.UpdateBackdrop, B.SetTexture und B.UpdateHighlightColor/-Size und legt nur
eigene Texturen, Masken und einen Schattenrahmen an:
  - Inhalt (Hintergrund, Balken, Schilde, Leuchten, Aggro- und
    Debuff-Hervorhebung): eine abgerundete Maske auf dem Innenkasten
  - Rahmen: ein Ring -- weisse Flaeche, aussen gerundet, innen mit einer
    Lochmaske ausgeschnitten; Cells eckiger Rahmen wird dafuer durchsichtig
  - Ziel- und Mouseover-Hervorhebung: derselbe Ring auf ihrem Rahmen
  - Schatten: eigener Rahmen eine Ebene unter dem Knopf, damit benachbarte
    Knoepfe ihn ueberdecken
  - Glanzkante: zwei Texturen auf dem Lebensbalken -- eine 1 Pixel helle
    Linie an der Oberkante und ein Schimmer, der zur Mitte hin auslaeuft
Solange alle Schalter aus sind, legt das Modul nichts an.
]]
local _, Cell = ...
---@class CellUnitButtonFuncs
local B = Cell.bFuncs
---@type PixelPerfectFuncs
local P = Cell.pixelPerfectFuncs
---@class CellIndicatorFuncs
local I = Cell.iFuncs

local ORDNER = "Interface\\AddOns\\Cell\\Media\\Rund\\"
local RADIUS_MAX = 16       -- groesster Radius mit eigener Datei (RundNN, LochNN)
local KNOPF_RADIUS_MIN = 2  -- einstellbarer Eckradius; je Wert gibt es
local KNOPF_RADIUS_MAX = 10 -- eine Datei SchattenRundNN.tga
local SCHATTEN = 7          -- Schattenbreite
local VERSATZ = 2           -- Schatten nach unten versetzt
local GEDEHNT = Enum.UITextureSliceMode.Stretched
local GLANZ_LINIE = 0.7     -- Deckkraft der hellen Linie bei Staerke 100 %
local GLANZ_SCHIMMER = 0.24 -- Deckkraft des Schimmers an der Oberkante bei 100 %
-- Bei 200 % ist die Linie voll deckend, der Schimmer doppelt so stark.

-- Balken und Flaechen des Knopfes, die die Innenmaske bekommen. Bei
-- StatusBars ist es deren Fuelltextur.
local INHALTE = {
    "healthBar", "healthBarLoss", "powerBar", "powerBarLoss",
    "incomingHeal", "shieldBar", "shieldBarR", "absorbsBar",
    "overShieldGlow", "overShieldGlowR", "overAbsorbGlow", "damageFlashTex",
}

-- Alle Knoepfe, die durch B.UpdateBackdrop bzw. die Hervorhebung gelaufen
-- sind (auch Vorschauknoepfe); fuer das Umschalten in den Einstellungen.
local knoepfe = setmetatable({}, {__mode = "k"})
local hervorhebungen = setmetatable({}, {__mode = "k"})

local function Radius(r)
    return math.max(0, math.min(RADIUS_MAX, r))
end

-- Einstellbarer Wert; fehlt er in einem aelteren Profil, gilt die Vorgabe aus
-- Defaults/Appearance_Defaults.lua.
local function Einstellung(key)
    local wert = CellDB["appearance"][key]
    if wert == nil then wert = Cell.defaults.appearance[key] end
    return wert
end

local function KnopfRadius()
    return math.max(KNOPF_RADIUS_MIN, math.min(KNOPF_RADIUS_MAX, Einstellung("cornerRadius")))
end

-- Form einer Maske: Datei art (Rund/Loch) mit Radius radius, Rand rand.
-- CLAMP setzt die Randtexel jenseits des Maskenrechtecks fort.
local function MaskeFormen(maske, art, radius, rand)
    maske:SetTexture(("%s%s%02d.tga"):format(ORDNER, art, radius), "CLAMP", "CLAMP")
    maske:SetTextureSliceMargins(rand, rand, rand, rand)
    maske:SetTextureSliceMode(GEDEHNT)
end

-- Haengt maske an textur (an) oder nimmt sie wieder ab; nie doppelt.
local function Maskieren(textur, maske, an)
    if not textur then return end
    if an and textur._rundMaske ~= maske then
        textur:AddMaskTexture(maske)
        textur._rundMaske = maske
    elseif not an and textur._rundMaske == maske then
        textur:RemoveMaskTexture(maske)
        textur._rundMaske = nil
    end
end

local function InhalteMaskieren(b, maske, an)
    for _, name in ipairs(INHALTE) do
        local w = b.widgets[name]
        if w and w.GetStatusBarTexture then w = w:GetStatusBarTexture() end
        Maskieren(w, maske, an)
    end
    Maskieren(b.Center, maske, an)

    local indikatoren = b.indicators or {}
    local dispels = indikatoren.dispels
    if dispels and dispels.highlight then
        Maskieren(dispels.highlight, maske, an)
    end
    local aggro = indikatoren.aggroBorder
    if aggro then
        for _, region in ipairs({aggro:GetRegions()}) do
            Maskieren(region, maske, an)
        end
    end
end

-- Ring am Rand von owner: weisse Flaeche, aussen gerundet, innen per
-- Lochmaske ausgeschnitten.
local function NeuerRing(owner)
    local ring = owner:CreateTexture(nil, "BORDER", nil, 1)
    ring:SetTexture(Cell.vars.whiteTexture)
    ring:SetAllPoints(owner)
    ring.aussen = owner:CreateMaskTexture()
    ring.aussen:SetAllPoints(owner)
    ring.loch = owner:CreateMaskTexture()
    ring:AddMaskTexture(ring.aussen)
    ring:AddMaskTexture(ring.loch)
    return ring
end

-- Aussenradius radius, Dicke dicke (UI-Einheiten). Das Loch hat den Radius
-- radius - dicke; seine Maske liegt eine UI-Einheit groesser als das Loch,
-- denn LochNN.tga hat einen deckenden Rand von einem Texel.
local function RingFormen(ring, owner, dicke, radius, r, g, b, a)
    local innen = Radius(math.floor(radius - dicke + 0.5))
    MaskeFormen(ring.aussen, "Rund", radius, radius)
    MaskeFormen(ring.loch, "Loch", innen, innen + 1)
    local d = dicke - 1
    ring.loch:ClearAllPoints()
    ring.loch:SetPoint("TOPLEFT", owner, "TOPLEFT", d, -d)
    ring.loch:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", -d, d)
    ring:SetVertexColor(r, g, b, a)
    ring:Show()
end

-- Eigene Teile eines Knopfes, beim ersten Bedarf angelegt.
local function Teile(b)
    if b._rundung then return b._rundung end
    local t = {}
    t.innen = b:CreateMaskTexture()
    t.ring = NeuerRing(b)
    t.schatten = CreateFrame("Frame", nil, b)
    t.schatten:SetPoint("TOPLEFT", b, "TOPLEFT", -SCHATTEN, SCHATTEN - VERSATZ)
    t.schatten:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", SCHATTEN, -(SCHATTEN + VERSATZ))
    t.schattenTextur = t.schatten:CreateTexture(nil, "BACKGROUND")
    t.schattenTextur:SetAllPoints()
    -- zweite Lage fuer Staerken ueber 100 %: dieselbe Datei noch einmal
    -- darueber; bis 100 % bleibt der Schatten damit genau wie bisher
    t.schattenTextur2 = t.schatten:CreateTexture(nil, "BACKGROUND", nil, 1)
    t.schattenTextur2:SetAllPoints()

    local leben = b.widgets.healthBar
    t.glanzLinie = leben:CreateTexture(nil, "OVERLAY")
    t.glanzLinie:SetTexture(Cell.vars.whiteTexture)
    t.glanzLinie:SetPoint("TOPLEFT", leben, "TOPLEFT")
    t.glanzLinie:SetPoint("TOPRIGHT", leben, "TOPRIGHT")
    t.glanzSchimmer = leben:CreateTexture(nil, "OVERLAY")
    t.glanzSchimmer:SetTexture(Cell.vars.whiteTexture)
    t.glanzSchimmer:SetPoint("TOPLEFT", leben, "TOPLEFT")
    t.glanzSchimmer:SetPoint("BOTTOMRIGHT", leben, "RIGHT")
    b._rundung = t
    return t
end

-- Knopf: Innenmaske, Rahmenring, Schatten, Glanzkante. Laeuft hinter B.UpdateBackdrop
-- (dort setzt Cell den Rahmen samt Farbe neu) und hinter B.SetTexture.
local function Knopf(b)
    knoepfe[b] = true
    local rund = CellDB["appearance"]["roundedCorners"]
    local schatten = CellDB["appearance"]["frameShadow"]
    local glanz = CellDB["appearance"]["glossEdge"]
    if not (rund or schatten or glanz or b._rundung) then return end
    local t = Teile(b)

    local radius = KnopfRadius()
    local rand = CELL_BORDER_SIZE == 0 and 0 or P.Scale(CELL_BORDER_SIZE)
    local innen = Radius(math.floor(radius - rand + 0.5))
    local maskeAn = rund and innen > 0
    t.innen:ClearAllPoints()
    t.innen:SetPoint("TOPLEFT", b, "TOPLEFT", rand, -rand)
    t.innen:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -rand, rand)
    if maskeAn then MaskeFormen(t.innen, "Rund", innen, innen) end
    t.innen:SetShown(maskeAn)
    InhalteMaskieren(b, t.innen, maskeAn)

    if rund and rand > 0 then
        RingFormen(t.ring, b, rand, radius, unpack(CELL_BORDER_COLOR))
        b:SetBackdropBorderColor(0, 0, 0, 0)
    else
        t.ring:Hide()
    end

    if schatten then
        -- Neun-Teile-Rand der Schattendatei: SCHATTEN + VERSATZ + ihr Eckradius
        local datei = rund and ("SchattenRund%02d.tga"):format(radius) or "SchattenEckig.tga"
        local m = SCHATTEN + VERSATZ + (rund and radius or 0)
        local s = Einstellung("shadowStrength") / 100
        for lage, alpha in ipairs({math.min(1, s), s - 1}) do
            local tex = lage == 1 and t.schattenTextur or t.schattenTextur2
            tex:SetTexture(ORDNER .. datei)
            tex:SetTextureSliceMargins(m, m, m, m)
            tex:SetTextureSliceMode(GEDEHNT)
            tex:SetAlpha(math.max(0, alpha))
            tex:SetShown(alpha > 0)
        end
        t.schatten:SetFrameLevel(math.max(0, b:GetFrameLevel() - 1))
        t.schatten:Show()
    else
        t.schatten:Hide()
    end

    local staerke = Einstellung("glossStrength") / 100
    t.glanzLinie:SetHeight(P.Scale(1))
    t.glanzLinie:SetVertexColor(1, 1, 1, math.min(1, GLANZ_LINIE * staerke))
    t.glanzSchimmer:SetGradient("VERTICAL", CreateColor(1, 1, 1, 0), CreateColor(1, 1, 1, GLANZ_SCHIMMER * staerke))
    t.glanzLinie:SetShown(glanz)
    t.glanzSchimmer:SetShown(glanz)
    Maskieren(t.glanzLinie, t.innen, maskeAn)
    Maskieren(t.glanzSchimmer, t.innen, maskeAn)
end

-- Ziel- und Mouseover-Hervorhebung: Ring statt eckigem Rahmen. Bei positiver
-- Groesse liegt sie aussen um den Knopf (Eckradius + Groesse, Loch passt auf
-- den Knopf), bei negativer innen am Rand (Eckradius des Knopfes).
local function Hervorhebung(b)
    hervorhebungen[b] = true
    local groesse = CellDB["appearance"]["highlightSize"]
    local an = CellDB["appearance"]["roundedCorners"] and groesse ~= 0
    local radius = Radius(groesse > 0 and KnopfRadius() + groesse or KnopfRadius())
    local dicke = P.Scale(math.abs(groesse))

    for rahmen, farbe in pairs({
        [b.widgets.targetHighlight] = CellDB["appearance"]["targetColor"],
        [b.widgets.mouseoverHighlight] = CellDB["appearance"]["mouseoverColor"],
    }) do
        if an then
            rahmen._rundRing = rahmen._rundRing or NeuerRing(rahmen)
            RingFormen(rahmen._rundRing, rahmen, dicke, radius, unpack(farbe))
            rahmen:SetBackdropBorderColor(0, 0, 0, 0)
        elseif rahmen._rundRing then
            rahmen._rundRing:Hide()
        end
    end
end

hooksecurefunc(B, "UpdateBackdrop", Knopf)
hooksecurefunc(B, "SetTexture", Knopf)
hooksecurefunc(B, "UpdateHighlightSize", Hervorhebung)
hooksecurefunc(B, "UpdateHighlightColor", Hervorhebung)

-------------------------------------------------
-- Rahmen-Indikatoren
-------------------------------------------------
-- Cells Auren-Rahmen (I.CreateAura_Border) ist schon ein Ring: zwei
-- Flaechen uebereinander -- die farbige und eine schwarze darunter, die um
-- CELL_BORDER_SIZE breiter ist --, deren Mitte je eine Maske ausschneidet.
-- Eckig ist daran nur die Maske (Cell.vars.emptyTexture mit CLAMPTOWHITE).
-- Fuer runde Ecken bekommt jede Flaeche stattdessen zwei eigene Masken:
-- Rund schneidet die Aussenecken ab, Loch das Innere. Die eigenen
-- Lochmasken haengen an Cells Masken, folgen also Border_SetThickness von
-- selbst; nur der Radius braucht die Dicke, darum wird sie gemerkt.
-- Das gilt fuer jeden Rahmen-Indikator, auch den Typ spellReady.
local rahmen = setmetatable({}, {__mode = "k"})

-- Die beiden Flaechen eines Rahmens. Die schwarze merkt sich
-- CreateAura_Border nicht, darum ueber die Regionen: Masken haben kein
-- AddMaskTexture, Flaechen schon.
local function Flaechen(border)
    if not border._rundFlaechen then
        local t = {}
        for _, region in ipairs({border:GetRegions()}) do
            if region ~= border.mask and region ~= border.mask2 and region.AddMaskTexture then
                t[#t+1] = region
            end
        end
        border._rundFlaechen = t
    end
    return border._rundFlaechen
end

-- Eigene Masken, beim ersten Bedarf angelegt. Die Lochmasken liegen eine
-- UI-Einheit groesser als Cells Masken, denn LochNN.tga hat einen deckenden
-- Rand von einem Texel.
local function RahmenTeile(border)
    if border._rundTeile then return border._rundTeile end
    local t = {}
    t.aussen = border:CreateMaskTexture()
    t.aussen:SetAllPoints(border)
    t.loch = border:CreateMaskTexture()
    t.loch2 = border:CreateMaskTexture()
    for eigen, cell in pairs({[t.loch] = border.mask, [t.loch2] = border.mask2}) do
        P.Point(eigen, "TOPLEFT", cell, "TOPLEFT", -1, 1)
        P.Point(eigen, "BOTTOMRIGHT", cell, "BOTTOMRIGHT", 1, -1)
    end
    border._rundTeile = t
    return t
end

-- Wie Maskieren, aber mehrere Masken je Flaeche: je Schluessel ein Merker.
-- Cells eigene Maske haengt beim Anlegen schon dran und steht unter "cell",
-- damit sie fuer runde Ecken wieder abgenommen werden kann.
local function Maske(tex, schluessel, maske, an)
    local ist = tex._rundMasken[schluessel]
    if an and ist ~= maske then
        if ist then tex:RemoveMaskTexture(ist) end
        tex:AddMaskTexture(maske)
        tex._rundMasken[schluessel] = maske
    elseif not an and ist then
        tex:RemoveMaskTexture(ist)
        tex._rundMasken[schluessel] = nil
    end
end

local function RahmenFormen(border)
    local dicke = border._rundDicke
    local rund = CellDB["appearance"]["roundedCorners"] and dicke and dicke > 0
    -- Solange der Schalter aus ist und noch nichts gerundet wurde, bleibt
    -- der Rahmen genau wie bisher; es wird nichts angelegt.
    if not (rund or border._rundTeile) then return end
    local t = RahmenTeile(border)

    local rand = CELL_BORDER_SIZE == 0 and 0 or P.Scale(CELL_BORDER_SIZE)
    -- Der Rahmen sitzt CELL_BORDER_SIZE innerhalb des Knopfes, seine
    -- Aussenkante ist also um diesen Betrag weniger gerundet.
    local aussen = Radius(math.floor(KnopfRadius() - rand + 0.5))
    if rund then
        local innen = Radius(math.floor(aussen - P.Scale(dicke) + 0.5))
        local innen2 = Radius(math.floor(innen - rand + 0.5))
        MaskeFormen(t.aussen, "Rund", aussen, aussen)
        MaskeFormen(t.loch, "Loch", innen, innen + 1)
        MaskeFormen(t.loch2, "Loch", innen2, innen2 + 1)
    end
    for _, tex in ipairs(Flaechen(border)) do
        local farbig = tex == border.tex
        local cell = farbig and border.mask or border.mask2
        tex._rundMasken = tex._rundMasken or {cell = cell}
        Maske(tex, "aussen", t.aussen, rund)
        Maske(tex, "loch", farbig and t.loch or t.loch2, rund)
        Maske(tex, "cell", cell, not rund)
    end
end

-- Border_SetThickness ist eine lokale Funktion in Indicators/Base.lua,
-- liegt aber als Feld am Rahmen.
local function DickeGesetzt(border, dicke)
    border._rundDicke = dicke
    RahmenFormen(border)
end

-- Jeder neue Rahmen-Indikator wird eingetragen; hooksecurefunc gibt den
-- erzeugten Rahmen nicht heraus, darum die Funktion umwickeln.
local RahmenErzeugen = I.CreateAura_Border
I.CreateAura_Border = function(...)
    local border = RahmenErzeugen(...)
    rahmen[border] = true
    hooksecurefunc(border, "SetThickness", DickeGesetzt)
    return border
end

-- Schalter in den Einstellungen und "Alles zuruecksetzen": Cells eigene
-- Funktionen setzen Rahmen und Farben zurueck, die Hooks oben runden danach.
-- Rahmenfarbe und -staerke aus den Einstellungen (Aussehen > Effekte,
-- appearance.borderColor / borderSize). Ohne Eintrag gilt, was die
-- Code-Schnipsel in CELL_BORDER_COLOR / CELL_BORDER_SIZE gesetzt haben.
-- Core.lua ruft das direkt nach F.RunSnippets auf, also bevor Cell die
-- Knoepfe auslegt. Die Schnipsel-Farbe wird gemerkt, damit "Alles
-- zuruecksetzen" ohne Neuladen dorthin zurueckkehrt.
local schnipselFarbe = {0, 0, 0, 1}

-- Die Farbe, die gelten soll: aus den Einstellungen, sonst die der Schnipsel.
function Cell.RahmenFarbe()
    local farbe = CellDB["appearance"]["borderColor"]
    return type(farbe) == "table" and farbe or schnipselFarbe
end

-------------------------------------------------
-- Forever: Layout-Vorschau (Modules/Layouts/Layouts.lua)
-------------------------------------------------
-- Die Vorschau zeigt nur farbige Kaesten: block = schwarze Flaeche,
-- block.tex = farbige Innenflaeche. Sie bekommen dieselben Effekte wie die
-- Knoepfe -- runde Ecken, Schatten, Glanzkante --, vereinfacht ohne
-- Rahmenring. Eigene Texturen folgen dem Ein- und Ausblenden des Kastens.
local vorschau = setmetatable({}, {__mode = "k"})

local function VorschauFormen(block)
    local v = block._rundung
    local sichtbar = block:IsShown()
    local rund = CellDB["appearance"]["roundedCorners"]
    local radius = KnopfRadius()
    if rund then MaskeFormen(v.maske, "Rund", radius, radius) end
    for _, tex in ipairs({block, block.tex, v.linie, v.schimmer}) do
        Maskieren(tex, v.maske, rund)
    end

    if CellDB["appearance"]["frameShadow"] and sichtbar then
        local datei = rund and ("SchattenRund%02d.tga"):format(radius) or "SchattenEckig.tga"
        local m = SCHATTEN + VERSATZ + (rund and radius or 0)
        v.schatten:SetTexture(ORDNER .. datei)
        v.schatten:SetTextureSliceMargins(m, m, m, m)
        v.schatten:SetTextureSliceMode(GEDEHNT)
        v.schatten:SetAlpha(math.min(1, Einstellung("shadowStrength") / 100))
        v.schatten:Show()
    else
        v.schatten:Hide()
    end

    local glanz = CellDB["appearance"]["glossEdge"] and sichtbar
    local staerke = Einstellung("glossStrength") / 100
    v.linie:SetHeight(P.Scale(1))
    v.linie:SetVertexColor(1, 1, 1, math.min(1, GLANZ_LINIE * staerke))
    v.schimmer:SetGradient("VERTICAL", CreateColor(1, 1, 1, 0), CreateColor(1, 1, 1, GLANZ_SCHIMMER * staerke))
    v.linie:SetShown(glanz)
    v.schimmer:SetShown(glanz)
end

function Cell.RundungVorschau(block)
    if not block._rundung then
        local f = block:GetParent()
        local v = {}
        v.maske = f:CreateMaskTexture()
        v.maske:SetAllPoints(block)
        v.schatten = f:CreateTexture(nil, "BACKGROUND", nil, -8)
        v.schatten:SetPoint("TOPLEFT", block, "TOPLEFT", -SCHATTEN, SCHATTEN - VERSATZ)
        v.schatten:SetPoint("BOTTOMRIGHT", block, "BOTTOMRIGHT", SCHATTEN, -(SCHATTEN + VERSATZ))
        v.schimmer = f:CreateTexture(nil, "ARTWORK", nil, 1)
        v.schimmer:SetTexture(Cell.vars.whiteTexture)
        v.schimmer:SetPoint("TOPLEFT", block.tex)
        v.schimmer:SetPoint("BOTTOMRIGHT", block.tex, "RIGHT")
        v.linie = f:CreateTexture(nil, "ARTWORK", nil, 2)
        v.linie:SetTexture(Cell.vars.whiteTexture)
        v.linie:SetPoint("TOPLEFT", block.tex)
        v.linie:SetPoint("TOPRIGHT", block.tex)
        block._rundung = v
        hooksecurefunc(block, "Show", VorschauFormen)
        hooksecurefunc(block, "Hide", VorschauFormen)
    end
    vorschau[block] = true
    VorschauFormen(block)
end

function Cell.RahmenUebernehmen()
    schnipselFarbe = {unpack(CELL_BORDER_COLOR)}
    CELL_BORDER_COLOR = {unpack(Cell.RahmenFarbe())}
    local staerke = CellDB["appearance"]["borderSize"]
    if type(staerke) == "number" then CELL_BORDER_SIZE = staerke end
end

Cell.RegisterCallback("UpdateAppearance", "Rundung_UpdateAppearance", function(which)
    if which ~= "rundung" and which ~= "reset" then return end
    if which == "reset" then CELL_BORDER_COLOR = {unpack(Cell.RahmenFarbe())} end
    for b in pairs(knoepfe) do
        B.UpdateBackdrop(b)
        -- Trennlinie zwischen Lebens- und Ressourcenbalken in Rahmenfarbe
        local luecke = b.widgets and b.widgets.gapTexture
        if luecke then luecke:SetColorTexture(unpack(CELL_BORDER_COLOR)) end
        local name = b.indicators and b.indicators.nameText
        if name and name.UpdateShadow then name:UpdateShadow() end
    end
    for b in pairs(hervorhebungen) do
        B.UpdateHighlightColor(b)
    end
    for block in pairs(vorschau) do
        VorschauFormen(block)
    end
    for b in pairs(rahmen) do
        RahmenFormen(b)
    end
end)
