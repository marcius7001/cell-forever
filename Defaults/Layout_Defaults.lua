local addonName, Cell = ...

-- number of built-in indicators
Cell.defaults.builtIns = 35

Cell.defaults.indicatorIndices = {
    ["nameText"] = 1,
    ["statusText"] = 2,
    ["healthText"] = 3,
    ["powerText"] = 4,
    ["healthThresholds"] = 5,
    ["statusIcon"] = 6,
    ["roleIcon"] = 7,
    ["leaderIcon"] = 8,
    ["combatIcon"] = 9,
    ["readyCheckIcon"] = 10,
    ["playerRaidIcon"] = 11,
    ["targetRaidIcon"] = 12,
    ["aggroBlink"] = 13,
    ["aggroBar"] = 14,
    ["aggroBorder"] = 15,
    ["shieldBar"] = 16,
    ["aoeHealing"] = 17,
    ["externalCooldowns"] = 18,
    ["defensiveCooldowns"] = 19,
    ["allCooldowns"] = 20,
    ["tankActiveMitigation"] = 21,
    ["dispels"] = 22,
    ["debuffs"] = 23,
    ["raidDebuffs"] = 24,
    ["privateAuras"] = 25,
    ["targetedSpells"] = 26,
    ["targetCounter"] = 27,
    ["crowdControls"] = 28,
    ["actions"] = 29,
    ["missingBuffs"] = 30,
    ["castBar"] = 31,
    ["unitInfo"] = 32,
    ["classification"] = 33,
    ["headerBar"] = 34,
    ["portrait"] = 35,
}

Cell.defaults.layout = {
    -- ["syncWith"] = "layoutName",
    ["main"] = {
        ["combineGroups"] = false,
        ["sortByRole"] = false,
        ["roleOrder"] = {"TANK", "HEALER", "DAMAGER"},
        ["hideSelf"] = false,
        ["size"] = {66, 46},
        ["position"] = {},
        ["powerSize"] = 2,
        ["orientation"] = "vertical",
        ["anchor"] = "TOPLEFT",
        ["spacingX"] = 3,
        ["spacingY"] = 3,
        ["maxColumns"] = 8,
        ["unitsPerColumn"] = 5,
        ["groupSpacing"] = 0,
    },
    ["pet"] = {
        ["soloEnabled"] = true,
        ["partyEnabled"] = true,
        ["partyDetached"] = false,
        ["raidEnabled"] = false,
        ["sameSizeAsMain"] = true,
        ["sameArrangementAsMain"] = true,
        ["size"] = {66, 46},
        ["position"] = {},
        ["powerSize"] = 2,
        ["orientation"] = "vertical",
        ["anchor"] = "TOPLEFT",
        ["spacingX"] = 3,
        ["spacingY"] = 3,
    },
    ["npc"] = {
        ["enabled"] = true,
        ["separate"] = false,
        ["sameSizeAsMain"] = true,
        ["sameArrangementAsMain"] = true,
        ["size"] = {66, 46},
        ["position"] = {},
        ["powerSize"] = 2,
        ["orientation"] = "vertical",
        ["anchor"] = "TOPLEFT",
        ["spacingX"] = 3,
        ["spacingY"] = 3,
    },
    ["spotlight"] = {
        ["enabled"] = false,
        ["hidePlaceholder"] = false,
        ["units"] = {},
        ["sameSizeAsMain"] = true,
        ["sameArrangementAsMain"] = true,
        ["size"] = {66, 46},
        ["position"] = {},
        ["powerSize"] = 2,
        ["orientation"] = "vertical",
        ["anchor"] = "TOPLEFT",
        ["spacingX"] = 3,
        ["spacingY"] = 3,
    },
    -- Forever: Zielrahmen. Derselbe Schluesselsatz wie ["spotlight"], damit die
    -- Seitenlogik im Layout-Reiter (LoadPageDB) unveraendert damit umgehen kann;
    -- Anordnung und Abstaende sind bei einem einzelnen Knopf ohne Wirkung.
    -- Forever: eigene Rahmen fuer einzelne Einheiten. Jeder haengt an seiner
    -- festen Einheit (RegisterUnitWatch), steht frei im Bild und hat eigene
    -- Groesse; die Indikatoren kommen aus ["unitIndicators"]. Alles aus.
    -- Einheitenrahmen (Forever): Spieler, Ziel, Ziel des Ziels,
    -- Begleiter, Fokus -- je ein freier Rahmen, der den
    -- Standardrahmen ersetzt.
    --   clickCast     Klickzauber des Gruppensatzes auch hier
    --   visibility    Makro-Bedingung wie "[petbattle] hide;show"; leer
    --                 heisst: sichtbar, solange es die Einheit gibt
    --   barOrientation leer heisst: die Ausrichtung des Layouts gilt
    --   hideBlizzard  blendet den Standardrahmen aus, solange dieser
    --                 Rahmen wirklich steht
    ["unitFrames"] = {
        ["player"] = {
            ["enabled"] = false,
            ["size"] = {160, 46},
            ["powerSize"] = 2,
            ["position"] = {},
            ["clickCast"] = true,
            ["visibility"] = "",
            ["barOrientation"] = "",
            ["useTexture"] = false,
            ["texture"] = "Cell " .. _G.DEFAULT,
            ["hideBlizzard"] = true,
        },
        ["target"] = {
            ["enabled"] = false,
            ["size"] = {160, 46},
            ["powerSize"] = 2,
            ["position"] = {},
            ["clickCast"] = true,
            ["visibility"] = "",
            ["barOrientation"] = "",
            ["useTexture"] = false,
            ["texture"] = "Cell " .. _G.DEFAULT,
            ["hideBlizzard"] = true,
        },
        ["pet"] = {
            ["enabled"] = false,
            ["size"] = {120, 36},
            ["powerSize"] = 2,
            ["position"] = {},
            ["clickCast"] = true,
            ["visibility"] = "",
            ["barOrientation"] = "",
            ["useTexture"] = false,
            ["texture"] = "Cell " .. _G.DEFAULT,
            ["hideBlizzard"] = true,
        },
        ["targettarget"] = {
            ["enabled"] = false,
            ["size"] = {120, 36},
            ["powerSize"] = 2,
            ["position"] = {},
            ["clickCast"] = true,
            ["visibility"] = "",
            ["barOrientation"] = "",
            ["useTexture"] = false,
            ["texture"] = "Cell " .. _G.DEFAULT,
            ["hideBlizzard"] = true,
        },
        ["focus"] = {
            ["enabled"] = false,
            ["size"] = {160, 46},
            ["powerSize"] = 2,
            ["position"] = {},
            ["clickCast"] = true,
            ["visibility"] = "",
            ["barOrientation"] = "",
            ["useTexture"] = false,
            ["texture"] = "Cell " .. _G.DEFAULT,
            ["hideBlizzard"] = true,
        },
    },
    ["target"] = {
        ["enabled"] = false,
        ["sameSizeAsMain"] = false,
        ["sameArrangementAsMain"] = true,
        ["size"] = {160, 46},
        -- Standard ist "PLAYER": der Rahmen haengt am eigenen Gruppenknopf,
        -- auf der Seite aus ["memberSide"] -- das eigene Ziel steht also in
        -- derselben Flucht wie die Ziele der Mitglieder. Die uebrigen Werte
        -- (TOP/BOTTOM/LEFT/RIGHT) haengen ihn an den Gruppenblock; Seite und
        -- Versatz sind einstellbar, eine freie Position gibt es nicht.
        ["attachTo"] = "PLAYER",
        ["offset"] = {0, 0},
        -- Zweite Betriebsart: derselbe Rahmen noch einmal neben jedem
        -- Gruppenmitglied, auf dessen Ziel. Groesse und Indikatoren teilt er
        -- sich mit dem grossen Zielrahmen; eigens einstellbar sind nur diese
        -- drei Werte.
        ["memberTargets"] = false,
        -- Begleiter zaehlen nicht als Mitglieder: ihr Ziel bekommt nur einen
        -- Rahmen, wenn das hier an ist. Voraussetzung bleibt ein sichtbarer
        -- Begleiterknopf -- ohne den gibt es nichts, woran er haengen koennte.
        ["petTargets"] = false,
        ["memberSide"] = "RIGHT",
        ["memberOffset"] = {0, 0},
        ["position"] = {},
        ["powerSize"] = 3,
        ["orientation"] = "vertical",
        ["anchor"] = "TOPLEFT",
        ["spacingX"] = 3,
        ["spacingY"] = 3,
    },
    -- ["npc"] = {true, false, {}, false, {66, 46}}, -- npcEnabled, separateNpc, position, sizeEnabled, size
    -- ["pet"] = {true, false, {}, false, {66, 46}}, -- partyPetsEnabled, raidPetsEnabled, raidPetsPosition, sizeEnabled, size
    -- ["spotlight"] = {false, {}, {}, false, {66, 46}}, -- enabled, units, position, sizeEnabled, size
    ["barOrientation"] = {"horizontal", false},
    ["groupFilter"] = {true, true, true, true, true, true, true, true},
    ["powerFilters"] = {
        ["DEATHKNIGHT"] = {["TANK"] = true, ["DAMAGER"] = true},
        ["DEMONHUNTER"] = {["TANK"] = true, ["DAMAGER"] = true},
        ["DRUID"] = {["TANK"] = true, ["DAMAGER"] = true, ["HEALER"] = true},
        ["EVOKER"] = {["DAMAGER"] = true, ["HEALER"] = true},
        ["HUNTER"] = true,
        ["MAGE"] = true,
        ["MONK"] = {["TANK"] = true, ["DAMAGER"] = true, ["HEALER"] = true},
        ["PALADIN"] = {["TANK"] = true, ["DAMAGER"] = true, ["HEALER"] = true},
        ["PRIEST"] = {["DAMAGER"] = true, ["HEALER"] = true},
        ["ROGUE"] = true,
        ["SHAMAN"] = {["DAMAGER"] = true, ["HEALER"] = true},
        ["WARLOCK"] = true,
        ["WARRIOR"] = {["TANK"] = true, ["DAMAGER"] = true},
        ["PET"] = true,
        ["VEHICLE"] = true,
        ["NPC"] = true,
    },
    ["indicators"] = {
        {
            ["name"] = "Name Text",
            ["indicatorName"] = "nameText",
            ["type"] = "built-in",
            ["enabled"] = true,
            ["position"] = {"CENTER", "healthBar", "CENTER", 0, 0},
            ["frameLevel"] = 1,
            ["font"] = {"Cell ".._G.DEFAULT, 13, "None", true},
            ["color"] = {"custom_color", {1, 1, 1}},
            ["vehicleNamePosition"] = {"TOP", 0},
            ["textWidth"] = {"percentage", 0.75},
            ["showGroupNumber"] = false,
        }, -- 1
        {
            ["name"] = "Status Text",
            ["indicatorName"] = "statusText",
            ["type"] = "built-in",
            ["enabled"] = true,
            ["position"] = {"BOTTOM", 0, "justify"},
            ["frameLevel"] = 30,
            ["font"] = {"Cell ".._G.DEFAULT, 11, "None", true},
            ["showTimer"] = true,
            ["showBackground"] = true,
            ["colors"] = {
                ["AFK"] = {1, 0.19, 0.19, 1},
                ["OFFLINE"] = {1, 0.19, 0.19, 1},
                ["DEAD"] = {1, 0.19, 0.19, 1},
                ["GHOST"] = {1, 0.19, 0.19, 1},
                ["FEIGN"] = {1, 1, 0.12, 1},
                ["DRINKING"] = {0.12, 0.75, 1, 1},
                ["PENDING"] = {1, 1, 0.12, 1},
                ["ACCEPTED"] = {0.12, 1, 0.12, 1},
                ["DECLINED"] = {1, 0.19, 0.19, 1},
            },
        }, -- 2
        {
            ["name"] = "Health Text",
            ["indicatorName"] = "healthText",
            ["type"] = "built-in",
            ["enabled"] = false,
            ["position"] = {"TOP", "button", "CENTER", 0, -6},
            ["frameLevel"] = 2,
            ["font"] = {"Cell ".._G.DEFAULT, 10, "None", true},
            ["format"] = {
                ["health1"] = {
                    ["format"] = "effective_percent",
                    ["color"] = {"custom_color", {1, 1, 1}},
                    ["hideIfEmptyOrFull"] = false,
                },
                ["health2"] = {
                    ["format"] = "none",
                    ["color"] = {"custom_color", {1, 1, 1}},
                    ["hideIfEmptyOrFull"] = false,
                    ["delimiter"] = " ",
                },
                ["shields"] = {
                    ["format"] = "none",
                    ["color"] = {"custom_color", {0, 1, 0}},
                    ["delimiter"] = "+",
                },
                ["healAbsorbs"] = {
                    ["format"] = "none",
                    ["color"] = {"custom_color", {1, 0, 0}},
                    ["delimiter"] = "-",
                },
            },
        }, -- 3
        {
            ["name"] = "Power Text",
            ["indicatorName"] = "powerText",
            ["type"] = "built-in",
            ["enabled"] = false,
            ["position"] = {"BOTTOMRIGHT", "button", "BOTTOMRIGHT", 0, 3},
            ["frameLevel"] = 2,
            ["font"] = {"Cell ".._G.DEFAULT, 10, "None", true},
            ["color"] = {"custom_color", {1, 1, 1}},
            ["format"] = "number",
            ["hideIfEmptyOrFull"] = true,
            ["filters"] = {
                ["DEATHKNIGHT"] = {["TANK"] = true, ["DAMAGER"] = true},
                ["DEMONHUNTER"] = {["TANK"] = true, ["DAMAGER"] = true},
                ["DRUID"] = {["TANK"] = true, ["DAMAGER"] = true, ["HEALER"] = true},
                ["EVOKER"] = {["DAMAGER"] = true, ["HEALER"] = true},
                ["HUNTER"] = true,
                ["MAGE"] = true,
                ["MONK"] = {["TANK"] = true, ["DAMAGER"] = true, ["HEALER"] = true},
                ["PALADIN"] = {["TANK"] = true, ["DAMAGER"] = true, ["HEALER"] = true},
                ["PRIEST"] = {["DAMAGER"] = true, ["HEALER"] = true},
                ["ROGUE"] = true,
                ["SHAMAN"] = {["DAMAGER"] = true, ["HEALER"] = true},
                ["WARLOCK"] = true,
                ["WARRIOR"] = {["TANK"] = true, ["DAMAGER"] = true},
                ["PET"] = true,
                ["VEHICLE"] = true,
                ["NPC"] = true,
            },
        }, -- 4
        {
            ["name"] = "Health Thresholds",
            ["indicatorName"] = "healthThresholds",
            ["type"] = "built-in",
            ["enabled"] = false,
            ["thickness"] = 1,
            ["thresholds"] = {
                {0.35, {1, 0, 0, 1}},
            },
        }, -- 5
        {
            ["name"] = "Status Icon",
            ["indicatorName"] = "statusIcon",
            ["type"] = "built-in",
            ["enabled"] = true,
            ["position"] = {"TOP", "button", "TOP", 0, -3},
            ["frameLevel"] = 10,
            ["size"] = {18, 18},
        }, -- 6
        {
            ["name"] = "Role Icon",
            ["indicatorName"] = "roleIcon",
            ["type"] = "built-in",
            ["enabled"] = true,
            ["hideDamager"] = false,
            ["position"] = {"TOPLEFT", "button", "TOPLEFT", 0, 0},
            ["size"] = {11, 11},
            ["roleTexture"] = {"default", "Interface\\AddOns\\ElvUI\\Core\\Media\\Textures\\Tank.tga", "Interface\\AddOns\\ElvUI\\Core\\Media\\Textures\\Healer.tga", "Interface\\AddOns\\ElvUI\\Core\\Media\\Textures\\DPS.tga"},
            ["frameLevel"] = 5,
        }, -- 7
        {
            ["name"] = "Leader Icon",
            ["indicatorName"] = "leaderIcon",
            ["type"] = "built-in",
            ["enabled"] = true,
            ["hideInCombat"] = true,
            ["position"] = {"TOPLEFT", "button", "TOPLEFT", 1, -10},
            ["size"] = {11, 11},
        }, -- 8
        {
            ["name"] = "Combat Icon",
            ["indicatorName"] = "combatIcon",
            ["type"] = "built-in",
            ["enabled"] = false,
            ["position"] = {"BOTTOMRIGHT", "button", "BOTTOMRIGHT", 4, -4},
            ["frameLevel"] = 5,
            ["size"] = {16, 16},
            ["onlyEnableNotInCombat"] = true,
        }, -- 9
        {
            ["name"] = "Ready Check Icon",
            ["indicatorName"] = "readyCheckIcon",
            ["type"] = "built-in",
            ["enabled"] = true,
            ["position"] = {"CENTER", "button", "CENTER", 0, 0},
            ["frameLevel"] = 100,
            ["size"] = {16, 16},
        }, -- 10
        {
            ["name"] = "Raid Icon (player)",
            ["indicatorName"] = "playerRaidIcon",
            ["type"] = "built-in",
            ["enabled"] = true,
            ["position"] = {"TOP", "button", "TOP", 0, 3},
            ["frameLevel"] = 5,
            ["size"] = {14, 14},
            ["alpha"] = 0.77,
        }, -- 11
        {
            ["name"] = "Raid Icon (target)",
            ["indicatorName"] = "targetRaidIcon",
            ["type"] = "built-in",
            ["enabled"] = false,
            ["position"] = {"TOP", "button", "TOP", -14, 3},
            ["frameLevel"] = 5,
            ["size"] = {14, 14},
            ["alpha"] = 0.77,
        }, -- 12
        {
            ["name"] = "Aggro (blink)",
            ["indicatorName"] = "aggroBlink",
            ["type"] = "built-in",
            ["enabled"] = true,
            ["position"] = {"TOPLEFT", "button", "TOPLEFT", 0, 0},
            ["frameLevel"] = 7,
            ["size"] = {11, 11},
        }, -- 13
        {
            ["name"] = "Aggro (bar)",
            ["indicatorName"] = "aggroBar",
            ["type"] = "built-in",
            ["enabled"] = true,
            ["position"] = {"BOTTOMLEFT", "button", "TOPLEFT", 0, -1},
            ["frameLevel"] = 1,
            ["size"] = {20, 4},
        }, -- 14
        {
            ["name"] = "Aggro (border)",
            ["indicatorName"] = "aggroBorder",
            ["type"] = "built-in",
            ["enabled"] = false,
            ["frameLevel"] = 3,
            ["thickness"] = 2,
        }, -- 15
        {
            ["name"] = "Shield Bar",
            ["indicatorName"] = "shieldBar",
            ["type"] = "built-in",
            ["enabled"] = false,
            ["position"] = {"BOTTOMLEFT", nil, "BOTTOMLEFT", 0, 0},
            ["frameLevel"] = 5,
            ["height"] = 4,
            ["color"] = {1, 1, 0, 1},
            ["onlyShowOvershields"] = false,
        }, -- 16
        {
            ["name"] = "AoE Healing",
            ["indicatorName"] = "aoeHealing",
            ["type"] = "built-in",
            ["enabled"] = true,
            ["height"] = 10,
            ["color"] = {1, 1, 0},
        }, -- 17
        {
            ["name"] = "External Cooldowns",
            ["indicatorName"] = "externalCooldowns",
            ["type"] = "built-in",
            ["enabled"] = true,
            ["position"] = {"RIGHT", "button", "RIGHT", 2, 5},
            ["frameLevel"] = 10,
            ["size"] = {12, 20},
            ["showDuration"] = false,
            ["showAnimation"] = true,
            ["num"] = 2,
            ["orientation"] = "right-to-left",
            ["font"] = {
                {"Cell ".._G.DEFAULT, 11, "Outline", false, "TOPRIGHT", 2, 1, {1, 1, 1}},
                {"Cell ".._G.DEFAULT, 11, "Outline", false, "BOTTOMRIGHT", 2, -1, {1, 1, 1}},
            },
            ["glowOptions"] = {"None", {0.95, 0.95, 0.32, 1}}
        }, -- 18
        {
            ["name"] = "Defensive Cooldowns",
            ["indicatorName"] = "defensiveCooldowns",
            ["type"] = "built-in",
            ["enabled"] = true,
            ["position"] = {"LEFT", "button", "LEFT", -2, 5},
            ["frameLevel"] = 10,
            ["size"] = {12, 20},
            ["showDuration"] = false,
            ["showAnimation"] = true,
            ["num"] = 2,
            ["orientation"] = "left-to-right",
            ["font"] = {
                {"Cell ".._G.DEFAULT, 11, "Outline", false, "TOPRIGHT", 2, 1, {1, 1, 1}},
                {"Cell ".._G.DEFAULT, 11, "Outline", false, "BOTTOMRIGHT", 2, -1, {1, 1, 1}},
            },
            ["glowOptions"] = {"None", {0.95, 0.95, 0.32, 1}}
        }, -- 19
        {
            ["name"] = "Externals + Defensives",
            ["indicatorName"] = "allCooldowns",
            ["type"] = "built-in",
            ["enabled"] = false,
            ["position"] = {"LEFT", "button", "LEFT", -2, 5},
            ["frameLevel"] = 10,
            ["size"] = {12, 20},
            ["showDuration"] = false,
            ["showAnimation"] = true,
            ["num"] = 2,
            ["orientation"] = "left-to-right",
            ["font"] = {
                {"Cell ".._G.DEFAULT, 11, "Outline", false, "TOPRIGHT", 2, 1, {1, 1, 1}},
                {"Cell ".._G.DEFAULT, 11, "Outline", false, "BOTTOMRIGHT", 2, -1, {1, 1, 1}},
            },
            ["glowOptions"] = {"None", {0.95, 0.95, 0.32, 1}}
        }, -- 20
        {
            ["name"] = "Tank Active Mitigation",
            ["indicatorName"] = "tankActiveMitigation",
            ["type"] = "built-in",
            ["enabled"] = true,
            ["position"] = {"TOPLEFT", "button", "TOPLEFT", 10, 0},
            ["frameLevel"] = 5,
            ["size"] = {20, 6},
            ["color"] = {"class_color", {0.25, 1, 0}},
        }, -- 21
        {
            ["name"] = "Dispels",
            ["indicatorName"] = "dispels",
            ["type"] = "built-in",
            ["enabled"] = true,
            ["position"] = {"BOTTOMRIGHT", "button", "BOTTOMRIGHT", 0, 4},
            ["frameLevel"] = 15,
            ["size"] = {12, 12},
            ["filters"] = {
                ["dispellableByMe"] = true,
                ["Curse"] = true,
                ["Disease"] = true,
                ["Magic"] = true,
                ["Poison"] = true,
                ["Bleed"] = true,
            },
            ["highlightType"] = "gradient-half",
            ["iconStyle"] = "blizzard",
            ["orientation"] = "right-to-left",
        }, -- 22
        {
            ["name"] = "Debuffs",
            ["indicatorName"] = "debuffs",
            ["type"] = "built-in",
            ["enabled"] = true,
            ["position"] = {"BOTTOMLEFT", "button", "BOTTOMLEFT", 1, 4},
            ["frameLevel"] = 5,
            ["size"] = {{13, 13}, {17, 17}},
            ["showDuration"] = false,
            ["showAnimation"] = true,
            ["showTooltip"] = false,
            ["enableBlacklistShortcut"] = false,
            ["num"] = 3,
            ["font"] = {
                {"Cell ".._G.DEFAULT, 11, "Outline", false, "TOPRIGHT", 2, 1, {1, 1, 1}},
                {"Cell ".._G.DEFAULT, 11, "Outline", false, "BOTTOMRIGHT", 2, -1, {1, 1, 1}},
            },
            ["dispellableByMe"] = false,
            ["orientation"] = "left-to-right",
        }, -- 23
        {
            ["name"] = "Raid Debuffs",
            ["indicatorName"] = "raidDebuffs",
            ["type"] = "built-in",
            ["enabled"] = true,
            ["position"] = {"CENTER", "button", "CENTER", 0, 3},
            ["frameLevel"] = 20,
            ["size"] = {22, 22},
            ["border"] = 2,
            ["num"] = 1,
            ["showDuration"] = true,
            ["font"] = {
                {"Cell ".._G.DEFAULT, 11, "Outline", false, "TOPRIGHT", 2, 1, {1, 1, 1}},
                {"Cell ".._G.DEFAULT, 11, "Outline", false, "BOTTOMRIGHT", 2, -1, {1, 1, 1}},
            },
            ["onlyShowTopGlow"] = false,
            ["orientation"] = "left-to-right",
            ["showTooltip"] = false,
        }, -- 24
        {
            ["name"] = "Private Auras",
            ["indicatorName"] = "privateAuras",
            ["type"] = "built-in",
            ["enabled"] = true,
            ["position"] = {"TOP", "button", "TOP", 0, 3},
            ["frameLevel"] = 25,
            ["size"] = {18, 18},
            ["privateAuraOptions"] = {true, false},
        }, -- 25
        {
            ["name"] = "Targeted Spells",
            ["indicatorName"] = "targetedSpells",
            ["type"] = "built-in",
            ["enabled"] = true,
            ["showAllSpells"] = false,
            ["position"] = {"TOPLEFT", "button", "TOPLEFT", -4, 4},
            ["frameLevel"] = 50,
            ["size"] = {20, 20},
            ["border"] = 2,
            ["num"] = 1,
            ["font"] = {"Cell ".._G.DEFAULT, 12, "Outline", false, "TOPRIGHT", 2, 1, {1, 1, 1}},
            ["orientation"] = "left-to-right",
        }, -- 26
        {
            ["name"] = "Target Counter",
            ["indicatorName"] = "targetCounter",
            ["type"] = "built-in",
            ["enabled"] = false,
            ["position"] = {"TOP", "button", "TOP", 0, 5},
            ["frameLevel"] = 15,
            ["font"] = {"Cell ".._G.DEFAULT, 15, "Outline", false},
            ["color"] = {1, 0.1, 0.1},
            ["filters"] = {
                ["outdoor"] = false,
                ["pve"] = false,
                ["pvp"] = true,
            },
        }, -- 27
        {
            ["name"] = "Crowd Controls",
            ["indicatorName"] = "crowdControls",
            ["type"] = "built-in",
            ["enabled"] = false,
            ["position"] = {"CENTER", "button", "CENTER", 0, 0},
            ["frameLevel"] = 20,
            ["size"] = {22, 22},
            ["border"] = 2,
            ["num"] = 3,
            ["showDuration"] = true,
            ["font"] = {
                {"Cell ".._G.DEFAULT, 11, "Outline", false, "TOPRIGHT", 2, 1, {1, 1, 1}},
                {"Cell ".._G.DEFAULT, 11, "Outline", false, "BOTTOMRIGHT", 2, -1, {1, 1, 1}},
            },
            ["dispellableByMe"] = false,
            ["orientation"] = "left-to-right",
        }, -- 28
        {
            ["name"] = "Actions",
            ["indicatorName"] = "actions",
            ["type"] = "built-in",
            ["enabled"] = true,
            ["speed"] = 1,
        }, -- 29
        {
            ["name"] = "Missing Buffs",
            ["indicatorName"] = "missingBuffs",
            ["type"] = "built-in",
            ["enabled"] = false,
            ["position"] = {"BOTTOMRIGHT", "button", "BOTTOMRIGHT", 0, 4},
            ["frameLevel"] = 10,
            ["size"] = {13, 13},
            ["orientation"] = "right-to-left",
        }, -- 30
        {
            -- Forever: Faehigkeitenbalken. Zeigt, was die Einheit gerade wirkt.
            ["name"] = "Cast Bar",
            ["indicatorName"] = "castBar",
            ["type"] = "built-in",
            ["enabled"] = false,
            ["position"] = {"BOTTOMLEFT", "button", "BOTTOMLEFT", 0, 0},
            ["frameLevel"] = 20,
            ["size"] = {120, 14},
            ["font"] = {"Cell ".._G.DEFAULT, 11, "None", true},
            -- wirken, kanalisieren, nicht unterbrechbar, Text
            ["colors"] = {
                {1, 0.7, 0, 1},
                {0.3, 0.8, 0.3, 1},
                {0.6, 0.6, 0.65, 1},
                {1, 1, 1, 1},
            },
            ["showDuration"] = true,
            ["showInterruptible"] = true,
            ["showDispellable"] = false,
            ["showIcon"] = true,
        }, -- 31
        {
            -- Forever: Stufe und Art der Einheit, etwa "62 Daemon".
            ["name"] = "Level & Type",
            ["indicatorName"] = "unitInfo",
            ["type"] = "built-in",
            ["enabled"] = false,
            ["position"] = {"TOPLEFT", "button", "TOPLEFT", 2, -2},
            ["frameLevel"] = 10,
            ["font"] = {"Cell ".._G.DEFAULT, 11, "None", true},
            ["color"] = {1, 1, 1, 1},
            ["showLevel"] = true,
            ["showType"] = true,
            ["levelDifficultyColor"] = true,
        }, -- 32
        {
            -- Forever: Abzeichen fuer Elite, Selten-Elite, Selten und Boss.
            ["name"] = "Classification",
            ["indicatorName"] = "classification",
            ["type"] = "built-in",
            ["enabled"] = false,
            ["position"] = {"TOPRIGHT", "button", "TOPRIGHT", -2, -2},
            ["frameLevel"] = 10,
            ["size"] = {16, 16},
        }, -- 33
        {
            -- Forever: Hintergrundleiste in voller Breite, auf der Name,
            -- Stufe und Art stehen koennen. Ebene 1, damit die Texte
            -- (Vorgabe 10) darauf liegen.
            ["name"] = "Header Bar",
            ["indicatorName"] = "headerBar",
            ["type"] = "built-in",
            ["enabled"] = false,
            ["position"] = {"TOPLEFT", "button", "TOPLEFT", 0, 0},
            ["frameLevel"] = 1,
            ["height"] = 14,
            ["color"] = {0, 0, 0, 0.8},
        }, -- 34
        {
            -- Forever: das Bild der Einheit -- der Kopf aus Blizzards
            -- Standardrahmen. Vorgabe links im Rahmen, quadratisch.
            ["name"] = "Portrait",
            ["indicatorName"] = "portrait",
            ["type"] = "built-in",
            ["enabled"] = false,
            ["position"] = {"LEFT", "button", "LEFT", 0, 0},
            ["frameLevel"] = 5,
            ["size"] = {36, 36},
            ["portraitType"] = "unit",
        }, -- 35
    },
}

-------------------------------------------------
-- Forever: eigene Indikatorenliste fuer den Zielrahmen
--
-- Gleicher Aufbau wie ["indicators"] -- dieselben Namen in derselben
-- Reihenfolge, damit die Pruefung in Revise.lua und die Zuordnung ueber
-- indicatorIndices unveraendert greifen. Alles ist aus: was auf einem Ziel
-- Sinn ergibt, ist etwas anderes als in der Gruppe, das schaltet jeder selbst
-- zu.
-------------------------------------------------
local function TiefeKopie(t)
    if type(t) ~= "table" then return t end
    local n = {}
    for k, v in pairs(t) do n[k] = TiefeKopie(v) end
    return n
end

Cell.defaults.layout["targetIndicators"] = {}
for i, t in ipairs(Cell.defaults.layout["indicators"]) do
    local kopie = TiefeKopie(t)
    kopie["enabled"] = false
    Cell.defaults.layout["targetIndicators"][i] = kopie
end

-- Forever: dritte Liste, fuer die Einheitenrahmen (Spieler, Fokus, Ziel des
-- Ziels). Gleicher Aufbau, gleiche Reihenfolge, alles aus.
Cell.defaults.layout["unitIndicators"] = {}
for i, t in ipairs(Cell.defaults.layout["indicators"]) do
    local kopie = TiefeKopie(t)
    kopie["enabled"] = false
    Cell.defaults.layout["unitIndicators"][i] = kopie
end

Cell.defaults.layoutAutoSwitch = {
    ["solo"] = "default",
    ["party"] = "default",
    ["raid_outdoor"] = "default",
    ["raid_instance"] = "default",
    ["raid_mythic"] = "default",
    ["arena"] = "default",
    ["battleground15"] = "default",
    ["battleground40"] = "default",
}