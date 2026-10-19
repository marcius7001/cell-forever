local _, Cell = ...
local L = Cell.L
local B = Cell.bFuncs
local A = Cell.animations
local P = Cell.pixelPerfectFuncs

--[[
Zielrahmen (Forever)

Ein einzelner Unit-Knopf auf "target", gebaut wie die uebrigen Rahmen aus
CellUnitButtonTemplate -- damit greifen alle Indikatoren, Aussehens- und
Layouteinstellungen von Cell unveraendert auch hier.

Sichtbarkeit uebernimmt RegisterUnitWatch: ein Lua-Show/Hide auf einem
geschuetzten Knopf waere im Kampf verboten. Dieselbe Loesung nutzen der
NPC-Rahmen (RegisterAttributeDriver auf boss1..5) und ForeverUnitFrames auf
diesem Client.

Der Rahmen haengt am Hauptrahmen (CellMainFrame) -- das ist die Ecke, aus der
die Gruppenknoepfe wachsen. Verschiebt man die Gruppe, wandert der Zielrahmen
mit; eine eigene freie Position gibt es nicht. Einstellbar sind die Seite
(unten, oben, links, rechts) und ein Versatz.

Die Pille zum Ziehen haengt an CellParent und nicht am Hauptrahmen: dieser
stammt aus SecureFrameTemplate, der Schutz vererbt sich an Kinder, und
StartMoving darauf lehnt der Client ab (siehe MainFrame.lua). Beim Loslassen
wird aus ihrer Lage der Versatz zur Gruppe errechnet und gespeichert.

Groesse, Seite und Versatz stehen im Layout unter ["target"], damit jedes
Layout seinen eigenen Zielrahmen hat -- wie bei Gruppe, Haustier, NPC und
Spotlight.
]]

-------------------------------------------------
-- Rahmen und Anker
-------------------------------------------------
local targetFrame = CreateFrame("Frame", "CellTargetFrame", Cell.frames.mainFrame, "SecureFrameTemplate")
Cell.frames.targetFrame = targetFrame

local anchorFrame = CreateFrame("Frame", "CellTargetFrameAnchor", CellParent)
Cell.frames.targetFrameAnchor = anchorFrame
PixelUtil.SetPoint(anchorFrame, "TOPLEFT", CellParent, "CENTER", 1, -1)
P.Size(anchorFrame, 24, 12)
anchorFrame:SetMovable(true)
anchorFrame:SetClampedToScreen(true)

local hoverFrame = CreateFrame("Frame", nil, anchorFrame, "BackdropTemplate")
hoverFrame:SetPoint("TOP", anchorFrame, 0, 1)
hoverFrame:SetPoint("BOTTOM", anchorFrame, 0, -1)
hoverFrame:SetPoint("LEFT", anchorFrame, -1, 0)
hoverFrame:SetPoint("RIGHT", anchorFrame, 1, 0)

A.ApplyFadeInOutToMenu(anchorFrame, hoverFrame)

-------------------------------------------------
-- Verschiebeknopf (Pille wie am Hauptrahmen)
-------------------------------------------------
local mover = Cell.CreateButton(anchorFrame, "", "accent", {24, 12}, false, true)
mover:SetAllPoints(anchorFrame)
if Cell.MenuePille then
    Cell.MenuePille(mover, "Ziel.tga", 0.95, 0.72, 0.32)
end

local UpdatePosition, Grundversatz

-- Aus der Lage nach dem Ziehen den Versatz zur Gruppe errechnen. Beide Rahmen
-- haengen unter CellParent, haben also dieselbe Skalierung; GetLeft/GetTop
-- liefern UI-Einheiten, der Versatz im Layout steht in Bildpunkten.
local function VersatzSichern()
    local t = Cell.vars.currentLayoutTable and Cell.vars.currentLayoutTable["target"]
    if not t then return end
    local haupt = Cell.frames.mainFrame
    if not (targetFrame:GetLeft() and haupt:GetLeft()) then return end

    local skala = CellParent:GetEffectiveScale()
    local dx = (targetFrame:GetLeft() - haupt:GetLeft()) * skala
    local dy = (targetFrame:GetTop() - haupt:GetTop()) * skala
    local gx, gy = Grundversatz(t)
    t["offset"][1] = math.floor(dx - gx + 0.5)
    t["offset"][2] = math.floor(dy - gy + 0.5)
end

mover:RegisterForDrag("LeftButton")
mover:SetScript("OnDragStart", function()
    if InCombatLockdown() then return end
    -- Waehrend des Ziehens haengt der Rahmen an der Pille, danach wieder an
    -- der Gruppe.
    P.ClearPoints(targetFrame)
    targetFrame:SetPoint("TOPLEFT", anchorFrame, "BOTTOMLEFT", 0, -P.Scale(1))

    -- StartMoving ist eine geschuetzte Methode; wird sie abgelehnt, klebt die
    -- Pille ohne Lua-Fehler fest. Deshalb pcall und Rueckfall auf den Cursor.
    local ok = pcall(anchorFrame.StartMoving, anchorFrame)
    pcall(anchorFrame.SetUserPlaced, anchorFrame, false)
    if not ok then
        local scale = anchorFrame:GetEffectiveScale()
        local x, y = GetCursorPosition()
        local ax, ay = anchorFrame:GetLeft() * scale, anchorFrame:GetTop() * scale
        anchorFrame:SetScript("OnUpdate", function()
            local cx, cy = GetCursorPosition()
            P.ClearPoints(anchorFrame)
            anchorFrame:SetPoint("TOPLEFT", CellParent, "BOTTOMLEFT",
                (ax + cx - x) / scale, (ay + cy - y) / scale)
        end)
    end
end)
mover:SetScript("OnDragStop", function()
    if InCombatLockdown() then return end
    anchorFrame:SetScript("OnUpdate", nil)
    pcall(anchorFrame.StopMovingOrSizing, anchorFrame)
    VersatzSichern()
    UpdatePosition()
    Cell.Fire("UpdateLayout", Cell.vars.currentLayout, "target-offset")
end)

mover:HookScript("OnEnter", function()
    hoverFrame:GetScript("OnEnter")(hoverFrame)
    CellTooltip:SetOwner(mover, "ANCHOR_NONE")
    CellTooltip:SetPoint("BOTTOMLEFT", mover, "TOPLEFT", 0, 3)
    CellTooltip:AddLine(L["Target Frame"])
    CellTooltip:AddDoubleLine("|cffffb5c5"..L["Left-Drag"]..":", "|cffffffff"..L["move"].." ("..L["not in combat"]..")")
    CellTooltip:Show()
end)
mover:HookScript("OnLeave", function()
    hoverFrame:GetScript("OnLeave")(hoverFrame)
    CellTooltip:Hide()
end)

-------------------------------------------------
-- Unit-Knopf
-------------------------------------------------
local button = CreateFrame("Button", "CellTargetFrameUnitButton", targetFrame, "CellUnitButtonTemplate")
Cell.unitButtons.target = button
button:SetAllPoints(targetFrame)
-- wie beim Spotlight: das Ziel ist oft ein Gruppenmitglied, dessen Zuordnung
-- guid/name -> unit darf dieser Knopf nicht ueberschreiben
button.isSpotlight = true
button:SetAttribute("unit", "target")
-- laesst UnitButton bei PLAYER_TARGET_CHANGED alles neu aufbauen
button:SetAttribute("updateOnTargetChanged", true)

-------------------------------------------------
-- Position: fest am Gruppenrahmen
-------------------------------------------------
local LUECKE = 4 -- Grundabstand zur Gruppe

-- Versatz der linken oberen Ecke des Zielrahmens zur linken oberen Ecke des
-- Hauptrahmens, in Bildpunkten und ohne den eingestellten Versatz.
Grundversatz = function(t)
    local mw, mh = unpack(Cell.vars.currentLayoutTable["main"]["size"])
    local w, h = targetFrame.width or 0, targetFrame.height or 0
    local seite = t["attachTo"]
    if seite == "TOP" then
        return 0, h + LUECKE
    elseif seite == "LEFT" then
        return -(w + LUECKE), 0
    elseif seite == "RIGHT" then
        return mw + LUECKE, 0
    end
    return 0, -(mh + LUECKE) -- BOTTOM
end

UpdatePosition = function()
    local t = Cell.vars.currentLayoutTable and Cell.vars.currentLayoutTable["target"]
    if not t then return end

    local gx, gy = Grundversatz(t)
    P.ClearPoints(targetFrame)
    P.Point(targetFrame, "TOPLEFT", Cell.frames.mainFrame, "TOPLEFT",
        gx + (t["offset"][1] or 0), gy + (t["offset"][2] or 0))

    -- Die Pille sitzt ueber dem Rahmen und wird nur zum Ziehen gebraucht.
    P.ClearPoints(anchorFrame)
    P.Point(anchorFrame, "BOTTOMLEFT", targetFrame, "TOPLEFT", 0, 1)
end

-------------------------------------------------
-- Menue (Sperren, Verblassen)
-------------------------------------------------
local function UpdateMenu(which)
    if not which or which == "lock" then
        if CellDB["general"]["locked"] then
            mover:RegisterForDrag()
        else
            mover:RegisterForDrag("LeftButton")
        end
    end

    if not which or which == "fadeOut" then
        if CellDB["general"]["fadeOut"] then
            anchorFrame.fadeOut:Play()
        else
            anchorFrame.fadeIn:Play()
        end
    end
end
Cell.RegisterCallback("UpdateMenu", "TargetFrame_UpdateMenu", UpdateMenu)

-------------------------------------------------
-- Layout
-------------------------------------------------
local function UpdateLayout(layout, which)
    if Cell.vars.isHidden then
        UnregisterUnitWatch(button)
        button:Hide()
        targetFrame:Hide()
        anchorFrame:Hide()
        return
    end

    layout = Cell.vars.currentLayoutTable
    if not layout or not layout["target"] then return end

    if not which or strfind(which, "size$") then
        local width, height
        if layout["target"]["sameSizeAsMain"] then
            width, height = unpack(layout["main"]["size"])
        else
            width, height = unpack(layout["target"]["size"])
        end
        P.Size(targetFrame, width, height)
    end

    -- NOTE: SetOrientation vor SetPowerSize
    if not which or which == "barOrientation" then
        B.SetOrientation(button, layout["barOrientation"][1], layout["barOrientation"][2])
    end

    if not which or strfind(which, "power$") or which == "barOrientation" or which == "powerFilter" then
        if layout["target"]["sameSizeAsMain"] then
            B.SetPowerSize(button, layout["main"]["powerSize"])
        else
            B.SetPowerSize(button, layout["target"]["powerSize"])
        end
    end

    if not which or which == "target" then
        if layout["target"]["enabled"] then
            targetFrame:Show()
            anchorFrame:Show()
            RegisterUnitWatch(button)
        else
            UnregisterUnitWatch(button)
            button:Hide()
            targetFrame:Hide()
            anchorFrame:Hide()
        end
    end

    UpdatePosition()
end
Cell.RegisterCallback("UpdateLayout", "TargetFrame_UpdateLayout", UpdateLayout)

-------------------------------------------------
-- Bildpunktgenaue Groessen
-------------------------------------------------
local function UpdatePixelPerfect()
    P.Resize(anchorFrame)
    P.Resize(targetFrame)
    mover:UpdatePixelPerfect()
    UpdatePosition()
end
Cell.RegisterCallback("UpdatePixelPerfect", "TargetFrame_UpdatePixelPerfect", UpdatePixelPerfect)
