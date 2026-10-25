local _, Cell = ...
local L = Cell.L
---@type CellFuncs
local F = Cell.funcs
---@class CellUnitButtonFuncs
local B = Cell.bFuncs
---@type CellIndicatorFuncs
local I = Cell.iFuncs
---@type CellUtilityFuncs
local U = Cell.uFuncs
---@type PixelPerfectFuncs
local P = Cell.pixelPerfectFuncs
---@type CellAnimations
local A = Cell.animations
local LGI = LibStub:GetLibrary("LibGroupInfo")

CELL_FADE_OUT_HEALTH_PERCENT = nil

local UnitGUID = UnitGUID
-- local UnitHealth = LibCLHealth.UnitHealth
local UnitName = UnitName
local GetUnitName = GetUnitName
local UnitHealth = UnitHealth
local UnitHealthMax = UnitHealthMax
local UnitGetIncomingHeals = UnitGetIncomingHeals
local UnitGetTotalAbsorbs = UnitGetTotalAbsorbs
local UnitGetTotalHealAbsorbs = UnitGetTotalHealAbsorbs
local UnitIsFriend = UnitIsFriend
local UnitIsUnit = UnitIsUnit
local UnitIsPlayer = UnitIsPlayer
local UnitIsConnected = UnitIsConnected
local UnitIsAFK = UnitIsAFK
local UnitIsFeignDeath = UnitIsFeignDeath
local UnitIsDeadOrGhost = UnitIsDeadOrGhost
local UnitIsGhost = UnitIsGhost
local UnitPowerType = UnitPowerType
local UnitPowerMax = UnitPowerMax
-- local UnitInRange = UnitInRange
-- local UnitIsVisible = UnitIsVisible
local SetRaidTargetIconTexture = SetRaidTargetIconTexture
local GetTime = GetTime
local GetRaidTargetIndex = GetRaidTargetIndex
local GetReadyCheckStatus = GetReadyCheckStatus
local UnitHasVehicleUI = UnitHasVehicleUI
-- local UnitInVehicle = UnitInVehicle
-- local UnitUsingVehicle = UnitUsingVehicle
local UnitIsCharmed = UnitIsCharmed
local UnitIsPlayer = UnitIsPlayer
local UnitInPartyIsAI = UnitInPartyIsAI
local UnitGroupRolesAssigned = UnitGroupRolesAssigned
local UnitThreatSituation = UnitThreatSituation
local GetThreatStatusColor = GetThreatStatusColor
local UnitExists = UnitExists
local UnitIsGroupLeader = UnitIsGroupLeader
local UnitIsGroupAssistant = UnitIsGroupAssistant
local InCombatLockdown = InCombatLockdown
local UnitAffectingCombat = UnitAffectingCombat
local UnitPhaseReason = UnitPhaseReason
-- local UnitBuff = UnitBuff
-- local UnitDebuff = UnitDebuff
local IsInRaid = IsInRaid
local UnitDetailedThreatSituation = UnitDetailedThreatSituation
local GetAuraDataByAuraInstanceID = C_UnitAuras.GetAuraDataByAuraInstanceID
local GetAuraSlots = C_UnitAuras.GetAuraSlots
local GetAuraDataBySlot = C_UnitAuras.GetAuraDataBySlot
local IsDelveInProgress = C_PartyInfo.IsDelveInProgress
local UnitGetDetailedHealPrediction = UnitGetDetailedHealPrediction  -- nil pre-12.0
local CreateUnitHealPredictionCalculator = CreateUnitHealPredictionCalculator  -- nil pre-12.0

--! for AI followers, UnitClassBase is buggy
local UnitClassBase = function(unit)
    return select(2, UnitClass(unit))
end

local barAnimationType, highlightEnabled, predictionEnabled
-- Midnight: Balkenanimation "Smooth" ueber den Client -- StatusBar:SetValue mit
-- Interpolation gleitet zum neuen Wert und nimmt geheime Werte an (wie in
-- DandersFrames, Frames/Core.lua, und BetterBlizzFrames, shared/smoothBars.lua).
-- Cells eigenes SetSmoothedValue rechnet in Lua und geht mit geheimen Werten nicht.
local WEICH = Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.ExponentialEaseOut
local shieldEnabled, overshieldEnabled, overshieldReverseFillEnabled
local absorbEnabled, absorbInvertColor

-- Midnight: Curve for CELL_FADE_OUT_HEALTH_PERCENT feature
-- Maps health percent â†’ alpha so we can evaluate secret health% without comparisons
local fadeOutHealthCurve
local fadeOutHealthCurve_threshold -- track last threshold to know when to rebuild
local fadeOutHealthCurve_alpha -- track last outOfRangeAlpha to know when to rebuild

-- Builds/rebuilds the fade-out health curve when threshold or alpha changes.
-- health% < threshold â†’ alpha 1.0 (fully visible, needs healing)
-- health% >= threshold â†’ outOfRangeAlpha (faded out, healthy enough)
local function RebuildFadeOutHealthCurve()
    if not Cell.isMidnight or not C_CurveUtil then return end
    local threshold = CELL_FADE_OUT_HEALTH_PERCENT
    local alpha = CellDB and CellDB["appearance"] and CellDB["appearance"]["outOfRangeAlpha"] or 0.4
    if not threshold then
        fadeOutHealthCurve = nil
        fadeOutHealthCurve_threshold = nil
        fadeOutHealthCurve_alpha = nil
        return
    end
    if fadeOutHealthCurve and fadeOutHealthCurve_threshold == threshold and fadeOutHealthCurve_alpha == alpha then
        return -- no change needed
    end
    fadeOutHealthCurve = C_CurveUtil.CreateCurve()
    -- Below threshold: fully visible (unit needs healing)
    fadeOutHealthCurve:AddPoint(0.0, 1.0)
    fadeOutHealthCurve:AddPoint(threshold - 0.001, 1.0)
    -- At/above threshold: faded out (unit is healthy enough)
    fadeOutHealthCurve:AddPoint(threshold, alpha)
    fadeOutHealthCurve:AddPoint(1.0, alpha)
    fadeOutHealthCurve_threshold = threshold
    fadeOutHealthCurve_alpha = alpha
end

-------------------------------------------------
-- unit button func declarations
-------------------------------------------------
local UnitButton_UpdateAll
local UnitButton_UpdateAuras, UnitButton_UpdateRole, UnitButton_UpdateLeader, UnitButton_UpdateStatusText
local UnitButton_UpdateHealthColor, UnitButton_UpdateNameTextColor, UnitButton_UpdateHealthTextColor

-- Viele Unit-Abfragen koennen geheime Wahrheitswerte liefern; ein Test darauf
-- wirft. vorgabe = was gelten soll, wenn der Wert nicht lesbar ist. Steht ganz
-- vorn, weil die erste Verwendung weit oben in der Datei liegt.
--
-- Welche Abfrage wann geheim ist, haengt vom Client ab: auf Forever sind
-- UnitIsPlayer, UnitIsUnit und UnitReaction lesbar, auf Midnight nicht
-- durchgehend. Deshalb wird hier nicht nach Client unterschieden -- ein
-- Waechter kostet nichts, ein ungeschuetzter Test legt einen Rahmen still.
local KlarerBool = F.KlarerBool
local UnitButton_UpdatePowerMax, UnitButton_UpdatePower, UnitButton_UpdatePowerType, UnitButton_UpdatePowerText, UnitButton_UpdatePowerTextColor
local UnitButton_UpdateShieldAbsorbs
local CheckPowerEventRegistration, ShouldShowPowerText, ShouldShowPowerBar

-------------------------------------------------
-- unit button init indicators
-------------------------------------------------
local enabledIndicators = {}
local indicatorNums, indicatorBooleans, indicatorColors, indicatorCustoms = {}, {}, {}, {}

-- Forever: Diese drei Tabellen galten fuer alle Knoepfe gemeinsam -- Farben,
-- Filter und Schalter kamen also immer von den Gruppenrahmen. Der Zielrahmen
-- hat eine eigene Indikatorenliste und braucht darum eigene Werte.
-- Grundlage sind die der Gruppe: was im Zielsatz nicht gesetzt ist, verhaelt
-- sich wie bisher.
local zielBooleans, zielColors, zielCustoms = {}, {}, {}

-- Ob ein Indikator ANGEZEIGT wird, sagt die Liste des jeweiligen Rahmens.
-- enabledIndicators ist die Vereinigung beider Listen und entscheidet nur, ob
-- ueberhaupt gerechnet wird (Aurenbeobachtung, Ereignisse). Indikatoren, die
-- nicht an einem eigenen Rahmen haengen, den HandleIndicators ein- und
-- ausblendet, fragen darum Aktiv() -- sonst zeigte der Zielrahmen, was in der
-- Gruppenliste an ist.
local zielEnabled = {}

-- Und dasselbe fuer die Gruppe: enabledIndicators ist die VEREINIGUNG beider
-- Listen und darf deshalb nicht entscheiden, was ein Gruppenrahmen anzeigt --
-- sonst erscheint dort, was nur am Zielrahmen eingeschaltet ist (gemeldet fuer
-- "Stufe und Art"). Die reine Gruppenliste steht hier.
local gruppeEnabled = {}

local function Aktiv(b, name)
    if b.istZielSatz then return zielEnabled[name] end
    return gruppeEnabled[name]
end

-- Auch die Indikatoren in eigenen Dateien fragen hier nach -- sie zeigen
-- ihre Knoepfe von aussen an (Ereignisse, Zeitgeber) und wuerden sonst am
-- Zielrahmen erscheinen, wenn sie in der Gruppenliste an sind.
I.IndikatorAktiv = Aktiv

-- Forever: Zum Zielsatz gehoeren der einzelne Zielrahmen und die kleinen
-- Rahmen neben den Gruppenknoepfen. Beide tragen istZielSatz; alles Weitere
-- unterscheidet nicht mehr zwischen ihnen.
local function Schalter(b)
    return b.istZielSatz and zielBooleans or indicatorBooleans
end
local function Farben(b)
    return b.istZielSatz and zielColors or indicatorColors
end
local function Eigene(b)
    return b.istZielSatz and zielCustoms or indicatorCustoms
end

local function UpdateIndicatorParentVisibility(b, indicatorName, enabled)
    if not (indicatorName == "castBar" or
            indicatorName == "debuffs" or
            indicatorName == "privateAuras" or
            indicatorName == "defensiveCooldowns" or
            indicatorName == "externalCooldowns" or
            indicatorName == "allCooldowns" or
            indicatorName == "dispels" or
            indicatorName == "crowdControls" or
            indicatorName == "missingBuffs") then
        return
    end

    if enabled then
        b.indicators[indicatorName]:Show()
    else
        b.indicators[indicatorName]:Hide()
    end
end

-- Forever: Werte des Zielrahmens einlesen. Zuerst die der Gruppenrahmen als
-- Grundlage -- fehlt im Zielsatz ein Eintrag, bleibt es dabei --, dann das,
-- was seine eigene Liste sagt. Die gemeinsamen Schalter (ob ein Indikator
-- ueberhaupt versorgt wird) werden dabei nur EINgeschaltet; sichtbar wird er
-- trotzdem nur, wo seine eigene Liste es sagt (b._config).
local function ZielWerteLesen()
    wipe(zielBooleans)
    wipe(zielColors)
    wipe(zielCustoms)
    wipe(zielEnabled)
    for k, v in pairs(indicatorBooleans) do zielBooleans[k] = v end
    for k, v in pairs(indicatorColors) do zielColors[k] = v end
    for k, v in pairs(indicatorCustoms) do zielCustoms[k] = v end

    -- Fehlt die eigene Liste, verhaelt sich der Zielrahmen wie die Gruppe --
    -- besser als ein Rahmen, der nichts mehr zeigt.
    local liste = type(Cell.vars.currentLayoutTable) == "table"
        and Cell.vars.currentLayoutTable["targetIndicators"]
    if type(liste) ~= "table" then
        for k, v in pairs(gruppeEnabled) do zielEnabled[k] = v end
        return
    end

    local einschalten = {
        ["statusIcon"] = I.EnableStatusIcon,
        ["aoeHealing"] = I.EnableAoEHealing,
        ["targetCounter"] = I.EnableTargetCounter,
        ["targetedSpells"] = I.EnableTargetedSpells,
        ["actions"] = I.EnableActions,
        ["missingBuffs"] = I.EnableMissingBuffs,
    }

    for _, t in next, liste do
        local name = t["indicatorName"]

        if t["enabled"] then
            zielEnabled[name] = true
            if not enabledIndicators[name] then
                enabledIndicators[name] = true
                if einschalten[name] then einschalten[name](true) end
            end
            if t["num"] and (indicatorNums[name] or 0) < t["num"] then
                indicatorNums[name] = t["num"]
            end
        end

        if name == "nameText" or name == "powerText" then
            zielColors[name] = t["color"]
        end
        if name == "powerText" then
            zielCustoms[name] = t["filters"]
        end
        if name == "nameText" then
            zielCustoms["nameClassColors"] = t["nameClassColors"]
        end
        if name == "dispels" then
            zielBooleans["dispels"] = t["filters"]
        end
        if t["dispellableByMe"] ~= nil then
            zielBooleans[name] = t["dispellableByMe"]
        end
        if t["onlyShowTopGlow"] ~= nil then
            zielBooleans[name] = t["onlyShowTopGlow"]
        end
        if t["hideInCombat"] ~= nil then
            zielBooleans[name] = t["hideInCombat"]
        end
        if t["onlyEnableNotInCombat"] ~= nil then
            zielBooleans[name] = t["onlyEnableNotInCombat"]
        end
        if t["onlyShowOvershields"] ~= nil then
            zielBooleans[name] = t["onlyShowOvershields"]
        end
    end
end

local function ResetIndicators()
    wipe(enabledIndicators)
    wipe(gruppeEnabled)
    wipe(indicatorNums)

    for _, t in next, Cell.vars.currentLayoutTable["indicators"] do
        -- update enabled
        if t["enabled"] then
            enabledIndicators[t["indicatorName"]] = true
            gruppeEnabled[t["indicatorName"]] = true
        end
        -- update num
        if t["num"] then
            indicatorNums[t["indicatorName"]] = t["num"]
        end

        -- update statusIcon
        if t["indicatorName"] == "statusIcon" then
            I.EnableStatusIcon(t["enabled"])

        -- update aoehealing
        elseif t["indicatorName"] == "aoeHealing" then
            I.EnableAoEHealing(t["enabled"])

        -- update targetCounter
        elseif t["indicatorName"] == "targetCounter" then
            I.UpdateTargetCounterFilters(t["filters"], true)
            I.EnableTargetCounter(t["enabled"])

        -- update targetedSpells
        elseif t["indicatorName"] == "targetedSpells" then
            I.UpdateTargetedSpellsNum(t["num"])
            I.ShowAllTargetedSpells(t["showAllSpells"])
            I.EnableTargetedSpells(t["enabled"])

        -- update actions
        elseif t["indicatorName"] == "actions" then
            I.EnableActions(t["enabled"])

        -- update missingBuffs
        elseif t["indicatorName"] == "missingBuffs" then
            I.EnableMissingBuffs(t["enabled"])

        -- update healthThresholds
        elseif t["indicatorName"] == "healthThresholds" then
            I.UpdateHealthThresholds()
        end

        -- update extra
        if t["indicatorName"] == "nameText" or t["indicatorName"] == "powerText" then
            indicatorColors[t["indicatorName"]] = t["color"]
        end
        if t["indicatorName"] == "powerText" then
            indicatorCustoms[t["indicatorName"]] = t["filters"]
        end
        -- Forever: eigene Namensfarbe je Klasse ({PRIEST = {r, g, b}, ...})
        if t["indicatorName"] == "nameText" then
            indicatorCustoms["nameClassColors"] = t["nameClassColors"]
        end
        if t["indicatorName"] == "dispels" then
            indicatorBooleans["dispels"] = t["filters"]
        end
        if t["dispellableByMe"] ~= nil then
            indicatorBooleans[t["indicatorName"]] = t["dispellableByMe"]
        end
        if t["onlyShowTopGlow"] ~= nil then
            indicatorBooleans[t["indicatorName"]] = t["onlyShowTopGlow"]
        end
        if t["hideInCombat"] ~= nil then
            indicatorBooleans[t["indicatorName"]] = t["hideInCombat"]
        end
        if t["onlyEnableNotInCombat"] ~= nil then
            indicatorBooleans[t["indicatorName"]] = t["onlyEnableNotInCombat"]
        end
        if t["onlyShowOvershields"] ~= nil then
            indicatorBooleans[t["indicatorName"]] = t["onlyShowOvershields"]
        end
    end

    ZielWerteLesen()
end

local function HandleIndicators(b)
    b._indicatorsReady = nil

    if b._waitingForIndicatorCreation then
        b._waitingForIndicatorCreation = nil
        I.CreateDefensiveCooldowns(b)
        I.CreateExternalCooldowns(b)
        I.CreateAllCooldowns(b)
        I.CreateDebuffs(b)
    end

    -- NOTE: Remove old
    I.RemoveAllCustomIndicators(b)

    for _, t in next, b._config do
        local indicator = b.indicators[t["indicatorName"]] or I.CreateIndicator(b, t)
        indicator.configs = t

        -- Native Aurenanzeige (AuraNative.lua): haengt sich an genau die
        -- Indikatoren, die Cell hier verwaltet, und uebernimmt deren
        -- Einstellungen. Ohne die noetige API faellt es still aus.
        if Cell.auraNative then pcall(Cell.auraNative.AnlegenFuer, b, indicator, t) end

        -- update position
        if t["position"] then
            if t["indicatorName"] == "statusText" then
                indicator:SetPosition(t["position"][1], t["position"][2], t["position"][3])
            else
                P.ClearPoints(indicator)
                local relativeTo = t["position"][2] == "healthBar" and b.widgets.healthBar or b
                P.Point(indicator, t["position"][1], relativeTo, t["position"][3], t["position"][4], t["position"][5])
            end
        end
        -- update anchor
        if t["anchor"] then
            indicator:SetAnchor(t["anchor"])
        end
        -- update frameLevel
        if t["frameLevel"] then
            indicator:SetFrameLevel(indicator:GetParent():GetFrameLevel()+t["frameLevel"])
        end
        -- update size
        if t["size"] then
            -- NOTE: debuffs: ["size"] = {{normalSize}, {bigSize}}
            if t["indicatorName"] == "debuffs" then
                indicator:SetSize(t["size"][1], t["size"][2])
            else
                P.Size(indicator, t["size"][1], t["size"][2])
            end
        end
        -- update thickness
        if t["thickness"] then
            indicator:SetThickness(t["thickness"])
        end
        -- update border
        if t["border"] then
            indicator:SetBorder(t["border"])
        end
        -- update height
        if t["height"] then
            P.Height(indicator, t["height"])
        end
        -- update height
        if t["textWidth"] then
            indicator:UpdateTextWidth(t["textWidth"])
        end
        -- update alpha
        if t["alpha"] then
            indicator:SetAlpha(t["alpha"])
        end
        -- update numPerLine
        if t["numPerLine"] then
            indicator:SetNumPerLine(t["numPerLine"])
        end
        -- update spacing
        if t["spacing"] then
            indicator:SetSpacing(t["spacing"])
        end
        -- update orientation
        if t["orientation"] then
            indicator:SetOrientation(t["orientation"])
        end
        -- update font
        if t["font"] then
            indicator:SetFont(unpack(t["font"]))
        end
        -- update format
        if t["format"] then
            indicator:SetFormat(t["format"])
            if t["indicatorName"] == "healthText" then
                B.UpdateHealthText(b)
            elseif t["indicatorName"] == "powerText" then
                B.UpdatePowerText(b)
            end
        end
        -- update color
        if t["color"] and t["indicatorName"] ~= "nameText" and t["indicatorName"] ~="powerText" then
            indicator:SetColor(unpack(t["color"]))
        end
        -- update colors
        if t["colors"] then
            indicator:SetColors(t["colors"])
        end
        -- update texture
        if t["texture"] then
            indicator:SetTexture(t["texture"])
        end
        -- update dispel highlight
        if t["highlightType"] then
            indicator:UpdateHighlight(t["highlightType"])
        end
        -- update icon style
        if t["iconStyle"] then
            indicator:SetIconStyle(t["iconStyle"])
        end
        -- update animation
        if type(t["showAnimation"]) == "boolean" then
            indicator:ShowAnimation(t["showAnimation"])
        end
        -- update duration
        if type(t["showDuration"]) == "boolean" or type(t["showDuration"]) == "number" then
            indicator:ShowDuration(t["showDuration"])
        end
        -- update stack
        if type(t["showStack"]) == "boolean" then
            indicator:ShowStack(t["showStack"])
        end
        -- update duration
        if t["duration"] then
            indicator:SetDuration(t["duration"])
        end
        -- update stack
        if t["stack"] then
            indicator:SetStack(t["stack"])
        end
        -- update groupNumber
        if type(t["showGroupNumber"]) == "boolean" then
            indicator:ShowGroupNumber(t["showGroupNumber"])
        end
        -- update vehicleNamePosition
        if t["vehicleNamePosition"] then
            indicator:UpdateVehicleNamePosition(t["vehicleNamePosition"])
        end
        -- update timer
        if type(t["showTimer"]) == "boolean" then
            indicator:SetShowTimer(t["showTimer"])
        end
        -- update background
        if type(t["showBackground"]) == "boolean" then
            indicator:ShowBackground(t["showBackground"])
        end
        -- update role texture
        if t["roleTexture"] then
            indicator:SetRoleTexture(t["roleTexture"])
            indicator:HideDamager(t["hideDamager"])
            UnitButton_UpdateRole(b)
        end
        -- tooltip
        if type(t["showTooltip"]) == "boolean" then
            indicator:ShowTooltip(t["showTooltip"])
        end
        -- blacklist shortcut
        if type(t["enableBlacklistShortcut"]) == "boolean" then
            indicator:EnableBlacklistShortcut(t["enableBlacklistShortcut"])
        end
        -- speed
        if t["speed"] then
            indicator:SetSpeed(t["speed"])
        end
        -- Forever: Effekt und Tempo des Aggro-Blinkens (nil = Cells Blinken)
        if t["indicatorName"] == "aggroBlink" then
            indicator:SetEffect(t["aggroEffect"])
        end
        -- privateAuraOptions
        if t["privateAuraOptions"] then
            indicator:UpdateOptions(t["privateAuraOptions"])
        end
        -- update fadeOut
        if type(t["fadeOut"]) == "boolean" then
            indicator:SetFadeOut(t["fadeOut"])
        end
        -- update glow
        if t["glowOptions"] then
            indicator:SetupGlow(t["glowOptions"])
        end
        -- update smooth
        if type(t["smooth"]) == "boolean" then
            indicator:EnableSmooth(t["smooth"])
        end
        -- max value
        if t["maxValue"] then
            indicator:SetMaxValue(t["maxValue"])
        end
        -- update hideIfEmptyOrFull
        if type(t["hideIfEmptyOrFull"]) == "boolean" then
            indicator:SetHideIfEmptyOrFull(t["hideIfEmptyOrFull"])
        end

        -- init
        -- update name visibility
        if t["indicatorName"] == "nameText" or t["indicatorName"] == "healthText" then
            if t["enabled"] then
                indicator:Show()
            else
                indicator:Hide()
            end
        elseif t["indicatorName"] == "playerRaidIcon" then
            B.UpdatePlayerRaidIcon(b, t["enabled"])
        elseif t["indicatorName"] == "targetRaidIcon" then
            B.UpdateTargetRaidIcon(b, t["enabled"])
        elseif t["indicatorName"] == "readyCheckIcon" then
            B.UpdateReadyCheckIcon(b, t["enabled"])
        else
            UpdateIndicatorParentVisibility(b, t["indicatorName"], t["enabled"])
        end

        -- update pixel perfect for built-in widgets
        -- if t["type"] == "built-in" then
        --     if indicator.UpdatePixelPerfect then
        --         indicator:UpdatePixelPerfect()
        --     end
        -- end
    end

    --! update pixel perfect for widgets
    B.UpdatePixelPerfect(b, true)

    b._indicatorsReady = true
end

-------------------------------------------------
-- indicator update queue
-------------------------------------------------
local updater = CreateFrame("Frame")
updater:Hide()
local queue = {}

local WAITING_FOR_INIT = "WAITING_FOR_INIT"
local WAITING_FOR_UPDATE = "WAITING_FOR_UPDATE"

local function Verarbeiten(b)
    if b._status == WAITING_FOR_INIT then
        -- print("processing_init", GetTime(), b:GetName())
        b._status = "processing"
        HandleIndicators(b)
        UnitButton_UpdateAuras(b)
    elseif b._status == WAITING_FOR_UPDATE then
        -- print("processing_update", GetTime(), b:GetName())
        b._indicatorsReady = true
        b._status = "processing"
        UnitButton_UpdateAuras(b)
    end
end

local function Process(b)
    if b then
        -- print("Process", GetTime(), b:GetName(), b._status)
        -- Forever: _indicatorsReady setzt HandleIndicators als letzte Zeile.
        -- Wirft ein einzelner Indikator vorher, bleibt der Merker leer -- und
        -- dann baut der Takt diesen Rahmen nie wieder vollstaendig auf
        -- (UnitButton_OnTick verlangt ihn), er behaelt bis zum Neuladen den
        -- alten Inhalt. Deshalb abgesichert und danach trotzdem als bereit
        -- gemeldet: der naechste Durchlauf holt nach, was gefehlt hat.
        local ok, err = pcall(Verarbeiten, b)
        if not ok then
            b._indicatorsReady = true
            b._lastUpdateError = tostring(err)
            F.Debug("Process |cffff0000FAILED:|r", b:GetName(), err)
        end

        CellLoadingBar.current = (CellLoadingBar.current or 0) + 1
        CellLoadingBar:SetValue(CellLoadingBar.current)
        b._status = nil
        b._config = nil
        queue[b] = nil
    else
        CellLoadingBar:Hide()
        CellLoadingBar.current = 0
        updater:Hide()
    end
end

updater:SetScript("OnUpdate", function()
    Process(next(queue))
    Process(next(queue))
end)

hooksecurefunc(updater, "Show", function()
    CellLoadingBar.total = F.Getn(queue)
    CellLoadingBar.current = 0
    CellLoadingBar:SetMinMaxValues(0, CellLoadingBar.total)
    CellLoadingBar:SetValue(0)
    CellLoadingBar:Show()
end)

local function FlushQueue()
    updater:Hide()
    wipe(queue)
end

-- Forever: Der Zielrahmen hat seine eigene Indikatorenliste. Welche ein Knopf
-- bekommt, entscheidet sich hier -- der ganze uebrige Ablauf liest nur noch
-- b._config und bleibt dadurch unveraendert.
local function KonfigFuer(b)
    if b.istZielSatz then
        local eigene = Cell.vars.currentLayoutTable["targetIndicators"]
        if type(eigene) == "table" then return eigene end
    end
    return Cell.vars.currentLayoutTable["indicators"]
end

local function AddToInitQueue(b)
    b._indicatorsReady = nil
    b._status = WAITING_FOR_INIT
    b._config = KonfigFuer(b)
    queue[b] = true
end

-- Baut den Zielrahmen aus seiner eigenen Liste neu auf: nach jeder Aenderung
-- an den Gruppen-Indikatoren, damit deren Werte nicht an ihm haengen bleiben,
-- und beim Aendern seiner eigenen Liste. Die Warteschlange fasst mehrere
-- Aufrufe von selbst zusammen.
-- Alle Knoepfe des Zielsatzes: der einzelne Zielrahmen und die kleinen neben
-- den Gruppenknoepfen. TargetFrame.lua meldet sie ueber B.ZielKnopfAnmelden an.
local zielKnoepfe = {}

local function ZielNeuAufbauen()
    if Cell.vars.isHidden then return end
    if type(Cell.vars.currentLayoutTable) ~= "table" then return end
    local etwas
    ZielWerteLesen()
    for b in pairs(zielKnoepfe) do
        AddToInitQueue(b)
        etwas = true
    end
    if etwas then updater:Show() end
end
Cell.RegisterCallback("UpdateTargetIndicators", "UnitButton_UpdateTargetIndicators", ZielNeuAufbauen)

-- Neuer Knopf des Zielsatzes: merken und gleich mit der Zielliste versorgen.
function B.ZielKnopfAnmelden(b)
    b.istZielSatz = true
    zielKnoepfe[b] = true
    ZielNeuAufbauen()
end

local function AddToUpdateQueue(b)
    if queue[b] then return end
    b._indicatorsReady = nil
    b._status = WAITING_FOR_UPDATE
    queue[b] = true
end

-------------------------------------------------
-- UpdateIndicators
-------------------------------------------------
local activeLayouts = {
    solo = nil,
    party = nil,
    raid = nil,
}

-- Forever: Was hier geaendert wird, gehoert zur Liste der Gruppenrahmen und
-- wuerde ueber F.IterateAllUnitButtons auch am Zielrahmen haengen bleiben.
-- Die Huelle weiter unten baut ihn deshalb danach aus seiner eigenen Liste
-- neu auf.
local function UpdateIndicatorsIntern(layout, indicatorName, setting, value, value2)
    F.Debug("|cffff7777UpdateIndicators:|r ", layout, indicatorName, setting, value, value2)

    -- Native Aurencontainer an die geaenderten Einstellungen anpassen,
    -- damit Position, Groesse, Anzahl und Zauberliste sofort wirken.
    if Cell.auraNative then pcall(Cell.auraNative.Aktualisieren) end

    -- FlushQueue()

    local currentLayout = Cell.vars.currentLayout
    local INDEX = Cell.vars.groupType

    if layout then
        -- Cell.Fire("UpdateIndicators", layout): indicators copy/import
        -- Cell.Fire("UpdateIndicators", xxx, ...): indicator updated
        for groupType, groupLayout in next, activeLayouts do
            if groupLayout == layout then
                activeLayouts[groupType] = nil -- update required
                F.Debug("  -> UPDATE REQUIRED:", groupType)
            end
        end

        --! indicator changed, but not current layout
        if layout ~= currentLayout then
            F.Debug("  -> NO UPDATE: not active layout")
            return
        end

    else -- Cell.Fire("UpdateIndicators")
        --! layout/groupType switched, check if update is required
        if activeLayouts[INDEX] == currentLayout then
            I.ResetCustomIndicatorTables()
            ResetIndicators()
            F.Debug("  -> NO FULL UPDATE: only reset custom indicator tables")
            F.IterateAllUnitButtons(AddToUpdateQueue, true, nil, true)
            F.IterateSharedUnitButtons(AddToInitQueue)
            updater:Show()
            return
        end
    end

    if Cell.vars.isHidden then
        F.Debug("  -> NO UPDATE: Cell is hidden")
        I.ResetCustomIndicatorTables()
        ResetIndicators()
        return
    end

    activeLayouts[INDEX] = currentLayout

    if not indicatorName then -- init
        F.Debug("  -> FULL UPDATE", INDEX, currentLayout)
        I.ResetCustomIndicatorTables()
        ResetIndicators()
        F.IterateAllUnitButtons(AddToInitQueue, true)
        updater:Show()

    else
        -- changed in IndicatorsTab
        -- Forever: Ein Knopf steht in den Listen, bevor seine Indikatoren
        -- erzeugt sind -- die Warteschlange arbeitet verzoegert. Seit die
        -- Zielrahmen der Mitglieder jederzeit entstehen koennen (f1.34.3),
        -- trifft eine Verteilung regelmaessig einen Knopf, dessen Indikatoren
        -- noch fehlen; P.ClearPoints bekam dann nil. Jede Schleife steigt
        -- deshalb aus, wenn es den Indikator an diesem Knopf noch nicht gibt
        -- -- der Aufbau setzt ihn gleich darauf ohnehin vollstaendig.
        if setting == "enabled" then
            -- Hier kommen nur Aenderungen der Gruppenliste an; der Zielsatz
            -- meldet sich ueber UpdateTargetIndicators und baut sich neu auf.
            enabledIndicators[indicatorName] = value
            gruppeEnabled[indicatorName] = value

            if indicatorName == "combatIcon" then
                F.IterateAllUnitButtons(function(b)
                    if not value then
                        if b.indicators[indicatorName] then
                            b.indicators[indicatorName]:Hide()
                        end
                    end
                end, true)
            elseif indicatorName == "aoeHealing" then
                I.EnableAoEHealing(value)
            elseif indicatorName == "targetCounter" then
                I.EnableTargetCounter(value)
            elseif indicatorName == "targetedSpells" then
                I.EnableTargetedSpells(value)
            elseif indicatorName == "actions" then
                I.EnableActions(value)
            elseif indicatorName == "roleIcon" then
                F.IterateAllUnitButtons(function(b)
                    UnitButton_UpdateRole(b)
                end, true)
            elseif indicatorName == "leaderIcon" then
                F.IterateAllUnitButtons(function(b)
                    UnitButton_UpdateLeader(b)
                end, true)
            elseif indicatorName == "playerRaidIcon" then
                F.IterateAllUnitButtons(function(b)
                    B.UpdatePlayerRaidIcon(b, value)
                end, true)
            elseif indicatorName == "targetRaidIcon" then
                F.IterateAllUnitButtons(function(b)
                    B.UpdateTargetRaidIcon(b, value)
                end, true)
            elseif indicatorName == "readyCheckIcon" then
                F.IterateAllUnitButtons(function(b)
                    B.UpdateReadyCheckIcon(b, value)
                end, true)
            elseif indicatorName == "nameText" then
                F.IterateAllUnitButtons(function(b)
                    if value then
                        if b.indicators[indicatorName] then
                            b.indicators[indicatorName]:Show()
                        end
                    else
                        if b.indicators[indicatorName] then
                            b.indicators[indicatorName]:Hide()
                        end
                    end
                end, true)
            elseif indicatorName == "statusText" then
                F.IterateAllUnitButtons(function(b)
                    B.UpdateStatusText(b)
                end, true)
            elseif indicatorName == "healthText" then
                F.IterateAllUnitButtons(function(b)
                    if value then
                        if b.indicators[indicatorName] then
                            b.indicators[indicatorName]:Show()
                        end
                        B.UpdateHealthText(b)
                    else
                        if b.indicators[indicatorName] then
                            b.indicators[indicatorName]:Hide()
                        end
                    end
                end, true)
            elseif indicatorName == "powerText" then
                F.IterateAllUnitButtons(function(b)
                    b._shouldShowPowerText = ShouldShowPowerText(b)
                    CheckPowerEventRegistration(b)
                    if b._shouldShowPowerText then
                        B.UpdatePowerText(b)
                    else
                        if b.indicators[indicatorName] then
                            b.indicators[indicatorName]:Hide()
                        end
                    end
                end, true)
            elseif indicatorName == "shieldBar" then
                F.IterateAllUnitButtons(function(b)
                    B.UpdateShield(b)
                end, true)
            elseif indicatorName == "healthThresholds" then
                if value then
                    I.UpdateHealthThresholds()
                end
                F.IterateAllUnitButtons(function(b)
                    B.UpdateHealth(b)
                end, true)
            elseif indicatorName == "missingBuffs" then
                I.EnableMissingBuffs(value)
                F.IterateAllUnitButtons(function(b)
                    UpdateIndicatorParentVisibility(b, indicatorName, value)
                end, true)
            else
                -- refresh
                F.IterateAllUnitButtons(function(b)
                    UpdateIndicatorParentVisibility(b, indicatorName, value)
                    if not value then
                        if b.indicators[indicatorName] then
                            b.indicators[indicatorName]:Hide() -- hide indicators which is shown right now
                        end
                    end
                    UnitButton_UpdateAuras(b)
                end, true)
            end
        elseif setting == "position" then
            F.IterateAllUnitButtons(function(b)
                local indicator = b.indicators[indicatorName]
                if not indicator then return end
                if indicatorName == "statusText" then
                    indicator:SetPosition(value[1], value[2], value[3])
                else
                    P.ClearPoints(indicator)
                    local relativeTo = value[2] == "healthBar" and b.widgets.healthBar or b
                    P.Point(indicator, value[1], relativeTo, value[3], value[4], value[5])
                end
                -- update arrangement
                if indicator.indicatorType == "icons" then
                    indicator:SetOrientation(indicator.orientation)
                end
            end, true)
        elseif setting == "anchor" then
            F.IterateAllUnitButtons(function(b)
                local indicator = b.indicators[indicatorName]
                if not indicator then return end
                indicator:SetAnchor(value)
            end, true)
        elseif setting == "frameLevel" then
            F.IterateAllUnitButtons(function(b)
                local indicator = b.indicators[indicatorName]
                if not indicator then return end
                indicator:SetFrameLevel(indicator:GetParent():GetFrameLevel()+value)
            end, true)
        elseif setting == "size" then
            F.IterateAllUnitButtons(function(b)
                local indicator = b.indicators[indicatorName]
                if not indicator then return end
                if indicatorName == "debuffs" then
                    indicator:SetSize(value[1], value[2])
                    -- update debuffs' normal/big icon sizes
                    UnitButton_UpdateAuras(b)
                else
                    P.Size(indicator, value[1], value[2])
                end
            end, true)
        elseif setting == "size-border" then
            F.IterateAllUnitButtons(function(b)
                local indicator = b.indicators[indicatorName]
                if not indicator then return end
                P.Size(indicator, value[1], value[2])
                indicator:SetBorder(value[3])
            end, true)
        elseif setting == "thickness" then
            F.IterateAllUnitButtons(function(b)
                local indicator = b.indicators[indicatorName]
                if not indicator then return end
                indicator:SetThickness(value)
            end, true)
        elseif setting == "aggroEffect" then
            F.IterateAllUnitButtons(function(b)
                if b.indicators[indicatorName] then
                    b.indicators[indicatorName]:SetEffect(value)
                end
            end, true)
        elseif setting == "height" then
            F.IterateAllUnitButtons(function(b)
                local indicator = b.indicators[indicatorName]
                if not indicator then return end
                P.Height(indicator, value)
            end, true)
        elseif setting == "textWidth" then
            F.IterateAllUnitButtons(function(b)
                local indicator = b.indicators[indicatorName]
                if not indicator then return end
                indicator:UpdateTextWidth(value)
            end, true)
        elseif setting == "alpha" then
            F.IterateAllUnitButtons(function(b)
                local indicator = b.indicators[indicatorName]
                if not indicator then return end
                indicator:SetAlpha(value)
            end, true)
        elseif setting == "spacing" then
            F.IterateAllUnitButtons(function(b)
                local indicator = b.indicators[indicatorName]
                if not indicator then return end
                indicator:SetSpacing(value)
            end, true)
        elseif setting == "orientation" then
            F.IterateAllUnitButtons(function(b)
                local indicator = b.indicators[indicatorName]
                if not indicator then return end
                indicator:SetOrientation(value)
            end, true)
        elseif setting == "font" then
            F.IterateAllUnitButtons(function(b)
                local indicator = b.indicators[indicatorName]
                if not indicator then return end
                indicator:SetFont(unpack(value))
            end, true)
        elseif setting == "format" then
            if indicatorName == "healthText" then
                F.IterateAllUnitButtons(function(b)
                    local indicator = b.indicators[indicatorName]
                    if not indicator then return end
                    indicator:SetFormat(value)
                    B.UpdateHealthText(b)
                end, true)
            elseif indicatorName == "powerText" then
                F.IterateAllUnitButtons(function(b)
                    local indicator = b.indicators[indicatorName]
                    if not indicator then return end
                    indicator:SetFormat(value)
                    B.UpdatePowerText(b)
                end, true)
            end
        elseif setting == "nameClassColors" then
            indicatorCustoms["nameClassColors"] = value
            F.IterateAllUnitButtons(function(b)
                UnitButton_UpdateNameTextColor(b)
            end, true)
        elseif setting == "color" then
            if indicatorName == "nameText" then
                indicatorColors[indicatorName] = value
                F.IterateAllUnitButtons(function(b)
                    UnitButton_UpdateNameTextColor(b)
                end, true)
            elseif indicatorName == "powerText" then
                indicatorColors[indicatorName] = value
                F.IterateAllUnitButtons(function(b)
                    UnitButton_UpdatePowerTextColor(b)
                end, true)
            else
                F.IterateAllUnitButtons(function(b)
                    local indicator = b.indicators[indicatorName]
                    if not indicator then return end
                    indicator:SetColor(unpack(value))
                end, true)
            end
        elseif setting == "colors" then
            F.IterateAllUnitButtons(function(b)
                local indicator = b.indicators[indicatorName]
                if not indicator then return end
                indicator:SetColors(value) -- update color on next SetCooldown
                UnitButton_UpdateAuras(b) -- call SetCooldown now
            end, true)
        elseif setting == "vehicleNamePosition" then
            F.IterateAllUnitButtons(function(b)
                local indicator = b.indicators[indicatorName]
                if not indicator then return end
                indicator:UpdateVehicleNamePosition(value)
            end, true)
        elseif setting == "statusColors" then
            F.IterateAllUnitButtons(function(b)
                UnitButton_UpdateStatusText(b)
            end, true)
        elseif setting == "num" then
            indicatorNums[indicatorName] = value
            if indicatorName == "targetedSpells" then
                I.UpdateTargetedSpellsNum(value)
            else
                -- refresh
                F.IterateAllUnitButtons(function(b)
                    UnitButton_UpdateAuras(b)
                end, true)
            end
        elseif setting == "numPerLine" then
            F.IterateAllUnitButtons(function(b)
                local indicator = b.indicators[indicatorName]
                if not indicator then return end
                indicator:SetNumPerLine(value)
            end, true)
        elseif setting == "roleTexture" then
            F.IterateAllUnitButtons(function(b)
                local indicator = b.indicators[indicatorName]
                if not indicator then return end
                indicator:SetRoleTexture(value)
                UnitButton_UpdateRole(b)
            end, true)
        elseif setting == "texture" then
            F.IterateAllUnitButtons(function(b)
                local indicator = b.indicators[indicatorName]
                if not indicator then return end
                indicator:SetTexture(value)
            end, true)
        elseif setting == "duration" or setting == "dispelFilters" then
            F.IterateAllUnitButtons(function(b)
                UnitButton_UpdateAuras(b)
            end, true)
        elseif setting == "stack" then
            F.IterateAllUnitButtons(function(b)
                if b.indicators[indicatorName] then
                    b.indicators[indicatorName]:SetStack(value)
                end
                UnitButton_UpdateAuras(b)
            end, true)
        elseif setting == "highlightType" then
            F.IterateAllUnitButtons(function(b)
                if b.indicators[indicatorName] then
                    b.indicators[indicatorName]:UpdateHighlight(value)
                end
                UnitButton_UpdateAuras(b)
            end, true)
        elseif setting == "thresholds" then
            I.UpdateHealthThresholds()
            F.IterateAllUnitButtons(function(b)
                B.UpdateHealth(b)
            end, true)
        elseif setting == "showDuration" then
            F.IterateAllUnitButtons(function(b)
                if b.indicators[indicatorName] then
                    b.indicators[indicatorName]:ShowDuration(value)
                end
                UnitButton_UpdateAuras(b)
            end, true)
        elseif setting == "privateAuraOptions" then
            F.IterateAllUnitButtons(function(b)
                if b.indicators[indicatorName] then
                    b.indicators[indicatorName]:UpdateOptions(value)
                end
            end, true)
        elseif setting == "powerTextFilters" then
            F.IterateAllUnitButtons(function(b)
                b._shouldShowPowerText = ShouldShowPowerText(b)
                CheckPowerEventRegistration(b)
                if b._shouldShowPowerText then
                    B.UpdatePowerText(b)
                else
                    if b.indicators[indicatorName] then
                        b.indicators[indicatorName]:Hide()
                    end
                end
            end, true)
        elseif setting == "targetCounterFilters" then
            I.UpdateTargetCounterFilters()
        elseif setting == "maxValue" then
            F.IterateAllUnitButtons(function(b)
                if b.indicators[indicatorName] then
                    b.indicators[indicatorName]:SetMaxValue(value)
                end
                UnitButton_UpdateAuras(b)
            end, true)
        elseif setting == "glowOptions" then
            F.IterateAllUnitButtons(function(b)
                if b.indicators[indicatorName] then
                    b.indicators[indicatorName]:SetupGlow(value)
                end
                UnitButton_UpdateAuras(b)
            end, true)
        elseif setting == "iconStyle" then
            F.IterateAllUnitButtons(function(b)
                if b.indicators[indicatorName] then
                    b.indicators[indicatorName]:SetIconStyle(value)
                end
                UnitButton_UpdateAuras(b)
            end, true)
        elseif setting == "checkbutton" then
            if value == "showGroupNumber" then
                F.IterateAllUnitButtons(function(b)
                    if b.indicators[indicatorName] then
                        b.indicators[indicatorName]:ShowGroupNumber(value2)
                    end
                end, true)
            elseif value == "showTimer" then
                F.IterateAllUnitButtons(function(b)
                    if b.indicators[indicatorName] then
                        b.indicators[indicatorName]:SetShowTimer(value2)
                    end
                    UnitButton_UpdateStatusText(b)
                end, true)
            elseif value == "showBackground" then
                F.IterateAllUnitButtons(function(b)
                    if b.indicators[indicatorName] then
                        b.indicators[indicatorName]:ShowBackground(value2)
                    end
                end, true)
            elseif value == "hideIfEmptyOrFull" then
                if indicatorName == "powerText" then
                    F.IterateAllUnitButtons(function(b)
                        if b.indicators[indicatorName] then
                            b.indicators[indicatorName]:SetHideIfEmptyOrFull(value2)
                        end
                        B.UpdatePowerText(b)
                    end, true)
                end
            elseif value == "hideInCombat" then
                indicatorBooleans[indicatorName] = value2
                F.IterateAllUnitButtons(function(b)
                    UnitButton_UpdateLeader(b)
                end, true)
            elseif value == "onlyEnableNotInCombat" then
                indicatorBooleans[indicatorName] = value2
                F.IterateAllUnitButtons(function(b)
                    if b.indicators[indicatorName] then
                        b.indicators[indicatorName]:Hide()
                    end
                end, true)
            elseif value == "onlyShowOvershields" then
                indicatorBooleans[indicatorName] = value2
                F.IterateAllUnitButtons(function(b)
                    UnitButton_UpdateShieldAbsorbs(b)
                end, true)
            elseif value == "showIcon" then
                -- Forever: Faehigkeitenbalken. Neu zeichnen, damit das Symbol
                -- und die Breite des Balkens gleich stimmen.
                F.IterateAllUnitButtons(function(b)
                    local i = b.indicators[indicatorName]
                    if i and i.Streichen then i:Streichen() end
                end, true)

            elseif value == "showDuration" then
                -- Forever: Faehigkeitenbalken. "showInterruptible" und
                -- "showDispellable" brauchen hier nichts: der Balken liest sie
                -- bei jedem Durchlauf aus configs, und das ist dieselbe
                -- Tabelle, die die Verwaltung gerade geaendert hat.
                F.IterateAllUnitButtons(function(b)
                    if b.indicators[indicatorName] then
                        b.indicators[indicatorName]:ShowDuration(value2)
                    end
                end, true)
            elseif value == "showStack" then
                F.IterateAllUnitButtons(function(b)
                    if b.indicators[indicatorName] then
                        b.indicators[indicatorName]:ShowStack(value2)
                    end
                    UnitButton_UpdateAuras(b)
                end, true)
            elseif value == "showAnimation" then
                F.IterateAllUnitButtons(function(b)
                    if b.indicators[indicatorName] then
                        b.indicators[indicatorName]:ShowAnimation(value2)
                    end
                    UnitButton_UpdateAuras(b)
                end, true)
            elseif value == "trackByName" then
                F.IterateAllUnitButtons(function(b)
                    UnitButton_UpdateAuras(b)
                end, true)
            elseif value == "dispellableByMe" then
                indicatorBooleans[indicatorName] = value2
                F.IterateAllUnitButtons(function(b)
                    UnitButton_UpdateAuras(b)
                end, true)
            elseif value == "showTooltip" then
                F.IterateAllUnitButtons(function(b)
                    if b.indicators[indicatorName] then
                        b.indicators[indicatorName]:ShowTooltip(value2)
                    end
                end, true)
            elseif value == "enableBlacklistShortcut" then
                F.IterateAllUnitButtons(function(b)
                    if b.indicators[indicatorName] then
                        b.indicators[indicatorName]:EnableBlacklistShortcut(value2)
                    end
                end, true)
            elseif value == "hideDamager" then
                F.IterateAllUnitButtons(function(b)
                    if b.indicators[indicatorName] then
                        b.indicators[indicatorName]:HideDamager(value2)
                    end
                    UnitButton_UpdateRole(b)
                end, true)
            elseif value == "fadeOut" then
                F.IterateAllUnitButtons(function(b)
                    if b.indicators[indicatorName] then
                        b.indicators[indicatorName]:SetFadeOut(value2)
                    end
                    UnitButton_UpdateAuras(b)
                end, true)
            elseif value == "smooth" then
                F.IterateAllUnitButtons(function(b)
                    if b.indicators[indicatorName] then
                        b.indicators[indicatorName]:EnableSmooth(value2)
                    end
                end, true)
            elseif value == "showAllSpells" then
                I.ShowAllTargetedSpells(value2)
            else
                indicatorBooleans[indicatorName] = value2
            end
        elseif setting == "create" then
            I.UpdateIndicatorTable(value)
            F.IterateAllUnitButtons(function(b)
                local indicator = I.CreateIndicator(b, value)
                indicator.configs = value

                -- update position
                if value["position"] then
                    P.ClearPoints(indicator)
                    local relativeTo = value["position"][2] == "healthBar" and b.widgets.healthBar or b
                    P.Point(indicator, value["position"][1], relativeTo, value["position"][3], value["position"][4], value["position"][5])
                end
                -- update anchor
                if value["anchor"] then
                    indicator:SetAnchor(value["anchor"])
                end
                -- update size
                if value["size"] then
                    P.Size(indicator, value["size"][1], value["size"][2])
                end
                -- update thickness
                if value["thickness"] then
                    indicator:SetThickness(value["thickness"])
                end
                -- update frameLevel
                if value["frameLevel"] then
                    indicator:SetFrameLevel(indicator:GetParent():GetFrameLevel()+value["frameLevel"])
                end
                -- update numPerLine
                if value["numPerLine"] then
                    indicator:SetNumPerLine(value["numPerLine"])
                end
                -- update spacing
                if value["spacing"] then
                    indicator:SetSpacing(value["spacing"])
                end
                -- update orientation
                if value["orientation"] then
                    indicator:SetOrientation(value["orientation"])
                end
                -- update font
                if value["font"] then
                    indicator:SetFont(unpack(value["font"]))
                end
                -- update color
                if value["color"] then
                    indicator:SetColor(unpack(value["color"]))
                end
                -- update colors
                if value["colors"] then
                    indicator:SetColors(value["colors"])
                end
                -- update texture
                if value["texture"] then
                    indicator:SetTexture(value["texture"])
                end
                -- update showAnimation
                if type(value["showAnimation"]) == "boolean" then
                    indicator:ShowAnimation(value["showAnimation"])
                end
                -- update showDuration
                if type(value["showDuration"]) ~= "nil" then
                    indicator:ShowDuration(value["showDuration"])
                end
                -- update showStack
                if type(value["showStack"]) ~= "nil" then
                    indicator:ShowStack(value["showStack"])
                end
                -- update duration
                if value["duration"] then
                    indicator:SetDuration(value["duration"])
                end
                -- update stack
                if value["stack"] then
                    indicator:SetStack(value["stack"])
                end
                -- update fadeOut
                if type(value["fadeOut"]) == "boolean" then
                    indicator:SetFadeOut(value["fadeOut"])
                end
                -- update glow
                if value["glowOptions"] then
                    indicator:SetupGlow(value["glowOptions"])
                end
                -- FirstRun: Healers
                if value["auras"] and #value["auras"] ~= 0 then
                    UnitButton_UpdateAuras(b)
                end
            end, true)
        elseif setting == "remove" then
            F.IterateAllUnitButtons(function(b)
                I.RemoveIndicator(b, indicatorName, value)
            end, true)
        elseif setting == "auras" then
            -- indicator auras changed, hide them all, then recheck whether to show
            F.IterateAllUnitButtons(function(b)
                if b.indicators[indicatorName] then
                    b.indicators[indicatorName]:Hide()
                end
                UnitButton_UpdateAuras(b)
            end, true)
        elseif setting == "debuffBlacklist" or setting == "dispelBlacklist" or setting == "defensives" or setting == "externals" or setting == "crowdControls" or setting == "bigDebuffs" or setting == "debuffTypeColor" or setting == "castBy" then
            F.IterateAllUnitButtons(function(b)
                UnitButton_UpdateAuras(b)
            end, true)
        elseif setting == "speed" then
            -- only Actions indicator has this option for now
            F.IterateAllUnitButtons(function(b)
                if b.indicators[indicatorName] then
                    b.indicators[indicatorName]:SetSpeed(value)
                end
            end, true)
        end
    end
end

local function UpdateIndicators(layout, indicatorName, setting, value, value2)
    UpdateIndicatorsIntern(layout, indicatorName, setting, value, value2)
    ZielNeuAufbauen()
end
Cell.RegisterCallback("UpdateIndicators", "UnitButton_UpdateIndicators", UpdateIndicators)

-------------------------------------------------
-- ForEachAura
-------------------------------------------------
local function ForEachAuraHelper(button, func, continuationToken, ...)
    -- continuationToken is the first return value of GetAuraSlots()
    local n = select('#', ...)
    for i = 1, n do
        local slot = select(i, ...)
        local auraInfo = GetAuraDataBySlot(button.states.displayedUnit, slot)
        if auraInfo then
            -- auraInfo.index = i
            func(button, auraInfo)
        end
        -- local done = func(button, auraInfo)
        -- if done then
        --     -- if func returns true then no further slots are needed, so don't return continuationToken
        --     return nil
        -- end
    end
end

local function ForEachAura(button, filter, func)
    ForEachAuraHelper(button, func, GetAuraSlots(button.states.displayedUnit, filter))
end

--- Midnight 12.0.0+: GetAuraSlots() liefert bei geheimen Auren KEINE Secret Values,
--- sondern wirft:
---   "GetAuraSlots(): Auras cannot be accessed when secret while tainted by 'Cell'"
--- Da UnitButton_UpdateBuffs/-Debuffs die Indikatoren VOR dem Einlesen ausblenden
--- (ResetCustomIndicators), blieb bei jedem solchen Wurf alles leer -- und weil nach
--- Kampfende kein UNIT_AURA mehr feuert, dauerhaft. Deshalb vorher pruefen und den
--- bisherigen Stand stehen lassen, statt ihn zu loeschen.
--- Sind die Auren gesperrt, friert die Anzeige auf dem letzten Stand ein.
--- Fuer einen Heiler ist das gefaehrlich: ein stehender Erneuerungs-Timer
--- behauptet "liegt noch drauf", obwohl die Aura laengst abgelaufen sein kann.
--- Deshalb den Indikatorbereich sichtbar abdunkeln, solange nicht gelesen
--- werden kann -- lieber ein erkennbar veralteter Stand als ein falscher.
local function SetAuraStale(button, stale)
    local f = button.widgets and button.widgets.indicatorFrame
    if not f then return end
    if stale then
        if not button._aurasStale then
            button._aurasStale = true
            f:SetAlpha(0.75)
        end
    elseif button._aurasStale then
        button._aurasStale = false
        f:SetAlpha(1)
    end
end

-- C_Secrets.ShouldAurasBeSecret() sagt den Sperrzustand exakt voraus.
-- Gemessen mit /fdiag wann: die Sperre faellt ausnahmslos mit
-- InCombatLockdown() zusammen, innerhalb einer Zehntelsekunde.
-- Die Abfrage ist billiger und ehrlicher als ein provozierter
-- Fehlversuch, deshalb steht sie hier vorn.
local ShouldAurasBeSecret = C_Secrets and C_Secrets.ShouldAurasBeSecret

local function AurasReadable(unit, filter)
    if not unit then return false end
    if ShouldAurasBeSecret then
        local ok, geheim = pcall(ShouldAurasBeSecret)
        if ok and geheim then return false end
    end
    -- Zuerst die offizielle Abfrage, die Blizzard dafuer vorsieht:
    -- GetRestrictedActionStatus(Enum.RestrictedActionType.SecretAuras).
    -- Sie liefert einen NICHT geheimen Boolean und kostet keinen Fehlversuch.
    -- Cell kennt sie als F.IsAuraRestricted(), benutzt sie im Scan-Pfad aber
    -- nirgends -- auch die Retail-Fassung nicht.
    if F.IsAuraRestricted and F.IsAuraRestricted() then return false end
    -- Rueckfall: auf Forever wirft der Zugriff auch dann, wenn die Abfrage
    -- nichts meldet. Deshalb zusaetzlich einen echten Versuch wagen.
    return (pcall(GetAuraSlots, unit, filter))
end

-------------------------------------------------
-- ForEachAuraCache
-------------------------------------------------
local function ForEachAuraCache(button, filter, func)
    if filter == "HARMFUL" then
        for auraInstanceID, aura in next, button._debuffs_cache do
            func(button, aura)
        end
    elseif filter == "HELPFUL" then
        for auraInstanceID, aura in next, button._buffs_cache do
            func(button, aura)
        end
    end
end

-------------------------------------------------
-- UpdateAuraRefreshState
-------------------------------------------------
local function UpdateAuraRefreshState(auraInfo)
    if Cell.vars.iconAnimation == "duration" then
        local timeIncreased, countIncreased
        if Cell.isMidnight and (
            not F.IsValueNonSecret(auraInfo.expirationTime)
            or not F.IsValueNonSecret(auraInfo.oldExpirationTime)
            or not F.IsValueNonSecret(auraInfo.applications)
            or not F.IsValueNonSecret(auraInfo.oldApplications)
        ) then
            -- One or more fields are secret: can't do arithmetic/comparison (Midnight 12.0.0+)
            timeIncreased = false
            countIncreased = false
        else
            timeIncreased = auraInfo.oldExpirationTime and ((auraInfo.expirationTime or 0) - auraInfo.oldExpirationTime >= 0.5) or false
            countIncreased = auraInfo.oldApplications and (auraInfo.applications > auraInfo.oldApplications) or false
        end
        auraInfo.refreshing = timeIncreased or countIncreased
    elseif Cell.vars.iconAnimation == "stack" then
        if Cell.isMidnight and (
            not F.IsValueNonSecret(auraInfo.applications)
            or not F.IsValueNonSecret(auraInfo.oldApplications)
        ) then
            -- Secret applications: can't compare (Midnight 12.0.0+)
            auraInfo.refreshing = false
        else
            auraInfo.refreshing = auraInfo.oldApplications and (auraInfo.applications > auraInfo.oldApplications) or false
        end
    else
        auraInfo.refreshing = false
    end

    auraInfo.oldExpirationTime = nil
    auraInfo.oldApplications = nil
end

-------------------------------------------------
-- debuffs
-------------------------------------------------
-- cleuAuras
-- local cleuUnits = {}

-- NOTE: Weakened Soul has been removed in Dragonflight
-- won't show if not a priest, otherwise show mine only
-- local function FilterWeakenedSoul(spellId, caster)
--     if spellId ~= 6788 then return true end

--     if not Cell.vars.playerClassID == 5 then return end
--     return caster == "player"
-- end

local function ResetDebuffVars(self)
    self._debuffs.resurrectionFound = false
    self._debuffs.crowdControlsFound = 0

    self.states.BGOrb = nil -- TODO: move to _debuffs
end

local function HandleDebuff(self, auraInfo)
    local auraInstanceID = auraInfo.auraInstanceID
    local name = auraInfo.name
    -- auraInfo.icon may be a secret fileID on Midnight 12.0.0+
    -- SetTexture() accepts secret numbers, so this works as-is
    local icon = auraInfo.icon
    local count = auraInfo.applications
    -- Midnight 12.0.0+: dispelName may be secret (truthy, so `or ""` won't help); sanitize it
    local debuffType = (auraInfo.dispelName and (not issecretvalue or not issecretvalue(auraInfo.dispelName))) and auraInfo.dispelName or ""
    local expirationTime = auraInfo.expirationTime or 0
    local duration = auraInfo.duration
    -- Midnight 12.0.0+: expirationTime and duration may be secret even when spellId is not.
    -- Guard per-field: non-secret temporal fields get proper duration/cooldown display.
    local start
    if F.IsValueNonSecret(expirationTime) and F.IsValueNonSecret(duration) then
        start = expirationTime - duration
    else
        start = 0
        duration = 0
    end
    local source = auraInfo.sourceUnit
    local spellId = auraInfo.spellId
    -- local attribute = auraInfo.points[1] -- UnitAura:arg16

    auraInfo.refreshing = false

    -- check Bleed
    -- On Midnight in restricted context, spellId may be secret; I.CheckDebuffType guards internally
    debuffType = I.CheckDebuffType(debuffType, spellId)

    if duration then
        UpdateAuraRefreshState(auraInfo)
        self._debuffs_cache[auraInstanceID] = auraInfo

        local isBig = false
        local isBlacklisted = false
        local isDispelBlacklisted = false
        if F.IsAuraNonSecret(auraInfo) then
            isBig = spellId and Cell.vars.bigDebuffs[spellId] or false
            isBlacklisted = spellId and Cell.vars.debuffBlacklist[spellId] or false
            isDispelBlacklisted = spellId and Cell.vars.dispelBlacklist[spellId] or false
        end

        if enabledIndicators["debuffs"] and not isBlacklisted then
            -- all debuffs / only dispellableByMe
            if not Schalter(self)["debuffs"] or I.CanDispel(debuffType) then
                if isBig then
                    self._debuffs_big[auraInstanceID] = true
                else
                    self._debuffs_normal[auraInstanceID] = true
                end
            end
        end

        -- user created indicators
        I.UpdateCustomIndicators(self, auraInfo)

        -- prepare raidDebuffs
        local order = I.GetDebuffOrder(name, spellId, count)
        if Aktiv(self, "raidDebuffs") and order then
            auraInfo.raidDebuffOrder = order
            tinsert(self._debuffs_raid, auraInstanceID)

            if not Schalter(self)["raidDebuffs"] then -- glow all
                local glowType, glowOptions = I.GetDebuffGlow(name, spellId, count)
                if glowType and glowType ~= "None" then
                    auraInfo.raidDebuffGlowType = glowType
                    auraInfo.raidDebuffGlowOptions = glowOptions
                    self._debuffs_glow_current[glowType] = glowOptions
                end
            end
        end

        if enabledIndicators["dispels"] and debuffType and debuffType ~= "" then
            -- all dispels / only dispellableByMe
            if not Schalter(self)["dispels"]["dispellableByMe"] or I.CanDispel(debuffType) then
                if Schalter(self)["dispels"][debuffType] then
                    if isDispelBlacklisted then
                        -- no highlight
                        self._debuffs_dispel[debuffType] = false
                    else
                        self._debuffs_dispel[debuffType] = true
                    end
                end
            end
        end

        -- crowdControls
        if enabledIndicators["crowdControls"] and I.IsCrowdControls(name, spellId) and self._debuffs.crowdControlsFound < indicatorNums["crowdControls"] then
            self._debuffs.crowdControlsFound = self._debuffs.crowdControlsFound + 1
            self.indicators.crowdControls[self._debuffs.crowdControlsFound]:SetCooldown(start, duration, debuffType, icon, count, auraInfo.refreshing)
            -- remove from debuffs
            self._debuffs_big[auraInstanceID] = nil
            self._debuffs_normal[auraInstanceID] = nil
        end

        -- Per-aura check: only compare spellId if non-secret
        if F.IsAuraNonSecret(auraInfo) then
            -- resurrections: å›¾è…¾å¤ç”Ÿ/å¤ç”Ÿ
            if spellId == 255234 or spellId == 225080 then
                -- NOTE: this rez lasts longer than the debuff
                self._debuffs.resurrectionFound = true
                self.states.hasRezDebuff = true
            end

            -- BG orbs
            if spellId == 121164 then
                self.states.BGOrb = "blue"
            elseif spellId == 121175 then
                self.states.BGOrb = "purple"
            elseif spellId == 121176 then
                self.states.BGOrb = "green"
            elseif spellId == 121177 then
                self.states.BGOrb = "orange"
            end
        end
    end
end

local RAID_DEBUFFS_GLOW_TYPES = {"Normal", "Pixel", "Shine", "Proc"}

local function UnitButton_UpdateDebuffs(self, isFullUpdate)
    local unit = self.states.displayedUnit

    -- Siehe UnitButton_UpdateBuffs: bei gesperrter API speist die
    -- Buchfuehrung dieselbe Logik. Fuer Debuffs traegt sie allerdings nur,
    -- was bei Kampfbeginn schon lag -- neue fremde Debuffs kann sie nicht
    -- sehen, seit das Kampflog in 12.0 fuer Addons zu ist.
    local lesbar = AurasReadable(unit, "HARMFUL")
    SetAuraStale(self, not lesbar)

    ResetDebuffVars(self)
    I.ResetCustomIndicators(self, "debuff")

    if lesbar then
        if isFullUpdate then
            wipe(self._debuffs_cache)
            ForEachAura(self, "HARMFUL", HandleDebuff)
        else
            ForEachAuraCache(self, "HARMFUL", HandleDebuff)
        end
    elseif Cell.ledger then
        wipe(self._debuffs_cache)
        Cell.ledger.ForEach(unit, "HARMFUL", function(auraInfo)
            HandleDebuff(self, auraInfo)
        end)
    end

    if not self._debuffs.resurrectionFound then
        self.states.hasRezDebuff = nil
    end

    local startIndex = 1

    -- update raid debuffs
    -- if self._debuffs.raidDebuffsFound or cleuUnits[unit] then
    if self._debuffs_raid[1] then
        self.indicators.raidDebuffs:Show()

        -- cleuAuras
        -- local offset = 0
        -- if cleuUnits[unit] then
        --     offset = 1
        --     startIndex = startIndex + 1
        -- end

        -- sort indices
        sort(self._debuffs_raid, function(a, b)
            return self._debuffs_cache[a]["raidDebuffOrder"] < self._debuffs_cache[b]["raidDebuffOrder"]
        end)

        -- show
        local topAuraInstanceID
        -- for i = 1+offset, indicatorNums["raidDebuffs"] do
        for i = 1, indicatorNums["raidDebuffs"] do
            local auraInstanceID = self._debuffs_raid[i]
            if auraInstanceID then
                local auraInfo = self._debuffs_cache[auraInstanceID]
                if auraInfo then
                    local rdStart, rdDur
                    if F.IsValueNonSecret(auraInfo.expirationTime) and F.IsValueNonSecret(auraInfo.duration) then
                        rdStart = (auraInfo.expirationTime or 0) - auraInfo.duration
                        rdDur = auraInfo.duration
                    else
                        rdStart = 0
                        rdDur = 0
                    end
                    self.indicators.raidDebuffs[i]:SetCooldown(
                        rdStart,
                        rdDur,
                        (auraInfo.dispelName and (not issecretvalue or not issecretvalue(auraInfo.dispelName))) and auraInfo.dispelName or "",
                        auraInfo.icon,
                        auraInfo.applications,
                        auraInfo.refreshing,
                        I.IsDebuffUseElapsedTime(auraInfo.name, auraInfo.spellId)
                    )
                    self.indicators.raidDebuffs[i].auraInstanceID = auraInstanceID -- NOTE: for tooltip
                    startIndex = startIndex + 1
                    -- remove from debuffs
                    self._debuffs_big[auraInstanceID] = nil
                    self._debuffs_normal[auraInstanceID] = nil

                    if i == 1 then -- top
                        topAuraInstanceID = auraInstanceID
                    end
                end
            end
        end

        -- if cleuUnits[unit] then
        --     self.indicators.raidDebuffs[1]:SetCooldown(cleuUnits[unit][1], cleuUnits[unit][2], "cleu", cleuUnits[unit][3], 1)
        --     topGlowType, topGlowOptions = unpack(CellDB["cleuGlow"])
        -- end

        -- update raidDebuffs
        self.indicators.raidDebuffs:UpdateSize(startIndex - 1)
        for i = startIndex, 3 do
            self.indicators.raidDebuffs[i].auraInstanceID = nil
        end

        -- update glow
        if not Schalter(self)["raidDebuffs"] then
            -- to make sure top glow has highest priority
            local topGlowType, topGlowOptions = self._debuffs_cache[topAuraInstanceID]["raidDebuffGlowType"], self._debuffs_cache[topAuraInstanceID]["raidDebuffGlowOptions"]
            if topGlowType and topGlowType ~= "None" then
                self._debuffs_glow_current[topGlowType] = topGlowOptions
            end
            for t, o in next, self._debuffs_glow_current do
                self.indicators.raidDebuffs:ShowGlow(t, o, true)
            end
            for _, t in next, RAID_DEBUFFS_GLOW_TYPES do
                if not self._debuffs_glow_current[t] then
                    self.indicators.raidDebuffs:HideGlow(t)
                end
            end
            wipe(self._debuffs_glow_current)
        else
            self.indicators.raidDebuffs:ShowGlow(
                I.GetDebuffGlow(
                    self._debuffs_cache[topAuraInstanceID]["name"],
                    self._debuffs_cache[topAuraInstanceID]["spellId"],
                    self._debuffs_cache[topAuraInstanceID]["applications"]
                )
            )
        end
    else
        self.indicators.raidDebuffs:Hide()
    end

    -- update debuffs
    startIndex = 1
    if enabledIndicators["debuffs"] then
        -- bigDebuffs first
        for auraInstanceID in next, self._debuffs_big do
            local auraInfo = self._debuffs_cache[auraInstanceID]
            if auraInfo and startIndex <= indicatorNums["debuffs"] then
                -- start, duration, debuffType, texture, count
                local bStart, bDur
                if F.IsValueNonSecret(auraInfo.expirationTime) and F.IsValueNonSecret(auraInfo.duration) then
                    bStart = (auraInfo.expirationTime or 0) - auraInfo.duration
                    bDur = auraInfo.duration
                else
                    bStart = 0
                    bDur = 0
                end
                self.indicators.debuffs[startIndex]:SetCooldown(bStart, bDur, (auraInfo.dispelName and (not issecretvalue or not issecretvalue(auraInfo.dispelName))) and auraInfo.dispelName or "", auraInfo.icon, auraInfo.applications, auraInfo.refreshing, true)
                self.indicators.debuffs[startIndex].auraInstanceID = auraInstanceID -- NOTE: for tooltip
                self.indicators.debuffs[startIndex].spellId = auraInfo.spellId -- NOTE: for blacklist
                startIndex = startIndex + 1
            elseif startIndex > indicatorNums["debuffs"] then
                break
            end
        end
        -- then normal debuffs
        for auraInstanceID in next, self._debuffs_normal do
            local auraInfo = self._debuffs_cache[auraInstanceID]
            if auraInfo and startIndex <= indicatorNums["debuffs"] then
                -- start, duration, debuffType, texture, count
                local nStart, nDur
                if F.IsValueNonSecret(auraInfo.expirationTime) and F.IsValueNonSecret(auraInfo.duration) then
                    nStart = (auraInfo.expirationTime or 0) - auraInfo.duration
                    nDur = auraInfo.duration
                else
                    nStart = 0
                    nDur = 0
                end
                self.indicators.debuffs[startIndex]:SetCooldown(nStart, nDur, (auraInfo.dispelName and (not issecretvalue or not issecretvalue(auraInfo.dispelName))) and auraInfo.dispelName or "", auraInfo.icon, auraInfo.applications, auraInfo.refreshing)
                self.indicators.debuffs[startIndex].auraInstanceID = auraInstanceID -- NOTE: for tooltip
                self.indicators.debuffs[startIndex].spellId = auraInfo.spellId -- NOTE: for blacklist
                startIndex = startIndex + 1
            elseif startIndex > indicatorNums["debuffs"] then
                break
            end
        end
    end

    -- update debuffs
    self.indicators.debuffs:UpdateSize(startIndex - 1)
    for i = startIndex, 10 do
        self.indicators.debuffs[i].auraInstanceID = nil
        self.indicators.debuffs[i].spellId = nil
    end

    -- update dispels
    if F.UnitInGroup(unit) or UnitIsFriend("player", unit) then
        self.indicators.dispels:SetDispels(self._debuffs_dispel)
    end

    -- update crowdControls
    self.indicators.crowdControls:UpdateSize(self._debuffs.crowdControlsFound)

    -- user created indicators
    I.ShowCustomIndicators(self, "debuff")

    wipe(self._debuffs_normal)
    wipe(self._debuffs_big)
    wipe(self._debuffs_dispel)
    wipe(self._debuffs_raid)
end

-------------------------------------------------
-- buffs
-------------------------------------------------
local function ResetBuffVars(self)
    self._buffs.defensiveFound = 0
    self._buffs.externalFound = 0
    self._buffs.allFound = 0
    self._buffs.tankActiveMitigationFound = false
    self._buffs.drinkingFound = false

    self.states.BGFlag = nil -- TODO: move to _buffs
end

local function HandleBuff(self, auraInfo)
    local unit = self.states.displayedUnit

    local auraInstanceID = auraInfo.auraInstanceID
    local name = auraInfo.name
    -- auraInfo.icon may be a secret fileID on Midnight 12.0.0+
    -- SetTexture() accepts secret numbers, so this works as-is
    local icon = auraInfo.icon
    local count = auraInfo.applications
    -- local debuffType = auraInfo.isHarmful and auraInfo.dispelName
    local expirationTime = auraInfo.expirationTime or 0
    local duration = auraInfo.duration
    -- Midnight 12.0.0+: expirationTime and duration may be secret even when spellId is not.
    -- Guard per-field: non-secret temporal fields get proper duration/cooldown display.
    local start
    if F.IsValueNonSecret(expirationTime) and F.IsValueNonSecret(duration) then
        start = expirationTime - duration
    else
        start = 0
        duration = 0
    end
    local source = auraInfo.sourceUnit
    local spellId = auraInfo.spellId
    -- local attribute = auraInfo.points[1] -- UnitAura:arg16

    auraInfo.refreshing = false

    if duration then
        UpdateAuraRefreshState(auraInfo)
        self._buffs_cache[auraInstanceID] = auraInfo

        -- defensiveCooldowns
        if enabledIndicators["defensiveCooldowns"] and I.IsDefensiveCooldown(name, spellId) and self._buffs.defensiveFound < indicatorNums["defensiveCooldowns"] then
            self._buffs.defensiveFound = self._buffs.defensiveFound + 1
            -- start, duration, debuffType, texture, count, refreshing
            self.indicators.defensiveCooldowns[self._buffs.defensiveFound]:SetCooldown(start, duration, nil, icon, count, auraInfo.refreshing)
        end

        -- externalCooldowns
        if enabledIndicators["externalCooldowns"] and I.IsExternalCooldown(name, spellId, source, unit) and self._buffs.externalFound < indicatorNums["externalCooldowns"] then
            self._buffs.externalFound = self._buffs.externalFound + 1
            -- start, duration, debuffType, texture, count, refreshing
            self.indicators.externalCooldowns[self._buffs.externalFound]:SetCooldown(start, duration, nil, icon, count, auraInfo.refreshing)
        end

        -- allCooldowns
        if enabledIndicators["allCooldowns"] and (I.IsExternalCooldown(name, spellId, source, unit) or I.IsDefensiveCooldown(name, spellId)) and self._buffs.allFound < indicatorNums["allCooldowns"] then
            self._buffs.allFound = self._buffs.allFound + 1
            -- start, duration, debuffType, texture, count, refreshing
            self.indicators.allCooldowns[self._buffs.allFound]:SetCooldown(start, duration, nil, icon, count, auraInfo.refreshing)
        end

        -- tankActiveMitigation
        -- Name mitgeben: auf Forever hat jeder Rang eine eigene ID, der
        -- Namensabgleich trifft deshalb alle Raenge (wie bei den Buffs).
        if Aktiv(self, "tankActiveMitigation") and I.IsTankActiveMitigation(spellId, name) then
            self.indicators.tankActiveMitigation:SetCooldown(start, duration)
            self._buffs.tankActiveMitigationFound = true
        end

        -- drinking
        if enabledIndicators["statusText"] and I.IsDrinking(name) then
            if not self.indicators.statusText:GetStatus() then
                self.indicators.statusText:SetStatus("DRINKING")
                self.indicators.statusText:Show()
            end
            self._buffs.drinkingFound = true
        end

        -- user created indicators
        I.UpdateCustomIndicators(self, auraInfo)

        -- Per-aura check: only compare spellId if non-secret
        if F.IsAuraNonSecret(auraInfo) then
            -- check BG flags for statusIcon
            if spellId == 156621 then
                self.states.BGFlag = "alliance"
            elseif spellId == 156618 then
                self.states.BGFlag = "horde"
            end
        end
    end
end

local function UnitButton_UpdateBuffs(self, isFullUpdate)
    local unit = self.states.displayedUnit

    -- Sind die Auren lesbar, wird gelesen. Sind sie gesperrt (Forever, im
    -- Kampf), speist die Buchfuehrung dieselbe Logik mit nachgefuehrten
    -- Eintraegen -- statt die Anzeige einzufrieren oder zu leeren.
    local lesbar = AurasReadable(unit, "HELPFUL")
    SetAuraStale(self, not lesbar)

    ResetBuffVars(self)
    I.ResetCustomIndicators(self, "buff")

    if lesbar then
        if isFullUpdate then
            wipe(self._buffs_cache)
            ForEachAura(self, "HELPFUL", HandleBuff)
        else
            ForEachAuraCache(self, "HELPFUL", HandleBuff)
        end
    elseif Cell.ledger then
        wipe(self._buffs_cache)
        Cell.ledger.ForEach(unit, "HELPFUL", function(auraInfo)
            HandleBuff(self, auraInfo)
        end)
    end

    -- check Mirror Image
    if self._mirror_image and I.IsDefensiveCooldown(55342) then -- exists and enabled
        if self._buffs.defensiveFound < indicatorNums["defensiveCooldowns"] then
            self._buffs.defensiveFound = self._buffs.defensiveFound + 1
            self.indicators.defensiveCooldowns[self._buffs.defensiveFound]:SetCooldown(self._mirror_image, 40, nil, 135994, 0)
        end
        if self._buffs.allFound < indicatorNums["allCooldowns"] then
            self._buffs.allFound = self._buffs.allFound + 1
            self.indicators.allCooldowns[self._buffs.allFound]:SetCooldown(self._mirror_image, 40, nil, 135994, 0)
        end
    end

    -- check Mass Barrier (self)
    if self._mass_barrier and I.IsExternalCooldown(414660) then -- exists and enabled
        if self._buffs.externalFound < indicatorNums["externalCooldowns"] then
            self._buffs.externalFound = self._buffs.externalFound + 1
            self.indicators.externalCooldowns[self._buffs.externalFound]:SetCooldown(self._mass_barrier, 60, nil, self._mass_barrier_icon, 0)
        end
        if self._buffs.allFound < indicatorNums["allCooldowns"] then
            self._buffs.allFound = self._buffs.allFound + 1
            self.indicators.allCooldowns[self._buffs.allFound]:SetCooldown(self._mass_barrier, 60, nil, self._mass_barrier_icon, 0)
        end
    end

    -- update defensiveCooldowns
    self.indicators.defensiveCooldowns:UpdateSize(self._buffs.defensiveFound)

    -- update externalCooldowns
    self.indicators.externalCooldowns:UpdateSize(self._buffs.externalFound)

    -- update allCooldowns
    self.indicators.allCooldowns:UpdateSize(self._buffs.allFound)

    -- hide tankActiveMitigation
    if not self._buffs.tankActiveMitigationFound then
        self.indicators.tankActiveMitigation:Hide()
    end

    -- hide drinking
    if not self._buffs.drinkingFound and self.indicators.statusText:GetStatus() == "DRINKING" then
        -- self.indicators.statusText:Hide()
        self.indicators.statusText:SetStatus()
    end

    -- user created indicators
    I.ShowCustomIndicators(self, "buff")
end

-------------------------------------------------
-- aura tables
-------------------------------------------------
local function InitAuraTables(self)
    -- vars
    self._buffs = {}
    self._debuffs = {}

    -- for icon animation only
    self._buffs_cache = {}
    self._debuffs_cache = {}
    self._missing_auras = {}

    -- debuffs
    self._debuffs_normal = {} -- [auraInstanceID] = refreshing
    self._debuffs_big = {} -- [auraInstanceID] = refreshing
    self._debuffs_dispel = {} -- [debuffType] = true/false
    self._debuffs_raid = {} -- {id1, id2, ...}
    self._debuffs_glow_current = {}
end

local function ResetAuraTables(self)
    wipe(self._buffs_cache)
    wipe(self._debuffs_cache)
    wipe(self._missing_auras)

    -- debuffs
    wipe(self._debuffs_normal)
    wipe(self._debuffs_big)
    wipe(self._debuffs_dispel)
    wipe(self._debuffs_raid)

    -- raid debuffs glow
    wipe(self._debuffs_glow_current)
    if self.indicators.raidDebuffs then
        self.indicators.raidDebuffs:HideGlow()
    end

    self._mirror_image = nil
    self._mass_barrier = nil
    self._mass_barrier_icon = nil
end

-------------------------------------------------
-- check auras using CLEU
-- NOTE: COMBAT_LOG_EVENT_UNFILTERED is unavailable on Midnight (12.0.0+).
-- CheckCLEURequired has been removed; the cleu frame is guarded below.
-------------------------------------------------
local cleu = CreateFrame("Frame")

local function UpdateMirrorImage(b, event)
    if event == "SPELL_AURA_APPLIED" then
        b._mirror_image = GetTime()
    elseif event == "SPELL_AURA_REMOVED" then
        b._mirror_image = nil
    end
    if b._indicatorsReady then
        UnitButton_UpdateBuffs(b, false) -- should be no full update needed, indicator update is done
    end
end

local SelfBarriers = {
    [11426] = true, -- å¯’å†°æŠ¤ä½“ (self)
    [235313] = true, -- çƒˆç„°æŠ¤ä½“ (self)
    [235450] = true, -- æ£±å…‰æŠ¤ä½“ (self)
}

local function UpdateMassBarrier(b, event)
    if event == "SPELL_CAST_SUCCESS" then
        b._mass_barrier = GetTime()
        local info = LGI:GetCachedInfo(b.states.guid)
        if info then
            if info.specId == 62 then -- Arcane
                b._mass_barrier_icon = 135991
            elseif info.specId == 63 then -- Fire
                b._mass_barrier_icon = 132221
            elseif info.specId == 64 then -- Frost
                b._mass_barrier_icon = 135988
            else
                b._mass_barrier_icon = 1723997
            end
        end
    elseif event == "SPELL_AURA_REMOVED" then
        b._mass_barrier = nil
        b._mass_barrier_icon = nil
    end
    if b._indicatorsReady then
        UnitButton_UpdateBuffs(b, false) -- should be no full update needed, indicator update is done
    end
end

-- CLEU-based indicator tracking (mirror image, mass barrier).
-- Unavailable on Midnight (12.0.0+); guarded by Cell.isMidnight.
if not Cell.isMidnight then
    cleu:SetScript("OnEvent", function()
        local _, subEvent, _, sourceGUID, _, sourceFlags, _, _, _, destFlags, _, spellId = CombatLogGetCurrentEventInfo()

        -- mirror image
        if spellId == 55342 and F.IsFriend(sourceFlags) then
            F.HandleUnitButton("guid", sourceGUID, UpdateMirrorImage, subEvent)
        end

        -- mass barrier (self), SPELL_CAST_SUCCESS
        if spellId == 414660 and F.IsFriend(sourceFlags) then
            F.HandleUnitButton("guid", sourceGUID, UpdateMassBarrier, "SPELL_CAST_SUCCESS")
        end
        if (subEvent == "SPELL_AURA_REMOVED" or subEvent == "SPELL_AURA_REFRESH") and SelfBarriers[spellId] and F.IsFriend(sourceFlags) then
            F.HandleUnitButton("guid", sourceGUID, UpdateMassBarrier, "SPELL_AURA_REMOVED")
        end
    end)
end

-------------------------------------------------
-- functions
-------------------------------------------------
UnitButton_UpdateAuras = function(self, updateInfo)
    if not self._indicatorsReady then return end

    local unit = self.states.displayedUnit
    if not unit then return end

    -- Midnight 12.0.0+: updateInfo.isFullUpdate ist im Kampf ein GEHEIMER Boolean.
    -- Ein 'if' darauf wirft, bricht UnitButton_UpdateAuras ab und die Indikatoren
    -- werden nie mehr aufgefrischt. Nicht lesbar -> sicherheitshalber alles neu einlesen.
    local isFullUpdate
    if not updateInfo then
        isFullUpdate = true
    elseif issecretvalue and issecretvalue(updateInfo.isFullUpdate) then
        isFullUpdate = true
    else
        isFullUpdate = updateInfo.isFullUpdate
    end

    if isFullUpdate then
        -- full update
        UnitButton_UpdateBuffs(self, true)
        UnitButton_UpdateDebuffs(self, true)
    else
        -- Classification via isHelpful/isHarmful is always safe; temporal fields are guarded at read sites.
        local buffsChanged, debuffsChanged
        wipe(self._missing_auras)

        if updateInfo.addedAuras then
            for _, aura in next, updateInfo.addedAuras do
                if aura.isHelpful then
                    buffsChanged = true
                    self._buffs_cache[aura.auraInstanceID] = aura
                end
                if aura.isHarmful then
                    debuffsChanged = true
                    self._debuffs_cache[aura.auraInstanceID] = aura
                end
            end
        end

        if updateInfo.updatedAuraInstanceIDs then
            local aura
            -- auraInstanceID is NOT secret and is safe to use as table key
            for _, auraInstanceID in next, updateInfo.updatedAuraInstanceIDs do
                if self._buffs_cache[auraInstanceID] then
                    buffsChanged = true
                    aura = GetAuraDataByAuraInstanceID(unit, auraInstanceID)
                    if aura then
                        if F.IsAuraNonSecret(aura) then
                            -- Sanitize cached values: they may be secret even if new aura's spellId is not
                            local cachedExp = self._buffs_cache[auraInstanceID].expirationTime
                            local cachedApp = self._buffs_cache[auraInstanceID].applications
                            aura.oldExpirationTime = (cachedExp and F.IsValueNonSecret(cachedExp)) and cachedExp or 0
                            aura.oldApplications = (cachedApp and F.IsValueNonSecret(cachedApp)) and cachedApp or nil
                        end
                        self._buffs_cache[auraInstanceID] = aura
                    end
                elseif self._debuffs_cache[auraInstanceID] then
                    debuffsChanged = true
                    aura = GetAuraDataByAuraInstanceID(unit, auraInstanceID)
                    if aura then
                        if F.IsAuraNonSecret(aura) then
                            -- Sanitize cached values: they may be secret even if new aura's spellId is not
                            local cachedExp = self._debuffs_cache[auraInstanceID].expirationTime
                            local cachedApp = self._debuffs_cache[auraInstanceID].applications
                            aura.oldExpirationTime = (cachedExp and F.IsValueNonSecret(cachedExp)) and cachedExp or 0
                            aura.oldApplications = (cachedApp and F.IsValueNonSecret(cachedApp)) and cachedApp or nil
                        end
                        self._debuffs_cache[auraInstanceID] = aura
                    end
                else
                    aura = GetAuraDataByAuraInstanceID(unit, auraInstanceID)
                    if aura then
                        self._missing_auras[auraInstanceID] = aura
                    end
                end
            end
        end

        if updateInfo.removedAuraInstanceIDs then
            for _, auraInstanceID in next, updateInfo.removedAuraInstanceIDs do
                if self._buffs_cache[auraInstanceID] then
                    self._buffs_cache[auraInstanceID] = nil
                    buffsChanged = true
                elseif self._debuffs_cache[auraInstanceID] then
                    self._debuffs_cache[auraInstanceID] = nil
                    debuffsChanged = true
                else
                    self._missing_auras[auraInstanceID] = nil
                end
            end
        end

        if next(self._missing_auras) then
            for _, aura in next, self._missing_auras do
                if F.IsAuraNonSecret(aura) then
                    if aura.isHelpful then
                        buffsChanged = true
                        self._buffs_cache[aura.auraInstanceID] = aura
                    elseif aura.isHarmful then
                        debuffsChanged = true
                        self._debuffs_cache[aura.auraInstanceID] = aura
                    end
                end
                -- Secret missing auras are silently dropped â€” they'll be
                -- picked up on the next full update if needed
            end
        end

        if buffsChanged then UnitButton_UpdateBuffs(self) end
        if debuffsChanged then UnitButton_UpdateDebuffs(self) end
    end

    I.UpdateStatusIcon(self)
end

-- Updates the health prediction calculator for a button (Midnight 12.0.0+)
local function UnitButton_UpdateCalculator(self)
    local unit = self.states.displayedUnit
    if not unit then return end
    local calc = self.widgets.healthCalculator
    if not calc then return end
    -- Forever: UnitGetDetailedHealPrediction ist eine 12.0-API. Sie ist dort
    -- vorhanden, aber der Aufruf wird abgesichert, damit ein Fehlen nicht den
    -- gesamten Lebensbalken-Pfad reisst.
    if not UnitGetDetailedHealPrediction then return end
    pcall(UnitGetDetailedHealPrediction, unit, "player", calc)
end

local function UnitButton_UpdateHealthStates(self, diff)
    local unit = self.states.displayedUnit

    if Cell.isMidnight and self.widgets.healthCalculator then
        -- MIDNIGHT PATH: use calculator â€" no arithmetic on secrets
        UnitButton_UpdateCalculator(self)
        -- Store healthPercent for color logic.
        -- GetCurrentHealthPercent() returns a secret value inside PvP instances —
        -- Lua comparisons on secrets throw errors. Use it only when non-secret.
        local hpPct = self.widgets.healthCalculator:GetCurrentHealthPercent()
        if F.IsValueNonSecret(hpPct) then
            self.states.healthPercent = hpPct
            self.states.healthPercentSecret = false
        else
            -- Secret: default to 0 so F.GetHealthBarColor won't trigger fullColor (which checks == 1).
            -- class_color / class_color_dark modes don't use percent, so they still work.
            -- Der Merker sagt UpdateHealthColor, dass die Schwellenwert-Modi
            -- und die Vollgesundheitsfarbe ueber Farbkurven laufen muessen.
            self.states.healthPercent = 0
            self.states.healthPercentSecret = true
        end
        -- Death detection uses non-secret boolean
        self.states.wasDead = self.states.isDead
        self.states.isDead = UnitIsDeadOrGhost(unit) or false
        -- Fallback: use UnitIsDeadOrGhost which is always non-secret
        self.states.wasDeadOrGhost = self.states.isDeadOrGhost
        self.states.isDeadOrGhost = UnitIsDeadOrGhost(unit) or false

        -- Health text: use calculator secret values
        if Aktiv(self, "healthText") then
            local calc = self.widgets.healthCalculator
            local health = calc:GetCurrentHealth()
            local maxHealth = calc:GetMaximumHealth()
            local totalAbsorbs = calc:GetTotalDamageAbsorbs()
            local healAbsorbs = calc:GetTotalHealAbsorbs()
            -- Pass calc so SetValue can route through Midnight curve/format methods when values are secret.
            self.indicators.healthText:SetValue(health, maxHealth, totalAbsorbs, healAbsorbs, calc)
            self.indicators.healthText:Show()
        else
            self.indicators.healthText:Hide()
        end

        -- Fire death-state change callbacks
        if self.states.wasDead ~= self.states.isDead then
            UnitButton_UpdateStatusText(self)
            I.UpdateStatusIcon_Resurrection(self)
            if not self.states.isDead then
                self.states.hasSoulstone = nil
                I.UpdateStatusIcon(self)
            end
        end
        if self.states.wasDeadOrGhost ~= self.states.isDeadOrGhost then
            I.UpdateStatusIcon_Resurrection(self)
            UnitButton_UpdateHealthColor(self)
        end
    else
        -- CLASSIC/PRE-MIDNIGHT PATH: original logic preserved
        local health = UnitHealth(unit) + (diff or 0)
        local healthMax = UnitHealthMax(unit)
        health = min(health, healthMax) --! diff

        self.states.health = health
        self.states.healthMax = healthMax
        self.states.totalAbsorbs = UnitGetTotalAbsorbs(unit)
        self.states.healAbsorbs = UnitGetTotalHealAbsorbs(unit)

        if healthMax == 0 then
            self.states.healthPercent = 0
        else
            self.states.healthPercent = health / healthMax
        end

        self.states.wasDead = self.states.isDead
        self.states.isDead = health == 0
        if self.states.wasDead ~= self.states.isDead then
            UnitButton_UpdateStatusText(self)
            I.UpdateStatusIcon_Resurrection(self)
            if not self.states.isDead then
                self.states.hasSoulstone = nil
                I.UpdateStatusIcon(self)
            end
        end

        self.states.wasDeadOrGhost = self.states.isDeadOrGhost
        self.states.isDeadOrGhost = UnitIsDeadOrGhost(unit)
        if self.states.wasDeadOrGhost ~= self.states.isDeadOrGhost then
            I.UpdateStatusIcon_Resurrection(self)
            UnitButton_UpdateHealthColor(self)
        end

        if Aktiv(self, "healthText") then -- and not self.states.isDeadOrGhost then
            self.indicators.healthText:SetValue(health, healthMax, self.states.totalAbsorbs, self.states.healAbsorbs)
            self.indicators.healthText:Show()
        else
            self.indicators.healthText:Hide()
        end
    end
end

local function UnitButton_UpdatePowerStates(self)
    local unit = self.states.displayedUnit
    if not unit then return end

    self.states.power = UnitPower(unit)
    self.states.powerMax = UnitPowerMax(unit)
    -- powerMax can be secret on arena pets / enemy PvP; IsAuraRestricted misses this.
    if not (Cell.isMidnight and F.IsSecretValue and F.IsSecretValue(self.states.powerMax)) then
        if self.states.powerMax <= 0 then self.states.powerMax = 1 end
    end
end

-------------------------------------------------
-- power filter funcs
-------------------------------------------------
local function GetRole(b)
    if b.states.role and b.states.role ~= "NONE" then
        return b.states.role
    end

    local info = LGI:GetCachedInfo(b.states.guid)
    if not info then return end
    return info.role
end

ShouldShowPowerText = function(b)
    if not Aktiv(b, "powerText") then return end
    if not (b:IsVisible() or b.isPreview) then return end

    if not b.states.guid then
        return true
    end

    local class, role
    if b.states.inVehicle then
        class = "VEHICLE"
    elseif F.IsPlayer(b.states.guid) then
        class = b.states.class
        role = GetRole(b)
    elseif F.IsPet(b.states.guid) then
        class = "PET"
    elseif F.IsNPC(b.states.guid) then
        if UnitInPartyIsAI(b.states.unit) then
            class = b.states.class
            role = GetRole(b)
        else
            class = "NPC"
        end
    elseif F.IsVehicle(b.states.guid) then
        class = "VEHICLE"
    end

    if class then
        if type(Eigene(b)["powerText"][class]) == "boolean" then
            return Eigene(b)["powerText"][class]
        else
            if role then
                return Eigene(b)["powerText"][class][role]
            else
                return true -- show power if role not found
            end
        end
    end

    return true
end

ShouldShowPowerBar = function(b)
    if not (b:IsVisible() or b.isPreview) then return end
    if not b.powerSize or b.powerSize == 0 then return end

    if not b.states.guid then
        return true
    end

    local class, role
    if b.states.inVehicle then
        class = "VEHICLE"
    elseif F.IsPlayer(b.states.guid) then
        class = b.states.class
        role = GetRole(b)
    elseif F.IsPet(b.states.guid) then
        class = "PET"
    elseif F.IsNPC(b.states.guid) then
        if UnitInPartyIsAI(b.states.unit) then
            class = b.states.class
            role = GetRole(b)
        else
            class = "NPC"
        end
    elseif F.IsVehicle(b.states.guid) then
        class = "VEHICLE"
    end

    if class and Cell.vars.currentLayoutTable then
        if type(Cell.vars.currentLayoutTable["powerFilters"][class]) == "boolean" then
            return Cell.vars.currentLayoutTable["powerFilters"][class]
        else
            if role then
                return Cell.vars.currentLayoutTable["powerFilters"][class][role]
            else
                return true -- show power if role not found
            end
        end
    end

    return true
end

CheckPowerEventRegistration = function(b)
    if b:IsVisible() and not b.isPreview and (b._shouldShowPowerText or b._shouldShowPowerBar) then
        b:RegisterEvent("UNIT_POWER_FREQUENT")
        b:RegisterEvent("UNIT_MAXPOWER")
        b:RegisterEvent("UNIT_DISPLAYPOWER")
        return true
    else
        b:UnregisterEvent("UNIT_POWER_FREQUENT")
        b:UnregisterEvent("UNIT_MAXPOWER")
        b:UnregisterEvent("UNIT_DISPLAYPOWER")
        return false
    end
end

local function ShowPowerBar(b)
    b.widgets.powerBar:Show()
    b.widgets.powerBarLoss:Show()
    b.widgets.gapTexture:SetShown(CELL_BORDER_SIZE ~= 0)

    P.ClearPoints(b.widgets.healthBar)
    P.ClearPoints(b.widgets.powerBar)
    if b.orientation == "horizontal" or b.orientation == "vertical_health" then
        P.Point(b.widgets.healthBar, "TOPLEFT", b, "TOPLEFT", CELL_BORDER_SIZE, -CELL_BORDER_SIZE)
        P.Point(b.widgets.healthBar, "BOTTOMRIGHT", b, "BOTTOMRIGHT", -CELL_BORDER_SIZE, b.powerSize + CELL_BORDER_SIZE * 2)
        P.Point(b.widgets.powerBar, "TOPLEFT", b.widgets.healthBar, "BOTTOMLEFT", 0, -CELL_BORDER_SIZE)
        P.Point(b.widgets.powerBar, "BOTTOMRIGHT", b, "BOTTOMRIGHT", -CELL_BORDER_SIZE, CELL_BORDER_SIZE)
    else
        P.Point(b.widgets.healthBar, "TOPLEFT", b, "TOPLEFT", CELL_BORDER_SIZE, -CELL_BORDER_SIZE)
        P.Point(b.widgets.healthBar, "BOTTOMRIGHT", b, "BOTTOMRIGHT", -(b.powerSize + CELL_BORDER_SIZE * 2), CELL_BORDER_SIZE)
        P.Point(b.widgets.powerBar, "TOPLEFT", b.widgets.healthBar, "TOPRIGHT", CELL_BORDER_SIZE, 0)
        P.Point(b.widgets.powerBar, "BOTTOMRIGHT", b, "BOTTOMRIGHT", -CELL_BORDER_SIZE, CELL_BORDER_SIZE)
    end

    if b:IsVisible() then
        -- update now
        CheckPowerEventRegistration(b)
        UnitButton_UpdatePowerStates(b)
        UnitButton_UpdatePowerType(b)
        UnitButton_UpdatePowerMax(b)
        UnitButton_UpdatePower(b)
    end
end

local function HidePowerBar(b)
    CheckPowerEventRegistration(b)
    b.widgets.powerBar:Hide()
    b.widgets.powerBarLoss:Hide()
    b.widgets.gapTexture:Hide()

    P.ClearPoints(b.widgets.healthBar)
    P.Point(b.widgets.healthBar, "TOPLEFT", b, "TOPLEFT", CELL_BORDER_SIZE, -CELL_BORDER_SIZE)
    P.Point(b.widgets.healthBar, "BOTTOMRIGHT", b, "BOTTOMRIGHT", -CELL_BORDER_SIZE, CELL_BORDER_SIZE)
end

-------------------------------------------------
-- unit button functions
-------------------------------------------------
local function UnitButton_UpdateTarget(self)
    local unit = self.states.displayedUnit
    if not unit then return end

    -- Ohne Nachweis keine Hervorhebung: auf Midnight liefert UnitIsUnit einen
    -- geheimen Wahrheitswert, und diese Stelle laeuft bei jedem Layout ueber
    -- alle Knoepfe -- ungeschuetzt ergab das eine Flut von Fehlern.
    if KlarerBool(UnitIsUnit(unit, "target"), false) then
        if highlightEnabled then self.widgets.targetHighlight:Show() end
    else
        self.widgets.targetHighlight:Hide()
    end
end


local function CheckVehicleRoot(self, petUnit)
    if not petUnit then return end

    local playerUnit = F.GetPlayerUnit(petUnit)

    local isRoot
    for i = 1, UnitVehicleSeatCount(playerUnit) do
        local controlType, occupantName, serverName, ejectable, canSwitchSeats = UnitVehicleSeatInfo(playerUnit, i)
        local pName = UnitName(playerUnit)
        -- On Midnight 12.0.0+, UnitName() may return a secret string in instances
        -- Comparing a secret string with == will error, so guard before comparing
        if not (Cell.isMidnight and F.IsSecretValue and F.IsSecretValue(pName)) and pName == occupantName then
            isRoot = controlType == "Root"
            break
        end
    end

    self.indicators.roleIcon:SetRole(isRoot and "VEHICLE-ROOT" or "VEHICLE")
end

UnitButton_UpdateRole = function(self)
    local unit = self.states.unit
    if not unit then return end

    local role = UnitGroupRolesAssigned(unit)
    self.states.role = role

    local roleIcon = self.indicators.roleIcon
    if Aktiv(self, "roleIcon") then

        roleIcon:SetRole(role)

        --! check vehicle root
        -- Midnight 12.0.0+: guid may be secret for NPC/boss units
        if self.states.guid and not (issecretvalue and issecretvalue(self.states.guid)) and strfind(self.states.guid, "^Vehicle") and not UnitInPartyIsAI(unit) then
            CheckVehicleRoot(self, unit)
        end
    else
        roleIcon:Hide()
    end
end

UnitButton_UpdateLeader = function(self, event)
    local unit = self.states.unit
    if not unit then return end

    local leaderIcon = self.indicators.leaderIcon

    if Aktiv(self, "leaderIcon") then
        if Schalter(self)["leaderIcon"] and (InCombatLockdown() or event == "PLAYER_REGEN_DISABLED") then
            leaderIcon:Hide()
            return
        end

        local isLeader = UnitIsGroupLeader(unit)
        self.states.isLeader = isLeader
        local isAssistant = UnitIsGroupAssistant(unit) and IsInRaid()
        self.states.isAssistant = isAssistant

        leaderIcon:SetIcon(isLeader, isAssistant)
    else
        leaderIcon:Hide()
    end
end

local function UnitButton_UpdatePlayerRaidIcon(self)
    local unit = self.states.displayedUnit
    if not unit then return end

    local playerRaidIcon = self.indicators.playerRaidIcon

    local index = GetRaidTargetIndex(unit)

    if Aktiv(self, "playerRaidIcon") then
        if index then
            SetRaidTargetIconTexture(playerRaidIcon.tex, index)
            playerRaidIcon:Show()
        else
            playerRaidIcon:Hide()
        end
    else
        playerRaidIcon:Hide()
    end
end

local function UnitButton_UpdateTargetRaidIcon(self)
    local unit = self.states.displayedUnit
    if not unit then return end

    local targetRaidIcon = self.indicators.targetRaidIcon

    local index = GetRaidTargetIndex(unit.."target")

    if Aktiv(self, "targetRaidIcon") then
        if index then
            SetRaidTargetIconTexture(targetRaidIcon.tex, index)
            targetRaidIcon:Show()
        else
            targetRaidIcon:Hide()
        end
    else
        targetRaidIcon:Hide()
    end
end

local function UnitButton_UpdateReadyCheck(self)
    local unit = self.states.unit
    if not unit then return end

    local status = GetReadyCheckStatus(unit)
    self.states.readyCheckStatus = status

    if Aktiv(self, "readyCheckIcon") and status then
        -- self.widgets.readyCheckHighlight:SetVertexColor(unpack(READYCHECK_STATUS[status].c))
        -- self.widgets.readyCheckHighlight:Show()
        self.indicators.readyCheckIcon:SetStatus(status)
    else
        -- self.widgets.readyCheckHighlight:Hide()
        self.indicators.readyCheckIcon:Hide()
    end
end

local function UnitButton_FinishReadyCheck(self)
    if not Aktiv(self, "readyCheckIcon") then return end

    if self.states.readyCheckStatus == "waiting" then
        -- self.widgets.readyCheckHighlight:SetVertexColor(unpack(READYCHECK_STATUS.notready.c))
        self.indicators.readyCheckIcon:SetStatus("notready")
    end
    C_Timer.After(6, function()
        -- self.widgets.readyCheckHighlight:Hide()
        self.indicators.readyCheckIcon:Hide()
    end)
end

UnitButton_UpdatePowerText = function(self)
    if not self._shouldShowPowerText then return end

    if self.states.powerMax and self.states.power and not self.states.isDeadOrGhost then
        -- Pass the unit so the percent formatter can use UnitPowerPercent(unit, nil, true, curve)
        -- which returns a plain 0-100 value in contexts where raw UnitPower would be secret.
        self.indicators.powerText:SetValue(self.states.power, self.states.powerMax, self.states.displayedUnit)
    else
        self.indicators.powerText:Hide()
    end
end

UnitButton_UpdatePowerTextColor = function(self)
    if not self._shouldShowPowerText then return end

    local unit = self.states.displayedUnit
    if not unit then return end

    if Farben(self)["powerText"][1] == "power_color" then
        self.indicators.powerText:SetColor(F.GetPowerColor(unit))
    elseif Farben(self)["powerText"][1] == "class_color" then
        self.indicators.powerText:SetColor(F.GetUnitClassColor(unit))
    else
        self.indicators.powerText:SetColor(unpack(Farben(self)["powerText"][2]))
    end
end

UnitButton_UpdatePowerMax = function(self)
    if not (self._shouldShowPowerBar and self.states.powerMax) then return end

    -- Force native SetMinMaxValues on Midnight. SmoothStatusBarMixin caches min/max
    -- internally and its per-frame Clamp() throws if either value was ever secret,
    -- so the Smooth path is unsafe even when the current powerMax happens to be plain.
    if barAnimationType == "Smooth" and not Cell.isMidnight then
        self.widgets.powerBar:SetMinMaxSmoothedValue(0, self.states.powerMax)
    else
        self.widgets.powerBar:SetMinMaxValues(0, self.states.powerMax)
    end
end

-- weich: Aufruf aus UNIT_POWER_FREQUENT; nur dann gleitet der Balken bei "Smooth".
UnitButton_UpdatePower = function(self, weich)
    if not (self._shouldShowPowerBar and self.states.power) then return end

    -- Same reason as UpdatePowerMax: always use native SetValue on Midnight to stay
    -- off the SmoothStatusBar tick, mirroring what the health bar does in UnitButton_UpdateHealth.
    if Cell.isMidnight then
        if WEICH and weich and barAnimationType == "Smooth" then
            self.widgets.powerBar:SetValue(self.states.power, WEICH)
        else
            self.widgets.powerBar:SetValue(self.states.power)
        end
    else
        self.widgets.powerBar:SetBarValue(self.states.power)
    end
end

UnitButton_UpdatePowerType = function(self)
    if not self._shouldShowPowerBar then return end

    local unit = self.states.displayedUnit
    if not unit then return end

    local r, g, b, lossR, lossG, lossB
    local a = Cell.loaded and CellDB["appearance"]["lossAlpha"] or 1

    if not UnitIsConnected(unit) then
        r, g, b = 0.4, 0.4, 0.4
        lossR, lossG, lossB = 0.4, 0.4, 0.4
    else
        r, g, b, lossR, lossG, lossB, self.states.powerType = F.GetPowerBarColor(unit, self.states.class)
    end

    self.widgets.powerBar:SetStatusBarColor(r, g, b)
    self.widgets.powerBarLoss:SetVertexColor(lossR, lossG, lossB)
end

local function UnitButton_UpdateHealthMax(self)
    local unit = self.states.displayedUnit
    if not unit then return end

    UnitButton_UpdateHealthStates(self)

    if Cell.isMidnight and self.widgets.healthCalculator then
        -- MIDNIGHT PATH: pass secret maxHealth directly
        -- SetMinMaxSmoothedValue is a Lua mixin that does arithmetic (Clamp) â€” fails on secrets.
        -- Always use native SetMinMaxValues on Midnight since maxHealth may be secret.
        local maxHealth = self.widgets.healthCalculator:GetMaximumHealth()
        self.widgets.healthBar:SetMinMaxValues(0, maxHealth)
        -- Also update overlay bar ranges
        if self.widgets.incomingHeal then
            self.widgets.incomingHeal:SetMinMaxValues(0, maxHealth)
        end
        if self.widgets.shieldBar then
            self.widgets.shieldBar:SetMinMaxValues(0, maxHealth)
        end
        if self.widgets.shieldBarR then
            self.widgets.shieldBarR:SetMinMaxValues(0, maxHealth)
        end
        if self.widgets.absorbsBar then
            self.widgets.absorbsBar:SetMinMaxValues(0, maxHealth)
        end
    else
        -- CLASSIC/PRE-MIDNIGHT PATH: original logic
        if barAnimationType == "Smooth" then
            self.widgets.healthBar:SetMinMaxSmoothedValue(0, self.states.healthMax)
        else
            self.widgets.healthBar:SetMinMaxValues(0, self.states.healthMax)
        end
    end

    if Cell.vars.useThresholdColor or Cell.vars.useFullColor then
        UnitButton_UpdateHealthColor(self)
    end
end

local function UnitButton_UpdateHealth(self, diff, skipStateUpdates)
    local unit = self.states.displayedUnit
    if not unit then return end

    if not skipStateUpdates then
        UnitButton_UpdateHealthStates(self, diff)
    end

    if Cell.isMidnight and self.widgets.healthCalculator then
        -- MIDNIGHT PATH: pass secret values directly to status bar
        local calc = self.widgets.healthCalculator
        local health = calc:GetCurrentHealth()
        -- Always use native SetValue on Midnight — SetSmoothedValue (SetBarValue in Smooth mode)
        -- is a Lua mixin that does Clamp() arithmetic, which fails on secret values.
        -- "Smooth" gleitet nur bei UNIT_HEALTH (ohne skipStateUpdates); bei
        -- Vollaktualisierung und neuem Maximum springt der Balken, damit ein
        -- Einheitenwechsel nicht vom alten Wert heruebergleitet.
        if WEICH and barAnimationType == "Smooth" and not skipStateUpdates then
            self.widgets.healthBar:SetValue(health, WEICH)
        else
            self.widgets.healthBar:SetValue(health)
        end
        if barAnimationType == "Flash" then
            -- Flash: we can't compute exact diff without arithmetic on secrets, so skip precise flash
            B.HideFlash(self)
        end

        if Cell.vars.useThresholdColor or Cell.vars.useFullColor then
            UnitButton_UpdateHealthColor(self)
        end

        -- Health thresholds: use EvaluateCurrentHealthPercent with a curve
        if Aktiv(self, "healthThresholds") and self.widgets.healthCalculator then
            self.indicators.healthThresholds:CheckThresholdMidnight(self.widgets.healthCalculator)
        else
            self.indicators.healthThresholds:Hide()
        end

        -- CELL_FADE_OUT_HEALTH_PERCENT: use EvaluateMissingHealthPercent with a Curve to fade
        -- frames that are above the health threshold (healthy enough to fade out)
        if CELL_FADE_OUT_HEALTH_PERCENT and self.widgets.healthCalculator then
            RebuildFadeOutHealthCurve()
            if fadeOutHealthCurve and self.states.inRange then
                -- EvaluateCurrentHealthPercent feeds secret health% into the curve
                -- Curve output: 1.0 if below threshold (needs healing), outOfRangeAlpha if above
                local targetAlpha = self.widgets.healthCalculator:EvaluateCurrentHealthPercent(fadeOutHealthCurve)
                -- targetAlpha is a secret value â€” SetAlpha accepts secrets on Midnight
                self:SetAlpha(targetAlpha)
            end
        end
    else
        -- CLASSIC/PRE-MIDNIGHT PATH: original logic
        local healthPercent = self.states.healthPercent

        if barAnimationType == "Flash" then
            self.widgets.healthBar:SetValue(self.states.health)
            local diff = healthPercent - (self.states.healthPercentOld or healthPercent)
            if diff >= 0 or self.states.healthMax == 0 then
                B.HideFlash(self)
            elseif diff <= -0.05 and diff >= -1 then --! player (just joined) UnitHealthMax(unit) may be 1 ====> diff == -maxHealth
                B.ShowFlash(self, abs(diff))
            end
        else
            self.widgets.healthBar:SetBarValue(self.states.health)
        end

        if Cell.vars.useThresholdColor or Cell.vars.useFullColor then
            UnitButton_UpdateHealthColor(self)
        end

        self.states.healthPercentOld = healthPercent

        if Aktiv(self, "healthThresholds") then
            self.indicators.healthThresholds:CheckThreshold(healthPercent)
        else
            self.indicators.healthThresholds:Hide()
        end

        if CELL_FADE_OUT_HEALTH_PERCENT then
            if self.states.inRange and healthPercent < CELL_FADE_OUT_HEALTH_PERCENT then
                A.FrameFadeIn(self, 0.25, self:GetAlpha(), 1)
            else
                A.FrameFadeOut(self, 0.25, self:GetAlpha(), CellDB["appearance"]["outOfRangeAlpha"])
            end
        end
    end
end

local function UnitButton_UpdateHealPrediction(self, skipStateUpdates)
    if Cell.isMidnight and self.widgets.healPredictionCalculator then
        -- MIDNIGHT PATH: use a DEDICATED calculator for heal prediction.
        -- This keeps clamp/overflow settings isolated from the shared
        -- healthCalculator used by health, absorb, and heal-absorb reads.
        -- Bar is anchored to health fill edge (set in SetOrientation).
        -- SetMinMaxValues(0, maxHealth) + SetValue(incomingHeals) lets the
        -- C++ widget compute the proportional fill natively with secrets.
        if not predictionEnabled then
            self.widgets.incomingHeal:Hide()
            return
        end
        local unit = self.states.displayedUnit
        if not unit then return end
        local calc = self.widgets.healPredictionCalculator
        -- Configure clamp: 0 = MissingHealth (no overheal past frame edge)
        calc:SetIncomingHealClampMode(0)
        calc:SetIncomingHealOverflowPercent(1.0)
        -- Populate calculator with fresh data
        if not UnitGetDetailedHealPrediction then return end
        pcall(UnitGetDetailedHealPrediction, unit, "player", calc)
        local maxHealth = calc:GetMaximumHealth()
        local incomingHeals = calc:GetIncomingHeals()
        local bar = self.widgets.incomingHeal
        -- Set explicit size: bar fills from health edge across remaining bar space
        if self.orientation == "horizontal" then
            bar:SetWidth(self.widgets.healthBar:GetWidth())
        else
            bar:SetHeight(self.widgets.healthBar:GetHeight())
        end
        bar:SetMinMaxValues(0, maxHealth)
        bar:SetValue(incomingHeals)
        bar:Show()
        return
    end
    -- CLASSIC/PRE-MIDNIGHT PATH: original logic
    if not predictionEnabled then
        self.widgets.incomingHeal:Hide()
        return
    end

    local unit = self.states.displayedUnit
    if not unit then return end

    local value = UnitGetIncomingHeals(unit) or 0
    if value == 0 then
        self.widgets.incomingHeal:Hide()
        return
    end

    if not skipStateUpdates then
        UnitButton_UpdateHealthStates(self)
    end

    self.widgets.incomingHeal:SetValue(value / self.states.healthMax, self.states.healthPercent)
end

-- Liefert den geheimen Bool "Schild deckt mehr ab als an Gesundheit fehlt",
-- oder nil, wenn der Client die Information nicht hergibt.
local function UeberschildGeklammert(self)
    local calc = self.widgets.overshieldCalculator
    if not (calc and UnitGetDetailedHealPrediction) then return nil end
    local unit = self.states.displayedUnit
    if not unit then return nil end
    if not pcall(UnitGetDetailedHealPrediction, unit, "player", calc) then return nil end
    -- Vergleich gegen nil ist auch auf geheimen Werten erlaubt.
    local absorbs, geklammert = calc:GetDamageAbsorbs()
    if absorbs == nil then return nil end
    return geklammert
end

-- Glanz nicht ein- und ausblenden, sondern das Alpha aus dem geheimen Bool
-- setzen: SetAlphaFromBoolean gibt den Wert an C weiter, ohne ihn zu lesen.
local function UeberschildGlanz(glanz, aktiv, geklammert)
    if not aktiv then
        glanz:Hide()
        return
    end
    if geklammert ~= nil and glanz.SetAlphaFromBoolean then
        glanz:SetAlphaFromBoolean(geklammert, 1, 0)
    else
        -- Ohne die Klammer-Information bleibt nur: sichtbar, sobald
        -- ueberhaupt ein Schild anliegt.
        glanz:SetAlpha(1)
    end
    glanz:Show()
end

UnitButton_UpdateShieldAbsorbs = function(self, skipStateUpdates)
    if Cell.isMidnight and self.widgets.healthCalculator then
        -- MIDNIGHT PATH: use calculator secret values
        if not shieldEnabled then
            self.widgets.shieldBar:Hide()
            self.widgets.shieldBarR:Hide()
            self.widgets.overShieldGlow:Hide()
            self.widgets.overShieldGlowR:Hide()
            self.indicators.shieldBar:Hide()
            return
        end
        local unit = self.states.displayedUnit
        if not unit then return end
        -- Refresh calculator so we have current data (critical for standalone UNIT_ABSORB_AMOUNT_CHANGED events)
        UnitButton_UpdateCalculator(self)
        local absorbs = self.widgets.healthCalculator:GetDamageAbsorbs()
        -- Update the shield widget bars
        self.widgets.shieldBar:SetValue(absorbs)
        self.widgets.shieldBar:Show()

        -- Ueberschild: ob der Glanz zu sehen ist, entscheidet der geheime Bool
        -- aus dem geklammerten Rechner -- nicht schon, dass irgendein Schild
        -- anliegt.
        local geklammert = UeberschildGeklammert(self)

        if overshieldReverseFillEnabled then
            self.widgets.shieldBarR:SetValue(absorbs)
            self.widgets.shieldBarR:Show()
            UeberschildGlanz(self.widgets.overShieldGlowR, overshieldEnabled, geklammert)
            self.widgets.overShieldGlow:Hide()
        else
            UeberschildGlanz(self.widgets.overShieldGlow, overshieldEnabled, geklammert)
            self.widgets.shieldBarR:Hide()
            self.widgets.overShieldGlowR:Hide()
        end

        -- Schild-Indikator: geheimer Absorbwert und geheime Hoechstgesundheit
        -- gehen an die StatusBar im Indikator, die in C rechnet. SetValue des
        -- Indikators selbst rechnet in Lua und darf hier nicht benutzt werden.
        if Aktiv(self, "shieldBar") and self.indicators.shieldBar.SetValueMidnight then
            self.indicators.shieldBar:SetValueMidnight(absorbs, self.widgets.healthCalculator:GetMaximumHealth())
            -- onlyShowOvershields: die Ueberlauf-MENGE laesst sich ohne Rechnen
            -- auf geheimen Werten nicht bestimmen, das OB schon. Also volle
            -- Schildlaenge, aber nur sichtbar, wenn der Schild ueberlaeuft.
            if Schalter(self)["shieldBar"] and geklammert ~= nil
                and self.indicators.shieldBar.SetAlphaFromBoolean then
                self.indicators.shieldBar:SetAlphaFromBoolean(geklammert, 1, 0)
            else
                self.indicators.shieldBar:SetAlpha(1)
            end
            self.indicators.shieldBar:Show()
        else
            self.indicators.shieldBar:Hide()
        end
        return
    end

    -- CLASSIC/PRE-MIDNIGHT PATH: original logic
    local unit = self.states.displayedUnit
    if not unit then return end

    if not skipStateUpdates then
        UnitButton_UpdateHealthStates(self)
    end

    if self.states.totalAbsorbs > 0 then
        local shieldPercent = self.states.totalAbsorbs / self.states.healthMax

        if Aktiv(self, "shieldBar") then
            if Schalter(self)["shieldBar"] then
                -- onlyShowOvershields
                local overshieldPercent = (self.states.totalAbsorbs + self.states.health - self.states.healthMax) / self.states.healthMax
                if overshieldPercent > 0 then
                    self.indicators.shieldBar:Show()
                    self.indicators.shieldBar:SetValue(overshieldPercent)
                else
                    self.indicators.shieldBar:Hide()
                end
            else
                self.indicators.shieldBar:Show()
                self.indicators.shieldBar:SetValue(shieldPercent)
            end
        else
            self.indicators.shieldBar:Hide()
        end

        self.widgets.shieldBar:SetValue(shieldPercent, self.states.healthPercent)
    else
        self.indicators.shieldBar:Hide()
        self.widgets.shieldBar:Hide()
        self.widgets.overShieldGlow:Hide()
        self.widgets.shieldBarR:Hide()
        self.widgets.overShieldGlowR:Hide()
    end
end

local function UnitButton_UpdateHealAbsorbs(self, skipStateUpdates)
    if Cell.isMidnight and self.widgets.healthCalculator then
        -- MIDNIGHT PATH: use calculator secret values
        if not absorbEnabled then
            self.widgets.absorbsBar:Hide()
            self.widgets.overAbsorbGlow:Hide()
            return
        end
        local unit = self.states.displayedUnit
        if not unit then return end
        -- Refresh calculator so we have current data (critical for standalone UNIT_HEAL_ABSORB_AMOUNT_CHANGED events)
        UnitButton_UpdateCalculator(self)
        local healAbsorbs = self.widgets.healthCalculator:GetHealAbsorbs()
        self.widgets.absorbsBar:SetValue(healAbsorbs)
        self.widgets.absorbsBar:Show()
        return
    end

    -- CLASSIC/PRE-MIDNIGHT PATH: original logic
    if not absorbEnabled then
        self.widgets.absorbsBar:Hide()
        self.widgets.overAbsorbGlow:Hide()
        return
    end

    local unit = self.states.displayedUnit
    if not unit then return end

    if not skipStateUpdates then
        UnitButton_UpdateHealthStates(self)
    end

    if self.states.healAbsorbs > 0 then
        local absorbsPercent = self.states.healAbsorbs / self.states.healthMax
        self.widgets.absorbsBar:SetValue(absorbsPercent, self.states.healthPercent)
    else
        self.widgets.absorbsBar:Hide()
        self.widgets.overAbsorbGlow:Hide()
    end
end

local function UnitButton_UpdateThreat(self)
    local unit = self.states.displayedUnit
    if not unit or not UnitExists(unit) then return end

    local status = UnitThreatSituation(unit)
    if status and status >= 1 then
        if Aktiv(self, "aggroBlink") then
            self.indicators.aggroBlink:ShowAggro(GetThreatStatusColor(status))
        else
            self.indicators.aggroBlink:Hide()
        end
        if Aktiv(self, "aggroBorder") then
            self.indicators.aggroBorder:ShowAggro(GetThreatStatusColor(status))
        else
            self.indicators.aggroBorder:Hide()
        end
    else
        self.indicators.aggroBlink:Hide()
        self.indicators.aggroBorder:Hide()
    end
end

local function UnitButton_UpdateThreatBar(self)
    if not Aktiv(self, "aggroBar") then
        self.indicators.aggroBar:Hide()
        return
    end

    local unit = self.states.displayedUnit
    if not unit or not UnitExists(unit) then return end

    -- isTanking, status, scaledPercentage, rawPercentage, threatValue = UnitDetailedThreatSituation(unit, mobUnit)
    local _, status, scaledPercentage, rawPercentage = UnitDetailedThreatSituation(unit, "target")
    if status then
        self.indicators.aggroBar:Show()
        -- SetSmoothedValue is a Lua mixin whose Clamp() would throw every tick on a secret percentage.
        -- Fall back to native SetValue when the threat percent is secret.
        if Cell.isMidnight and F.IsValueNonSecret and not F.IsValueNonSecret(scaledPercentage) then
            self.indicators.aggroBar:SetValue(scaledPercentage)
        else
            self.indicators.aggroBar:SetSmoothedValue(scaledPercentage)
        end
        self.indicators.aggroBar:SetStatusBarColor(GetThreatStatusColor(status))
    else
        self.indicators.aggroBar:Hide()
    end
end

local function UnitButton_UpdateCombatIcon(self)
    if not Aktiv(self, "combatIcon") then
        self.indicators.combatIcon:Hide()
        return
    end

    local unit = self.states.displayedUnit
    if not unit then return end

    if not (Schalter(self)["combatIcon"] and InCombatLockdown()) and UnitAffectingCombat(unit) then
        self.indicators.combatIcon:Show()
    else
        self.indicators.combatIcon:Hide()
    end
end

-- UNIT_IN_RANGE_UPDATE: unit, inRange
local IsInRange = F.IsInRange
local function UnitButton_UpdateInRange(self, ir)
    local unit = self.states.displayedUnit
    if not unit then return end

    local inRange = IsInRange(unit)
    -- Nil-safety: if IsInRange errors (e.g. secret value issue), default to true
    -- so frames don't grey out incorrectly
    if inRange == nil then inRange = true end

    self.states.inRange = inRange
    if Cell.loaded then
        if self.states.inRange ~= self.states.wasInRange then
            if inRange then
                if CELL_FADE_OUT_HEALTH_PERCENT then
                    if Cell.isMidnight and self.widgets and self.widgets.healthCalculator then
                        -- Midnight: use Curve-based fade (secret-safe)
                        RebuildFadeOutHealthCurve()
                        if fadeOutHealthCurve then
                            local targetAlpha = self.widgets.healthCalculator:EvaluateCurrentHealthPercent(fadeOutHealthCurve)
                            self:SetAlpha(targetAlpha)
                        else
                            A.FrameFadeIn(self, 0.25, self:GetAlpha(), 1)
                        end
                    elseif not self.states.healthPercent or self.states.healthPercent < CELL_FADE_OUT_HEALTH_PERCENT then
                        A.FrameFadeIn(self, 0.25, self:GetAlpha(), 1)
                    else
                        A.FrameFadeOut(self, 0.25, self:GetAlpha(), CellDB["appearance"]["outOfRangeAlpha"])
                    end
                else
                    A.FrameFadeIn(self, 0.25, self:GetAlpha(), 1)
                end
            else
                A.FrameFadeOut(self, 0.25, self:GetAlpha(), CellDB["appearance"]["outOfRangeAlpha"])
            end
        end
        self.states.wasInRange = inRange
        -- self:SetAlpha(inRange and 1 or CellDB["appearance"]["outOfRangeAlpha"])
    end
end

local function UnitButton_UpdateVehicleStatus(self)
    local unit = self.states.unit
    if not unit then return end

    if UnitHasVehicleUI(unit) then -- or UnitInVehicle(unit) or UnitUsingVehicle(unit) then
        self.states.inVehicle = true
        if unit == "player" then
            self.states.displayedUnit = "vehicle"
        else
            -- local prefix, id, suffix = strmatch(unit, "([^%d]+)([%d]*)(.*)")
            local prefix, id = strmatch(unit, "([^%d]+)([%d]*)")
            self.states.displayedUnit = prefix .. "pet" .. (id or "")
        end
        self.indicators.nameText:UpdateVehicleName()
    else
        self.states.inVehicle = nil
        self.states.displayedUnit = self.states.unit
        self.indicators.nameText.vehicle:SetText("")
    end
end

-- AFK nur, wenn der Wert lesbar ist: UnitIsAFK ist auf Forever nur waehrend
-- Begegnungen (Chat-Sperre) geheim, dann gibt es keine Anzeige. So auch
-- ForeverUnitFrames (Texts.AwayState) und DandersFrames (StatusIcons.lua).
local function IstAFK(unit)
    local ok, afk = pcall(UnitIsAFK, unit)
    return ok and F.IsValueNonSecret(afk) and afk and true or false
end

UnitButton_UpdateStatusText = function(self)
    local statusText = self.indicators.statusText
    if not Aktiv(self, "statusText") then
        -- statusText:Hide()
        statusText:SetStatus()
        return
    end

    local unit = self.states.unit
    if not unit then return end

    self.states.guid = UnitGUID(unit) -- update!
    if not self.states.guid then return end

    if not UnitIsConnected(unit) and UnitIsPlayer(unit) then
        statusText:Show()
        statusText:SetStatus("OFFLINE")
        statusText:ShowTimer()
    elseif IstAFK(unit) then
        statusText:Show()
        statusText:SetStatus("AFK")
        statusText:ShowTimer()
    elseif UnitIsFeignDeath(unit) then
        statusText:Show()
        statusText:SetStatus("FEIGN")
        statusText:HideTimer(true)
    elseif UnitIsDeadOrGhost(unit) then
        statusText:Show()
        statusText:HideTimer(true)
        if UnitIsGhost(unit) then
            statusText:SetStatus("GHOST")
        else
            statusText:SetStatus("DEAD")
        end
    elseif C_IncomingSummon.HasIncomingSummon(unit) then
        statusText:Show()
        statusText:HideTimer()
        local status = C_IncomingSummon.IncomingSummonStatus(unit)
        if status == Enum.SummonStatus.Pending then
            statusText:SetStatus("PENDING")
        else
            if status == Enum.SummonStatus.Accepted then
                statusText:SetStatus("ACCEPTED")
            elseif status == Enum.SummonStatus.Declined then
                statusText:SetStatus("DECLINED")
            end
            C_Timer.After(6, function() UnitButton_UpdateStatusText(self) end)
        end
    elseif statusText:GetStatus() == "DRINKING" then
        -- update colors
        statusText:Show()
        statusText:SetStatus("DRINKING")
    else
        -- statusText:Hide()
        statusText:HideTimer(true)
        statusText:SetStatus()
    end
end

local function UnitButton_UpdateName(self)
    local unit = self.states.unit
    if not unit then return end

    -- unit name may be a secret string in instances on Midnight 12.0.0+
    -- FontString:SetText() accepts secrets, so display works without change
    -- However, any NAME COMPARISONS (name == something) will error if name is secret
    self.states.name = UnitName(unit)
    self.states.fullName = F.UnitFullName(unit)
    -- Forever: Eine geheime Klassenmarke darf die gemerkte nicht ersetzen.
    -- Als Tabellenschluessel wirft sie, und F.GetClassColor faerbt damit
    -- weiss. Was nicht lesbar ist, aendert die gemerkte Klasse nicht --
    -- beim Zielwechsel wird sie dafuer eigens geleert (PLAYER_TARGET_CHANGED).
    local marke = UnitClassBase(unit)
    if F.IsValueNonSecret(marke) then self.states.class = marke end
    self.states.guid = UnitGUID(unit)
    self.states.isPlayer = UnitIsPlayer(unit)

    self.indicators.nameText:UpdateName()
end

-- Forever: Gesinnung einer Einheit ohne Klasse -- dieselbe Einteilung, die
-- der Lebensbalken fuer gruen, gelb und rot verwendet. Ist der Wert geheim
-- oder fehlt er, gilt freundlich (so faerbt auch der Balken).
-- Kaempft die Einheit gegen uns?
--
-- Gemessen an einem angegriffenen Wildtier: UnitSelectionType 2 und
-- UnitReaction 4 -- beide Quellen bleiben NEUTRAL, mitten im Kampf, bei 30%
-- Leben. Das Spiel meint mit "neutral" nicht "kaempft nicht", sondern
-- "greift nicht von sich aus an". Die Gesinnung aendert sich hier also
-- wirklich nie; wer rot sehen will, muss den Kampf fragen.
--
-- Zwei Quellen, die genauere zuerst:
--   1. Die Bedrohungslage. Steht etwas drin, hat die Einheit uns auf ihrer
--      Liste -- das ist der Beleg.
--   2. Sonst: beide im Kampf und die Einheit ist angreifbar. Das ist eine
--      Annahme, keine Messung -- sie trifft daneben, wenn ein angreifbares
--      Wesen in der Naehe mit jemand anderem kaempft, waehrend wir selbst
--      im Kampf sind.
local function KaempftGegenUns(unit)
    if UnitThreatSituation then
        local ok, lage = pcall(UnitThreatSituation, "player", unit)
        if ok and F.IsValueNonSecret(lage) and lage ~= nil then return true end
    end

    if not KlarerBool(UnitCanAttack("player", unit), false) then return false end
    return KlarerBool(UnitAffectingCombat(unit), false)
        and KlarerBool(UnitAffectingCombat("player"), false)
end

local function Gesinnung(unit)
    -- Zuerst die Auswahlart. Das ist die Quelle, aus der auch Blizzards
    -- eigener Zielrahmen seine Farbe nimmt, und sie beruecksichtigt den
    -- Angriff. Gemessen an einem neutralen Wildtier draussen: UnitReaction
    -- blieb bei 4, waehrend der Auswahlkreis am Boden und Blizzards Rahmen
    -- laengst rot waren. Die Reaktion aendert sich beim Angriff also gar
    -- nicht -- die Auswahlart tut es.
    --   0 feindlich, 1 unfreundlich, 2 neutral, 3 freundlich,
    --   4-8 Spieler/Gruppe/Freund, 13 freundlich im Schlachtfeld,
    --   16 verbuendet. Alles darueber (Kommentator, Housing) sagt nichts
    --   ueber Freund oder Feind -- dann entscheiden die Quellen darunter.
    if UnitSelectionType then
        local ok, art = pcall(UnitSelectionType, unit)
        if ok and F.IsValueNonSecret(art) and type(art) == "number" then
            if art <= 1 then return "HOSTILE" end
            if art == 2 then
                -- Neutral, aber im Kampf mit uns: rot.
                if KaempftGegenUns(unit) then return "HOSTILE" end
                return "NEUTRAL"
            end
            if art <= 8 or art == 13 or art == 16 then return "FRIENDLY" end
        end
    end

    local r = UnitReaction(unit, "player")
    if F.IsValueNonSecret(r) and type(r) == "number" then
        if r <= 3 then return "HOSTILE" end
        if r == 4 then
            if KaempftGegenUns(unit) then return "HOSTILE" end
            return "NEUTRAL"
        end
        return "FRIENDLY"
    end
    -- Nicht lesbar (in Instanzen die Regel): dann grob ueber Freund/Feind.
    -- So macht es ForeverUnitFrames (Elements/Health.lua) -- und zwar
    -- andersherum als Cell bisher: nicht nachweislich befreundet heisst
    -- FEINDLICH. Gruen ist die schlechteste Annahme, denn genau als gruen
    -- und freundlich erschienen Elitegegner in Instanzen.
    -- Nur eine Quelle, wie in der Vorlage. Eine zweite (UnitCanAttack) haette
    -- wieder eine Stelle geschaffen, an der ein einzelner unklarer Wert alles
    -- auf freundlich kippt -- genau das war der Fehler.
    local ok, freund = pcall(UnitIsFriend, "player", unit)
    if ok and F.IsValueNonSecret(freund) and freund then return "FRIENDLY" end
    return "HOSTILE"
end

-- Klassenfarbe, auch wenn die Klassenmarke geheim ist.
--
-- RAID_CLASS_COLORS laesst sich mit einer geheimen Marke nicht ansprechen --
-- F.GetClassColor gibt dann WEISS zurueck, und genau so sahen Spieler nach
-- einer Instanz aus. C_ClassColor.GetClassColor nimmt die Marke dagegen so,
-- wie sie ist. Die Farbe kann danach selbst geheim sein; gerechnet wird mit
-- ihr nicht, sie geht nur an die Widgets (so auch in ForeverUnitFrames,
-- Elements/Health.lua).
--
-- Rueckgabe: r, g, b, geheim
local function KlassenFarbe(unit)
    local _, marke = UnitClass(unit)
    if type(marke) == "nil" then return nil end

    if F.IsValueNonSecret(marke) then
        if type(marke) == "string" and marke ~= "" and RAID_CLASS_COLORS[marke] then
            local r, g, b = F.GetClassColor(marke)
            return r, g, b, false
        end
        return nil
    end

    if C_ClassColor and C_ClassColor.GetClassColor then
        local ok, c = pcall(C_ClassColor.GetClassColor, marke)
        if ok and c then
            return c.r, c.g, c.b, not F.IsValueNonSecret(c.r)
        end
    end
    return nil
end

UnitButton_UpdateNameTextColor = function(self)
    local unit = self.states.unit
    if not unit then return end

    if Aktiv(self, "nameText") then
        -- Diese vier Werte koennen geheim sein und laufen deshalb ueber
        -- KlarerBool: UpdateNameTextColor steht mitten in UpdateAll, ein Fehler
        -- hier risse alles danach mit (Lebensbalkenfarbe, Zielsymbole,
        -- Schilde). Nicht verbunden nur annehmen, wenn es wirklich lesbar ist.
        local verbunden  = KlarerBool(UnitIsConnected(unit), true)
        local istSpieler = KlarerBool(UnitIsPlayer(unit), false)
        local istKI      = KlarerBool(UnitInPartyIsAI(unit), false)
        local bezaubert  = KlarerBool(UnitIsCharmed(unit), false)

        -- Forever: eigene Farbe hat Vorrang (verbunden, nicht bezaubert,
        -- nicht im Fahrzeug) -- bei Spielern je Klasse, etwa dunkle Schrift
        -- fuer Priester, deren Balken weiss ist; bei Einheiten ohne Klasse
        -- (NSC, Begleiter) je Gesinnung, denn deren Balken ist gruen, gelb
        -- oder rot und weiss auf Gelb liest sich schlecht.
        local liste = Eigene(self)["nameClassColors"]
        local eigene
        if liste then
            if istSpieler or istKI then
                local klasse = UnitClassBase(unit)
                eigene = F.IsValueNonSecret(klasse) and liste[klasse]
            else
                eigene = liste[Gesinnung(unit)]
            end
        end

        if eigene and verbunden and not bezaubert and not self.states.inVehicle then
            self.indicators.nameText:SetColor(eigene[1], eigene[2], eigene[3])
        elseif Farben(self)["nameText"][1] == "class_color" or not verbunden
        or ((istSpieler or istKI) and bezaubert) or self.states.inVehicle then
            self.indicators.nameText:SetColor(F.GetUnitClassColor(unit))
        else
            self.indicators.nameText:SetColor(unpack(Farben(self)["nameText"][2]))
        end
    end
end

UnitButton_UpdateHealthTextColor = function(self)
    local unit = self.states.unit
    if not unit then return end

    if Aktiv(self, "healthText") then
        self.indicators.healthText:SetColor(F.GetUnitClassColor(unit))
    end
end


local function KurvenFarbeAnwenden(self, unit, barKurve, lossKurve, barA, lossA)
    local einheit = self.states.displayedUnit or unit
    if barKurve then
        local farbe = UnitHealthPercent(einheit, true, barKurve)
        if farbe and farbe.GetRGBA then
            local cr, cg, cb = farbe:GetRGBA()
            self.widgets.healthBar:SetStatusBarColor(cr, cg, cb, barA)
            -- Die eingehende Heilung folgt der Balkenfarbe, solange sie keine
            -- eigene eingestellt hat.
            if not (Cell.loaded and CellDB["appearance"]["healPrediction"][2]) then
                if Cell.isMidnight then
                    self.widgets.incomingHeal:SetStatusBarColor(cr, cg, cb, 0.4)
                else
                    self.widgets.incomingHeal:SetVertexColor(cr, cg, cb, 0.4)
                end
            end
        end
    end
    if lossKurve then
        local farbe = UnitHealthPercent(einheit, true, lossKurve)
        if farbe and farbe.GetRGBA then
            local cr, cg, cb = farbe:GetRGBA()
            self.widgets.healthBarLoss:SetVertexColor(cr, cg, cb, lossA)
        end
    end
end

-------------------------------------------------
-- Grundfarbe des Lebensbalkens
-------------------------------------------------
--[[
Eine Stelle entscheidet, welche Farbe eine Einheit hat. Vorbild ist
ForeverUnitFrames (Elements/Health.lua): entschieden wird in wenigen
Schritten, und gerechnet wird mit der Farbe nicht -- auf diesem Client
koennen Klasse, Reaktion und Lebensanteil geheim sein, und geheime Werte
darf man an Widgets geben, aber weder lesen noch verrechnen.

  1. nicht verbunden  grau
  2. bezaubert        lila
  3. im Fahrzeug      gruen
  4. Spieler          Klassenfarbe (geheime Marke eingeschlossen)
  5. Begleiter        blau
  6. sonst            Gesinnung: feindlich, neutral oder freundlich

Jede Abfrage laeuft ueber KlarerBool: ein geheimer Wert belegt nichts und
faellt auf die Annahme zurueck, die dahintersteht -- nicht umgekehrt.

Rueckgabe: r, g, b, geheim
]]
local FARBE_GRAU = {0.4, 0.4, 0.4}
local FARBE_BEZAUBERT = {0.5, 0, 1}
local FARBE_FAHRZEUG = {0, 1, 0.2}
local FARBE_BEGLEITER = {0.5, 0.5, 1}
local FARBE_GESINNUNG = {
    ["HOSTILE"] = {0.85, 0.2, 0.2},
    ["NEUTRAL"] = {0.9, 0.8, 0.2},
    ["FRIENDLY"] = {0, 1, 0.2},
}

-- self._farbQuelle haelt fest, welcher Zweig gegriffen hat. /cell ziel gibt
-- ihn aus -- damit ist nachzulesen, warum eine Einheit die Farbe hat, die sie
-- hat, statt es aus dem Ergebnis zu erraten.
local function Grundfarbe(self, unit)
    if not KlarerBool(UnitIsConnected(unit), true) then
        self._farbQuelle = "nicht verbunden"
        return FARBE_GRAU[1], FARBE_GRAU[2], FARBE_GRAU[3], false
    end

    if KlarerBool(UnitIsCharmed(unit), false) then
        self._farbQuelle = "bezaubert"
        return FARBE_BEZAUBERT[1], FARBE_BEZAUBERT[2], FARBE_BEZAUBERT[3], false
    end

    if self.states.inVehicle then
        self._farbQuelle = "im Fahrzeug"
        return FARBE_FAHRZEUG[1], FARBE_FAHRZEUG[2], FARBE_FAHRZEUG[3], false
    end

    local nachspann = ""
    if KlarerBool(UnitIsPlayer(unit), false) or KlarerBool(UnitInPartyIsAI(unit), false) then
        local r, g, b, geheim = KlassenFarbe(unit)
        if r ~= nil then
            self._farbQuelle = geheim and "Klassenfarbe (geheim)" or "Klassenfarbe"
            return r, g, b, geheim
        end
        -- Keine Klassenfarbe zu bekommen: weiter zur Gesinnung. Weiss waere
        -- hier falsch -- genau so sahen Spieler nach einer Instanz aus.
        nachspann = "Spieler ohne Klassenfarbe -> "
    elseif F.IsPet(self.states.guid, self.states.unit) then
        self._farbQuelle = "Begleiter"
        return FARBE_BEGLEITER[1], FARBE_BEGLEITER[2], FARBE_BEGLEITER[3], false
    end

    local gesinnung = Gesinnung(unit)
    -- Gemerkt fuer den Vergleich beim Bedrohungswechsel: greift man ein
    -- neutrales Ziel an, wird es feindlich, und gelb muss rot werden.
    self._gesinnung = gesinnung
    self._farbQuelle = nachspann .. "Gesinnung " .. gesinnung
    local f = FARBE_GESINNUNG[gesinnung]
    return f[1], f[2], f[3], false
end

UnitButton_UpdateHealthColor = function(self)
    local unit = self.states.unit
    if not unit then return end

    -- Klasse mitfuehren, andere Stellen lesen states.class. Nur uebernehmen,
    -- was lesbar ist: eine geheime Marke wuerde die bereits gelesene
    -- ueberschreiben, und ohne Klasse faerbt F.GetClassColor weiss.
    local marke = UnitClassBase(unit)
    if F.IsValueNonSecret(marke) and type(marke) == "string" and marke ~= "" then
        self.states.class = marke
    end

    local barA, lossA = 1, 1
    if Cell.loaded then
        barA = CellDB["appearance"]["barAlpha"]
        lossA = CellDB["appearance"]["lossAlpha"]
    end

    local r, g, b, farbeGeheim = Grundfarbe(self, unit)

    local barR, barG, barB, lossR, lossG, lossB, barKurve, lossKurve
    if farbeGeheim then
        -- Cells Farbmodi rechnen mit den Anteilen (Schwellen, dunkle
        -- Varianten, Vollgesundheitsfarbe). Mit einer geheimen Farbe geht das
        -- nicht: sie wird unveraendert gesetzt, die Modi entfallen fuer diese
        -- eine Einheit.
        barR, barG, barB = r, g, b
        lossR, lossG, lossB = r, g, b
        lossA = lossA * 0.3
    else
        -- Ist der Lebensanteil geheim, liefert GetHealthBarColor zusaetzlich
        -- Farbkurven -- die wertet der Client aus (siehe Ende der Funktion).
        local anteilGeheim = Cell.isMidnight and self.states.healthPercentSecret or nil
        barR, barG, barB, lossR, lossG, lossB, barKurve, lossKurve =
            F.GetHealthBarColor(self.states.healthPercent,
                self.states.isDeadOrGhost or self.states.isDead, r, g, b, anteilGeheim)
    end

    self.widgets.healthBar:SetStatusBarColor(barR, barG, barB, barA)
    self.widgets.healthBarLoss:SetVertexColor(lossR, lossG, lossB, lossA)

    if Cell.isMidnight then
        -- StatusBar on Midnight: use SetStatusBarColor
        if Cell.loaded and CellDB["appearance"]["healPrediction"][2] then
            self.widgets.incomingHeal:SetStatusBarColor(CellDB["appearance"]["healPrediction"][3][1], CellDB["appearance"]["healPrediction"][3][2], CellDB["appearance"]["healPrediction"][3][3], CellDB["appearance"]["healPrediction"][3][4])
        else
            self.widgets.incomingHeal:SetStatusBarColor(barR, barG, barB, 0.4)
        end
    else
        -- Texture on pre-Midnight: use SetVertexColor
        if Cell.loaded and CellDB["appearance"]["healPrediction"][2] then
            self.widgets.incomingHeal:SetVertexColor(CellDB["appearance"]["healPrediction"][3][1], CellDB["appearance"]["healPrediction"][3][2], CellDB["appearance"]["healPrediction"][3][3], CellDB["appearance"]["healPrediction"][3][4])
        else
            self.widgets.incomingHeal:SetVertexColor(barR, barG, barB, 0.4)
        end
    end

    -- Geheimer Lebensanteil: die Farben oben gelten fuer 0 %. Die Kurve wertet
    -- der Client aus und liefert eine Farbe, deren Anteile ungelesen an den
    -- Setter gehen. Schlaegt das fehl, bleibt es bei den Farben oben -- aber
    -- nur fuer diesen Durchlauf. Ein dauerhafter Schalter hatte die
    -- Kurvenfaerbung nach einer einzigen Instanz bis zum Neuladen abgestellt.
    if barKurve or lossKurve then
        pcall(KurvenFarbeAnwenden, self, unit, barKurve, lossKurve, barA, lossA)
    end
end


-------------------------------------------------
-- translit names
-------------------------------------------------
Cell.RegisterCallback("TranslitNames", "UnitButton_TranslitNames", function()
    F.IterateAllUnitButtons(function(b)
        UnitButton_UpdateName(b)
    end, true)
end)

-------------------------------------------------
-- update all
-------------------------------------------------
UnitButton_UpdateAll = function(self)
    -- Forever: Messpunkte fuer /cell ziel. Ein Vollaufbau, der nicht laeuft
    -- oder mittendrin wirft, ist von aussen nicht zu sehen -- der Rahmen
    -- behaelt dann einfach den Inhalt des vorigen Ziels.
    if not self:IsVisible() then
        self._abbruchUnsichtbar = (self._abbruchUnsichtbar or 0) + 1
        return
    end
    self._laufNr = (self._laufNr or 0) + 1
    self._laufStand = "Beginn"

    -- Native Aurencontainer auf die aktuelle Einheit setzen. Muss vor den
    -- Aurenaktualisierungen stehen, damit Blizzard gleich die richtige
    -- Einheit zeichnet.
    if Cell.auraNative then pcall(Cell.auraNative.SetzeEinheit, self) end

    -- print(GetTime(), "UpdateAll", self:GetName())

    self._laufStand = "Fahrzeug"
    UnitButton_UpdateVehicleStatus(self)
    self._laufStand = "Name"
    UnitButton_UpdateName(self)
    self._laufStand = "Namensfarbe"
    UnitButton_UpdateNameTextColor(self)
    self._laufStand = "Angaben"
    I.UpdateUnitInfo(self) -- Forever: Stufe und Art
    self._laufStand = "Einstufung"
    I.UpdateClassification(self) -- Forever: Elite-Abzeichen
    self._laufStand = "LP-Textfarbe"
    UnitButton_UpdateHealthTextColor(self)
    self._laufStand = "LP-Max"
    UnitButton_UpdateHealthMax(self)
    self._laufStand = "LP"
    UnitButton_UpdateHealth(self, nil, true)
    self._laufStand = "Heilvorschau"
    UnitButton_UpdateHealPrediction(self, true)
    self._laufStand = "Statustext"
    UnitButton_UpdateStatusText(self)
    self._laufStand = "Balkenfarbe"
    UnitButton_UpdateHealthColor(self)
    self._laufStand = "Ziel"
    UnitButton_UpdateTarget(self)
    self._laufStand = "Spielersymbol"
    UnitButton_UpdatePlayerRaidIcon(self)
    self._laufStand = "Zielsymbol"
    UnitButton_UpdateTargetRaidIcon(self)
    self._laufStand = "Schilde"
    UnitButton_UpdateShieldAbsorbs(self, true)
    self._laufStand = "Heilblocker"
    UnitButton_UpdateHealAbsorbs(self, true)
    self._laufStand = "Reichweite"
    UnitButton_UpdateInRange(self)
    self._laufStand = "Rolle"
    UnitButton_UpdateRole(self)
    self._laufStand = "Anfuehrer"
    UnitButton_UpdateLeader(self)
    self._laufStand = "Bereitschaft"
    UnitButton_UpdateReadyCheck(self)
    self._laufStand = "Bedrohung"
    UnitButton_UpdateThreat(self)
    self._laufStand = "Bedrohungsbalken"
    UnitButton_UpdateThreatBar(self)
    self._laufStand = "Wiederbelebung"
    I.UpdateStatusIcon_Resurrection(self)

    self._laufStand = "Energiezustand"
    UnitButton_UpdatePowerStates(self)
    if Cell.loaded then
        if self._powerUpdateRequired then
            self._powerUpdateRequired = nil

            self._laufStand = "Energieanzeige"
            self._shouldShowPowerText = ShouldShowPowerText(self)
            self._shouldShowPowerBar = ShouldShowPowerBar(self)
            CheckPowerEventRegistration(self)

            if self._shouldShowPowerText then
                UnitButton_UpdatePowerTextColor(self)
                UnitButton_UpdatePowerText(self)
            else
                self.indicators.powerText:Hide()
            end

            if self._shouldShowPowerBar then
                ShowPowerBar(self)
            else
                HidePowerBar(self)
            end

        end
    end

    self._laufStand = "Auren"
    UnitButton_UpdateAuras(self)

    self._laufStand = "fertig"
    self._laufZeit = GetTime()
end

-------------------------------------------------
-- unit button events
-------------------------------------------------
local function UnitButton_RegisterEvents(self)
    -- Forever: Ein im Client nicht vorhandenes Event laesst RegisterEvent einen
    -- Lua-Fehler werfen. Ungeschuetzt bricht diese Funktion dann mittendrin ab
    -- und die Unit-Buttons werden nie fertig aufgebaut. reg() registriert jedes
    -- Event einzeln und merkt sich, was der Client nicht kennt.
    local function reg(event)
        -- Ein im Client VERBOTENES Event wirft keinen Lua-Fehler: die
        -- Registrierung wird still abgelehnt und ADDON_ACTION_FORBIDDEN gefeuert.
        -- pcall meldet Erfolg, deshalb wird hier zusaetzlich nachgeprueft.
        if Cell.forbiddenEvents and Cell.forbiddenEvents[event] then return end
        if C_EventUtils and C_EventUtils.IsEventValid
            and not C_EventUtils.IsEventValid(event) then
            Cell.unavailableEvents = Cell.unavailableEvents or {}
            Cell.unavailableEvents[event] = true
            return
        end
        if not pcall(self.RegisterEvent, self, event) or not self:IsEventRegistered(event) then
            Cell.unavailableEvents = Cell.unavailableEvents or {}
            Cell.unavailableEvents[event] = true
        end
    end

    -- self:RegisterEvent("PLAYER_ENTERING_WORLD")
    reg("GROUP_ROSTER_UPDATE")

    reg("UNIT_HEALTH")
    reg("UNIT_MAXHEALTH")

    reg("UNIT_POWER_FREQUENT")
    reg("UNIT_MAXPOWER")
    reg("UNIT_DISPLAYPOWER")

    reg("UNIT_AURA")

    reg("UNIT_HEAL_PREDICTION")
    reg("UNIT_ABSORB_AMOUNT_CHANGED")
    reg("UNIT_HEAL_ABSORB_AMOUNT_CHANGED")

    reg("UNIT_THREAT_SITUATION_UPDATE")
    reg("UNIT_THREAT_LIST_UPDATE")
    reg("UNIT_ENTERED_VEHICLE")
    reg("UNIT_EXITED_VEHICLE")

    reg("INCOMING_SUMMON_CHANGED")
    reg("UNIT_FLAGS") -- afk
    reg("UNIT_FACTION") -- mind control

    reg("UNIT_CONNECTION") -- offline
    reg("PLAYER_FLAGS_CHANGED") -- afk
    reg("UNIT_NAME_UPDATE") -- unknown target
    reg("ZONE_CHANGED_NEW_AREA") --? update status text

    -- self:RegisterEvent("PARTY_LEADER_CHANGED") -- GROUP_ROSTER_UPDATE
    -- self:RegisterEvent("PLAYER_ROLES_ASSIGNED") -- GROUP_ROSTER_UPDATE
    reg("PLAYER_REGEN_ENABLED")
    reg("PLAYER_REGEN_DISABLED")

    reg("PLAYER_TARGET_CHANGED")

    if Cell.loaded then
        if enabledIndicators["playerRaidIcon"] then
            reg("RAID_TARGET_UPDATE")
        end
        if enabledIndicators["targetRaidIcon"] then
            reg("UNIT_TARGET")
        end
        -- Forever: Stufe und Einstufung aendern sich selten, aber sie
        -- aendern sich (Aufstieg, Verwandlung).
        if enabledIndicators["unitInfo"] then
            reg("UNIT_LEVEL")
        end
        if enabledIndicators["classification"] then
            reg("UNIT_CLASSIFICATION_CHANGED")
        end
        if enabledIndicators["readyCheckIcon"] then
            reg("READY_CHECK")
            reg("READY_CHECK_FINISHED")
            reg("READY_CHECK_CONFIRM")
        end
    else
        reg("RAID_TARGET_UPDATE")
        reg("UNIT_TARGET")
        reg("READY_CHECK")
        reg("READY_CHECK_FINISHED")
        reg("READY_CHECK_CONFIRM")
    end

    -- self:RegisterEvent("UNIT_PHASE") -- warmode, traditional sources of phasing such as progress through quest chains
    -- self:RegisterEvent("PARTY_MEMBER_DISABLE")
    -- self:RegisterEvent("PARTY_MEMBER_ENABLE")
    -- self:RegisterEvent("INCOMING_RESURRECT_CHANGED")

    -- self:RegisterEvent("VOICE_CHAT_CHANNEL_ACTIVATED")
    -- self:RegisterEvent("VOICE_CHAT_CHANNEL_DEACTIVATED")

    -- self:RegisterEvent("UNIT_PET")
    reg("UNIT_PORTRAIT_UPDATE") -- pet summoned far away

    --! OnShowæ—¶ç«‹å³æ‰§è¡Œï¼Œä½†UpdateIndicatorså¯èƒ½å¹¶æœªæ‰§è¡Œå®Œæ¯•ï¼Œå¯¼è‡´åœ¨ResetCustomIndicatorsè¿‡ç¨‹ä¸­æŒ‡ç¤ºå™¨å‘ç”Ÿå˜åŒ–ï¼Œè¿›è€ŒæŠ¥é”™
    local success, result = pcall(UnitButton_UpdateAll, self)
    if not success then
        self._lastUpdateError = tostring(result)
        F.Debug("UnitButton_UpdateAll |cffff0000FAILED:|r", self:GetName(), result)
    end
end

local function UnitButton_UnregisterEvents(self)
    self:UnregisterAllEvents()
end

--- Nach einem Wiederverbinden sind die Daten der Einheit noch nicht
--- verlaesslich: UnitClass kann kurzzeitig nichts liefern. Cell merkt sich
--- das Ergebnis aber in states.class und sieht nie wieder nach -- der Rahmen
--- behaelt dann die falsche Klassenfarbe, und wenn dabei auch noch
--- _indicatorsReady haengt, aktualisiert er gar nicht mehr.
--- DandersFrames loest das mit einem zweiten Blick nach einer halben Sekunde
--- und einem gemerkten Verbindungszustand (Frames\Headers.lua, UNIT_CONNECTION
--- mit dfLastKnownConnected). Genauso hier.
function B.RecheckConnection(button)
    if button._connectionRecheck then return end
    button._connectionRecheck = true

    C_Timer.After(0.5, function()
        button._connectionRecheck = nil
        if not button:IsVisible() then return end

        local u = button.states and (button.states.displayedUnit or button.states.unit)
        if not u or not UnitExists(u) then return end

        local verbunden = UnitIsConnected(u)
        local klasse = UnitClassBase(u)

        local veraltet = (button._lastKnownConnected == nil)
            or (verbunden ~= button._lastKnownConnected)
            or (klasse and klasse ~= button.states.class)
        button._lastKnownConnected = verbunden

        if not veraltet then return end

        if klasse then button.states.class = klasse end
        button._updateRequired = 1
        button._powerUpdateRequired = 1
        button.__displayedGuid = nil
        button.__unitGuid = nil

        -- Direkt aufbauen statt nur die Marke zu setzen: haengt
        -- _indicatorsReady, kaeme der Rahmen ueber den Tick nie zurueck.
        local ok, err = pcall(UnitButton_UpdateAll, button)
        if not ok then
            button._lastUpdateError = tostring(err)
            F.Debug("RecheckConnection |cffff0000FAILED:|r", button:GetName(), err)
        end
    end)
end

local function UnitButton_EreignisRoh(self, event, unit, arg)
    if unit and (self.states.displayedUnit == unit or self.states.unit == unit) then
        if  event == "UNIT_ENTERED_VEHICLE" or event == "UNIT_EXITED_VEHICLE" or event == "UNIT_CONNECTION" then
            self._updateRequired = 1
            self._powerUpdateRequired = 1
            if event == "UNIT_CONNECTION" then B.RecheckConnection(self) end

        elseif event == "UNIT_NAME_UPDATE" then
            UnitButton_UpdateName(self)
            UnitButton_UpdateNameTextColor(self)
            UnitButton_UpdateHealthColor(self)
            UnitButton_UpdateHealthTextColor(self)
            UnitButton_UpdatePowerTextColor(self)

        elseif event == "UNIT_MAXHEALTH" then
            UnitButton_UpdateHealthMax(self)
            UnitButton_UpdateHealth(self, nil, true)
            UnitButton_UpdateHealPrediction(self, true)
            UnitButton_UpdateShieldAbsorbs(self, true)
            UnitButton_UpdateHealAbsorbs(self, true)

        elseif event == "UNIT_HEALTH" then
            UnitButton_UpdateHealth(self)
            UnitButton_UpdateHealPrediction(self, true)
            UnitButton_UpdateShieldAbsorbs(self, true)
            UnitButton_UpdateHealAbsorbs(self, true)
            -- UnitButton_UpdateStatusText(self)

        elseif event == "UNIT_HEAL_PREDICTION" then
            UnitButton_UpdateHealPrediction(self)

        elseif event == "UNIT_ABSORB_AMOUNT_CHANGED" then
            UnitButton_UpdateShieldAbsorbs(self)

        elseif event == "UNIT_HEAL_ABSORB_AMOUNT_CHANGED" then
            UnitButton_UpdateHealAbsorbs(self)

        elseif event == "UNIT_MAXPOWER" then
            UnitButton_UpdatePowerStates(self)
            UnitButton_UpdatePowerMax(self)
            UnitButton_UpdatePower(self)
            UnitButton_UpdatePowerText(self)

        elseif event == "UNIT_POWER_FREQUENT" then
            UnitButton_UpdatePowerStates(self)
            UnitButton_UpdatePower(self, true)
            UnitButton_UpdatePowerText(self)

        elseif event == "UNIT_DISPLAYPOWER" then
            UnitButton_UpdatePowerStates(self)
            UnitButton_UpdatePowerMax(self)
            UnitButton_UpdatePower(self)
            UnitButton_UpdatePowerType(self)
            UnitButton_UpdatePowerTextColor(self)
            UnitButton_UpdatePowerText(self)

        elseif event == "UNIT_AURA" then
            UnitButton_UpdateAuras(self, arg)

        -- elseif event == "UNIT_IN_RANGE_UPDATE" then
        --     UnitButton_UpdateInRange(self, arg)

        elseif event == "UNIT_TARGET" then
            UnitButton_UpdateTargetRaidIcon(self)

        elseif event == "UNIT_LEVEL" then
            I.UpdateUnitInfo(self)

        elseif event == "UNIT_CLASSIFICATION_CHANGED" then
            I.UpdateClassification(self)

        elseif event == "PLAYER_FLAGS_CHANGED" or event == "UNIT_FLAGS" or event == "INCOMING_SUMMON_CHANGED" then
            -- if CELL_SUMMON_ICONS_ENABLED then UnitButton_UpdateStatusIcon(self) end
            UnitButton_UpdateStatusText(self)

        elseif event == "UNIT_FACTION" then -- mind control
            UnitButton_UpdateNameTextColor(self)
            UnitButton_UpdateHealthColor(self)

        elseif event == "UNIT_THREAT_SITUATION_UPDATE" then
            UnitButton_UpdateThreat(self)

        -- elseif event == "INCOMING_RESURRECT_CHANGED" or event == "UNIT_PHASE" or event == "PARTY_MEMBER_DISABLE" or event == "PARTY_MEMBER_ENABLE" then
            -- UnitButton_UpdateStatusIcon(self)

        elseif event == "READY_CHECK_CONFIRM" then
            UnitButton_UpdateReadyCheck(self)

        elseif event == "UNIT_PORTRAIT_UPDATE" then -- pet summoned far away
            if self.states.healthMax == 0 then
                self._updateRequired = 1
                self._powerUpdateRequired = 1
            end
        end

    else
        if event == "GROUP_ROSTER_UPDATE" then
            -- FIXME:
            -- if IsDelveInProgress() then
            --     self.__tickCount = 2
            --     self.__updateElapsed = 0.25
            -- else
                self._updateRequired = 1
                self._powerUpdateRequired = 1
            -- end

        elseif event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_REGEN_DISABLED" then
            UnitButton_UpdateLeader(self, event)
            -- Midnight 12.0.0+: Aurendaten sind im Kampf teilweise geheim und
            -- danach wieder lesbar. Beim Wechsel feuert aber kein UNIT_AURA --
            -- ohne einen erzwungenen Durchlauf blieben die Indikatoren nach
            -- Kampfende dauerhaft leer (ResetCustomIndicators blendet zuerst aus).
            UnitButton_UpdateAuras(self)

        elseif event == "PLAYER_TARGET_CHANGED" then
            UnitButton_UpdateTarget(self)
            UnitButton_UpdateThreatBar(self)
            if self:GetAttribute("updateOnTargetChanged") then
                -- UpdateAll bricht in seiner ersten Zeile ab, wenn der Rahmen
                -- gerade nicht sichtbar ist -- und beim Zielwechsel blendet
                -- der Unit-Watch ihn kurz aus. Ohne Netz bliebe dann der alte
                -- Inhalt stehen (Stufe, Art, Balkenfarbe des alten Ziels).
                -- Deshalb zusaetzlich anfordern: der Tick holt es nach,
                -- sobald der Rahmen wieder steht.
                self._updateRequired = 1
                -- Neues Ziel: die gemerkte Klasse gehoerte dem vorigen.
                self.states.class = nil
                UnitButton_UpdateAll(self)
            end

        elseif event == "UNIT_THREAT_LIST_UPDATE" then
            UnitButton_UpdateThreatBar(self)
            -- Ein neutrales Ziel wird feindlich, sobald man es angreift.
            -- UNIT_FACTION meldet das nicht zuverlaessig, die Bedrohungsliste
            -- aendert sich dabei aber zwangslaeufig. Neu gefaerbt wird nur,
            -- wenn die Gesinnung jetzt wirklich eine andere ist -- sonst liefe
            -- das im Kampf bei jedem Knopf staendig mit.
            if self._gesinnung then
                local jetzt = Gesinnung(self.states.displayedUnit or self.states.unit)
                if jetzt ~= self._gesinnung then
                    UnitButton_UpdateNameTextColor(self)
                    UnitButton_UpdateHealthColor(self)
                end
            end

        elseif event == "RAID_TARGET_UPDATE" then
            UnitButton_UpdatePlayerRaidIcon(self)
            UnitButton_UpdateTargetRaidIcon(self)

        elseif event == "READY_CHECK" then
            UnitButton_UpdateReadyCheck(self)

        elseif event == "READY_CHECK_FINISHED" then
            UnitButton_FinishReadyCheck(self)

        elseif event == "ZONE_CHANGED_NEW_AREA" then
            -- F.Debug("|cffbbbbbb=== ZONE_CHANGED_NEW_AREA ===")
            -- self._updateRequired = 1
            UnitButton_UpdateStatusText(self)

        -- elseif event == "VOICE_CHAT_CHANNEL_ACTIVATED" or event == "VOICE_CHAT_CHANNEL_DEACTIVATED" then
        -- 	VOICE_CHAT_CHANNEL_MEMBER_SPEAKING_STATE_CHANGED
        end
    end
end

-- Forever: Ein Ereignisbehandler, der wirft, bricht mittendrin ab -- die
-- Aufrufe danach entfallen still, und ohne eingeschaltete Fehleranzeige sieht
-- man nur veralteten Inhalt. Deshalb abgesichert und der Fehler gemerkt;
-- /cell ziel nennt ihn.
local function UnitButton_OnEvent(self, event, unit, arg)
    local ok, err = pcall(UnitButton_EreignisRoh, self, event, unit, arg)
    if not ok then
        self._lastEventError = tostring(event) .. ": " .. tostring(err)
        F.Debug("UnitButton_OnEvent |cffff0000FAILED:|r", self:GetName(), event, err)
    end
end

local timer
local function EnterLeaveInstance()
    if timer then timer:Cancel() timer=nil end
    timer = C_Timer.NewTimer(1, function()
        F.Debug("|cffff1111*** EnterLeaveInstance:|r UnitButton_UpdateAll")
        F.IterateAllUnitButtons(UnitButton_UpdateAll, true)
        timer = nil
    end)
end
Cell.RegisterCallback("EnterInstance", "UnitButton_EnterInstance", EnterLeaveInstance)
Cell.RegisterCallback("LeaveInstance", "UnitButton_LeaveInstance", EnterLeaveInstance)

local function UnitButton_OnAttributeChanged(self, name, value)
    if name == "unit" then
        if not value or value ~= self.states.unit then
            -- NOTE: when unitId for this button changes
            if self.__unitGuid then -- self.__unitGuid is deleted when hide
                -- print("deleteUnitGuid:", self:GetName(), self.states.unit, self.__unitGuid)
                if not self.isSpotlight then Cell.vars.guids[self.__unitGuid] = nil end
                self.__unitGuid = nil
            end
            if self.__unitName then
                if not self.isSpotlight then Cell.vars.names[self.__unitName] = nil end
                self.__unitName = nil
            end
            wipe(self.states)
            -- Reset calculator predicted values to prevent stale data from previous unit
            if self.widgets and self.widgets.healthCalculator then
                self.widgets.healthCalculator:ResetPredictedValues()
            end
        end

        -- private auras
        if self.states.unit ~= value then
            -- print("unitChanged:", self:GetName(), value)
            self.indicators.privateAuras:UpdatePrivateAuraAnchor(value)
        end

        if type(value) == "string" then
            self.states.unit = value
            self.states.displayedUnit = value
            if string.find(value, "^raid%d+$") then Cell.unitButtons.raid.units[value] = self end

            -- range
            -- if value ~= "focus" and not strfind(value, "target$") then
            --     self:RegisterUnitEvent("UNIT_IN_RANGE_UPDATE", value)
            -- end

            -- for omnicd
            if string.match(value, "raid%d") then
                local i = string.match(value, "%d")
                _G["CellRaidFrameMember"..i] = self
                self.unit = value
            end

            -- ResetAuraTables(self)
        -- else
        --     self:UnregisterEvent("UNIT_IN_RANGE_UPDATE")
        end
    end
end

-------------------------------------------------
-- unit button show/hide/enter/leave
-------------------------------------------------
Cell.vars.guids = {} -- guid to unitid
Cell.vars.names = {} -- name to unitid

local function UnitButton_OnShow(self)
    -- print(GetTime(), "OnShow", self:GetName())
    self._updateRequired = nil -- prevent UnitButton_UpdateAll twice. when convert party <-> raid, GROUP_ROSTER_UPDATE fired.
    self._powerUpdateRequired = 1
    UnitButton_RegisterEvents(self)

    --[[
    if self.states.unit then
        -- NOTE: update Cell.vars.guids
        local guid = UnitGUID(self.states.unit)
        if guid then
            Cell.vars.guids[guid] = self.states.unit
        end
        --! NOTE: can't get valid name immediately after an unseen player joining into group
        self.__timer = C_Timer.NewTicker(0.5, function()
            local name = GetUnitName(self.states.unit, true)
            if name and name ~= _G.UNKNOWN then
                Cell.vars.names[name] = self.states.unit
                self.__timer:Cancel()
                self.__timer = nil
            end
        end)
        -- print("show", self.states.unit, guid, name)
    end
    ]]
end

local function UnitButton_OnHide(self)
    -- print(GetTime(), "OnHide", self:GetName())
    UnitButton_UnregisterEvents(self)

    ResetAuraTables(self)

    -- NOTE: update Cell.vars.guids
    -- print("hide", self.states.unit, self.__unitGuid, self.__unitName)
    if self.__unitGuid then
        if not self.isSpotlight then Cell.vars.guids[self.__unitGuid] = nil end
        self.__unitGuid = nil
    end
    if self.__unitName then
        if not self.isSpotlight then Cell.vars.names[self.__unitName] = nil end
        self.__unitName = nil
    end
    self.__displayedGuid = nil
    self._updateRequired = nil
    F.RemoveElementsExceptKeys(self.states, "unit", "displayedUnit")
    -- Reset calculator predicted values so hidden button doesn't hold stale data
    if self.widgets and self.widgets.healthCalculator then
        self.widgets.healthCalculator:ResetPredictedValues()
    end
end

local function UnitButton_OnEnter(self)
    if not IsEncounterInProgress() then UnitButton_UpdateStatusText(self) end

    if highlightEnabled then self.widgets.mouseoverHighlight:Show() end

    local unit = self.states.displayedUnit
    if not unit then return end

    F.ShowTooltips(self, "unit", unit)
end

local function UnitButton_OnLeave(self)
    self.widgets.mouseoverHighlight:Hide()
    GameTooltip:Hide()
end

local UNKNOWN = _G.UNKNOWN
local UNKNOWNOBJECT = _G.UNKNOWNOBJECT
local function UnitButton_OnTick(self)
    -- print(GetTime(), "OnTick", self._updateRequired, self:GetAttribute("refreshOnUpdate"), self:GetName())
    local e = (self.__tickCount or 0) + 1
    if e >= 2 then -- every 0.5 second
        e = 0

        if self.states.unit and self.states.displayedUnit then
            local displayedGuid = UnitGUID(self.states.displayedUnit)
            -- Secret GUID can't be compared against the cached plaintext; skip change detection this tick.
            -- Real unit changes still come through the secure header.
            local displayedGuidReadable = not (Cell.isMidnight and F.IsSecretValue and F.IsSecretValue(displayedGuid))
            if displayedGuidReadable and displayedGuid ~= self.__displayedGuid then
                -- NOTE: displayed unit entity changed
                F.RemoveElementsExceptKeys(self.states, "unit", "displayedUnit")
                self.__displayedGuid = displayedGuid
                if displayedGuid then --? clearing unit may come before hiding
                    self._updateRequired = 1
                    self._powerUpdateRequired = 1
                end
            end

            local guid = UnitGUID(self.states.unit)
            local guidReadable = not (Cell.isMidnight and F.IsSecretValue and F.IsSecretValue(guid))
            if guidReadable and guid and guid ~= self.__unitGuid then
                -- print("guidChanged:", self:GetName(), self.states.unit, guid)
                -- NOTE: unit entity changed
                -- update Cell.vars.guids
                self.__unitGuid = guid
                -- On Midnight 12.0.0+, GUIDs for non-player units in instances are secret
                -- Can't use a secret as a table key â€” only store non-secret GUIDs
                if not self.isSpotlight then
                    if not (Cell.isMidnight and F.IsSecretValue and F.IsSecretValue(guid)) then
                        Cell.vars.guids[guid] = self.states.unit
                    end
                end

                -- NOTE: only save players' names
                if UnitIsPlayer(self.states.unit) then
                    -- update Cell.vars.names
                    local name = GetUnitName(self.states.unit, true)
                    if (name and self.__nameRetries and self.__nameRetries >= 4) or (name and name ~= UNKNOWN and name ~= UNKNOWNOBJECT) then
                        self.__unitName = name
                        if not self.isSpotlight then Cell.vars.names[name] = self.states.unit end
                        self.__nameRetries = nil
                    else
                        -- NOTE: update on next tick
                        -- å›½æœå¯ä»¥èµ·åä¸ºâ€œæœªçŸ¥ç›®æ ‡â€ï¼Œå¹²ï¼å°±åªå¤šé‡è¯•4æ¬¡å¥½äº†
                        self.__nameRetries = (self.__nameRetries or 0) + 1
                        self.__unitGuid = nil
                    end
                end
            end
        end
    end

    self.__tickCount = e

    -- !TODO: use UNIT_DISTANCE_CHECK_UPDATE and UNIT_IN_RANGE_UPDATE events in 10.1.5
    -- if self.states.displayedUnit == "target" or self.states.displayedUnit == "focus" then
        UnitButton_UpdateInRange(self)
    -- end

    -- Gesinnung nachsehen. Ein neutrales Ziel wird feindlich, sobald man es
    -- angreift -- und darauf gibt es kein verlaessliches Ereignis:
    -- UNIT_FACTION meldet den Wechsel nicht, UNIT_THREAT_LIST_UPDATE nur
    -- dort, wo ein Bedrohungssystem laeuft (gemessen: ein Wildtier draussen
    -- blieb gelb, waehrend Blizzards eigener Zielrahmen laengst rot war).
    -- Der Vergleich kostet je halbe Sekunde einen UnitReaction-Aufruf und
    -- faerbt nur, wenn sich wirklich etwas geaendert hat. Knoepfe mit
    -- Klassenfarbe haben keine gemerkte Gesinnung und fallen gleich heraus.
    local gesinnungsEinheit = self.states.displayedUnit or self.states.unit
    if self._gesinnung and gesinnungsEinheit then
        local jetzt = Gesinnung(gesinnungsEinheit)
        if jetzt ~= self._gesinnung then
            UnitButton_UpdateNameTextColor(self)
            UnitButton_UpdateHealthColor(self)
        end
    end

    if self._updateRequired and self._indicatorsReady then
        self._updateRequired = nil
        -- Abgesichert wie beim Registrieren der Ereignisse: wirft der
        -- Vollaufbau hier ungeschuetzt, ist der Durchlauf verloren und der
        -- Rahmen bleibt stehen, bis zufaellig ein neues Ereignis kommt.
        local ok, err = pcall(UnitButton_UpdateAll, self)
        if not ok then
            self._lastUpdateError = tostring(err)
            F.Debug("UnitButton_UpdateAll |cffff0000FAILED (tick):|r", self:GetName(), err)
        end
    end

    --! for Xtarget
    if self:GetAttribute("refreshOnUpdate") then
        local ok, err = pcall(UnitButton_UpdateAll, self)
        if not ok then
            self._lastUpdateError = tostring(err)
            F.Debug("UnitButton_UpdateAll |cffff0000FAILED (refresh):|r", self:GetName(), err)
        end
    end
end

local function UnitButton_OnUpdate(self, elapsed)
    local e = (self.__updateElapsed or 0) + elapsed
    if e > 0.25 then
        e = 0
        UnitButton_OnTick(self)
        UnitButton_UpdateCombatIcon(self)
    end
    self.__updateElapsed = e
end

-------------------------------------------------
-- button functions
-------------------------------------------------
function B.SetPowerSize(button, size)
    -- print(GetTime(), "SetPowerSize", button:GetName(), button:IsShown(), button:IsVisible())
    button.powerSize = size

    if size == 0 then
        HidePowerBar(button)
        button._shouldShowPowerBar = false
    else
        button._shouldShowPowerBar = ShouldShowPowerBar(button)
        if button._shouldShowPowerBar then
            ShowPowerBar(button)
        else
            HidePowerBar(button)
        end
    end
    CheckPowerEventRegistration(button)
end

function B.UpdateShields(button)
    predictionEnabled = CellDB["appearance"]["healPrediction"][1]
    shieldEnabled = CellDB["appearance"]["shield"][1]
    overshieldEnabled = CellDB["appearance"]["overshield"][1]
    overshieldReverseFillEnabled = shieldEnabled and CellDB["appearance"]["overshieldReverseFill"]
    absorbEnabled = CellDB["appearance"]["healAbsorb"][1]
    absorbInvertColor = CellDB["appearance"]["healAbsorbInvertColor"]

    if Cell.isMidnight then
        -- StatusBars on Midnight: use SetStatusBarColor
        button.widgets.shieldBar:SetStatusBarColor(unpack(CellDB["appearance"]["shield"][2]))
        button.widgets.shieldBarR:SetStatusBarColor(unpack(CellDB["appearance"]["shield"][2]))
    else
        -- Textures on pre-Midnight: use SetVertexColor
        button.widgets.shieldBar:SetVertexColor(unpack(CellDB["appearance"]["shield"][2]))
        button.widgets.shieldBarR:SetVertexColor(unpack(CellDB["appearance"]["shield"][2]))
    end
    -- overShieldGlow textures are always textures
    button.widgets.overShieldGlow:SetVertexColor(unpack(CellDB["appearance"]["overshield"][2]))
    button.widgets.overShieldGlowR:SetVertexColor(unpack(CellDB["appearance"]["overshield"][2]))
    if not absorbInvertColor then
        button.widgets.overAbsorbGlow:SetVertexColor(unpack(CellDB["appearance"]["healAbsorb"][2]))
        if Cell.isMidnight then
            button.widgets.absorbsBar:SetStatusBarColor(unpack(CellDB["appearance"]["healAbsorb"][2]))
        else
            button.widgets.absorbsBar:SetVertexColor(unpack(CellDB["appearance"]["healAbsorb"][2]))
        end
    end

    UnitButton_UpdateHealPrediction(button)
    UnitButton_UpdateHealAbsorbs(button)
    UnitButton_UpdateShieldAbsorbs(button)
end

function B.SetTexture(button, tex)
    button.widgets.healthBar:SetStatusBarTexture(tex)
    button.widgets.healthBar:GetStatusBarTexture():SetDrawLayer("ARTWORK", -7) --! VERY IMPORTANT
    button.widgets.healthBarLoss:SetTexture(tex)
    button.widgets.powerBar:SetStatusBarTexture(tex)
    button.widgets.powerBar:GetStatusBarTexture():SetDrawLayer("ARTWORK", -7) --! VERY IMPORTANT
    button.widgets.powerBarLoss:SetTexture(tex)
    if Cell.isMidnight then
        button.widgets.incomingHeal:SetStatusBarTexture(tex)
    else
        button.widgets.incomingHeal:SetTexture(tex)
    end
    button.widgets.damageFlashTex:SetTexture(tex)
end

function B.UpdateColor(button)
    UnitButton_UpdateHealthColor(button)
    UnitButton_UpdatePowerType(button)
    UnitButton_UpdatePowerTextColor(button)
    button:SetBackdropColor(0, 0, 0, CellDB["appearance"]["bgAlpha"])
end

local function IncomingHeal_SetValue_Horizontal(self, incomingPercent, healthPercent)
    local barWidth = self:GetParent():GetWidth()
    local incomingHealWidth = incomingPercent * barWidth
    local lostHealthWidth = barWidth * (1 - healthPercent)

    -- print(incomingPercent, barWidth, incomingHealWidth, lostHealthWidth)
    -- FIXME: if incomingPercent is a very tiny number, like 0.005
    -- P.Scale(incomingHealWidth) ==> 0
    --! if width is set to 0, then the ACTUAL width may be 256!!!

    if lostHealthWidth == 0 then
        self:Hide()
    else
        if lostHealthWidth > incomingHealWidth then
            self:SetWidth(incomingHealWidth)
        else
            self:SetWidth(lostHealthWidth)
        end
        self:Show()
    end
end

local function ShieldBar_SetValue_Horizontal(self, shieldPercent, healthPercent)
    local barWidth = self:GetParent():GetWidth()
    if shieldPercent + healthPercent > 1 then -- overshield
        local p = 1 - healthPercent
        if p ~= 0 then
            if shieldEnabled then
                self:SetWidth(p * barWidth)
                self:Show()
            else
                self:Hide()
            end
        else
            self:Hide()
        end

        if overshieldReverseFillEnabled then
            p = shieldPercent + healthPercent - 1
            if p > healthPercent then p = healthPercent end
            self.shieldBarR:SetWidth(p * barWidth)
            self.shieldBarR:Show()
            if overshieldEnabled then
                self.overShieldGlowR:Show()
            else
                self.overShieldGlowR:Hide()
            end
            self.overShieldGlow:Hide()
        else
            if overshieldEnabled then
                self.overShieldGlow:Show()
            else
                self.overShieldGlow:Hide()
            end
            self.shieldBarR:Hide()
            self.overShieldGlowR:Hide()
        end
    else
        if shieldEnabled then
            self:SetWidth(shieldPercent * barWidth)
            self:Show()
        else
            self:Hide()
        end
        self.shieldBarR:Hide()
        self.overShieldGlow:Hide()
        self.overShieldGlowR:Hide()
    end
end

local function AbsorbsBar_SetValue_Horizontal(self, absorbsPercent, healthPercent)
    if absorbInvertColor then
        local r, g, b = F.InvertColor(self.healthBar:GetStatusBarColor())
        self:SetVertexColor(r, g, b)
        self.overAbsorbGlow:SetVertexColor(r, g, b)
    end

    local barWidth = self:GetParent():GetWidth()
    if absorbsPercent > healthPercent then
        self:SetWidth(healthPercent * barWidth)
        self.overAbsorbGlow:Show()
    else
        self:SetWidth(absorbsPercent * barWidth)
        self.overAbsorbGlow:Hide()
    end
    self:Show()
end

local function DamageFlashTex_SetValue_Horizontal(self, lostPercent)
    local barWidth = self:GetParent():GetWidth()
    self:SetWidth(barWidth * lostPercent)
end

local function IncomingHeal_SetValue_Vertical(self, incomingPercent, healthPercent)
    local barHeight = self:GetParent():GetHeight()
    local incomingHealHeight = incomingPercent * barHeight
    local lostHealthHeight = barHeight * (1 - healthPercent)

    if lostHealthHeight == 0 then
        self:Hide()
    else
        if lostHealthHeight > incomingHealHeight then
            self:SetHeight(incomingHealHeight)
        else
            self:SetHeight(lostHealthHeight)
        end
        self:Show()
    end
end

local function ShieldBar_SetValue_Vertical(self, shieldPercent, healthPercent)
    local barHeight = self:GetParent():GetHeight()
    if shieldPercent + healthPercent > 1 then -- overshield
        local p = 1 - healthPercent
        if p ~= 0 then
            if shieldEnabled then
                self:SetHeight(p * barHeight)
                self:Show()
            else
                self:Hide()
            end
        else
            self:Hide()
        end

        if overshieldReverseFillEnabled then
            p = shieldPercent + healthPercent - 1
            if p > healthPercent then p = healthPercent end
            self.shieldBarR:SetHeight(p * barHeight)
            self.shieldBarR:Show()
            if overshieldEnabled then
                self.overShieldGlowR:Show()
            else
                self.overShieldGlowR:Hide()
            end
            self.overShieldGlow:Hide()
        else
            if overshieldEnabled then
                self.overShieldGlow:Show()
            else
                self.overShieldGlow:Hide()
            end
            self.shieldBarR:Hide()
            self.overShieldGlowR:Hide()
        end
    else
        if shieldEnabled then
            self:SetHeight(shieldPercent * barHeight)
            self:Show()
        else
            self:Hide()
        end
        self.shieldBarR:Hide()
        self.overShieldGlow:Hide()
        self.overShieldGlowR:Hide()
    end
end

local function AbsorbsBar_SetValue_Vertical(self, absorbsPercent, healthPercent)
    if absorbInvertColor then
        local r, g, b = F.InvertColor(self.healthBar:GetStatusBarColor())
        self:SetVertexColor(r, g, b)
        self.overAbsorbGlow:SetVertexColor(r, g, b)
    end

    local barHeight = self:GetParent():GetHeight()
    if absorbsPercent > healthPercent then
        self:SetHeight(healthPercent * barHeight)
        self.overAbsorbGlow:Show()
    else
        self:SetHeight(absorbsPercent * barHeight)
        self.overAbsorbGlow:Hide()
    end
    self:Show()
end

local function DamageFlashTex_SetValue_Vertical(self, lostPercent)
    local barHeight = self:GetParent():GetHeight()
    self:SetHeight(barHeight * lostPercent)
end

function B.SetOrientation(button, orientation, rotateTexture)
    local healthBar = button.widgets.healthBar
    local healthBarLoss = button.widgets.healthBarLoss
    local powerBar = button.widgets.powerBar
    local powerBarLoss = button.widgets.powerBarLoss
    local incomingHeal = button.widgets.incomingHeal
    local damageFlashTex = button.widgets.damageFlashTex
    local gapTexture = button.widgets.gapTexture
    local shieldBar = button.widgets.shieldBar
    local shieldBarR = button.widgets.shieldBarR
    local overShieldGlow = button.widgets.overShieldGlow
    local overShieldGlowR = button.widgets.overShieldGlowR
    local overAbsorbGlow = button.widgets.overAbsorbGlow
    local absorbsBar = button.widgets.absorbsBar

    gapTexture:SetColorTexture(unpack(CELL_BORDER_COLOR))

    button.orientation = orientation
    if orientation == "vertical_health" then
        healthBar:SetOrientation("vertical")
        powerBar:SetOrientation("horizontal")
    else
        healthBar:SetOrientation(orientation)
        powerBar:SetOrientation(orientation)
    end
    healthBar:SetRotatesTexture(rotateTexture)
    powerBar:SetRotatesTexture(rotateTexture)

    button.indicators.healthThresholds:SetOrientation(orientation)

    if rotateTexture then
        F.RotateTexture(healthBarLoss, 90)
        F.RotateTexture(powerBarLoss, 90)
        if not Cell.isMidnight then F.RotateTexture(incomingHeal, 90) end
        F.RotateTexture(damageFlashTex, 90)
        -- F.RotateTexture(shieldBar, 90)
        -- F.RotateTexture(absorbsBar, 90)
    else
        F.RotateTexture(healthBarLoss, 0)
        F.RotateTexture(powerBarLoss, 0)
        if not Cell.isMidnight then F.RotateTexture(incomingHeal, 0) end
        F.RotateTexture(damageFlashTex, 0)
        -- F.RotateTexture(overShieldGlow, 0)
        -- F.RotateTexture(shieldBar, 0)
        -- F.RotateTexture(absorbsBar, 0)
    end

    if orientation == "horizontal" then
        -- update healthBarLoss
        P.ClearPoints(healthBarLoss)
        P.Point(healthBarLoss, "TOPRIGHT", healthBar)
        P.Point(healthBarLoss, "BOTTOMLEFT", healthBar:GetStatusBarTexture(), "BOTTOMRIGHT")

        -- update powerBarLoss
        P.ClearPoints(powerBarLoss)
        P.Point(powerBarLoss, "TOPRIGHT", powerBar)
        P.Point(powerBarLoss, "BOTTOMLEFT", powerBar:GetStatusBarTexture(), "BOTTOMRIGHT")

        -- update gapTexture
        P.ClearPoints(gapTexture)
        P.Point(gapTexture, "BOTTOMLEFT", powerBar, "TOPLEFT")
        P.Point(gapTexture, "BOTTOMRIGHT", powerBar, "TOPRIGHT")
        P.Height(gapTexture, CELL_BORDER_SIZE)

        if Cell.isMidnight then
            -- Midnight: anchor incomingHeal to health fill edge so it starts where health ends
            P.ClearPoints(incomingHeal)
            P.Point(incomingHeal, "TOPLEFT", healthBar:GetStatusBarTexture(), "TOPRIGHT")
            P.Point(incomingHeal, "BOTTOMLEFT", healthBar:GetStatusBarTexture(), "BOTTOMRIGHT")
            incomingHeal:SetOrientation("horizontal")
            shieldBar:SetOrientation("horizontal")
            shieldBarR:SetOrientation("horizontal")
            absorbsBar:SetOrientation("horizontal")
        else
            -- Pre-Midnight: Textures with manual positioning
            -- update incomingHeal
            incomingHeal.SetValue = IncomingHeal_SetValue_Horizontal
            P.ClearPoints(incomingHeal)
            P.Point(incomingHeal, "TOPLEFT", healthBar:GetStatusBarTexture(), "TOPRIGHT")
            P.Point(incomingHeal, "BOTTOMLEFT", healthBar:GetStatusBarTexture(), "BOTTOMRIGHT")

            -- update shieldBar
            shieldBar.SetValue = ShieldBar_SetValue_Horizontal
            P.ClearPoints(shieldBar)
            P.Point(shieldBar, "TOPLEFT", healthBar:GetStatusBarTexture(), "TOPRIGHT")
            P.Point(shieldBar, "BOTTOMLEFT", healthBar:GetStatusBarTexture(), "BOTTOMRIGHT")

            -- update shieldBarR
            P.ClearPoints(shieldBarR)
            P.Point(shieldBarR, "TOPRIGHT", healthBar:GetStatusBarTexture())
            P.Point(shieldBarR, "BOTTOMRIGHT", healthBar:GetStatusBarTexture())

            -- update absorbsBar
            absorbsBar.SetValue = AbsorbsBar_SetValue_Horizontal
            P.ClearPoints(absorbsBar)
            P.Point(absorbsBar, "TOPRIGHT", healthBar:GetStatusBarTexture())
            P.Point(absorbsBar, "BOTTOMRIGHT", healthBar:GetStatusBarTexture())
        end

        -- update overShieldGlow
        P.ClearPoints(overShieldGlow)
        P.Point(overShieldGlow, "TOPRIGHT")
        P.Point(overShieldGlow, "BOTTOMRIGHT")
        P.Width(overShieldGlow, 4)
        F.RotateTexture(overShieldGlow, 0)

        -- update overShieldGlowR
        P.ClearPoints(overShieldGlowR)
        P.Point(overShieldGlowR, "TOP", shieldBarR, "TOPLEFT", 0, 0)
        P.Point(overShieldGlowR, "BOTTOM", shieldBarR, "BOTTOMLEFT", 0, 0)
        P.Width(overShieldGlowR, 8)
        F.RotateTexture(overShieldGlowR, 0)

        -- update overAbsorbGlow
        P.ClearPoints(overAbsorbGlow)
        P.Point(overAbsorbGlow, "TOPLEFT")
        P.Point(overAbsorbGlow, "BOTTOMLEFT")
        P.Width(overAbsorbGlow, 4)
        F.RotateTexture(overAbsorbGlow, 0)

        -- update damageFlashTex
        damageFlashTex.SetValue = DamageFlashTex_SetValue_Horizontal
        P.ClearPoints(damageFlashTex)
        P.Point(damageFlashTex, "TOPLEFT", healthBar:GetStatusBarTexture(), "TOPRIGHT")
        P.Point(damageFlashTex, "BOTTOMLEFT", healthBar:GetStatusBarTexture(), "BOTTOMRIGHT")

    else -- vertical / vertical_health
        P.ClearPoints(healthBarLoss)
        P.Point(healthBarLoss, "TOPRIGHT", healthBar)
        P.Point(healthBarLoss, "BOTTOMLEFT", healthBar:GetStatusBarTexture(), "TOPLEFT")

        if orientation == "vertical" then
            -- update powerBarLoss
            P.ClearPoints(powerBarLoss)
            P.Point(powerBarLoss, "TOPRIGHT", powerBar)
            P.Point(powerBarLoss, "BOTTOMLEFT", powerBar:GetStatusBarTexture(), "TOPLEFT")

            -- update gapTexture
            P.ClearPoints(gapTexture)
            P.Point(gapTexture, "TOPRIGHT", powerBar, "TOPLEFT")
            P.Point(gapTexture, "BOTTOMRIGHT", powerBar, "BOTTOMLEFT")
            P.Width(gapTexture, CELL_BORDER_SIZE)
        else -- vertical_health
            -- update powerBarLoss
            P.ClearPoints(powerBarLoss)
            P.Point(powerBarLoss, "TOPRIGHT", powerBar)
            P.Point(powerBarLoss, "BOTTOMLEFT", powerBar:GetStatusBarTexture(), "BOTTOMRIGHT")

            -- update gapTexture
            P.ClearPoints(gapTexture)
            P.Point(gapTexture, "BOTTOMLEFT", powerBar, "TOPLEFT")
            P.Point(gapTexture, "BOTTOMRIGHT", powerBar, "TOPRIGHT")
            P.Height(gapTexture, CELL_BORDER_SIZE)
        end

        if Cell.isMidnight then
            -- Midnight: anchor incomingHeal to health fill edge so it starts where health ends
            P.ClearPoints(incomingHeal)
            P.Point(incomingHeal, "BOTTOMLEFT", healthBar:GetStatusBarTexture(), "TOPLEFT")
            P.Point(incomingHeal, "BOTTOMRIGHT", healthBar:GetStatusBarTexture(), "TOPRIGHT")
            incomingHeal:SetOrientation("vertical")
            shieldBar:SetOrientation("vertical")
            shieldBarR:SetOrientation("vertical")
            absorbsBar:SetOrientation("vertical")
        else
            -- Pre-Midnight: Textures with manual positioning
            -- update incomingHeal
            incomingHeal.SetValue = IncomingHeal_SetValue_Vertical
            P.ClearPoints(incomingHeal)
            P.Point(incomingHeal, "BOTTOMLEFT", healthBar:GetStatusBarTexture(), "TOPLEFT")
            P.Point(incomingHeal, "BOTTOMRIGHT", healthBar:GetStatusBarTexture(), "TOPRIGHT")

            -- update shieldBar
            shieldBar.SetValue = ShieldBar_SetValue_Vertical
            P.ClearPoints(shieldBar)
            P.Point(shieldBar, "BOTTOMLEFT", healthBar:GetStatusBarTexture(), "TOPLEFT")
            P.Point(shieldBar, "BOTTOMRIGHT", healthBar:GetStatusBarTexture(), "TOPRIGHT")

            -- update shieldBarR
            P.ClearPoints(shieldBarR)
            P.Point(shieldBarR, "TOPLEFT", healthBar:GetStatusBarTexture())
            P.Point(shieldBarR, "TOPRIGHT", healthBar:GetStatusBarTexture())

            -- update absorbsBar
            absorbsBar.SetValue = AbsorbsBar_SetValue_Vertical
            P.ClearPoints(absorbsBar)
            P.Point(absorbsBar, "TOPLEFT", healthBar:GetStatusBarTexture())
            P.Point(absorbsBar, "TOPRIGHT", healthBar:GetStatusBarTexture())
        end

        -- update overShieldGlow
        P.ClearPoints(overShieldGlow)
        P.Point(overShieldGlow, "TOPLEFT")
        P.Point(overShieldGlow, "TOPRIGHT")
        P.Height(overShieldGlow, 4)
        F.RotateTexture(overShieldGlow, 90)

        -- update overShieldGlowR
        P.ClearPoints(overShieldGlowR)
        P.Point(overShieldGlowR, "LEFT", shieldBarR, "BOTTOMLEFT", 0, 0)
        P.Point(overShieldGlowR, "RIGHT", shieldBarR, "BOTTOMRIGHT", 0, 0)
        P.Height(overShieldGlowR, 8)
        F.RotateTexture(overShieldGlowR, 90)

        -- update overAbsorbGlow
        P.ClearPoints(overAbsorbGlow)
        P.Point(overAbsorbGlow, "BOTTOMLEFT")
        P.Point(overAbsorbGlow, "BOTTOMRIGHT")
        P.Height(overAbsorbGlow, 4)
        F.RotateTexture(overAbsorbGlow, 90)

        -- update damageFlashTex
        damageFlashTex.SetValue = DamageFlashTex_SetValue_Vertical
        P.ClearPoints(damageFlashTex)
        P.Point(damageFlashTex, "BOTTOMLEFT", healthBar:GetStatusBarTexture(), "TOPLEFT")
        P.Point(damageFlashTex, "BOTTOMRIGHT", healthBar:GetStatusBarTexture(), "TOPRIGHT")
    end

    -- update actions
    I.UpdateActionsOrientation(button, orientation)
end

function B.UpdateHighlightColor(button)
    button.widgets.targetHighlight:SetBackdropBorderColor(unpack(CellDB["appearance"]["targetColor"]))
    button.widgets.mouseoverHighlight:SetBackdropBorderColor(unpack(CellDB["appearance"]["mouseoverColor"]))
end

function B.UpdateHighlightSize(button)
    local targetHighlight = button.widgets.targetHighlight
    local mouseoverHighlight = button.widgets.mouseoverHighlight

    local size = CellDB["appearance"]["highlightSize"]

    if size ~= 0 then
        highlightEnabled = true

        P.ClearPoints(targetHighlight)
        P.ClearPoints(mouseoverHighlight)

        -- update point
        if size < 0 then
            size = abs(size)
            P.Point(targetHighlight, "TOPLEFT", button, "TOPLEFT")
            P.Point(targetHighlight, "BOTTOMRIGHT", button, "BOTTOMRIGHT")
            P.Point(mouseoverHighlight, "TOPLEFT", button, "TOPLEFT")
            P.Point(mouseoverHighlight, "BOTTOMRIGHT", button, "BOTTOMRIGHT")
        else
            P.Point(targetHighlight, "TOPLEFT", button, "TOPLEFT", -size, size)
            P.Point(targetHighlight, "BOTTOMRIGHT", button, "BOTTOMRIGHT", size, -size)
            P.Point(mouseoverHighlight, "TOPLEFT", button, "TOPLEFT", -size, size)
            P.Point(mouseoverHighlight, "BOTTOMRIGHT", button, "BOTTOMRIGHT", size, -size)
        end

        -- update thickness
        targetHighlight:SetBackdrop({edgeFile = Cell.vars.whiteTexture, edgeSize = P.Scale(size)})
        mouseoverHighlight:SetBackdrop({edgeFile = Cell.vars.whiteTexture, edgeSize = P.Scale(size)})

        -- update color
        targetHighlight:SetBackdropBorderColor(unpack(CellDB["appearance"]["targetColor"]))
        mouseoverHighlight:SetBackdropBorderColor(unpack(CellDB["appearance"]["mouseoverColor"]))

        UnitButton_UpdateTarget(button) -- 0->!0 show highlight again
    else
        highlightEnabled = false
        targetHighlight:Hide()
        mouseoverHighlight:Hide()
    end
end

-- raidIcons
function B.UpdatePlayerRaidIcon(button, enabled)
    if not button:IsShown() then return end
    UnitButton_UpdatePlayerRaidIcon(button)
    if enabled then
        button:RegisterEvent("RAID_TARGET_UPDATE")
    else
        button:UnregisterEvent("RAID_TARGET_UPDATE")
    end
end

function B.UpdateTargetRaidIcon(button, enabled)
    if not button:IsShown() then return end
    UnitButton_UpdateTargetRaidIcon(button)
    if enabled then
        button:RegisterEvent("UNIT_TARGET")
    else
        button:UnregisterEvent("UNIT_TARGET")
    end
end

-- readyCheckIcon
function B.UpdateReadyCheckIcon(button, enabled)
    if not button:IsShown() then return end
    UnitButton_UpdateReadyCheck(button)
    if enabled then
        button:RegisterEvent("READY_CHECK")
        button:RegisterEvent("READY_CHECK_FINISHED")
        button:RegisterEvent("READY_CHECK_CONFIRM")
    else
        button:UnregisterEvent("READY_CHECK")
        button:UnregisterEvent("READY_CHECK_FINISHED")
        button:UnregisterEvent("READY_CHECK_CONFIRM")
    end
end

-- healthText
function B.UpdateHealthText(button)
    if button.states.displayedUnit then
        UnitButton_UpdateHealthStates(button)
    end
end

-- powerText
function B.UpdatePowerText(button)
    if button.states.displayedUnit then
        UnitButton_UpdatePowerStates(button)
        UnitButton_UpdatePowerText(button)
        UnitButton_UpdatePowerTextColor(button)
    end
end

-- statusText
function B.UpdateStatusText(button)
    UnitButton_UpdateStatusText(button)
end

-- shields
function B.UpdateShield(button)
    UnitButton_UpdateShieldAbsorbs(button)
end

-- animation
function B.UpdateAnimation(button)
    barAnimationType = CellDB["appearance"]["barAnimation"]

    if barAnimationType == "Smooth" then
        button.widgets.healthBar.SetBarValue = button.widgets.healthBar.SetSmoothedValue
        button.widgets.powerBar.SetBarValue = button.widgets.powerBar.SetSmoothedValue
    else
        button.widgets.healthBar:ResetSmoothedValue()
        button.widgets.healthBar.SetBarValue = button.widgets.healthBar.SetValue
        button.widgets.powerBar:ResetSmoothedValue()
        button.widgets.powerBar.SetBarValue = button.widgets.powerBar.SetValue
    end

    if barAnimationType ~= "Flash" then
        button.widgets.damageFlashAG:Finish()
    end
end

-- damageFlash
function B.ShowFlash(button, lostPercent)
    button.widgets.damageFlashTex:SetValue(lostPercent)
    button.widgets.damageFlashAG:Play()
end

function B.HideFlash(button)
    button.widgets.damageFlashAG:Finish()
end

-- backdrop
function B.UpdateBackdrop(button)
    if CELL_BORDER_SIZE == 0 then
        button:SetBackdrop({bgFile = Cell.vars.whiteTexture})
        button:SetBackdropColor(0, 0, 0, CellDB["appearance"]["bgAlpha"])
    else
        button:SetBackdrop({bgFile = Cell.vars.whiteTexture, edgeFile = Cell.vars.whiteTexture, edgeSize = P.Scale(CELL_BORDER_SIZE)})
        button:SetBackdropColor(0, 0, 0, CellDB["appearance"]["bgAlpha"])
        button:SetBackdropBorderColor(unpack(CELL_BORDER_COLOR))
    end
end

-- pixel perfect
function B.UpdatePixelPerfect(button, updateIndicators)
    if not InCombatLockdown() then P.Resize(button) end
    P.Reborder(button)

    P.Repoint(button.widgets.healthBar)
    P.Repoint(button.widgets.healthBarLoss)
    P.Repoint(button.widgets.powerBar)
    P.Repoint(button.widgets.powerBarLoss)
    P.Repoint(button.widgets.gapTexture)
    P.Resize(button.widgets.gapTexture)

    P.Repoint(button.widgets.incomingHeal)
    P.Repoint(button.widgets.shieldBar)
    P.Repoint(button.widgets.absorbsBar)
    P.Repoint(button.widgets.damageFlashTex)

    P.Resize(button.widgets.overShieldGlow)
    P.Repoint(button.widgets.overShieldGlow)
    P.Resize(button.widgets.overAbsorbGlow)
    P.Repoint(button.widgets.overAbsorbGlow)

    B.UpdateHighlightSize(button)
    B.UpdateBackdrop(button)

    if updateIndicators then
        -- indicators
        for _, i in next, button.indicators do
            if i.UpdatePixelPerfect then
                i:UpdatePixelPerfect()
            end
        end
    end

    button.widgets.srIcon:UpdatePixelPerfect()
end

B.UpdateAll = UnitButton_UpdateAll
B.UpdateHealth = UnitButton_UpdateHealth
B.UpdateHealthMax = UnitButton_UpdateHealthMax
B.UpdateAuras = UnitButton_UpdateAuras
B.UpdateName = UnitButton_UpdateName

-------------------------------------------------
-- unit button init
-------------------------------------------------
-- local startTimeCache, statusCache = {}, {}
local startTimeCache = {}

-- Layers ---------------------------------------
-- OVERLAY
-- ARTWORK
--  -2 overAbsorbGlow
--  -3 absorbsBar
--  -4 overShieldGlow, overShieldGlowR
--  -5 shieldBar, shieldBarR
--	-6 incomingHeal, damageFlashTex
--	-7 healthBar, healthBarLoss
-- BORDER
--  0 gapTexture
-- BACKGROUND
-------------------------------------------------

-- NOTE: prevent a nil method error
local DumbFunc = function() end

function CellUnitButton_OnLoad(button)
    local name = button:GetName()

    button.widgets = {}
    button.states = {}
    button.indicators = {}

    -- Health prediction calculator (Patch 12.0.0+)
    if Cell.isMidnight and CreateUnitHealPredictionCalculator then
        button.widgets.healthCalculator = CreateUnitHealPredictionCalculator()
        -- Separate calculator for heal prediction so clamp settings don't
        -- corrupt the shared healthCalculator used by health/absorb reads.
        button.widgets.healPredictionCalculator = CreateUnitHealPredictionCalculator()

        -- Dritter Rechner, ausschliesslich fuer die Ueberschild-Erkennung.
        -- Mit Klammerung auf die FEHLENDE Gesundheit liefert GetDamageAbsorbs
        -- als zweiten Rueckgabewert den geheimen Bool "geklammert" -- wahr
        -- genau dann, wenn der Schild mehr abdeckt als an Gesundheit fehlt.
        -- Das ist die einzige Ueberschild-Information, die ohne Rechnen auf
        -- geheimen Werten zu bekommen ist; BetterBlizzFrames macht es auf
        -- Forever genauso (forever/modules/overshields.lua,
        -- BBF_UnitFrameHealPredictionBars_Update).
        -- Eigener Rechner, weil der Klammermodus die Schildwerte des
        -- gemeinsamen healthCalculator veraendern wuerde.
        local klammer = Enum and Enum.UnitDamageAbsorbClampMode
            and Enum.UnitDamageAbsorbClampMode.MissingHealth
        if klammer ~= nil then
            local ueber = CreateUnitHealPredictionCalculator()
            if ueber and ueber.SetDamageAbsorbClampMode then
                ueber:SetDamageAbsorbClampMode(klammer)
                button.widgets.overshieldCalculator = ueber
            end
        end
    end

    InitAuraTables(button)

    -- ping system
    Mixin(button, PingableType_UnitFrameMixin)
    button:SetAttribute("ping-receiver", true)

    function button:GetTargetPingGUID()
        return button.__unitGuid
    end

    -- background
    -- local background = button:CreateTexture(name.."Background", "BORDER")
    -- button.widgets.background = background
    -- background:SetAllPoints(button)
    -- background:SetTexture(Cell.vars.whiteTexture)
    -- background:SetVertexColor(0, 0, 0, 1)

    -- NOTE: SecureUnitButton has no OnActionButtonPressAndHoldRelease
    -- button:SetAttribute("pressAndHoldAction", true)
    -- button:SetAttribute("typerelease", "macro")

    -- backdrop
    -- button:SetBackdrop({bgFile = Cell.vars.whiteTexture, edgeFile = Cell.vars.whiteTexture, edgeSize = P.Scale(CELL_BORDER_SIZE)})
    -- button:SetBackdropColor(0, 0, 0, 1)
    -- button:SetBackdropBorderColor(unpack(CELL_BORDER_COLOR))

    -- healthbar
    local healthBar = CreateFrame("StatusBar", name.."HealthBar", button)
    button.widgets.healthBar = healthBar
    -- P.Point(healthBar, "TOPLEFT", button, "TOPLEFT", 1, -1)
    -- P.Point(healthBar, "BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 4)
    healthBar:SetStatusBarTexture(Cell.vars.texture)
    healthBar:GetStatusBarTexture():SetDrawLayer("ARTWORK", -7)
    healthBar:SetFrameLevel(button:GetFrameLevel()+1)
    healthBar.SetBarValue = healthBar.SetValue

    -- healthBar:SetScript("OnValueChanged", function(self, value)
    --     if value == 0 then
    --         healthBar:SetValue(0.1)
    --     end
    -- end)

    -- hp loss
    local healthBarLoss = button:CreateTexture(name.."HealthBarLoss", "ARTWORK", nil , -7)
    button.widgets.healthBarLoss = healthBarLoss
    -- P.Point(healthBarLoss, "TOPRIGHT", healthBar)
    -- P.Point(healthBarLoss, "BOTTOMLEFT", healthBar:GetStatusBarTexture(), "BOTTOMRIGHT")
    healthBarLoss:SetTexture(Cell.vars.texture)

    -- powerbar
    local powerBar = CreateFrame("StatusBar", name.."PowerBar", button)
    button.widgets.powerBar = powerBar
    -- P.Point(powerBar, "TOPLEFT", healthBar, "BOTTOMLEFT", 0, -1)
    -- P.Point(powerBar, "BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
    powerBar:SetStatusBarTexture(Cell.vars.texture)
    powerBar:GetStatusBarTexture():SetDrawLayer("ARTWORK", -7)
    powerBar:SetFrameLevel(button:GetFrameLevel()+2)
    powerBar.SetBarValue = powerBar.SetValue

    local gapTexture = button:CreateTexture(nil, "BORDER")
    button.widgets.gapTexture = gapTexture
    -- P.Point(gapTexture, "BOTTOMLEFT", powerBar, "TOPLEFT")
    -- P.Point(gapTexture, "BOTTOMRIGHT", powerBar, "TOPRIGHT")
    -- P.Height(gapTexture, 1)
    gapTexture:SetColorTexture(unpack(CELL_BORDER_COLOR))

    -- power loss
    local powerBarLoss = button:CreateTexture(name.."PowerBarLoss", "ARTWORK", nil , -7)
    button.widgets.powerBarLoss = powerBarLoss
    -- P.Point(powerBarLoss, "TOPRIGHT", powerBar)
    -- P.Point(powerBarLoss, "BOTTOMLEFT", powerBar:GetStatusBarTexture(), "BOTTOMRIGHT")
    powerBarLoss:SetTexture(Cell.vars.texture)

    -- incoming heal
    local incomingHeal
    if Cell.isMidnight then
        -- Midnight: StatusBar so native SetMinMaxValues/SetValue work with secret values
        -- Health values are always secret in instances, so we must use calculator-based StatusBar
        incomingHeal = CreateFrame("StatusBar", name.."IncomingHealBar", healthBar)
        incomingHeal:SetStatusBarTexture(Cell.vars.texture)
        incomingHeal:GetStatusBarTexture():SetDrawLayer("ARTWORK", -6)
        incomingHeal:SetFrameLevel(healthBar:GetFrameLevel()+1)
        -- Positioned by SetOrientation (anchored to health fill edge, not SetAllPoints)
        -- Compatibility shims: map Texture methods to StatusBar equivalents
        incomingHeal.SetVertexColor = incomingHeal.SetStatusBarColor
        incomingHeal.SetTexture = incomingHeal.SetStatusBarTexture
    else
        -- Pre-Midnight: Texture with manual width/height positioning
        incomingHeal = healthBar:CreateTexture(name.."IncomingHealBar", "ARTWORK", nil, -3)
        incomingHeal:SetTexture(Cell.vars.texture)
        incomingHeal.SetValue = DumbFunc
    end
    button.widgets.incomingHeal = incomingHeal
    incomingHeal:Hide()

    --* indicatorFrame
    local indicatorFrame = CreateFrame("Frame", name.."IndicatorFrame", button)
    button.widgets.indicatorFrame = indicatorFrame
    indicatorFrame:SetFrameLevel(button:GetFrameLevel()+220)
    indicatorFrame:SetAllPoints(button)

    --* tsGlowFrame (Targeted Spells)
    local tsGlowFrame = CreateFrame("Frame", name.."TSGlowFrame", button)
    button.widgets.tsGlowFrame = tsGlowFrame
    tsGlowFrame:SetFrameLevel(button:GetFrameLevel()+200)
    tsGlowFrame:SetAllPoints(button)

    --* srGlowFrame (Spell Request)
    local srGlowFrame = CreateFrame("Frame", name.."SRGlowFrame", button)
    button.widgets.srGlowFrame = srGlowFrame
    srGlowFrame:SetFrameLevel(button:GetFrameLevel()+200)
    srGlowFrame:SetAllPoints(button)

    --* drGlowFrame (Dispel Request)
    local drGlowFrame = CreateFrame("Frame", name.."DRGlowFrame", button)
    button.widgets.drGlowFrame = drGlowFrame
    drGlowFrame:SetFrameLevel(button:GetFrameLevel()+200)
    drGlowFrame:SetAllPoints(button)

    --* highLevelFrame
    local highLevelFrame = CreateFrame("Frame", name.."HighLevelFrame", button)
    button.widgets.highLevelFrame = highLevelFrame
    highLevelFrame:SetFrameLevel(button:GetFrameLevel()+140)
    highLevelFrame:SetAllPoints(button)

    --* midLevelFrame
    local midLevelFrame = CreateFrame("Frame", name.."MidLevelFrame", button)
    button.widgets.midLevelFrame = midLevelFrame
    midLevelFrame:SetFrameLevel(button:GetFrameLevel()+120)
    midLevelFrame:SetAllPoints(healthBar)

    -- shield bar
    local shieldBar
    if Cell.isMidnight then
        -- Midnight: StatusBar so native SetMinMaxValues/SetValue work with secret values
        shieldBar = CreateFrame("StatusBar", name.."ShieldBar", midLevelFrame)
        shieldBar:SetStatusBarTexture("Interface\\AddOns\\Cell\\Media\\shield")
        shieldBar:GetStatusBarTexture():SetDrawLayer("ARTWORK", -5)
        shieldBar:SetFrameLevel(midLevelFrame:GetFrameLevel()+1)
        shieldBar:SetAllPoints(healthBar)
        -- Compatibility shims: map Texture methods to StatusBar equivalents
        shieldBar.SetVertexColor = shieldBar.SetStatusBarColor
        shieldBar.SetTexture = shieldBar.SetStatusBarTexture
    else
        -- Pre-Midnight: Texture with manual width/height positioning
        shieldBar = midLevelFrame:CreateTexture(name.."ShieldBar", "ARTWORK", nil, -5)
        shieldBar:SetTexture("Interface\\AddOns\\Cell\\Media\\shield", "REPEAT", "REPEAT")
        shieldBar:SetHorizTile(true)
        shieldBar:SetVertTile(true)
        shieldBar.SetValue = DumbFunc
    end
    button.widgets.shieldBar = shieldBar
    shieldBar:Hide()

    local shieldBarR
    if Cell.isMidnight then
        -- Midnight: StatusBar for reverse-fill shield display with secret values
        shieldBarR = CreateFrame("StatusBar", name.."ShieldBarR", midLevelFrame)
        shieldBarR:SetStatusBarTexture("Interface\\AddOns\\Cell\\Media\\shield")
        shieldBarR:GetStatusBarTexture():SetDrawLayer("ARTWORK", -5)
        shieldBarR:SetFrameLevel(midLevelFrame:GetFrameLevel()+1)
        shieldBarR:SetAllPoints(healthBar)
        shieldBarR:SetReverseFill(true)
        -- Compatibility shims: map Texture methods to StatusBar equivalents
        shieldBarR.SetVertexColor = shieldBarR.SetStatusBarColor
        shieldBarR.SetTexture = shieldBarR.SetStatusBarTexture
    else
        -- Pre-Midnight: Texture with manual width/height positioning
        shieldBarR = midLevelFrame:CreateTexture(name.."ShieldBarR", "ARTWORK", nil, -5)
        shieldBarR:SetTexture("Interface\\AddOns\\Cell\\Media\\shield", "REPEAT", "REPEAT")
        shieldBarR:SetHorizTile(true)
        shieldBarR:SetVertTile(true)
    end
    button.widgets.shieldBarR = shieldBarR
    shieldBarR:Hide()
    shieldBar.shieldBarR = shieldBarR

    -- over-shield glow
    local overShieldGlow = midLevelFrame:CreateTexture(name.."OverShieldGlow", "ARTWORK", nil, -4)
    button.widgets.overShieldGlow = overShieldGlow
    overShieldGlow:SetTexture("Interface\\AddOns\\Cell\\Media\\overshield")
    -- overShieldGlow:SetBlendMode("ADD")
    overShieldGlow:Hide()
    shieldBar.overShieldGlow = overShieldGlow

    -- over-shield glow reversed
    local overShieldGlowR = midLevelFrame:CreateTexture(name.."OverShieldGlowR", "ARTWORK", nil, -4)
    button.widgets.overShieldGlowR = overShieldGlowR
    overShieldGlowR:SetTexture("Interface\\AddOns\\Cell\\Media\\overshield_reversed")
    -- overShieldGlowR:SetBlendMode("ADD")
    overShieldGlowR:Hide()
    shieldBar.overShieldGlowR = overShieldGlowR

    -- over-absorb glow
    local overAbsorbGlow = midLevelFrame:CreateTexture(name.."OverAbsorbGlow", "ARTWORK", nil, -2)
    button.widgets.overAbsorbGlow = overAbsorbGlow
    overAbsorbGlow:SetTexture("Interface\\AddOns\\Cell\\Media\\overabsorb")
    -- overAbsorbGlow:SetBlendMode("ADD")
    overAbsorbGlow:Hide()

    -- absorbs bar
    local absorbsBar
    if Cell.isMidnight then
        -- Midnight: StatusBar so native SetMinMaxValues/SetValue work with secret values
        absorbsBar = CreateFrame("StatusBar", name.."AbsorbsBar", midLevelFrame)
        absorbsBar:SetStatusBarTexture("Interface\\AddOns\\Cell\\Media\\shield.tga")
        absorbsBar:GetStatusBarTexture():SetDrawLayer("ARTWORK", 1)
        absorbsBar:SetStatusBarColor(1, 0.1, 0.1, 1)
        absorbsBar:SetFrameLevel(midLevelFrame:GetFrameLevel()+2)
        absorbsBar:SetAllPoints(healthBar)
        absorbsBar:SetReverseFill(true)
        -- Compatibility shims: map Texture methods to StatusBar equivalents
        absorbsBar.SetVertexColor = absorbsBar.SetStatusBarColor
        absorbsBar.SetTexture = absorbsBar.SetStatusBarTexture
    else
        -- Pre-Midnight: Texture with manual width/height positioning
        absorbsBar = midLevelFrame:CreateTexture(name.."AbsorbsBar", "ARTWORK", nil, 1)
        absorbsBar:SetTexture("Interface\\AddOns\\Cell\\Media\\shield.tga", "REPEAT", "REPEAT")
        absorbsBar:SetHorizTile(true)
        absorbsBar:SetVertTile(true)
        absorbsBar:SetVertexColor(1, 0.1, 0.1, 1)
        absorbsBar.SetValue = DumbFunc
    end
    button.widgets.absorbsBar = absorbsBar
    absorbsBar.healthBar = healthBar
    -- absorbsBar:SetBlendMode("ADD")
    absorbsBar:Hide()
    absorbsBar.overAbsorbGlow = overAbsorbGlow

    -- Midnight: Overlay StatusBars need initial min/max for SetValue to work before UpdateHealthMax fires
    if Cell.isMidnight then
        if button.widgets.incomingHeal then
            button.widgets.incomingHeal:SetMinMaxValues(0, 1)
        end
        if button.widgets.shieldBar then
            button.widgets.shieldBar:SetMinMaxValues(0, 1)
        end
        if button.widgets.shieldBarR then
            button.widgets.shieldBarR:SetMinMaxValues(0, 1)
        end
        if button.widgets.absorbsBar then
            button.widgets.absorbsBar:SetMinMaxValues(0, 1)
        end
    end

    -- bar animation
    -- flash
    local damageFlashTex = healthBar:CreateTexture(name.."DamageFlash", "ARTWORK", nil, -6)
    button.widgets.damageFlashTex = damageFlashTex
    damageFlashTex:SetTexture(Cell.vars.whiteTexture)
    damageFlashTex:SetVertexColor(1, 1, 1, 0.7)
    -- P.Point(damageFlashTex, "TOPLEFT", healthBar:GetStatusBarTexture(), "TOPRIGHT")
    -- P.Point(damageFlashTex, "BOTTOMLEFT", healthBar:GetStatusBarTexture(), "BOTTOMRIGHT")
    damageFlashTex:Hide()
    damageFlashTex.SetValue = DumbFunc

    -- damage flash animation group
    local damageFlashAG = damageFlashTex:CreateAnimationGroup()
    button.widgets.damageFlashAG = damageFlashAG

    local alpha = damageFlashAG:CreateAnimation("Alpha")
    alpha:SetFromAlpha(0.7)
    alpha:SetToAlpha(0)
    alpha:SetDuration(0.2)

    damageFlashAG:SetScript("OnPlay", function(self)
        damageFlashTex:Show()
    end)

    damageFlashAG:SetScript("OnFinished", function(self)
        damageFlashTex:Hide()
    end)

    -- smooth
    Mixin(healthBar, SmoothStatusBarMixin)
    Mixin(powerBar, SmoothStatusBarMixin)

    -- target highlight
    local targetHighlight = CreateFrame("Frame", name.."TargetHighlight", button, "BackdropTemplate")
    button.widgets.targetHighlight = targetHighlight
    targetHighlight:SetIgnoreParentAlpha(true)
    targetHighlight:SetFrameLevel(button:GetFrameLevel()+3)
    -- targetHighlight:SetBackdrop({edgeFile = Cell.vars.whiteTexture, edgeSize = P.Scale(1)})
    -- P.Point(targetHighlight, "TOPLEFT", button, "TOPLEFT", -1, 1)
    -- P.Point(targetHighlight, "BOTTOMRIGHT", button, "BOTTOMRIGHT", 1, -1)
    targetHighlight:Hide()

    -- mouseover highlight
    local mouseoverHighlight = CreateFrame("Frame", name.."MouseoverHighlight", button, "BackdropTemplate")
    button.widgets.mouseoverHighlight = mouseoverHighlight
    mouseoverHighlight:SetIgnoreParentAlpha(true)
    mouseoverHighlight:SetFrameLevel(button:GetFrameLevel()+4)
    -- mouseoverHighlight:SetBackdrop({edgeFile = Cell.vars.whiteTexture, edgeSize = P.Scale(1)})
    -- P.Point(mouseoverHighlight, "TOPLEFT", button, "TOPLEFT", -1, 1)
    -- P.Point(mouseoverHighlight, "BOTTOMRIGHT", button, "BOTTOMRIGHT", 1, -1)
    mouseoverHighlight:Hide()

    -- readyCheck highlight
    -- local readyCheckHighlight = button:CreateTexture(name.."ReadyCheckHighlight", "BACKGROUND")
    -- button.widgets.readyCheckHighlight = readyCheckHighlight
    -- readyCheckHighlight:SetPoint("TOPLEFT", -1, 1)
    -- readyCheckHighlight:SetPoint("BOTTOMRIGHT", 1, -1)
    -- readyCheckHighlight:SetTexture(Cell.vars.whiteTexture)
    -- readyCheckHighlight:Hide()

    -- aggro bar
    local aggroBar = Cell.CreateStatusBar(name.."AggroBar", indicatorFrame, 20, 4, 100, true)
    button.indicators.aggroBar = aggroBar
    aggroBar:Hide()

    -- indicators
    I.CreateCastBar(button) -- Forever: Faehigkeitenbalken
    I.CreateUnitInfo(button) -- Forever: Stufe und Art
    I.CreateClassification(button) -- Forever: Elite-Abzeichen
    I.CreateNameText(button)
    I.CreateStatusText(button)
    I.CreateHealthText(button)
    I.CreatePowerText(button)
    I.CreateStatusIcon(button)
    I.CreateRoleIcon(button)
    I.CreateLeaderIcon(button)
    I.CreateCombatIcon(button)
    I.CreateReadyCheckIcon(button)
    I.CreateAggroBlink(button)
    I.CreateAggroBorder(button)
    I.CreatePlayerRaidIcon(button)
    I.CreateTargetRaidIcon(button)
    I.CreateShieldBar(button)
    I.CreateAoEHealing(button)
    I.CreateTankActiveMitigation(button)
    -- I.CreateDefensiveCooldowns(button)
    -- I.CreateExternalCooldowns(button)
    -- I.CreateAllCooldowns(button)
    -- I.CreateDebuffs(button)
    I.CreateDispels(button)
    I.CreateRaidDebuffs(button)
    I.CreatePrivateAuras(button)
    I.CreateTargetedSpells(button)
    I.CreateTargetCounter(button)
    I.CreateCrowdControls(button)
    I.CreateActions(button)
    I.CreateMissingBuffs(button)
    I.CreateHealthThresholds(button)
    U.CreateSpellRequestIcon(button)
    U.CreateDispelRequestText(button)

    button._waitingForIndicatorCreation = true

    -- events
    button:SetScript("OnAttributeChanged", UnitButton_OnAttributeChanged) -- init
    button:HookScript("OnShow", UnitButton_OnShow)
    button:HookScript("OnHide", UnitButton_OnHide) -- use _onhide for click-castings
    button:HookScript("OnEnter", UnitButton_OnEnter) -- SecureHandlerEnterLeaveTemplate
    button:HookScript("OnLeave", UnitButton_OnLeave) -- SecureHandlerEnterLeaveTemplate
    button:SetScript("OnUpdate", UnitButton_OnUpdate)
    button:SetScript("OnEvent", UnitButton_OnEvent)
    button:RegisterForClicks("AnyDown")
end
