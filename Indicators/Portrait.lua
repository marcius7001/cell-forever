--[[
Portraet: das Bild der Einheit im Rahmen -- der Kopf, den Blizzards
Standardrahmen zeigt.

Eigener Indikator, kein Baustein eines einzelnen Rahmens: so laesst er
sich in jedem Satz getrennt einstellen (am Spielerrahmen an, in der
Gruppe aus) und nimmt Lage, Groesse und Ebene aus der ueblichen
Indikatoren-Oberflaeche.

Zwei Arten, wie im Zusatzmodul Cell_UnitFrames:
  * "unit"  -- das Bild der Einheit ueber SetPortraitTexture
  * "class" -- das runde Klassensymbol; gibt es die Klasse nicht lesbar
               (Geheimwerte 12.0), faellt es auf das Einheitenbild zurueck

Das Bild ist eine gewoehnliche Textur, kein 3D-Modell. Ein PlayerModel
waere ein eigener Rahmentyp mit eigenem Takt; die Textur reicht fuer
einen Kopf im Rahmen und kostet nichts.
]]
local _, Cell = ...
---@class CellIndicatorFuncs
local I = Cell.iFuncs
local F = Cell.funcs

local EINHEITENBILD = "Interface\\CharacterFrame\\TemporaryPortrait-Monster"
local KLASSENBILD = "Interface\\TargetingFrame\\UI-Classes-Circles"

-- Das Bild der Einheit. SetPortraitTexture ist nicht auf jedem Client
-- vorhanden und kann bei unbekannten Einheiten werfen -- darum erst die
-- Rueckfalltextur setzen, dann der Versuch.
local function EinheitenBild(tex, unit)
    tex:SetTexture(EINHEITENBILD)
    tex:SetTexCoord(0, 1, 0, 1)
    if SetPortraitTexture then
        pcall(SetPortraitTexture, tex, unit)
    end
end

-- Das runde Klassensymbol. states.class fuehrt der Knopf selbst mit und
-- setzt es nur, wenn die Marke lesbar war -- im Kampf kann sie geheim
-- sein. Ohne Marke gibt es kein Symbol.
local function KlassenBild(tex, knopf)
    local marke = knopf.states and knopf.states.class
    local ecken = marke and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[marke]
    if not ecken then return false end
    tex:SetTexture(KLASSENBILD)
    tex:SetTexCoord(unpack(ecken))
    return true
end

function I.CreatePortrait(parent)
    local bild = CreateFrame("Frame", parent:GetName() .. "Portrait",
        parent.widgets.indicatorFrame)
    parent.indicators.portrait = bild
    bild:Hide()

    local tex = bild:CreateTexture(nil, "ARTWORK")
    bild.tex = tex
    tex:SetAllPoints(bild)
    tex:SetTexture(EINHEITENBILD)

    bild.art = "unit"
    function bild:SetPortraitType(art)
        self.art = (art == "class") and "class" or "unit"
    end

    return bild
end

-- Zeigen, verstecken, auffrischen. Wie bei der Kopfleiste zaehlt nur, ob
-- der Indikator in der Liste DIESES Rahmens an ist -- enabledIndicators
-- ist die Vereinigung aller Saetze und taugt dafuer nicht.
function I.UpdatePortrait(knopf)
    local bild = knopf.indicators and knopf.indicators.portrait
    if not bild then return end

    if not (I.IndikatorAktiv and I.IndikatorAktiv(knopf, "portrait")) then
        bild:Hide()
        return
    end

    local unit = knopf.isPreview and "player"
        or (knopf.states and knopf.states.displayedUnit)
    if not unit or not UnitExists(unit) then
        bild:Hide()
        return
    end

    if bild.art == "class" then
        if not KlassenBild(bild.tex, knopf) then
            EinheitenBild(bild.tex, unit)
        end
    else
        EinheitenBild(bild.tex, unit)
    end

    bild:Show()
end
