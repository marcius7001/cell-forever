--[[
Kopfleiste: ein Hintergrundstreifen in voller Breite des Rahmens, auf dem
Name, Stufe und Art stehen koennen -- etwa eine schwarze Leiste oben am
Zielrahmen, in der alles beisammen steht.

Eigener Indikator, damit Farbe samt Deckkraft, Hoehe, Lage und Ebene in
jedem Satz getrennt einstellbar sind: am Zielrahmen an, in der Gruppe nach
Bedarf aus.

Die Breite folgt dem Knopf. Sie laesst sich nicht als zweiter Anker setzen:
Cells Auslegeschleife ruft P.ClearPoints und dann genau ein P.Point aus
["position"], ein Anker fuer die Breite waere danach weg. Darum SetWidth,
nachgezogen an OnSizeChanged des Knopfes.

Die Texte liegen darauf, wenn ihre Ebene hoeher ist als die der Leiste --
Vorgabe hier ist 1, Namenstext und "Stufe und Art" stehen bei 10.
]]
local _, Cell = ...
---@class CellIndicatorFuncs
local I = Cell.iFuncs

function I.CreateKopfleiste(parent)
    local leiste = CreateFrame("Frame", parent:GetName() .. "HeaderBar", parent.widgets.indicatorFrame)
    parent.indicators.headerBar = leiste
    leiste:Hide()

    local tex = leiste:CreateTexture(nil, "BACKGROUND")
    leiste.tex = tex
    tex:SetTexture(Cell.vars.whiteTexture)
    tex:SetAllPoints(leiste)
    tex:SetVertexColor(0, 0, 0, 0.8)

    -- Die allgemeine Schleife ruft SetColor zur Einstellung ["color"];
    -- der vierte Wert ist die Deckkraft (Farbwaehler "color-alpha").
    function leiste:SetColor(r, g, bl, a)
        tex:SetVertexColor(r, g, bl, a or 1)
    end

    function leiste:BreiteNachziehen()
        local breite = parent:GetWidth()
        if breite and breite > 0 then leiste:SetWidth(breite) end
    end

    parent:HookScript("OnSizeChanged", function() leiste:BreiteNachziehen() end)
    leiste:BreiteNachziehen()

    return leiste
end

-- Zeigen oder verstecken. Die Leiste hat keinen Inhalt und braucht keine
-- Einheit; es zaehlt nur, ob sie in der Liste DIESES Rahmens an ist --
-- enabledIndicators ist die Vereinigung beider Saetze und taugt dafuer
-- nicht.
function I.UpdateKopfleiste(knopf)
    local leiste = knopf.indicators and knopf.indicators.headerBar
    if not leiste then return end

    if knopf.isPreview then
        leiste:BreiteNachziehen()
        leiste:Show()
        return
    end

    if I.IndikatorAktiv and I.IndikatorAktiv(knopf, "headerBar") then
        leiste:BreiteNachziehen()
        leiste:Show()
    else
        leiste:Hide()
    end
end
