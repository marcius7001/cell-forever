local _, Cell = ...
local L = Cell.L
local F = Cell.funcs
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

local UpdatePosition, Grundversatz, MitgliederNachziehen
local positionOffen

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
B.ZielKnopfAnmelden(button)
button:SetAttribute("unit", "target")
-- laesst UnitButton bei PLAYER_TARGET_CHANGED alles neu aufbauen
button:SetAttribute("updateOnTargetChanged", true)

-------------------------------------------------
-- Position: fest am Gruppenrahmen
-------------------------------------------------
local LUECKE = 4 -- Grundabstand zur Gruppe

-- Versatz der linken oberen Ecke des Zielrahmens zur linken oberen Ecke des
-- Hauptrahmens, in Bildpunkten und ohne den eingestellten Versatz.
-- Die wirkliche Ausdehnung des Gruppenblocks in Bildpunkten. CellMainFrame ist
-- nur so gross wie ein einzelner Knopf -- die Knoepfe haengen daran und wachsen
-- darueber hinaus --, deshalb wird gemessen, was gerade steht. Klappt das nicht
-- (zu frueh, nichts sichtbar), bleibt es bei der Knopfgroesse.
local function BlockMasse()
    local haupt = Cell.frames.mainFrame
    local hl, ht = haupt:GetLeft(), haupt:GetTop()
    if not (hl and ht) then return nil end

    local skala = CellParent:GetEffectiveScale()
    local breite, hoehe = 0, 0
    F.IterateAllUnitButtons(function(b)
        -- Die Zielrahmen selbst gehoeren nicht zur Gruppe. Wurden sie
        -- mitgemessen, wanderte der grosse Rahmen: Hatte ein Mitglied ein
        -- Ziel, rueckte er um dessen Breite nach aussen und blieb dort
        -- stehen, wenn das Ziel wegfiel -- bis zum naechsten Anlass.
        if b == Cell.unitButtons.target or b.istMitgliedZiel then return end
        if not b:IsShown() then return end
        local l, o = b:GetLeft(), b:GetTop()
        if not (l and o) then return end
        breite = math.max(breite, (l + b:GetWidth() - hl) * skala)
        hoehe = math.max(hoehe, (ht - (o - b:GetHeight())) * skala)
    end, true)

    if breite <= 0 or hoehe <= 0 then return nil end
    return breite, hoehe
end

-- Zwischen Gruppe und grossem Rahmen stehen die Zielrahmen der Mitglieder,
-- sofern beide dieselbe Seite nehmen. Ihr Platz wird fest eingerechnet und
-- nicht gemessen: Gemessen haengt er daran, ob gerade jemand ein Ziel hat,
-- und der grosse Rahmen spraenge bei jedem Zielwechsel in der Gruppe hin und
-- her. Lieber steht die Luecke auch dann, wenn niemand ein Ziel hat.
local function MitgliederPlatz(t, seite)
    if not t["memberTargets"] then return 0 end
    if (t["memberSide"] or "RIGHT") ~= seite then return 0 end
    local w, h
    if t["sameSizeAsMain"] then
        w, h = unpack(Cell.vars.currentLayoutTable["main"]["size"])
    else
        w, h = unpack(t["size"])
    end
    if seite == "LEFT" or seite == "RIGHT" then return w + LUECKE end
    return h + LUECKE
end

-- Fuer die Diagnose: dieselbe Messung, die der Rahmen benutzt.
F.ZielBlockMasse = function() return BlockMasse() end

Grundversatz = function(t)
    local mw, mh = unpack(Cell.vars.currentLayoutTable["main"]["size"])
    local bw, bh = BlockMasse()
    mw, mh = bw or mw, bh or mh
    local w, h = targetFrame.width or 0, targetFrame.height or 0
    local seite = t["attachTo"]
    local platz = MitgliederPlatz(t, seite)
    if seite == "TOP" then
        return 0, h + LUECKE + platz
    elseif seite == "LEFT" then
        return -(w + LUECKE + platz), 0
    elseif seite == "RIGHT" then
        return mw + LUECKE + platz, 0
    end
    return 0, -(mh + LUECKE + platz) -- BOTTOM
end

-- Der Gruppenknopf des Spielers. Er wechselt mit der Sortierung, also wird
-- er bei jedem Stellen frisch gesucht statt gemerkt.
local function EigenerKnopf()
    local gefunden
    F.IterateAllUnitButtons(function(gk)
        if gefunden then return end
        if gk ~= Cell.unitButtons.target and not gk.istMitgliedZiel
           and gk:IsShown() and gk.states and gk.states.unit == "player" then
            gefunden = gk
        end
    end, true)
    return gefunden
end

-- Merkt sich, an welchem Knopf der grosse Rahmen zuletzt hing -- wechselt
-- der (Umsortieren), muss er neu gestellt werden.
local eigenerZuletzt
F.ZielAnkerKnopf = function() return eigenerZuletzt end

UpdatePosition = function()
    local t = Cell.vars.currentLayoutTable and Cell.vars.currentLayoutTable["target"]
    if not t then return end

    -- Der Zielrahmen traegt Unit-Knoepfe und gilt dem Spiel deshalb als
    -- geschuetzt: ClearAllPoints ist im Kampf verboten. GROUP_ROSTER_UPDATE
    -- feuert aber auch mitten im Kampf (jemand stirbt, jemand geht), und dann
    -- stand hier eine Meldung "AddOn 'Cell' hat versucht die geschuetzte
    -- Funktion CellTargetFrame:ClearAllPoints() aufzurufen". Also vormerken
    -- und nachholen, sobald der Kampf vorbei ist.
    if InCombatLockdown() then
        positionOffen = true
        return
    end
    positionOffen = nil

    local ox = t["offset"] and t["offset"][1] or 0
    local oy = t["offset"] and t["offset"][2] or 0

    -- "PLAYER": nicht an den Gruppenblock, sondern an den eigenen
    -- Gruppenknopf -- dann steht das eigene Ziel neben der eigenen Zeile und
    -- wandert mit, wenn die Sortierung sie verschiebt. Die Seite ist
    -- dieselbe wie bei den Zielrahmen der Mitglieder, damit alle in einer
    -- Flucht liegen.
    local eigener = t["attachTo"] == "PLAYER" and EigenerKnopf() or nil
    eigenerZuletzt = eigener
    if eigener then
        local seite = t["memberSide"] or "RIGHT"
        P.ClearPoints(targetFrame)
        if seite == "LEFT" then
            P.Point(targetFrame, "TOPRIGHT", eigener, "TOPLEFT", -LUECKE + ox, oy)
        elseif seite == "TOP" then
            P.Point(targetFrame, "BOTTOMLEFT", eigener, "TOPLEFT", ox, LUECKE + oy)
        elseif seite == "BOTTOM" then
            P.Point(targetFrame, "TOPLEFT", eigener, "BOTTOMLEFT", ox, -LUECKE + oy)
        else
            P.Point(targetFrame, "TOPLEFT", eigener, "TOPRIGHT", LUECKE + ox, oy)
        end
        P.ClearPoints(anchorFrame)
        P.Point(anchorFrame, "BOTTOMLEFT", targetFrame, "TOPLEFT", 0, 1)
        return
    end

    local gx, gy = Grundversatz(t)
    P.ClearPoints(targetFrame)
    P.Point(targetFrame, "TOPLEFT", Cell.frames.mainFrame, "TOPLEFT", gx + ox, gy + oy)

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

    -- erst die Mitglieder, dann messen: der grosse Rahmen soll ausserhalb
    -- von allem liegen, was zur Gruppe gehoert
    MitgliederNachziehen()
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

-------------------------------------------------
-- Ziele der Gruppenmitglieder
-------------------------------------------------
--[[
Derselbe Knopf noch einmal, nur neben jedem Gruppenmitglied und auf dessen
Ziel. Groesse, Aussehen und Indikatoren kommen aus denselben Einstellungen wie
der grosse Zielrahmen (istZielSatz) -- eigens einstellbar sind nur Ein/Aus,
Seite und Versatz.

Die Einheit steht schlicht im Attribut "unit" ("raid3target"), genau wie beim
grossen Zielrahmen. Daran haengen Anzeige, RegisterUnitWatch und der Klick
gemeinsam -- es gibt keine zweite Quelle, die etwas anderes behaupten koennte.
Der Weg ueber useparent-unit und unitsuffix waere im Kampf anpassungsfaehiger,
laesst aber offen, welche Angabe gewinnt; beides zugleich gesetzt hat Rahmen
das Mitglied statt dessen Ziel zeigen lassen. Wechselt ein Mitglied im Kampf
seine Einheit, wird die Zuordnung nach dem Kampf nachgezogen
(PLAYER_REGEN_ENABLED, GROUP_ROSTER_UPDATE).

Einheiten der Art "raid3target" bekommen keine eigenen Ereignisse. Deshalb ein
Takt: der Lebensbalken alle 0,25 s und nur fuer sichtbare Knoepfe, und ein
vollstaendiges Auffrischen genau dann, wenn das Mitglied sein Ziel wechselt
(UNIT_TARGET).
]]
local TAKT = 0.25
local mitglieder = {} -- [Gruppenknopf] = Zielknopf

-- Nur echte Mitglieder bekommen einen: keine Haustiere, Bosse, Arenaknoepfe.
--
-- Der Spieler ist der Sonderfall: sein Ziel ist die Einheit "target" -- genau
-- die, die auch der grosse Zielrahmen zeigt. Stuenden beide, saehe man sein
-- Ziel doppelt (allein in der Welt besonders auffaellig: drei Rahmen
-- nebeneinander). Er bekommt deshalb nur einen, wenn der grosse aus ist.
local function IstMitglied(unit, t)
    if type(unit) ~= "string" then return false end
    if unit == "player" then return not t["enabled"] end
    if strfind(unit, "^party%d$") or strfind(unit, "^raid%d+$") then return true end
    -- Begleiter nur auf Wunsch. "pet" ist der eigene, "partypetN" und
    -- "raidpetN" die der Mitglieder; das Ziel heisst bei allen Einheit
    -- .. "target" (bestaetigt: UnitToken, Suffix target gilt fuer jedes Token).
    if t["petTargets"] and (unit == "pet"
        or strfind(unit, "^partypet%d$") or strfind(unit, "^raidpet%d+$")) then
        return true
    end
    return false
end

-- Der Spieler selbst hat kein "playertarget" -- seine Einheit heisst "target".
local function ZielEinheit(unit)
    if unit == "player" then return "target" end
    return unit .. "target"
end

local function MitgliedEinrichten(gk, zk, t)
    local layout = Cell.vars.currentLayoutTable
    local w, h, ps
    if t["sameSizeAsMain"] then
        w, h = unpack(layout["main"]["size"])
        ps = layout["main"]["powerSize"]
    else
        w, h = unpack(t["size"])
        ps = t["powerSize"]
    end
    P.Size(zk, w, h)
    -- NOTE: SetOrientation vor SetPowerSize
    B.SetOrientation(zk, layout["barOrientation"][1], layout["barOrientation"][2])
    B.SetPowerSize(zk, ps)
    -- Nach einer Groessenaenderung muessen Rahmen, Rundung und Schatten neu
    -- berechnet werden -- Rundung.lua haengt hinter B.UpdateBackdrop.
    B.UpdateBackdrop(zk)
    B.UpdatePixelPerfect(zk, true)

    local seite = t["memberSide"] or "RIGHT"
    local vx = t["memberOffset"] and t["memberOffset"][1] or 0
    local vy = t["memberOffset"] and t["memberOffset"][2] or 0
    P.ClearPoints(zk)
    if seite == "LEFT" then
        P.Point(zk, "TOPRIGHT", gk, "TOPLEFT", -LUECKE + vx, vy)
    elseif seite == "TOP" then
        P.Point(zk, "BOTTOMLEFT", gk, "TOPLEFT", vx, LUECKE + vy)
    elseif seite == "BOTTOM" then
        P.Point(zk, "TOPLEFT", gk, "BOTTOMLEFT", vx, -LUECKE + vy)
    else
        P.Point(zk, "TOPLEFT", gk, "TOPRIGHT", LUECKE + vx, vy)
    end
end

-- Anlegen, ausrichten, ein- und ausblenden. Alles davon ist auf einem
-- geschuetzten Knopf im Kampf verboten, also nur ausserhalb; nach dem Kampf
-- wird es nachgeholt.
MitgliederNachziehen = function()
    if InCombatLockdown() then return end
    local layout = Cell.vars.currentLayoutTable
    local t = layout and layout["target"]
    if not t then return end

    -- Die beiden Schalter sind unabhaengig: "Zielrahmen aktivieren" gilt dem
    -- grossen, "Ziele der Mitglieder" den kleinen. Nur fuer den eigenen Knopf
    -- haengen sie zusammen (siehe IstMitglied) -- sonst stuende das eigene
    -- Ziel zweimal da.
    local an = t["memberTargets"] and not Cell.vars.isHidden
    local neue

    F.IterateAllUnitButtons(function(gk)
        local zk = mitglieder[gk]
        -- "soll" statt zwei getrennter Abfragen: so verschwindet ein Rahmen
        -- auch dann wieder, wenn der Knopf kein Mitglied mehr ist -- etwa der
        -- eigene, sobald der grosse Zielrahmen eingeschaltet wird.
        local soll = an and IstMitglied(gk.states and gk.states.unit, t)

        if not soll then
            if zk then
                UnregisterUnitWatch(zk)
                zk:Hide()
            end
            return
        end

        if not zk then
            zk = CreateFrame("Button", gk:GetName().."Target", gk, "CellUnitButtonTemplate")
            -- wie der grosse Zielrahmen: die Zuordnung guid/name -> unit der
            -- Gruppenknoepfe darf dieser Knopf nicht ueberschreiben
            zk.isSpotlight = true
            -- Kennzeichen fuer BlockMasse: dieser Knopf gehoert nicht zur
            -- Ausdehnung der Gruppe, sondern haengt schon aussen dran.
            zk.istMitgliedZiel = true
            -- Der Rahmen haengt als Kind am Gruppen- oder Begleiterknopf und
            -- erbte damit dessen Durchsichtigkeit: war der Besitzer ausser
            -- Reichweite, verblasste auch das Bild seines Ziels -- obwohl das
            -- Ziel danebenstand. Er prueft seine Reichweite selbst; Blizzards
            -- Begleiterknopf loest es genauso (PartyFrame.lua).
            zk:SetIgnoreParentAlpha(true)
            mitglieder[gk] = zk
            tinsert(Cell.unitButtons.memberTarget, zk)
            B.ZielKnopfAnmelden(zk)
            neue = true
        end

        local einheit = ZielEinheit(gk.states.unit)
        if zk:GetAttribute("unit") ~= einheit then
            zk:SetAttribute("unit", einheit)
        end
        MitgliedEinrichten(gk, zk, t)
        RegisterUnitWatch(zk)
    end, true)

    -- Frisch angelegte Knoepfe haben die bisherigen Aussehen-Ereignisse nicht
    -- mitbekommen. Einmal nachholen, und zwar von Hand statt ueber
    -- Cell.Fire("UpdateAppearance"): dieser Weg laesst den Hintergrund aus,
    -- und daran haengt alles, was man vermisst hat -- Rahmen, Rundung,
    -- Schatten und Glanzkante setzt Rundung.lua hinter B.UpdateBackdrop und
    -- B.SetTexture, und sein eigener Empfaenger springt nur bei
    -- which == "rundung" oder "reset" an.
    if neue then
        -- Ein frisch erzeugter Knopf traegt noch keine Klickzauber. Ohne das
        -- hier bekaeme er sie erst beim naechsten Anlass -- und bis dahin
        -- reagiert er gar nicht oder nach dem falschen Satz. Im Kampf ist
        -- diese Funktion ohnehin schon oben ausgestiegen; Attribute lassen
        -- sich dort nicht setzen.
        if F.UpdateClickCastings then pcall(F.UpdateClickCastings, true) end

        local tex = F.GetBarTexture()
        for _, zk in ipairs(Cell.unitButtons.memberTarget) do
            B.SetTexture(zk, tex)
            B.UpdateColor(zk)
            B.UpdateShields(zk)
            B.UpdateAnimation(zk)
            B.UpdateHighlightColor(zk)
            B.UpdateHighlightSize(zk)
            B.UpdateBackdrop(zk)
            B.UpdatePixelPerfect(zk, true)
        end
    end
end

local takt = CreateFrame("Frame")
local seit = 0
-- Fehlt einem Gruppenknopf sein Zielrahmen, obwohl er einen haben soll?
-- MitgliederNachziehen bricht im Kampf ab (Attribute lassen sich dort nicht
-- setzen), und beim Anmelden kann PLAYER_ENTERING_WORLD feuern, bevor die
-- Gruppenrahmen ueberhaupt stehen -- dann entstand bis zum naechsten
-- Ereignis gar nichts. Statt einer festen Wartezeit wird im Takt geprueft,
-- ob etwas fehlt; das heilt beide Faelle und kostet einen Vergleich.
local nachzugSperre = 0

local function EtwasStimmtNicht()
    local t = Cell.vars.currentLayoutTable
    t = t and t["target"]
    if not (t and t["memberTargets"]) or Cell.vars.isHidden then return false end

    local offen = false
    F.IterateAllUnitButtons(function(gk)
        if offen then return end
        if gk == Cell.unitButtons.target or not gk:IsShown() then return end
        -- Dieselbe Frage wie in MitgliederNachziehen, mit derselben Quelle
        -- fuer die Einheit -- sonst koennte hier etwas fehlen, was dort nicht
        -- erzeugt wird, und der Takt liefe endlos nach.
        local soll = IstMitglied(gk.states and gk.states.unit, t)
        local zk = mitglieder[gk]
        if soll and not zk then
            offen = true
        elseif soll and zk then
            -- Veraltete Einheit. Der sichere Gruppen-Header verteilt die
            -- Einheiten auf die Knoepfe NACH GROUP_ROSTER_UPDATE -- genau
            -- dann liest MitgliederNachziehen aber noch den alten Stand, und
            -- der Rahmen behielt die Einheit des vorigen Mitglieds. Gemessen
            -- in einer Begleiter-Instanz: der eigene Knopf trug
            -- "party4target" statt "target", zeigte also das Ziel eines
            -- anderen. Bisher fiel das nicht auf, weil hier nur nach
            -- FEHLENDEN Rahmen gesucht wurde.
            if zk:GetAttribute("unit") ~= ZielEinheit(gk.states.unit) then
                offen = true
            end
        end
    end, true)
    return offen
end

takt:SetScript("OnUpdate", function(_, elapsed)
    seit = seit + elapsed
    if seit < TAKT then return end
    seit = 0

    -- Hoechstens alle zwei Sekunden: bleibt etwas dauerhaft unerzeugbar,
    -- laeuft die Pruefung nicht in jedem Takt.
    if not InCombatLockdown() then
        -- Im Kampf verschobene Stellung nachholen
        if positionOffen then UpdatePosition() end

        -- Haengt der grosse Rahmen am eigenen Knopf, wechselt dieser Knopf
        -- mit der Sortierung. Dann neu stellen.
        local t = Cell.vars.currentLayoutTable
        t = t and t["target"]
        if t and t["attachTo"] == "PLAYER" and t["enabled"]
           and EigenerKnopf() ~= eigenerZuletzt then
            UpdatePosition()
        end

        nachzugSperre = nachzugSperre - TAKT
        if nachzugSperre <= 0 and EtwasStimmtNicht() then
            nachzugSperre = 2
            MitgliederNachziehen()
            UpdatePosition()
        end
    end

    for _, zk in pairs(mitglieder) do
        if zk:IsShown() then
            B.UpdateHealthMax(zk)
            B.UpdateHealth(zk)
        end
    end
end)

takt:RegisterEvent("UNIT_TARGET")
takt:RegisterEvent("GROUP_ROSTER_UPDATE")
takt:RegisterEvent("PLAYER_REGEN_ENABLED")
takt:RegisterEvent("PLAYER_ENTERING_WORLD")
takt:SetScript("OnEvent", function(_, event, unit)
    if event == "UNIT_TARGET" then
        -- Das Mitglied hat ein neues Ziel: dieser eine Knopf ganz neu.
        for gk, zk in pairs(mitglieder) do
            if gk.states and gk.states.unit == unit and zk:IsShown() then
                -- wie beim Zielwechsel: anfordern und versuchen. UpdateAll
                -- bricht ab, wenn der Rahmen gerade nicht sichtbar ist.
                zk._updateRequired = 1
                B.UpdateAll(zk)
            end
        end
    else
        MitgliederNachziehen()
        -- Die Gruppe ist gewachsen oder geschrumpft: der grosse Rahmen haengt
        -- an ihrer Aussenkante und muss deshalb neu gestellt werden.
        UpdatePosition()
    end
end)
