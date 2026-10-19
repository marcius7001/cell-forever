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

Der Anker haengt bewusst an CellParent und nicht am Hauptrahmen: dieser
stammt aus SecureFrameTemplate, der Schutz vererbt sich an Kinder, und
StartMoving darauf lehnt der Client ab (siehe MainFrame.lua).

Groesse und Position stehen im Layout unter ["target"], damit jedes Layout
seinen eigenen Zielrahmen hat -- wie bei Gruppe, Haustier, NPC und Spotlight.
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

local function SavePosition()
    if Cell.vars.currentLayoutTable and Cell.vars.currentLayoutTable["target"] then
        P.SavePosition(anchorFrame, Cell.vars.currentLayoutTable["target"]["position"])
    end
end

mover:RegisterForDrag("LeftButton")
mover:SetScript("OnDragStart", function()
    if InCombatLockdown() then return end
    -- StartMoving ist eine geschuetzte Methode; wird sie abgelehnt, klebt der
    -- Anker ohne Lua-Fehler fest. Deshalb pcall und Rueckfall auf den Cursor.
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
    SavePosition()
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
-- Position
-------------------------------------------------
local function UpdatePosition()
    P.ClearPoints(targetFrame)
    targetFrame:SetPoint("TOPLEFT", anchorFrame, "BOTTOMLEFT", 0, -P.Scale(1))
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

    if not P.LoadPosition(anchorFrame, layout["target"]["position"]) then
        P.ClearPoints(anchorFrame)
        anchorFrame:SetPoint("TOPLEFT", CellParent, "CENTER", 1, -100)
    end
    UpdatePosition()
end
Cell.RegisterCallback("UpdateLayout", "TargetFrame_UpdateLayout", UpdateLayout)

-------------------------------------------------
-- Bildpunktgenaue Groessen
-------------------------------------------------
local function UpdatePixelPerfect()
    P.Resize(anchorFrame)
    mover:UpdatePixelPerfect()
    UpdatePosition()
    if Cell.vars.currentLayoutTable and Cell.vars.currentLayoutTable["target"] then
        P.LoadPosition(anchorFrame, Cell.vars.currentLayoutTable["target"]["position"])
    end
end
Cell.RegisterCallback("UpdatePixelPerfect", "TargetFrame_UpdatePixelPerfect", UpdatePixelPerfect)
