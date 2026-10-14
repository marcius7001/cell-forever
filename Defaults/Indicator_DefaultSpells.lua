local _, Cell = ...
local L = Cell.L
local I = Cell.iFuncs
local F = Cell.funcs

-------------------------------------------------
-- dispelBlacklist
-------------------------------------------------
-- suppress dispel highlight
local dispelBlacklist = {}

function I.GetDefaultDispelBlacklist()
    return dispelBlacklist
end

-------------------------------------------------
-- debuffBlacklist
-------------------------------------------------
local debuffBlacklist = {
    8326, -- 鬼魂 - Ghost
}

function I.GetDefaultDebuffBlacklist()
    -- local temp = {}
    -- for i, id in pairs(debuffBlacklist) do
    --     temp[i] = F.GetSpellInfo(id)
    -- end
    -- return temp
    return debuffBlacklist
end

-------------------------------------------------
-- bigDebuffs
-------------------------------------------------
local bigDebuffs = {
    -----------------------------------------------
    -- 226512, -- 鲜血脓液（血池）
    -----------------------------------------------
    -- NOTE: Thundering Affix - Dragonflight Season 1
    -- 396369, -- 闪电标记
    -- 396364, -- 狂风标记
    -----------------------------------------------
    -- NOTE: Shrouded Affix - Shadowlands Season 4
    -- 373391, -- 梦魇
    -- 373429, -- 腐臭虫群
    -----------------------------------------------
    -- NOTE: Encrypted Affix - Shadowlands Season 3
    -- 尤型拆卸者
    -- 366297, -- 解构
    -- 366288, -- 猛力砸击
    -----------------------------------------------
    -- NOTE: Tormented Affix - Shadowlands Season 2
    -- 焚化者阿寇拉斯
    -- 355732, -- 融化灵魂
    -- 355738, -- 灼热爆破
    -- 凇心之欧罗斯
    -- 356667, -- 刺骨之寒
    -- 刽子手瓦卢斯
    -- 356925, -- 屠戮
    -- 356923, -- 撕裂
    -- 358973, -- 恐惧浪潮
    -- 粉碎者索苟冬
    -- 355806, -- 重压
    -- 358777, -- 痛苦之链
}

function I.GetDefaultBigDebuffs()
    return bigDebuffs
end

-------------------------------------------------
-- aoeHealings
-------------------------------------------------
local aoeHealings = {
    ["DRUID"] = {
        [740] = true,      -- 宁静 - Tranquility
    },

    ["EVOKER"] = {
    },

    ["MONK"] = {
    },

    ["PALADIN"] = {
    },

    ["PRIEST"] = {
        [596]    = true,   -- 治疗祷言 - Prayer of Healing
        -- [110744] = true,   -- 神圣之星 - Divine Star (removed in 12.0)
        -- [314867] = true,   -- 暗影盟约 - Shadow Covenant (removed in 12.0)
        [15290]  = true,   -- 吸血鬼的拥抱 - Vampiric Embrace
    },

    ["SHAMAN"] = {
        [1064]   = true,   -- 治疗链 - Chain Heal
        -- [157503] = true,   -- 暴雨图腾 - Cloudburst (removed in 12.0)
    },
}

function I.GetAoEHealings()
    return aoeHealings
end

local builtInAoEHealings = {}
local customAoEHealings = {}

function I.UpdateAoEHealings(t)
    -- user disabled
    wipe(builtInAoEHealings)
    for class, spells in pairs(aoeHealings) do
        for id, trackByName in pairs(spells) do
            if not t["disabled"][id] then -- not disabled
                if trackByName then
                    local name = F.GetSpellInfo(id)
                    if name then
                        builtInAoEHealings[name] = true
                    end
                else
                    builtInAoEHealings[id] = true
                end
            end
        end
    end

    -- user created
    wipe(customAoEHealings)
    for _, id in pairs(t["custom"]) do
        customAoEHealings[id] = true
    end
end

function I.IsAoEHealing(name, id)
    if issecretvalue and (issecretvalue(name) or issecretvalue(id)) then return end
    return builtInAoEHealings[name] or builtInAoEHealings[id] or customAoEHealings[id]
end

local summonDuration = {
    -- evoker

    -- monk

    -- shaman
}

do
    local temp = {}
    for id, duration in pairs(summonDuration) do
        -- Forever: unbekannte Spell-IDs liefern nil -> nicht als Tabellenindex benutzen
        local n = F.GetSpellInfo(id)
        if n then temp[n] = duration end
    end
    summonDuration = temp
end

function I.GetSummonDuration(spellName)
    return summonDuration[spellName]
end

-------------------------------------------------
-- externalCooldowns
-------------------------------------------------
local externals = { -- true: track by name, false: track by id
    ["DEATHKNIGHT"] = {
    },

    ["DEMONHUNTER"] = {
    },

    ["DRUID"] = {
    },

    ["EVOKER"] = {
    },

    ["MAGE"] = {
    },

    ["MONK"] = {
    },

    ["PALADIN"] = {
        [19752] = true, -- Goettliches Eingreifen (aus Indicator_DefaultSpells_TBC.lua)
        [1022] = true, -- 保护祝福 - Blessing of Protection
        [6940] = true, -- 牺牲祝福 - Blessing of Sacrifice
        -- [211210] = true, -- 提尔的保护
        -- [216328] = true, -- 光之优雅
    },

    ["PRIEST"] = {
    },

    ["ROGUE"] = {
    },

    ["SHAMAN"] = {
        [8178] = true, -- 根基图腾 - Grounding Totem
    },

    ["WARRIOR"] = {
    },
}

function I.GetExternals()
    return externals
end

local builtInExternals = {}
local customExternals = {}
-- Flache ID-Menge fuer Blizzards Aurencontainer (includeSpellIDs). Cells
-- eigene Logik laeuft unveraendert ueber builtInExternals weiter -- diese
-- Menge kommt NUR dazu, sie ersetzt nichts.
local externalIds = {}

local function UpdateExternals(id, trackByName)
    if trackByName then
        local name = F.GetSpellInfo(id)
        if name then
            builtInExternals[name] = true
        end
    else
        builtInExternals[id] = true
    end
end

function I.UpdateExternals(t)
    -- user disabled
    wipe(builtInExternals)
    wipe(externalIds)
    for class, spells in pairs(externals) do
        for id, v in pairs(spells) do
            if not t["disabled"][id] then -- not disabled
                if type(v) == "table" then
                    builtInExternals[id] = true -- for I.IsExternalCooldown()
                    I.GetForeverSpellIds(id, externalIds)
                    for subId, subTrackByName in pairs(v) do
                        UpdateExternals(subId, subTrackByName)
                        I.GetForeverSpellIds(subId, externalIds)
                    end
                else
                    UpdateExternals(id, v)
                    I.GetForeverSpellIds(id, externalIds)
                end
            end
        end
    end

    -- user created
    wipe(customExternals)
    for _, id in pairs(t["custom"]) do
        I.GetForeverSpellIds(id, externalIds)
        -- local name = F.GetSpellInfo(id)
        -- if name then
        --     customExternals[name] = true
        -- end
        customExternals[id] = true
    end
end

local UnitIsUnit = UnitIsUnit
local bos = F.GetSpellInfo(6940) -- 牺牲祝福
function I.IsExternalCooldown(name, id, source, target)
    if issecretvalue and (issecretvalue(name) or issecretvalue(id)) then return end
    if name == bos then
        if source ~= nil and target ~= nil then
            -- NOTE: hide bos on caster
            -- Forever: UnitIsUnit kann einen geheimen Boolean liefern, und die
            -- Token selbst koennen geheim sein -- darum oben Vergleich gegen
            -- nil statt Wahrheitspruefung. Laesst sich das Ergebnis nicht
            -- lesen, lieber anzeigen: ein zu viel gezeigter Eigenbuff ist
            -- harmloser als ein uebersehenes fremdes Schutzband.
            local aufSichSelbst = UnitIsUnit(source, target)
            if not F.IsValueNonSecret(aufSichSelbst) then return true end
            return not aufSichSelbst
        else
            return true
        end
    else
        return builtInExternals[name] or builtInExternals[id] or customExternals[id]
    end
end

-------------------------------------------------
-- defensiveCooldowns
-------------------------------------------------
local defensives = { -- true: track by name, false: track by id
    ["DEATHKNIGHT"] = {
    },

    ["DEMONHUNTER"] = {
    },

    ["DRUID"] = {
        [22812] = true, -- 树皮术 - Barkskin
        [22842] = true, -- 狂暴回复 - Frenzied Regeneration
    },

    ["EVOKER"] = {
    },

    ["HUNTER"] = {
        [19263] = true, -- Ablenkung / Deterrence -- aus Indicator_DefaultSpells_Vanilla.lua
    },

    ["MAGE"] = {
    },

    ["MONK"] = {
    },

    ["PALADIN"] = {
        [20925] = true, -- Heiliger Schild (aus Indicator_DefaultSpells_TBC.lua)
        [498] = true, -- 圣佑术 - Divine Protection
        [642] = true, -- 圣盾术 - Divine Shield
    },

    ["PRIEST"] = {
        [19236] = true, -- 绝望祷言 - Desperate Prayer
        [586] = true, -- 渐隐术 -- TODO: 373446 通透影像 - Fade
        [27827] = true, -- 救赎之魂 - Spirit of Redemption
    },

    ["ROGUE"] = {
        [1966] = true, -- 佯攻 - Feint
        [5277] = true, -- 闪避 - Evasion
    },

    ["SHAMAN"] = {
    },

    ["WARLOCK"] = {
    },

    ["WARRIOR"] = {
        [871] = true, -- 盾墙 - Shield Wall
        [12975] = true, -- 破釜沉舟 - Last Stand
        [23920] = true, -- 法术反射 - Spell Reflection
    },
}

function I.GetDefensives()
    return defensives
end

local builtInDefensives = {}
local customDefensives = {}
-- Siehe externalIds: flache ID-Menge fuer den Aurencontainer, zusaetzlich.
local defensiveIds = {}

function I.UpdateDefensives(t)
    -- user disabled
    wipe(builtInDefensives)
    wipe(defensiveIds)
    for class, spells in pairs(defensives) do
        for id, trackByName in pairs(spells) do
            if not t["disabled"][id] then -- not disabled
                if trackByName then
                    local name = F.GetSpellInfo(id)
                    if name then
                        builtInDefensives[name] = true
                    end
                else
                    builtInDefensives[id] = true
                end
                -- Der Container filtert nur ueber IDs, und auf diesem Client
                -- traegt jeder Rang eine eigene. Gemessen in
                -- Indicator_ForeverSpellIds.lua.
                I.GetForeverSpellIds(id, defensiveIds)
            end
        end
    end

    -- user created
    wipe(customDefensives)
    for _, id in pairs(t["custom"]) do
        I.GetForeverSpellIds(id, defensiveIds)
        -- local name = F.GetSpellInfo(id)
        -- if name then
        --     customDefensives[name] = true
        -- end
        customDefensives[id] = true
    end
end

function I.IsDefensiveCooldown(name, id)
    if issecretvalue and (issecretvalue(name) or issecretvalue(id)) then return end
    return builtInDefensives[name] or builtInDefensives[id] or customDefensives[id]
end

-------------------------------------------------
-- tankActiveMitigation
-------------------------------------------------
--- Aktive Tank-Minderung.
---
--- HIER LAGEN ZWEI LISTEN NEBENEINANDER, und nur die leere war angeschlossen:
---   * `tankActiveMitigations` -- vollstaendig auskommentiert, wurde aber von
---     I.IsTankActiveMitigation geprueft. Der Indikator bekam nie einen Treffer.
---   * `tankActiveMitigationNames` -- zur Laufzeit gebaut und gueltig, floss
---     aber nur in den Anzeigetext des Optionsfensters.
--- Jetzt speist EIN Durchlauf beides, sodass Pruefung und Anzeige nicht mehr
--- auseinanderlaufen koennen.
---
--- WICHTIG, damit niemand mehr darauf hereinfaellt: die sechs Eintraege sind
--- Legion+/Retail-Inhalte. Auf einem 1.60-Client loest F.GetSpellInfo sie
--- nicht auf, sie werden uebersprungen -- und dann bleibt die Pruefung leer,
--- genau wie vorher. Diese Aenderung stellt also die Architektur richtig,
--- sie bringt den Indikator auf Forever noch nicht zum Leben.
---
--- Dafuer fehlen die Classic-Entsprechungen (Schildblock und Verwandte, je
--- Rang eine eigene ID). Die werden NICHT aus dem Gedaechtnis eingetragen --
--- wie viele der sechs auf diesem Client auflosen, zeigt `/fdiag defensiv`.
local tankActiveMitigations = {}
local tankActiveMitigationNames = {}
do
    local entries = {
        {"DEATHKNIGHT", 195181}, -- Bone Shield
        {"DEMONHUNTER", 203819}, -- Demon Spikes
        {"DRUID",       192081}, -- Ironfur
        {"MONK",        215479}, -- Shuffle
        {"PALADIN",     132403}, -- Shield of the Righteous
        {"WARRIOR",     132404}, -- Shield Block
    }
    for _, e in ipairs(entries) do
        local n = F.GetSpellInfo(e[2])
        if n then
            -- Auf Forever haben Zauber Raenge mit je eigener ID, deshalb wird
            -- wie ueberall sonst zusaetzlich ueber den NAMEN abgeglichen.
            tankActiveMitigations[e[2]] = true
            tankActiveMitigations[n] = true
            tankActiveMitigationNames[#tankActiveMitigationNames + 1] =
                F.GetClassColorStr(e[1])..n.."|r"
        end
    end
end

--- Nur fuer die Diagnose: wie viele Eintraege hat dieser Client aufgeloest?
function I.GetTankActiveMitigationCount()
    return #tankActiveMitigationNames
end

function I.IsTankActiveMitigation(spellId, name)
    if issecretvalue and (issecretvalue(spellId) or issecretvalue(name)) then return end
    return tankActiveMitigations[spellId] or (name and tankActiveMitigations[name])
end

function I.GetTankActiveMitigationString()
    return table.concat(tankActiveMitigationNames, ", ").."."
end

-------------------------------------------------
-- dispels
-------------------------------------------------
local dispellable = {}

-------------------------------------------------
-- Forever (1.60): Bannbarkeit nach Klasse
--
-- Retail leitet aus dem Talentbaum ab, was eine Klasse bannen kann. In Forever
-- gibt es weder C_ClassTalents noch C_Traits, und ohne sie bliebe die Tabelle
-- leer -- der Dispel-Indikator zeigt dann nie etwas an. Ohne Spezialisierungen
-- haengt die Bannbarkeit ohnehin nur an der Klasse. Die Werte stammen aus
-- Cells eigener Classic-Datei Indicator_DefaultSpells_Vanilla.lua.
-------------------------------------------------
local foreverDispels = {
    -- DRUID ----------------
    [11] = {["Curse"] = true, ["Poison"] = true},

    -- MAGE -----------------
    [8] = {["Curse"] = true},

    -- PALADIN --------------
    [2] = {["Disease"] = true, ["Magic"] = true, ["Poison"] = true, ["Bleed"] = true},

    -- PRIEST ---------------
    [5] = {["Disease"] = true, ["Magic"] = true},

    -- SHAMAN ---------------
    [7] = {["Disease"] = true, ["Poison"] = true},
}

function I.CanDispel(dispelType)
    if not dispelType then return end
    return dispellable[dispelType]
end

local dispelNodeIDs = {
    -- DRUID ----------------
        -- 102 - Balance
        [102] = {["Curse"] = 82241, ["Poison"] = 82241},
        -- 103 - Feral
        [103] = {["Curse"] = 82241, ["Poison"] = 82241},
        -- 104 - Guardian
        [104] = {["Curse"] = 82241, ["Poison"] = 82241},
        -- Restoration
        [105] = {["Curse"] = true, ["Magic"] = true, ["Poison"] = true},
    -------------------------

    -- EVOKER ---------------
        -- 1467 - Devastation
        [1467] = {["Curse"] = 93294, ["Disease"] = 93294, ["Poison"] = {93306, 93294}, ["Bleed"] = 93294},
        -- 1468	- Preservation
        [1468] = {["Curse"] = 93294, ["Disease"] = 93294, ["Magic"] = true, ["Poison"] = true, ["Bleed"] = 93294},
        -- 1473 - Augmentation
        [1473] = {["Curse"] = 93294, ["Disease"] = 93294, ["Poison"] = {93306, 93294}, ["Bleed"] = 93294},
    -------------------------

    -- MAGE -----------------
        -- 62 - Arcane
        [62] = {["Curse"] = 62116},
        -- 63 - Fire
        [63] = {["Curse"] = 62116},
        -- 64 - Frost
        [64] = {["Curse"] = 62116},
    -------------------------

    -- MONK -----------------
        -- 268 - Brewmaster
        [268] = {["Disease"] = 101090, ["Poison"] = 101090},
        -- 269 - Windwalker
        [269] = {["Disease"] = 101150, ["Poison"] = 101150},
        -- 270 - Mistweaver
        [270] = {["Disease"] = 101089, ["Magic"] = true, ["Poison"] = 101089},
    -------------------------

    -- PALADIN --------------
        -- 65 - Holy
        [65] = {["Disease"] = 81508, ["Magic"] = true, ["Poison"] = 81508, ["Bleed"] = 81616},
        -- 66 - Protection
        [66] = {["Disease"] = 81507, ["Poison"] = 81507, ["Bleed"] = 81616},
        -- 70 - Retribution
        [70] = {["Disease"] = 81507, ["Poison"] = 81507, ["Bleed"] = 81616},
    -------------------------

    -- PRIEST ---------------
        -- 256 - Discipline
        [256] = {["Disease"] = 82705, ["Magic"] = true},
        -- 257 - Holy
        [257] = {["Disease"] = 82705, ["Magic"] = true},
        -- 258 - Shadow
        [258] = {["Disease"] = 82704, ["Magic"] = 82699},
    -------------------------

    -- SHAMAN ---------------
        -- 262 - Elemental
        [262] = {["Curse"] = 103608, ["Poison"] = 103599},
        -- 263 - Enhancement
        [263] = {["Curse"] = 103608, ["Poison"] = 103599},
        -- 264 - Restoration
        [264] = {["Curse"] = 81073, ["Magic"] = true, ["Poison"] = 103599},
    -------------------------

    -- WARLOCK --------------
        -- 265 - Affliction
        -- [265] = {["Magic"] = function() return IsSpellKnown(89808, true) end},
        -- 266 - Demonology
        -- [266] = {["Magic"] = function() return IsSpellKnown(89808, true) end},
        -- 267 - Destruction
        -- [267] = {["Magic"] = function() return IsSpellKnown(89808, true) end},
    -------------------------
}

local eventFrame = CreateFrame("Frame")
--Whenever anything is committed to the configID, e.g. when saving talents, switching talent loadouts, spending profession points, etc

if UnitClassBase("player") == "WARLOCK" then
    eventFrame:RegisterEvent("UNIT_PET")

    local timer
    eventFrame:SetScript("OnEvent", function(self, event, unit)
        if unit ~= "player" then return end

        if timer then
            timer:Cancel()
        end
        timer = C_Timer.NewTimer(1, function()
            -- update dispellable
            dispellable["Magic"] = IsSpellKnown(89808, true)
            -- texplore(dispellable)
        end)

    end)
else
    eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    -- Forever: TRAIT_CONFIG_UPDATED gehoert zum Talentbaum-System und existiert
    -- dort nicht; RegisterEvent wuerde einen Lua-Fehler werfen.
    pcall(eventFrame.RegisterEvent, eventFrame, "TRAIT_CONFIG_UPDATED")
    -- eventFrame:RegisterEvent("ACTIVE_PLAYER_SPECIALIZATION_CHANGED")

    local function UpdateDispellable()
        -- update dispellable
        wipe(dispellable)
        -- Forever: keine Talentbaeume -> C_ClassTalents/C_Traits fehlen.
        -- Ohne sie bleibt dispellable leer; der Dispel-Indikator zeigt dann nichts an.
        local activeConfigID = C_ClassTalents and C_ClassTalents.GetActiveConfigID
            and C_ClassTalents.GetActiveConfigID()
        if activeConfigID and C_Traits and C_Traits.GetNodeInfo
            and dispelNodeIDs[Cell.vars.playerSpecID] then
            for dispelType, value in pairs(dispelNodeIDs[Cell.vars.playerSpecID]) do
                if type(value) == "boolean" then
                    dispellable[dispelType] = value
                elseif type(value) == "table" then -- more than one trait
                    for _, v in pairs(value) do
                        local nodeInfo = C_Traits.GetNodeInfo(activeConfigID, v)
                        if nodeInfo and nodeInfo.activeRank ~= 0 then
                            dispellable[dispelType] = true
                            break
                        end
                    end
                else -- number: check node info
                    local nodeInfo = C_Traits.GetNodeInfo(activeConfigID, value)
                    if nodeInfo and nodeInfo.activeRank ~= 0 then
                        dispellable[dispelType] = true
                    end
                end
            end
        end

        -- Rueckfall nach Klasse.
        -- Die alte Bedingung lautete "nur wenn C_ClassTalents und C_Traits FEHLEN".
        -- Auf Forever sind beide vorhanden, liefern aber nichts (keine Talentbaeume,
        -- playerSpecID ist nil) -- der Rueckfall lief damit nie und dispellable blieb
        -- leer, der Dispel-Indikator zeigte nie etwas an. Massgeblich ist nicht, ob
        -- die APIs existieren, sondern ob dabei etwas herauskam.
        if not next(dispellable) then
            local byClass = foreverDispels[Cell.vars.playerClassID]
            if byClass then
                for dispelType, value in pairs(byClass) do
                    dispellable[dispelType] = value
                end
            end
        end

        -- texplore(dispellable)
    end

    local timer

    eventFrame:SetScript("OnEvent", function(self, event)
        if event == "PLAYER_ENTERING_WORLD" then
            eventFrame:UnregisterEvent("PLAYER_ENTERING_WORLD")
        end

        if timer then timer:Cancel() end
        timer = C_Timer.NewTimer(1, UpdateDispellable)
    end)

    Cell.RegisterCallback("SpecChanged", "Dispellable_SpecChanged", function()
        if timer then timer:Cancel() end
        timer = C_Timer.NewTimer(1, UpdateDispellable)
    end)
end

-------------------------------------------------
-- drinking
-------------------------------------------------
local drinks = {
    167152, -- 进食饮水 - Refreshment
    430, -- 喝水 - Drink
    23698, -- Trinken (klassisch) -- aus Indicator_DefaultSpells_Vanilla.lua
}

do
    local temp = {}
    for _, id in pairs(drinks) do
        -- Forever: unbekannte Spell-IDs liefern nil -> nicht als Tabellenindex benutzen
        local n = F.GetSpellInfo(id)
        if n then temp[n] = true end
    end
    drinks = temp
end

function I.IsDrinking(name)
    if issecretvalue and issecretvalue(name) then return end
    return drinks[name]
end

-------------------------------------------------
-- healer
-------------------------------------------------
local spells =  {
    -- druid
    8936, -- 愈合 - Regrowth
    774, -- 回春术 - Rejuvenation
    155777, -- 回春术（萌芽） - Rejuvenation (Germination)
    33763, -- 生命绽放 - Lifebloom
    188550, -- 生命绽放 - Lifebloom
    48438, -- 野性成长 - Wild Growth
    102351, -- 塞纳里奥结界 - Cenarion Ward
    102352, -- 塞纳里奥结界 - Cenarion Ward
    391891, -- 激变蜂群 - Adaptive Swarm
    145205, -- 百花齐放 - Efflorescence
    383193, -- 林地护理 - Grove Tending
    439530, -- 共生绽华 - Symbiotic Blooms
    -- 429224, -- 次级塞纳里奥结界 - Minor Cenarion Ward (removed in 12.0, Durability of Nature redesigned)

    -- evoker
    363502, -- 梦境飞行 - Dream Flight
    370889, -- 双生护卫 - Twin Guardian
    364343, -- 回响 - Echo
    355941, -- 梦境吐息 - Dream Breath
    376788, -- 梦境吐息（回响） - Dream Breath (Echo)
    366155, -- 逆转 - Reversion
    367364, -- 逆转（回响） - Reversion (Echo)
    373862, -- 时空畸体 - Temporal Anomaly
    378001, -- 梦境投影（pvp） - Dream Projection (pvp)
    373267, -- 缚誓生命 - Lifebind
    395296, -- 黑檀之力 (self) - Ebon Might
    395152, -- 黑檀之力 - Ebon Might
    360827, -- 炽火龙鳞 - Blistering Scales
    410089, -- 先知先觉 - Prescience
    406732, -- 空间悖论 (self) - Spatial Paradox
    406789, -- 空间悖论 - Spatial Paradox
    445740, -- 纵焰 - Enkindle
    409895, -- 精神之花 - Spiritbloom (Reverberations, Chronowarden Hero Talent)
    410263, -- 炼狱祝福 - Inferno's Blessing
    410686, -- 共生绽放 - Symbiotic Bloom
    413984, -- 流沙 - Shifting Sands

    -- monk
    119611, -- 复苏之雾 - Renewing Mist
    124682, -- 氤氲之雾 - Enveloping Mist
    325209, -- 氤氲之息 - Enveloping Breath
    406139, -- 真气之茧 - Chi Cocoon from Yu'lon
    406220, -- 真气之茧 - Chi Cocoon from Chi-Ji
    450769, -- 和谐化身 - Aspect of Harmony
    450805, -- 净化之魂 - Purified Spirit
    467281, -- 金创药 - Healing Elixir
    115175, -- 抚慰之雾 - Soothing Mist

    -- paladin
    53563, -- 圣光道标 - Beacon of Light
    223306, -- 赋予信仰 - Bestow Faith
    148039, -- 信仰屏障 - Barrier of Faith
    156910, -- 信仰道标 - Beacon of Faith
    200025, -- 美德道标 - Beacon of Virtue
    287280, -- 圣光闪烁 - Glimmer of Light
    156322, -- 永恒之火 - Eternal Flame
    431381, -- 晨光 - Dawnlight
    388013, -- 阳春祝福 - Blessing of Spring
    388007, -- 仲夏祝福 - Blessing of Summer
    388010, -- 暮秋祝福 - Blessing of Autumn
    388011, -- 凛冬祝福 - Blessing of Winter
    200654, -- 提尔的拯救 - Tyr's Deliverance
    1244893, -- 救世主道标 - Beacon of the Savior

    -- priest
    139, -- 恢复 - Renew
    200829, -- 恳求 - Plea (added in 12.0, Disc)
    41635, -- 愈合祷言 - Prayer of Mending
    17, -- 真言术：盾 - Power Word: Shield
    194384, -- 救赎 - Atonement
    77489, -- 圣光回响 - Echo of Light
    372847, -- 光明之泉恢复 - Blessed Bolt
    -- 443526, -- 慰藉预兆 - Premonition of Solace (removed in 12.0)
    1253593, -- 虚空之盾 - Void Shield

    -- shaman
    974, -- 大地之盾 - Earth Shield
    383648, -- 大地之盾（天赋） - Earth Shield
    61295, -- 激流 - Riptide
    382024, -- 大地生命武器 - Earthliving Weapon
    375986, -- 始源之潮 - Primordial Wave
    444490, -- 源水气泡 - Hydrobubble
    -- 73920, -- 治疗之雨 - Healing Rain
    -- 456366, -- 治疗之雨 - Healing Rain
}

function F.FirstRun()
    local icons = "\n\n"
    for i, id in pairs(spells) do
        local icon = select(2, F.GetSpellInfo(id))
        if icon then
            icons = icons .. "|T"..icon..":0|t"
            if i % 11 == 0 then
                icons = icons .. "\n"
            end
        end
    end

    local popup = Cell.CreateConfirmPopup(Cell.frames.anchorFrame, 200, L["Would you like Cell to create a \"Healers\" indicator (icons)?"]..icons, function(self)
        local currentLayoutTable = Cell.vars.currentLayoutTable

        local last = #currentLayoutTable["indicators"]
        if currentLayoutTable["indicators"][last]["type"] == "built-in" then
            indicatorName = "indicator1"
        else
            indicatorName = "indicator"..(tonumber(strmatch(currentLayoutTable["indicators"][last]["indicatorName"], "%d+"))+1)
        end

        tinsert(currentLayoutTable["indicators"], {
            ["name"] = "Healers",
            ["indicatorName"] = indicatorName,
            ["type"] = "icons",
            ["enabled"] = true,
            ["position"] = {"TOPRIGHT", "button", "TOPRIGHT", 0, 3},
            ["frameLevel"] = 5,
            ["size"] = {13, 13},
            ["num"] = 5,
            ["numPerLine"] = 5,
            ["orientation"] = "right-to-left",
            ["spacing"] = {0, 0},
            ["font"] = {
                {"Cell ".._G.DEFAULT, 11, "Outline", false, "TOPRIGHT", 2, 1, {1, 1, 1}},
                {"Cell ".._G.DEFAULT, 11, "Outline", false, "BOTTOMRIGHT", 2, -1, {1, 1, 1}},
            },
            ["showStack"] = true,
            ["showDuration"] = false,
            ["showAnimation"] = true,
            ["glowOptions"] = {"None", {0.95, 0.95, 0.32, 1}},
            ["auraType"] = "buff",
            ["castBy"] = "me",
            ["auras"] = spells,
        })
        Cell.Fire("UpdateIndicators", Cell.vars.currentLayout, indicatorName, "create", currentLayoutTable["indicators"][last+1])
        CellDB["firstRun"] = false
        F.ReloadIndicatorList()
    end, function()
        CellDB["firstRun"] = false
    end)
    popup:SetPoint("TOPLEFT")
    popup:Show()
end

-------------------------------------------------
-- cleuAuras
-------------------------------------------------
-- local cleuAuras = {}

-- function I.UpdateCleuAuras(t)
--     -- reset
--     wipe(cleuAuras)
--     -- insert
--     for _, c in pairs(t) do
--         local icon = select(2, F.GetSpellInfo(c[1]))
--         cleuAuras[c[1]] = {c[2], icon}
--     end
-- end

-- function I.CheckCleuAura(id)
--     return cleuAuras[id]
-- end

-------------------------------------------------
-- targetedSpells
-------------------------------------------------
local targetedSpells = {
    -- Cataclysm -------------------
    -- 格瑞姆巴托

    -- Mists of Pandaria -----------
    -- 青龙寺 - Temple of the Jade Serpent

    -- Legion ----------------------
    -- 群星庭院 - Court of Stars
    -- 英灵殿 - Halls of Valor

    -- Battle for Azeroth ----------
    -- 围攻伯拉勒斯
    -- 暴富矿区！！
    -- 麦卡贡行动

    -- Shadowlands -----------------
    -- 通灵战潮 - Necrotic Wake
    -- 奈萨里奥的巢穴 - Castle Nathria
    -- 赎罪大厅 - Halls of Atonement
    -- Mists of Tirna Scithe
    -- 彼界 - De Other Side
    -- Spires of Ascenscion
    -- Sanguine Depths
    -- 伤逝剧场 - Theater of Pain
    -- Plaguefall
    -- 328429, -- 窒息勒压
    -- 塔扎维什：琳彩天街
    -- 塔扎维什：索·莉亚的宏图

    -- Dragonflight ----------------
    -- 化身巨龙牢窟 - Vault of the Incarnates
    -- 亚贝鲁斯，焰影熔炉 - Aberrus, the Shadowed Crucible
    -- 阿梅达希尔，梦境之愿 - Amirdrassil, the Dream's Hope
    -- 红玉新生法池 - Ruby Life Pools
    -- 奈萨鲁斯 - Neltharus
    -- 蕨皮山谷 - Brackenhid Hollow
    -- 碧蓝魔馆 - Azure Vault
    -- 诺库德阻击战 - The Nokhud Offensive

    -- The War Within --------------
    -- 圣焰隐修院
    -- 艾拉-卡拉，回响之城
    -- 矶石宝库
    -- 破晨号
    -- 尼鲁巴尔王宫
    -- 暗焰裂口
    -- 燧酿酒庄
    -- 驭雷栖巢
    -- 水闸行动
    -- 奥尔达尼生态圆顶
}

function I.GetDefaultTargetedSpellsList()
    return targetedSpells
end

function I.GetDefaultTargetedSpellsGlow()
    return {"Pixel", {0.95,0.95,0.32,1}, 9, 0.25, 8, 2}
end

-------------------------------------------------
-- Actions
-------------------------------------------------
local actions = {
    {
        6262, -- 治疗石 - Healthstone
        {"A", {0.4, 1, 0}},
    },
    {
        {"A", {1, 0.1, 0.1}},
    },
    {
        {"C3", {1, 1, 0}},
    },
}


function I.GetDefaultActions()
    return actions
end

function I.ConvertActions(db)
    local temp = {}
    for _, t in pairs(db) do
        temp[t[1]] = t[2]
    end
    return temp
end

-------------------------------------------------
-- crowdControls
-------------------------------------------------
local crowdControls = { -- true: track by name, false: track by id
    ["DEATHKNIGHT"] = {
    },

    ["DEMONHUNTER"] = {
        -- [213491] = true, -- 恶魔践踏
    },

    ["DRUID"] = {
        [99] = true, -- 夺魂咆哮 - Incapacitating Roar
        [2637] = true, -- 休眠 - Hibernate
        [5211] = true, -- 蛮力猛击 - Mighty Bash
    },

    ["EVOKER"] = {
    },

    ["HUNTER"] = {
        [1513] = true, -- 恐吓野兽 - Scare Beast
        [3355] = true, -- 冰冻陷阱 - Freezing Trap
        [24394] = true, -- 胁迫 - Intimidation
    },

    ["MAGE"] = {
        [118] = true, -- 变形术 - Polymorph
    },

    ["MONK"] = {
    },

    ["PALADIN"] = {
        [853] = true, -- 制裁之锤 - Hammer of Justice
        [10326] = true, -- 超度邪恶 - Turn Evil
        [20066] = true, -- 忏悔 - Repentance
    },

    ["PRIEST"] = {
        [605] = true, -- 精神控制 - Mind Control
        [8122] = true, -- 心灵尖啸 - Psychic Scream
        [9484] = true, -- 束缚亡灵 - Shackle Undead
        [15487] = true, -- 沉默 - Silence
        -- [226943] = true, -- 心灵炸弹
    },

    ["ROGUE"] = {
        [408] = true, -- 肾击 - Kidney Shot
        [1776] = true, -- 凿击 - Gouge
        [1833] = true, -- 偷袭 - Cheap Shot
        [2094] = true, -- 致盲 - Blind
        [6770] = true, -- 闷棍 - Sap
    },

    ["SHAMAN"] = {
    },

    ["WARLOCK"] = {
        [710] = true, -- 放逐术 - Banish
        [5484] = true, -- 恐惧嚎叫 - Howl of Terror
        [5782] = true, -- 恐惧 - Fear
        [6358] = true, -- 诱惑 - Seduction
        [6789] = true, -- 死亡缠绕 - Mortal Coil
        [22703] = true, -- 地狱火觉醒 - Infernal Awakening
    },

    ["WARRIOR"] = {
        [5246] = true, -- 破胆怒吼 - Intimidating Shout
    },

    ["UNCATEGORIZED"] = {
        [20549] = true, -- 战争践踏 - War Stomp
    }
}

function I.GetCrowdControls()
    return crowdControls
end

local builtInCrowdControls = {}
local customCrowdControls = {}
-- Siehe externalIds: flache ID-Menge fuer den Aurencontainer, zusaetzlich.
local crowdControlIds = {}

function I.UpdateCrowdControls(t)
    -- user disabled
    wipe(builtInCrowdControls)
    wipe(crowdControlIds)
    for class, spells in pairs(crowdControls) do
        for id, trackByName in pairs(spells) do
            if not t["disabled"][id] then -- not disabled
                if trackByName then
                    local name = F.GetSpellInfo(id)
                    if name then
                        builtInCrowdControls[name] = true
                    end
                else
                    builtInCrowdControls[id] = true
                end
                I.GetForeverSpellIds(id, crowdControlIds)
            end
        end
    end

    -- user created
    wipe(customCrowdControls)
    for _, id in pairs(t["custom"]) do
        local name = F.GetSpellInfo(id)
        if name then
            customCrowdControls[name] = true
        end
        I.GetForeverSpellIds(id, crowdControlIds)
    end

end

-------------------------------------------------
-- Flache ID-Mengen fuer Blizzards Aurencontainer
-------------------------------------------------
--- Jeweils { [id] = true }, Raenge und gleichnamige Gegnerfassungen
--- eingerechnet, abgeschaltete Eintraege ausgelassen. Taugt direkt als
--- candidateFilters.includeSpellIDs.
--- Cells eigene Namenslogik bleibt davon unberuehrt -- diese Mengen kommen
--- dazu, sie ersetzen nichts.
function I.GetDefensiveIds()    return defensiveIds end
function I.GetExternalIds()     return externalIds end
function I.GetCrowdControlIds() return crowdControlIds end

function I.IsCrowdControls(name, id)
    if issecretvalue and (issecretvalue(name) or issecretvalue(id)) then return end
    return builtInCrowdControls[name] or builtInCrowdControls[id] or customCrowdControls[name]
end
