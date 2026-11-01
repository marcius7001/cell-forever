local _, Cell = ...
local L = Cell.L
---@type CellFuncs
local F = Cell.funcs
---@class CellIndicatorFuncs
local I = Cell.iFuncs

-- NOTE for Custom Indicator authors (Midnight 12.0.0+):
-- In restricted contexts (encounters, M+, PvP, combat), aura data fields
-- (spellId, expirationTime, applications, icon, etc.) are Secret Values.
-- - DO NOT compare secret values with == or use arithmetic on them
-- - DO NOT use secret values as table keys
-- - FontString:SetText() and SetTexture() ACCEPT secrets safely
-- - Use issecretvalue(val) to check if a value is secret
-- - Use GetRestrictedActionStatus(0) to check if aura access is restricted

-------------------------------------------------
-- custom indicators
-------------------------------------------------
local enabledIndicators = {}
local customIndicators = {
    ["buff"] = {},
    ["debuff"] = {},
}

Cell.snippetVars.enabledIndicators = enabledIndicators
Cell.snippetVars.customIndicators = customIndicators

-- Einblick fuer die Diagnose (/fdiag indik). Reine Leseansicht, gleiche Tabellen.
I._customIndicators = customIndicators
I._enabledIndicators = enabledIndicators

--! init enabledIndicators & customIndicators
function I.UpdateIndicatorTable(indicatorTable)
    local indicatorName = indicatorTable["indicatorName"]
    local auraType = indicatorTable["auraType"]

    -- Forever: Der Typ spellReady haengt an einer Abklingzeit, nicht an
    -- Auren. Er gehoert in keine der beiden Aurentabellen -- stuende er
    -- dort, wuerde ihn jeder Aurendurchlauf wieder verstecken.
    if indicatorTable["type"] == "spellReady" then
        if F.IndikatorAktiv(indicatorTable) then enabledIndicators[indicatorName] = true end
        return
    end

    -- keep custom indicators in table
    if F.IndikatorAktiv(indicatorTable) then enabledIndicators[indicatorName] = true end

    -- NOTE: icons is different from other custom indicators, more like the Debuffs indicator
    if indicatorTable["type"] == "icons" then
        customIndicators[auraType][indicatorName] = {
            ["auras"] = F.ConvertSpellTable(indicatorTable["auras"], indicatorTable["trackByName"]), -- auras to match
            ["found"] = {},
            ["num"] = indicatorTable["num"],
        }
    elseif indicatorTable["type"] == "bars" or indicatorTable["type"] == "blocks" then
        customIndicators[auraType][indicatorName] = {
            ["auras"] = F.ConvertSpellTable_WithColor(indicatorTable["auras"], indicatorTable["trackByName"]), -- auras to match
            ["hasColor"] = true,
            ["found"] = {},
            ["num"] = indicatorTable["num"],
        }
    elseif indicatorTable["type"] == "border" then
        customIndicators[auraType][indicatorName] = {
            ["auras"] = F.ConvertSpellTable_WithColor(indicatorTable["auras"], indicatorTable["trackByName"]), -- auras to match
            ["hasColor"] = true,
            ["top"] = {},
            ["topOrder"] = {},
        }
    else
        customIndicators[auraType][indicatorName] = {
            ["auras"] = F.ConvertSpellTable(indicatorTable["auras"], indicatorTable["trackByName"]), -- auras to match
            ["top"] = {}, -- top aura details
            ["topOrder"] = {}, -- top aura order
        }
    end

    customIndicators[auraType][indicatorName]["name"] = indicatorTable["name"]
    customIndicators[auraType][indicatorName]["type"] = indicatorTable["type"]
    customIndicators[auraType][indicatorName]["castBy"] = indicatorTable["castBy"]

    if auraType == "buff" then
        customIndicators[auraType][indicatorName]["_auras"] = F.Copy(indicatorTable["auras"]) --* save ids
        customIndicators[auraType][indicatorName]["trackByName"] = indicatorTable["trackByName"]
    end
end

function I.CreateIndicator(parent, indicatorTable)
    local indicatorName = indicatorTable["indicatorName"]
    local indicator
    if indicatorTable["type"] == "icon" then
        indicator = I.CreateAura_BarIcon(nil, parent.widgets.indicatorFrame)
    elseif indicatorTable["type"] == "text" then
        indicator = I.CreateAura_Text(nil, parent.widgets.indicatorFrame)
    elseif indicatorTable["type"] == "bar" then
        indicator = I.CreateAura_Bar(nil, parent.widgets.indicatorFrame)
    elseif indicatorTable["type"] == "bars" then
        indicator = I.CreateAura_Bars(nil, parent.widgets.indicatorFrame, 10)
    elseif indicatorTable["type"] == "rect" then
        indicator = I.CreateAura_Rect(nil, parent.widgets.indicatorFrame)
    elseif indicatorTable["type"] == "icons" then
        indicator = I.CreateAura_Icons(nil, parent.widgets.indicatorFrame, 10)
    elseif indicatorTable["type"] == "color" then
        indicator = I.CreateAura_Color(nil, parent)
    elseif indicatorTable["type"] == "texture" then
        indicator = I.CreateAura_Texture(nil, parent.widgets.indicatorFrame)
    elseif indicatorTable["type"] == "glow" then
        indicator = I.CreateAura_Glow(nil, parent.widgets.highLevelFrame)
    elseif indicatorTable["type"] == "overlay" then
        indicator = I.CreateAura_Overlay(nil, parent)
    elseif indicatorTable["type"] == "block" then
        indicator = I.CreateAura_Block(nil, parent.widgets.indicatorFrame)
    elseif indicatorTable["type"] == "blocks" then
        indicator = I.CreateAura_Blocks(nil, parent.widgets.indicatorFrame, 10)
    elseif indicatorTable["type"] == "border" or indicatorTable["type"] == "spellReady" then
        indicator = I.CreateAura_Border(nil, parent.widgets.highLevelFrame)
        if indicatorTable["type"] == "spellReady" then
            -- Der Auren-Rahmen bekommt seine Farbe sonst aus der Aura.
            -- Hier steht sie in den Einstellungen, und die allgemeine
            -- Schleife ruft dafuer SetColor -- die es am Rahmen nicht
            -- gibt. Also nachruesten statt die Schleife aufzubohren.
            indicator.SetColor = function(self, r, g, b, a)
                if self.tex then self.tex:SetVertexColor(r, g, b, a or 1) end
            end
        end
    end
    parent.indicators[indicatorName] = indicator

    return indicator
end

function I.RemoveIndicator(parent, indicatorName, auraType)
    local indicator = parent.indicators[indicatorName]
    indicator:ClearAllPoints()
    indicator:Hide()
    indicator:SetParent(nil)
    parent.indicators[indicatorName] = nil
    enabledIndicators[indicatorName] = nil
    -- Nicht jeder Indikator steht in den Aurentabellen: der Typ
    -- spellReady haengt an einer Abklingzeit und hat keinen auraType.
    if auraType and customIndicators[auraType] then
        customIndicators[auraType][indicatorName] = nil
    end
end

-- used for switching to a new layout
function I.RemoveAllCustomIndicators(parent)
    -- if parent ~= CellIndicatorsPreviewButton then
    --     wipe(enabledIndicators)
    --     wipe(customIndicators["buff"])
    --     wipe(customIndicators["debuff"])
    -- end

    for indicatorName, indicator in pairs(parent.indicators) do
        if string.find(indicatorName, "^[tu]?indicator") then
            indicator:ClearAllPoints()
            indicator:Hide()
            indicator:SetParent(nil)
            parent.indicators[indicatorName] = nil
        end
    end
end

function I.ResetCustomIndicatorTables()
    -- clear
    wipe(enabledIndicators)
    wipe(customIndicators["buff"])
    wipe(customIndicators["debuff"])

    -- update customs
    for i = Cell.defaults.builtIns + 1, #Cell.vars.currentLayoutTable.indicators do
        I.UpdateIndicatorTable(Cell.vars.currentLayoutTable.indicators[i])
    end

    -- Forever: eigene Indikatoren des Zielrahmens. Sie heissen "tindicatorN"
    -- und stehen damit neben denen der Gruppe, nicht an ihrer Stelle.
    local ziel = Cell.vars.currentLayoutTable.targetIndicators
    if type(ziel) == "table" then
        for i = Cell.defaults.builtIns + 1, #ziel do
            I.UpdateIndicatorTable(ziel[i])
        end
    end
end

-- Beim Spezwechsel kann sich aendern, welcher Zauber welchen ersetzt
-- (Heilig-Priester: Machtwort: Schild -> Gebet der Besserung). Die
-- Aurentabellen halten die Ersetzung fest, also neu bauen.
Cell.RegisterCallback("SpecChanged", "CustomIndicators_SpecChanged", function()
    if not Cell.vars.currentLayoutTable then return end
    I.ResetCustomIndicatorTables()
    -- Auch die nativen Aurencontainer tragen die Zauberliste als Filter;
    -- sie muessen die neue Ersetzung ebenfalls bekommen.
    Cell.Fire("UpdateIndicators")
end)

-- Forever: Haken "Allein ausblenden" (hideSolo). Die Aurentabellen bleiben
-- stehen; enabledIndicators entscheidet, was die Durchlaeufe ueberhaupt
-- anfassen, und genau das wird hier neu bewertet. Ein Indikator, der gerade
-- sichtbar ist und nun nicht mehr gelten soll, wird versteckt -- sonst
-- bliebe er stehen, weil ihn niemand mehr aktualisiert.
function I.SoloNeuBewerten()
    local layout = Cell.vars.currentLayoutTable
    if not layout then return false end

    local verstecken, geaendert = {}, false
    for _, liste in ipairs({layout.indicators, layout.targetIndicators}) do
        if type(liste) == "table" then
            for i = Cell.defaults.builtIns + 1, #liste do
                local t = liste[i]
                if t and t["hideSolo"] then
                    local name = t["indicatorName"]
                    local aktiv = F.IndikatorAktiv(t) or nil
                    if enabledIndicators[name] ~= aktiv then
                        enabledIndicators[name] = aktiv
                        geaendert = true
                        if not aktiv then verstecken[name] = true end
                    end
                end
            end
        end
    end

    if next(verstecken) then
        F.IterateAllUnitButtons(function(b)
            for name in pairs(verstecken) do
                local ind = b.indicators and b.indicators[name]
                if ind then ind:Hide() end
            end
        end, true)
    end
    return geaendert
end

-- Allein, in der Gruppe, im Schlachtzug: beim Wechsel neu bewerten. Cell
-- laedt dabei nur dann ein anderes Layout, wenn eines zugeordnet ist -- auf
-- die Bewertung ist also kein Verlass, sie muss selbst laufen.
Cell.RegisterCallback("GroupTypeChanged", "CustomIndicators_GroupTypeChanged", function()
    I.SoloNeuBewerten()
end)

local function UpdateCustomIndicators(layout, indicatorName, setting, value, value2)
    if layout and layout ~= Cell.vars.currentLayout then return end

    if not indicatorName or not string.find(indicatorName, "^[tu]?indicator") then return end

    if setting == "enabled" then
        if value then
            enabledIndicators[indicatorName] = true
        else
            enabledIndicators[indicatorName] = nil
        end
    elseif setting == "auras" then
        customIndicators[value][indicatorName]["_auras"] = F.Copy(value2) --* save ids
        if customIndicators[value][indicatorName]["hasColor"] then
            customIndicators[value][indicatorName]["auras"] = F.ConvertSpellTable_WithColor(value2, customIndicators[value][indicatorName]["trackByName"])
        else
            customIndicators[value][indicatorName]["auras"] = F.ConvertSpellTable(value2, customIndicators[value][indicatorName]["trackByName"])
        end
    elseif setting == "checkbutton" and value == "hideSolo" then
        -- Forever: Der Haken aendert nicht die Einstellung "enabled", nur ob
        -- der Indikator gerade gelten soll.
        I.SoloNeuBewerten()
    elseif setting == "checkbutton" then
        if customIndicators["buff"][indicatorName] then
            customIndicators["buff"][indicatorName][value] = value2
            if value == "trackByName" then
                if customIndicators["buff"][indicatorName]["hasColor"] then
                    customIndicators["buff"][indicatorName]["auras"] = F.ConvertSpellTable_WithColor(customIndicators["buff"][indicatorName]["_auras"], value2)
                else
                    customIndicators["buff"][indicatorName]["auras"] = F.ConvertSpellTable(customIndicators["buff"][indicatorName]["_auras"], value2)
                end
            end
        elseif customIndicators["debuff"][indicatorName] then
            customIndicators["debuff"][indicatorName][value] = value2
        end
    else -- num, castBy
        if customIndicators["buff"][indicatorName] then
            customIndicators["buff"][indicatorName][setting] = value
        elseif customIndicators["debuff"][indicatorName] then
            customIndicators["debuff"][indicatorName][setting] = value
        end
    end
end
Cell.RegisterCallback("UpdateIndicators", "UpdateCustomIndicators", UpdateCustomIndicators)

-------------------------------------------------
-- reset
-------------------------------------------------
function I.ResetCustomIndicators(unitButton, auraType)
    local unit = unitButton.states.displayedUnit

    for indicatorName, indicatorTable in pairs(customIndicators[auraType]) do
        if enabledIndicators[indicatorName] and unitButton.indicators[indicatorName] then
            unitButton.indicators[indicatorName]:Hide(true)
            if indicatorTable["num"] then
                if not indicatorTable["found"][unit] then
                    indicatorTable["found"][unit] = {}
                else
                    wipe(indicatorTable["found"][unit])
                end
            else
                indicatorTable["topOrder"][unit] = 999
                if not indicatorTable["top"][unit] then
                    indicatorTable["top"][unit] = {}
                else
                    wipe(indicatorTable["top"][unit])
                end
            end
        end
    end
end

-------------------------------------------------
-- update
-------------------------------------------------
local function Update(indicator, indicatorTable, unit, spell, start, duration, debuffType, icon, count, refreshing)
    if indicatorTable["num"] then
        if indicatorTable["hasColor"] then
            tinsert(indicatorTable["found"][unit], {indicatorTable["auras"][spell][1], start, duration, debuffType, icon, count, refreshing, indicatorTable["auras"][spell][2]})
        else
            tinsert(indicatorTable["found"][unit], {indicatorTable["auras"][spell], start, duration, debuffType, icon, count, refreshing})
        end
    else
        if indicatorTable["hasColor"] then
            if indicatorTable["auras"][spell][1] < indicatorTable["topOrder"][unit] then
                indicatorTable["topOrder"][unit] = indicatorTable["auras"][spell][1]
                indicatorTable["top"][unit]["start"] = start
                indicatorTable["top"][unit]["duration"] = duration
                indicatorTable["top"][unit]["debuffType"] = debuffType
                indicatorTable["top"][unit]["texture"] = icon
                indicatorTable["top"][unit]["count"] = count
                indicatorTable["top"][unit]["refreshing"] = refreshing
                indicatorTable["top"][unit]["color"] = indicatorTable["auras"][spell][2]
            end
        else
            if indicatorTable["auras"][spell] < indicatorTable["topOrder"][unit] then
                indicatorTable["topOrder"][unit] = indicatorTable["auras"][spell]
                indicatorTable["top"][unit]["start"] = start
                indicatorTable["top"][unit]["duration"] = duration
                indicatorTable["top"][unit]["debuffType"] = debuffType
                indicatorTable["top"][unit]["texture"] = icon
                indicatorTable["top"][unit]["count"] = count
                indicatorTable["top"][unit]["refreshing"] = refreshing
            end
        end
    end
end

function I.UpdateCustomIndicators(unitButton, auraInfo)
    local unit = unitButton.states.displayedUnit

    local auraType = auraInfo.isHelpful and "buff" or "debuff"
    local icon = auraInfo.icon
    -- Midnight 12.0.0+: dispelName may be secret; sanitize to avoid table-key/comparison crashes downstream
    local rawDispelName = auraInfo.dispelName
    local debuffType = auraInfo.isHarmful and ((rawDispelName and (not issecretvalue or not issecretvalue(rawDispelName))) and rawDispelName or "") or nil
    local count = auraInfo.applications
    local duration = auraInfo.duration
    -- Use per-aura check for duration: non-secret auras get real timers, secret ones get zeroed.
    local start
    if F.IsAuraNonSecret(auraInfo) then
        start = (auraInfo.expirationTime or 0) - auraInfo.duration
    else
        start = 0
        duration = 0
    end
    -- Midnight 12.0.0+: sourceUnit ist im Kampf auf fremden Einheiten geheim.
    -- Ohne Ausweichen gaelte die Aura dann als "nicht von mir" und fiele aus
    -- jedem castBy="me"-Indikator heraus. F.IsAuraFromPlayer weicht deshalb
    -- auf das Feld isFromPlayerOrPlayerPet aus. Laesst es sich gar nicht
    -- entscheiden (nil), zaehlt die Aura weder als "me" noch als "others".
    local fromPlayer = F.IsAuraFromPlayer(auraInfo)
    local castByMe = fromPlayer == true
    local castByOthers = fromPlayer == false
    -- Laesst sich der Urheber nicht ermitteln (im Kampf sind sourceUnit UND
    -- isFromPlayerOrPlayerPet geheim), dann NICHT ausblenden: eine Aura zu zeigen,
    -- deren Urheber unklar ist, ist deutlich nuetzlicher als eine leere Anzeige.
    local casterUnknown = fromPlayer == nil

    -- check Bleed
    if auraInfo.isHarmful then
        debuffType = I.CheckDebuffType(debuffType, auraInfo.spellId)
    end

    for indicatorName, indicatorTable in pairs(customIndicators[auraType]) do
        if indicatorName and enabledIndicators[indicatorName] and unitButton.indicators[indicatorName] then
            local spell  --* trackByName
            if indicatorTable["trackByName"] then
                spell = auraInfo.name
            else
                spell = auraInfo.spellId
            end

            -- Midnight 12.0.0+: spell (name or spellId) may be secret; cannot use as table key
            if spell and (not issecretvalue or not issecretvalue(spell)) and indicatorTable["auras"][spell] or (indicatorTable["auras"][0] and duration ~= 0) then -- is in indicator spell list
                -- check caster
                if (indicatorTable["castBy"] == "me" and (castByMe or casterUnknown)) or (indicatorTable["castBy"] == "others" and (castByOthers or casterUnknown)) or (indicatorTable["castBy"] == "anyone") then
                    if auraType == "buff" then
                        Update(unitButton.indicators[indicatorName], indicatorTable, unit, spell, start, duration, debuffType, icon, count, auraInfo.refreshing)
                    else -- debuff
                        Update(unitButton.indicators[indicatorName], indicatorTable, unit, spell, start, duration, debuffType, icon, count, auraInfo.refreshing)
                    end
                end
            end
        end
    end
end

-------------------------------------------------
-- show
-------------------------------------------------
local sort = table.sort
local function comparator(a, b)
    if a[1] and b[1] then
        return a[1] < b[1]
    else
        return a[2] <= b[2]
    end
end

function I.ShowCustomIndicators(unitButton, auraType)
    if not unitButton._indicatorsReady then return end

    local unit = unitButton.states.displayedUnit
    for indicatorName, indicatorTable in pairs(customIndicators[auraType]) do
        local indicator = unitButton.indicators[indicatorName]
        if indicator and enabledIndicators[indicatorName] then
            if indicatorTable["num"] then
                local t = indicatorTable["found"][unit]
                if t[1] then
                    sort(t, comparator)
                    for i = 1, indicatorTable["num"] do
                        if not t[i] then break end
                        -- 1:order, 2:start, 3:duration, 4:debuffType, 5:icon, 6:count, 7:refreshing, 8:color
                        indicator[i]:SetCooldown(t[i][2], t[i][3], t[i][4], t[i][5], t[i][6], t[i][7], t[i][8])
                    end
                    indicator:Show()
                    indicator:UpdateSize()
                end
            else
                if indicatorTable["top"][unit] and indicatorTable["top"][unit]["start"] then
                    indicator:SetCooldown(
                        indicatorTable["top"][unit]["start"],
                        indicatorTable["top"][unit]["duration"],
                        indicatorTable["top"][unit]["debuffType"],
                        indicatorTable["top"][unit]["texture"],
                        indicatorTable["top"][unit]["count"],
                        indicatorTable["top"][unit]["refreshing"],
                        indicatorTable["top"][unit]["color"]
                    )
                end
            end
        end
    end
end