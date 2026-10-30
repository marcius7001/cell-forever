local _, Cell = ...
local L = Cell.L
local F = Cell.funcs
local I = Cell.iFuncs
local U = Cell.uFuncs
local P = Cell.pixelPerfectFuncs
local LCG = LibStub("LibCustomGlow-1.0")
local LGI = LibStub:GetLibrary("LibGroupInfo")
local A = Cell.animations

local UnitIsConnected = UnitIsConnected
local UnitIsVisible = UnitIsVisible
local UnitIsDeadOrGhost = UnitIsDeadOrGhost
local UnitIsUnit = UnitIsUnit
local UnitIsPlayer = UnitIsPlayer
local UnitGUID = UnitGUID
local UnitClassBase = UnitClassBase
local UnitLevel = UnitLevel
local IsInGroup = IsInGroup
local IsInRaid = IsInRaid

local sort, tinsert, tconcat = table.sort, table.insert, table.concat

---------------------------------------------------------------------
-- data
---------------------------------------------------------------------
local buffs = {}
local requiredBuffs = {}
local requiredByEveryone = {}
local available = {}
local unaffected = {}

if Cell.hasSpellRanks then
    -- Forever (Classic-Plus auf Midnight-Unterbau): Vanilla-Buffs mit Raengen.
    --
    -- Die Retail-Tabelle weiter unten passt hier nicht. Gemessen mit /fdiag tracker:
    --   SHAMAN:462854 (Skyfury) = nil, EVOKER:364342 (Segen der Bronze) = nil
    --   -> deren Namensliste bleibt leer, der Buff gilt trotzdem als verfuegbar,
    --      sobald ein Schamane in der Gruppe steht: jeder gilt dauerhaft als ungebufft.
    --   LibGroupInfo meldet specId 1487 -- die steht in keiner Retail-Tabelle,
    --   also greift dort nur requiredByEveryone und die halbe Zuordnung faellt aus.
    --
    -- Gesucht wird nach Namen, deshalb trifft jeder Rang. Gruppenzauber stehen
    -- neben dem Einzelzauber. Die Paladin-Segen sind bewusst EIN Eintrag: ein
    -- Paladin kann pro Ziel nur einen Segen halten, getrennte Eintraege
    -- ergaeben fuer jeden Mitspieler dauerhaft drei Fehlmeldungen.
    buffs = {
        fortitude = {
            mainId = 1243, icon = 135987, order = 1,
            provider = {
                -- Machtwort: Seelenstaerke / Gebet der Seelenstaerke
                PRIEST = {id = {1243, 21562}, level = 6},
            },
        },
        markWild = {
            mainId = 1126, icon = 136078, order = 2,
            provider = {
                -- Mal der Wildnis / Gabe der Wildnis
                DRUID = {id = {1126, 21849}, level = 1},
            },
        },
        arcaneInt = {
            mainId = 1459, icon = 135932, order = 3,
            provider = {
                -- Arkane Intelligenz / Arkane Brillanz
                MAGE = {id = {1459, 23028}, level = 1},
            },
        },
        blessing = {
            mainId = 20217, icon = 135995, order = 4,
            provider = {
                -- Koenige, Macht, Weisheit, Refugium -- je einfach und gross
                PALADIN = {id = {20217, 25898, 19740, 25782, 19742, 25894, 20911, 25899}, level = 4},
            },
        },
        battleShout = {
            mainId = 6673, icon = 132333, order = 5,
            provider = {
                WARRIOR = {id = {6673}, level = 1},
            },
        },
        spirit = {
            mainId = 14752, icon = 135898, order = 6,
            provider = {
                -- Goettlicher Geist / Gebet des Geistes
                PRIEST = {id = {14752, 27681}, level = 30},
            },
        },
        shadowProt = {
            mainId = 976, icon = 136121, order = 7,
            provider = {
                -- Schattenschutz / Gebet des Schattenschutzes
                PRIEST = {id = {976, 27683}, level = 30},
            },
        },
    }

    -- Anzeigename und Symbol aus dem Hauptzauber nachziehen, damit die
    -- Tabelle nicht gegen fest verdrahtete Retail-Strings laeuft.
    for _, d in pairs(buffs) do
        local n, i = F.GetSpellInfo(d.mainId)
        d.tag = n or ("#" .. d.mainId)
        if i then d.icon = i end
    end

    -- Auf Forever nach Klasse statt nach Spezialisierung. Uebernommen aus
    -- Cells eigener Classic-Tabelle (BuffTracker_Classic.lua), die Segen
    -- zusammengefasst; Schlachtruf nur fuer Nahkaempfer.
    requiredBuffs = {
        WARRIOR = {battleShout = true},
        PALADIN = {battleShout = true, arcaneInt = true, spirit = true},
        HUNTER  = {battleShout = true, arcaneInt = true},
        ROGUE   = {battleShout = true},
        PRIEST  = {arcaneInt = true, spirit = true},
        SHAMAN  = {battleShout = true, arcaneInt = true, spirit = true},
        MAGE    = {arcaneInt = true},
        WARLOCK = {arcaneInt = true},
        DRUID   = {battleShout = true, arcaneInt = true, spirit = true},
    }

    requiredByEveryone = {
        fortitude = true,
        markWild = true,
        blessing = true,
        shadowProt = true,
    }

    available = {
        fortitude = false,
        markWild = false,
        arcaneInt = false,
        blessing = false,
        battleShout = false,
        spirit = false,
        shadowProt = false,
    }

    unaffected = {
        fortitude = {},
        markWild = {},
        arcaneInt = {},
        blessing = {},
        battleShout = {},
        spirit = {},
        shadowProt = {},
    }

elseif Cell.isRetail then
    buffs = {
        stamina = {
            tag = ITEM_MOD_STAMINA_SHORT, -- Stamina
            icon = 135987,
            order = 1,
            provider = {
                PRIEST = {id = 21562, level = 6}, -- Power Word: Fortitude - 真言术：韧
            }
        },
        versatility = {
            tag = STAT_VERSATILITY, -- Versatility
            icon = 136078,
            order = 2,
            provider = {
                DRUID = {id = 1126, level = 9}, -- Mark of the Wild - 野性印记
            }
        },
        mastery = {
            tag = STAT_MASTERY, -- Mastery
            icon = 4630367,
            order = 3,
            provider = {
                SHAMAN = {id = 462854, level = 16}, -- Skyfury - 天怒
            }
        },
        intellect = {
            tag = ITEM_MOD_INTELLECT_SHORT, -- Intellect
            icon = 135932,
            order = 4,
            provider = {
                MAGE = {id = 1459, level = 8}, -- Arcane Brilliance - 奥术智慧
            }
        },
        attackPower = {
            tag = RAID_BUFF_3, -- Attack Power
            icon = 132333,
            order = 5,
            provider = {
                WARRIOR = {id = 6673, level = 10}, -- Battle Shout - 战斗怒吼
            }
        },
        movement = {
            tag = TUTORIAL_TITLE2, -- Movement
            icon = 4622448,
            order = 6,
            provider = {
                EVOKER = {id = 364342, level = 30}, -- Blessing of the Bronze - 青铜龙的祝福
            }
        }
    }

    requiredBuffs = {
        [250] = "attackPower", -- Blood
        [251] = "attackPower", -- Frost
        [252] = "attackPower", -- Unholy

        [577] = "attackPower", -- Havoc
        [581] = "attackPower", -- Vengeance

        [102] = "intellect", -- Balance
        [103] = "attackPower", -- Feral
        [104] = "attackPower", -- Guardian
        [105] = "intellect", -- Restoration

        [1467] = "intellect", -- Devastation
        [1468] = "intellect", -- Preservation
        [1473] = "intellect", -- Augmentation (fehlte seit 10.1.5)

        [253] = "attackPower", -- Beast Mastery
        [254] = "attackPower", -- Marksmanship
        [255] = "attackPower", -- Survival

        [62] = "intellect", -- Arcane
        [63] = "intellect", -- Fire
        [64] = "intellect", -- Frost

        [268] = "attackPower", -- Brewmaster
        [269] = "attackPower", -- Windwalker
        [270] = "intellect", -- Mistweaver

        [65] = "intellect", -- Holy
        [66] = "attackPower", -- Protection
        [70] = "attackPower", -- Retribution

        [256] = "intellect", -- Discipline
        [257] = "intellect", -- Holy
        [258] = "intellect", -- Shadow

        [259] = "attackPower", -- Assassination
        [260] = "attackPower", -- Outlaw
        [261] = "attackPower", -- Subtlety

        [262] = "intellect", -- Elemental
        [263] = "attackPower", -- Enhancement
        [264] = "intellect", -- Restoration

        [265] = "intellect", -- Affliction
        [266] = "intellect", -- Demonology
        [267] = "intellect", -- Destruction

        [71] = "attackPower", -- Arms
        [72] = "attackPower", -- Fury
        [73] = "attackPower", -- Protection
    }

    requiredByEveryone = {
        stamina = true,
        versatility = true,
        mastery = true,
        movement = true,
    }

    available = {
        stamina = false,
        versatility = false,
        mastery = false,
        intellect = false,
        attackPower = false,
        movement = false,
    }

    unaffected = {
        stamina = {},
        versatility = {},
        mastery = {},
        intellect = {},
        attackPower = {},
        movement = {},
    }

elseif Cell.isMists then
    buffs = {
        stamina = {
            tag = RAID_BUFF_2, -- Stamina
            icon = 135987,
            order = 1,
            provider = {
                PRIEST = {id = 21562, level = 22}, -- Power Word: Fortitude
                WARLOCK = {id = 109773, level = 82}, -- Dark Intent
                WARRIOR = {id = 469, level = 68}, -- Commanding Shout
            },
        },
        stats = {
            tag = RAID_BUFF_1, -- Stats
            icon = 136078,
            order = 2,
            provider = {
                DRUID = {id = 1126, level = 62}, -- Mark of the Wild
                MONK = {id = 115921, level = 22}, -- Legacy of the Emperor
                PALADIN = {id = 20217, level = 30}, -- Blessing of Kings
            }
        },
        spellPower = {
            tag = RAID_BUFF_5, -- Spell Power
            icon = 135932,
            order = 3,
            provider = {
                MAGE = {id = {1459, 61316}, level = 58}, -- Arcane Brilliance / Dalaran Brilliance
                SHAMAN = {id = 77747, level = 40}, -- Burning Wrath
                WARLOCK = {id = 109773, level = 82}, -- Dark Intent
            }
        },
        attackPower = {
            tag = RAID_BUFF_3, -- Attack Power
            icon = 132333,
            order = 4,
            provider = {
                DEATHKNIGHT = {id = 57330, level = 65}, -- Horn of Winter
                HUNTER = {id = 19506, level = 39}, -- Trueshot Aura
                WARRIOR = {id = 6673, level = 42}, -- Battle Shout
            }
        },
        mastery = {
            tag = RAID_BUFF_7, -- Mastery
            icon = 135908,
            order = 5,
            provider = {
                PALADIN = {id = 19740, level = 81}, -- Blessing of Might
                SHAMAN = {id = 116956, level = 80}, -- Grace of Air
            }
        }
    }

    requiredBuffs = {
        [250] = "attackPower", -- Blood
        [251] = "attackPower", -- Frost
        [252] = "attackPower", -- Unholy

        [102] = "spellPower", -- Balance
        [103] = "attackPower", -- Feral
        [104] = "attackPower", -- Guardian
        [105] = "spellPower", -- Restoration

        [253] = "attackPower", -- Beast Mastery
        [254] = "attackPower", -- Marksmanship
        [255] = "attackPower", -- Survival

        [62] = "spellPower", -- Arcane
        [63] = "spellPower", -- Fire
        [64] = "spellPower", -- Frost

        [268] = "attackPower", -- Brewmaster
        [269] = "attackPower", -- Windwalker
        [270] = "spellPower", -- Mistweaver

        [65] = "spellPower", -- Holy
        [66] = "attackPower", -- Protection
        [70] = "attackPower", -- Retribution

        [256] = "spellPower", -- Discipline
        [257] = "spellPower", -- Holy
        [258] = "spellPower", -- Shadow

        [259] = "attackPower", -- Assassination
        [260] = "attackPower", -- Outlaw
        [261] = "attackPower", -- Subtlety

        [262] = "spellPower", -- Elemental
        [263] = "attackPower", -- Enhancement
        [264] = "spellPower", -- Restoration

        [265] = "spellPower", -- Affliction
        [266] = "spellPower", -- Demonology
        [267] = "spellPower", -- Destruction

        [71] = "attackPower", -- Arms
        [72] = "attackPower", -- Fury
        [73] = "attackPower", -- Protection
    }

    requiredByEveryone = {
        stamina = true,
        stats = true,
        mastery = true,
    }

    available = {
        stamina = false,
        stats = false,
        spellPower = false,
        attackPower = false,
        mastery = false,
    }

    unaffected = {
        stamina = {},
        stats = {},
        spellPower = {},
        attackPower = {},
        mastery = {},
    }
end

---------------------------------------------------------------------
-- Klassenbuffs fuer die Oberflaeche
---------------------------------------------------------------------
-- Die Kennungen der Klassenbuffs DIESES Clients, in der Reihenfolge der
-- Leiste. Die Tabelle oben wird je Client gesetzt; abschreiben waere ein
-- zweiter Ort, der veraltet. Benutzt vom Knopf "Klassenbuffs" an der
-- Aurenliste eines Indikators.
function F.KlassenbuffIds()
    local sortiert = {}
    for _, b in pairs(buffs) do
        if type(b) == "table" and type(b.provider) == "table" then
            sortiert[#sortiert + 1] = b
        end
    end
    table.sort(sortiert, function(x, y) return (x.order or 99) < (y.order or 99) end)

    local liste, gesehen = {}, {}
    for _, b in ipairs(sortiert) do
        for _, p in pairs(b.provider) do
            local id = type(p) == "table" and p.id or p
            if type(id) == "number" and not gesehen[id] then
                gesehen[id] = true
                liste[#liste + 1] = id
            end
        end
    end
    return liste
end

---------------------------------------------------------------------
-- prepare
---------------------------------------------------------------------
local classBuffs = {
    -- class = {
    --     buff = level,
    -- }
}
local buffOrder = {}
local buffsProvidedByMe = {}
local myClass = UnitClassBase("player")

do
    local myLevel = UnitLevel("player")

    local function Insert(class, buffKey, name, icon)
        tinsert(buffs[buffKey]["names"], name)
        if myClass == class and not buffsProvidedByMe[buffKey]
           and classBuffs[class] and classBuffs[class][buffKey]
           and myLevel >= classBuffs[class][buffKey] then
            buffsProvidedByMe[buffKey] = {name, icon}
        end
    end

    for buffKey, buffData in pairs(buffs) do
        tinsert(buffOrder, buffKey)
        buffData.names = {}

        for class, info in pairs(buffData.provider) do
            classBuffs[class] = classBuffs[class] or {}
            classBuffs[class][buffKey] = info.level
            local vorher = #buffData.names

            if type(info.id) == "table" then
                for _, spellId in ipairs(info.id) do
                    local name, icon = F.GetSpellInfo(spellId)
                    if name then
                        Insert(class, buffKey, name, icon)
                    end
                end
            else
                local name, icon = F.GetSpellInfo(info.id)
                if name then
                    Insert(class, buffKey, name, icon)
                end
            end

            -- Zauber, die es auf diesem Client nicht gibt, duerfen den Buff
            -- nicht als verfuegbar markieren -- sonst gilt jeder als ungebufft.
            if #buffData.names == vorher then
                classBuffs[class][buffKey] = nil
            end
        end
    end

    sort(buffOrder, function(a, b)
        return buffs[a]["order"] < buffs[b]["order"]
    end)
end

function U.GetBuffTrackerDefaults()
    -- Gilt fuer jede Buff-Tabelle, die dieser Client geladen hat. Vorher
    -- stand hier eine Forever-Wache, und Midnight bekam eine leere
    -- Tabelle -- also keine Haken und keine Auswahl.
    local t = {}
    for k in pairs(buffs) do t[k] = true end
    return t
end

-- Fehlende Schluessel ergaenzen: die Datenbank wurde mit der Retail-Liste
-- angelegt (Revise r264 schrieb dort eine leere Tabelle), die Forever-Buffs
-- stehen also noch nicht drin und waeren sonst weder an noch aus.
local function EnsureBuffToggles()
    local t = CellDB and CellDB["tools"] and CellDB["tools"]["buffTracker"]
    if type(t) ~= "table" then return end
    if type(t[5]) ~= "table" then t[5] = {} end
    for k in pairs(buffs) do
        if t[5][k] == nil then t[5][k] = true end
    end
end

function U.GetBuffTrackerInfo()
    return buffOrder, buffs
end

-------------------------------------------------
-- vars
-------------------------------------------------
local enabled
local myUnit = ""
local hasBuffProvider

-- Rueckfall, wenn die Spezialisierung in requiredBuffs nicht vorkommt.
-- 12.0 hat je Klasse eine "Standard"-Spezialisierung eingefuehrt (1444-1456
-- und 1465 fuer Rufer, siehe Libs/LibSpecData.lua) -- requiredBuffs kennt
-- keine davon, und LibGroupInfo meldet sie trotzdem. Ohne Rueckfall gilt
-- fuer diese Spieler nur requiredByEveryone, der Klassenbuff faellt aus.
--
-- Aufgenommen sind nur die Klassen, deren Stat eindeutig ist: fuer jede
-- dieser Klassen stehen ALLE Spezialisierungen in requiredBuffs auf
-- demselben Wert (geprueft von bufftracker_dry.lua). Druide, Schamane,
-- Moench und Paladin haengen an der Spezialisierung und bekommen keinen
-- Rueckfall -- lieber keine Forderung als die falsche.
local klassenBuff = {
    MAGE = "intellect",
    WARLOCK = "intellect",
    PRIEST = "intellect",
    EVOKER = "intellect",
    WARRIOR = "attackPower",
    ROGUE = "attackPower",
    DEATHKNIGHT = "attackPower",
    DEMONHUNTER = "attackPower",
    HUNTER = "attackPower",
}

local function Reset(which)
    if not which or which == "available" then
        for k, v in pairs(available) do
            available[k] = false
        end
        hasBuffProvider = false
    end

    if not which or which == "unaffected" then
        for k, v in pairs(unaffected) do
            wipe(unaffected[k])
        end
    end
end

local function GetUnaffectedString(buff)
    local list = unaffected[buff]
    local name = buffs[buff]["tag"]

    local players = {}
    for unit in pairs(list) do
        local name = UnitName(unit)
        tinsert(players, name)
    end

    if #players == 0 then
        return
    elseif #players <= 10 then
        return L["Missing Buff"] .. " (" .. name .. "): " .. tconcat(players, ", ")
    else
        return L["Missing Buff"] .. " (" .. name .. "): " .. L["many"]
    end
end

-------------------------------------------------
-- Forever: Aussehen wie das neue Einstellungsfenster
-------------------------------------------------
-- Symbole mit runden Ecken, feinem Ring und weichem Schatten, der Zaehler
-- als rote Plakette oben rechts. Masken und Schatten aus Media/Rund wie bei
-- den Einheitenknoepfen (RaidFrames/Rundung.lua). Die Knoepfe selbst sind
-- geschuetzt (SecureActionButton) -- Ring und Plakette sitzen deshalb auf
-- eigenen, ungeschuetzten Kindrahmen.
local RUND = "Interface\\AddOns\\Cell\\Media\\Rund\\"
local GEDEHNT = Enum.UITextureSliceMode.Stretched

local function SymbolRadius(size)
    return math.max(2, math.min(10, math.floor(size * 0.19 + 0.5)))
end

-- Maske fuer die Symbole: Rund06 (32 Texel, Eckradius 6) als GANZES Bild,
-- ohne Neun-Teile-Schnitt. Die Symbole sind quadratisch, der Eckradius
-- waechst so mit der Groesse mit (19 %). Mit Schnitt blieb im Spiel vom
-- Symbol nur ein Kreuz in der Mitte stehen (der Hintergrund dagegen war
-- richtig rund) -- vermutlich, weil die Symbolbilder per SetTexCoord
-- beschnitten sind. Ohne Schnitt ist das Bild der Maske dafuer egal.
local function SymbolMaske(maske)
    maske:SetTexture(RUND .. "Rund06.tga", "CLAMP", "CLAMP")
end

-- Schatten wie Rundung.lua: 7 breit, 2 nach unten versetzt
local function SchattenFormen(tex, radius)
    local m = 9 + radius
    tex:SetTexture(("%sSchattenRund%02d.tga"):format(RUND, radius))
    tex:SetTextureSliceMargins(m, m, m, m)
    tex:SetTextureSliceMode(GEDEHNT)
end

-------------------------------------------------
-- frame
-------------------------------------------------
local buffTrackerFrame = CreateFrame("Frame", "CellBuffTrackerFrame", Cell.frames.mainFrame, "BackdropTemplate")
Cell.frames.buffTrackerFrame = buffTrackerFrame
P.Size(buffTrackerFrame, 102, 50)
PixelUtil.SetPoint(buffTrackerFrame, "BOTTOMLEFT", CellParent, "CENTER", 1, 1)
buffTrackerFrame:SetClampedToScreen(true)
Cell.RundMachen(buffTrackerFrame, 6)
-- buffTrackerFrame:SetClampRectInsets(0, 0, -20, 0)
buffTrackerFrame:SetMovable(true)
buffTrackerFrame:RegisterForDrag("LeftButton")
buffTrackerFrame:SetScript("OnDragStart", function()
    buffTrackerFrame:StartMoving()
    buffTrackerFrame:SetUserPlaced(false)
end)
buffTrackerFrame:SetScript("OnDragStop", function()
    buffTrackerFrame:StopMovingOrSizing()
    P.SavePosition(buffTrackerFrame, CellDB["tools"]["buffTracker"][4])
end)

-------------------------------------------------
-- mover
-------------------------------------------------
buffTrackerFrame.moverText = buffTrackerFrame:CreateFontString(nil, "OVERLAY", "CELL_FONT_WIDGET")
buffTrackerFrame.moverText:SetPoint("TOP", 0, -3)
buffTrackerFrame.moverText:SetText(L["Mover"])
buffTrackerFrame.moverText:Hide()

local fakeIconsFrame = CreateFrame("Frame", nil, buffTrackerFrame)
P.Point(fakeIconsFrame, "BOTTOMRIGHT", buffTrackerFrame)
P.Point(fakeIconsFrame, "TOPLEFT", buffTrackerFrame, "TOPLEFT", 0, -18)
fakeIconsFrame:EnableMouse(true)
fakeIconsFrame:SetFrameLevel(buffTrackerFrame:GetFrameLevel() + 10)
fakeIconsFrame:Hide()

local fakeIcons = {}
local function CreateFakeIcon(spellIcon)
    local bg = fakeIconsFrame:CreateTexture(nil, "BORDER")
    bg:SetColorTexture(0, 0, 0, 1)
    P.Size(bg, 32, 32)

    local icon = fakeIconsFrame:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(spellIcon)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    P.Point(icon, "TOPLEFT", bg, "TOPLEFT", 1, -1)
    P.Point(icon, "BOTTOMRIGHT", bg, "BOTTOMRIGHT", -1, 1)

    -- Forever: runde Ecken
    bg.maske = fakeIconsFrame:CreateMaskTexture()
    bg.maske:SetAllPoints(bg)
    SymbolMaske(bg.maske)
    bg:AddMaskTexture(bg.maske)
    icon:AddMaskTexture(bg.maske)

    function bg:UpdatePixelPerfect()
        P.Resize(bg)
        P.Repoint(bg)
        P.Repoint(icon)
    end

    return bg
end

do
    for _, k in ipairs(buffOrder) do
        tinsert(fakeIcons, CreateFakeIcon(buffs[k]["icon"]))
    end
end

local function ShowMover(show)
    if show then
        if not CellDB["tools"]["buffTracker"][1] then return end
        buffTrackerFrame:EnableMouse(true)
        buffTrackerFrame.moverText:Show()
        Cell.StylizeFrame(buffTrackerFrame, Cell.GetAccentColorTable(0.25), Cell.GetAccentColorTable(0.8))
        fakeIconsFrame:Show()
        buffTrackerFrame:SetAlpha(1)
    else
        buffTrackerFrame:EnableMouse(false)
        buffTrackerFrame.moverText:Hide()
        Cell.StylizeFrame(buffTrackerFrame, {0, 0, 0, 0}, {0, 0, 0, 0})
        fakeIconsFrame:Hide()
        buffTrackerFrame:SetAlpha(CellDB["tools"]["fadeOut"] and 0 or 1)
    end
end
Cell.RegisterCallback("ShowMover", "BuffTracker_ShowMover", ShowMover)

-------------------------------------------------
-- buttons
-------------------------------------------------
local sendChannel
local function UpdateSendChannel()
    if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
        sendChannel = "INSTANCE_CHAT"
    elseif IsInRaid() then
        sendChannel = "RAID"
    else
        sendChannel = "PARTY"
    end
end

local function CreateBuffButton(parent, buff)
    local b = CreateFrame("Button", nil, parent, "SecureActionButtonTemplate,BackdropTemplate")
    if parent then b:SetFrameLevel(parent:GetFrameLevel() + 1) end
    P.Size(b, 32, 32)

    b:RegisterForClicks("LeftButtonUp", "RightButtonUp", "LeftButtonDown", "RightButtonDown") -- NOTE: ActionButtonUseKeyDown will affect this

    -- cast
    if buffsProvidedByMe[buff] then
        b:SetAttribute("type1", "macro")
        b:SetAttribute("macrotext1", "/cast [@player] " .. buffsProvidedByMe[buff][1])
    end

    -- chat
    b:HookScript("OnClick", function(self, button, down)
        if button == "RightButton" and (down == GetCVarBool("ActionButtonUseKeyDown")) then
            local msg = GetUnaffectedString(buff)
            if msg then
                UpdateSendChannel()
                SendChatMessage(msg, sendChannel)
            end
        end
    end)

    b.texture = b:CreateTexture(nil, "OVERLAY")
    P.Point(b.texture, "TOPLEFT", b, "TOPLEFT", 1, -1)
    P.Point(b.texture, "BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    b.texture:SetTexture(buffs[buff]["icon"])
    b.texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    -- Forever: runde Ecken, Ring, Schatten
    b.maske = b:CreateMaskTexture()
    b.maske:SetAllPoints(b)
    SymbolMaske(b.maske)
    b.texture:AddMaskTexture(b.maske)
    -- Schatten eine Ebene unter dem Knopf, damit Nachbarsymbole ihn ueberdecken
    local schattenRahmen = CreateFrame("Frame", nil, b)
    schattenRahmen:SetAllPoints(b)
    schattenRahmen:SetFrameLevel(math.max(0, b:GetFrameLevel() - 1))
    b.schatten = schattenRahmen:CreateTexture(nil, "BACKGROUND")
    b.schatten:SetPoint("TOPLEFT", b, "TOPLEFT", -7, 5)
    b.schatten:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 7, -9)
    b.schatten:SetAlpha(0.6)
    b.rahmen = CreateFrame("Frame", nil, b, "BackdropTemplate")
    b.rahmen:SetAllPoints(b)
    b.rahmen:SetFrameLevel(b:GetFrameLevel() + 1)
    b.rahmen:SetBackdrop({edgeFile = Cell.vars.whiteTexture, edgeSize = P.Scale(1)})
    b.rahmen:SetBackdropBorderColor(0, 0, 0, 0.9)
    Cell.RundMachen(b.rahmen, 6)

    function b:Runden(size)
        local r = SymbolRadius(size)
        SchattenFormen(b.schatten, r)
        Cell.RundRadius(b.rahmen, r)
    end
    b:Runden(32)

    -- Zaehler (fehlt bei n Spielern) als rote Plakette oben rechts
    b.plakette = CreateFrame("Frame", nil, b, "BackdropTemplate")
    b.plakette:SetFrameLevel(b:GetFrameLevel() + 3)
    b.plakette:SetPoint("TOPRIGHT", b, "TOPRIGHT", 3, 3)
    P.Height(b.plakette, 13)
    Cell.StylizeFrame(b.plakette, {0.82, 0.18, 0.18, 1}, {0, 0, 0, 0.8})
    Cell.RundMachen(b.plakette, 6)
    b.plakette:Hide()

    b.count = b.plakette:CreateFontString(nil, "OVERLAY")
    b.count:SetPoint("CENTER", 0, 0)
    b.count:SetFont("Interface\\AddOns\\Cell\\Media\\Fonts\\Inter-Medium.ttf", 10, "")
    b.count:SetTextColor(1, 1, 1)
    hooksecurefunc(b.count, "SetText", function(self, text)
        local zeigen = text ~= nil and text ~= ""
        b.plakette:SetShown(zeigen)
        if zeigen then
            b.plakette:SetWidth(math.max(P.Scale(13), self:GetStringWidth() + P.Scale(8)))
        end
    end)

    b:SetScript("OnLeave", function()
        CellTooltip:Hide()
    end)

    function b:SetTooltips(list)
        b:SetScript("OnEnter", function()
            if F.Getn(list) ~= 0 then
                CellTooltip:SetOwner(b, "ANCHOR_TOPLEFT", 0, 3)
                CellTooltip:AddLine(L["Unaffected"] .. " |cffb7b7b7" .. buffs[buff]["tag"])
                for unit in pairs(list) do
                    local class = UnitClassBase(unit)
                    local name = UnitName(unit)
                    if class and name then
                        CellTooltip:AddLine(F.GetClassColorStr(class) .. name .. "|r")
                    end
                end
                CellTooltip:Show()
            end
        end)
    end

    function b:SetDesaturated(flag)
        b.texture:SetDesaturated(flag)
    end

    function b:StartGlow(glowType, ...)
        LCG.PixelGlow_Start(b, ...)
    end

    function b:StopGlow()
        LCG.PixelGlow_Stop(b)
    end

    function b:Reset()
        b.texture:SetDesaturated(false)
        b.count:SetText("")
        b:SetAlpha(1)
        b:StopGlow()
    end

    function b:UpdatePixelPerfect()
        P.Resize(b)
        P.Repoint(b)
        b.rahmen:SetBackdrop({edgeFile = Cell.vars.whiteTexture, edgeSize = P.Scale(1)})

        P.Repoint(b.texture)
    end

    return b
end

local buttons = {}

do
    for _, buff in ipairs(buffOrder) do
        buttons[buff] = CreateBuffButton(buffTrackerFrame, buff)
        buttons[buff]:Hide()
        buttons[buff]:SetTooltips(unaffected[buff])
    end
end

--- Reihenfolge der Einheiten fuer das Makro.
---
--- FEHLER IM ERSTEN ANLAUF: ich hatte "player" auf Rang 0 gesetzt, also nach
--- VORNE. Wer selbst ungebufft ist -- und das ist man beim Buffen fast immer
--- --, bekam damit bei jedem Klick sich selbst. Der Knopf soll aber die
--- GRUPPE buffen; sich selbst kann man zuletzt.
---
--- Also: erst Gruppe, dann Schlachtzug, jeweils nach Nummer, und ich selbst
--- ganz zum Schluss. Ohne feste Ordnung wechselt das Ziel ausserdem bei jedem
--- Durchlauf, weil pairs() keine Reihenfolge kennt.
--- Wichtig: im Schlachtzug heisst man selbst nicht "player", sondern
--- "raidN". Deshalb wird die eigene Einheit ueber UnitIsUnit erkannt und
--- nicht am Namen des Tokens.
local function EinheitRang(unit)
    if UnitIsUnit("player", unit) then return 3, 0 end
    local n = unit:match("^party(%d+)$")
    if n then return 0, tonumber(n) end
    n = unit:match("^raid(%d+)$")
    if n then return 1, tonumber(n) end
    return 2, 0
end

--- Ein Klick, ein Buff: das Makro zielt auf die Mitspieler, denen der Buff
--- FEHLT -- nicht auf mich.
---
--- Cells Vorgabe war `/cast [@player] <Zauber>`, gesetzt einmal beim Anlegen
--- des Knopfes. Das passt zu Retail, wo die Gruppenbuffs ohnehin die ganze
--- Gruppe treffen. Auf Forever sind es Einzelzauber: ein Selbstzauber hilft
--- niemandem sonst.
---
--- Gebaut wird eine Bedingungskette. Das Spiel nimmt die erste Klausel, deren
--- Bedingungen zutreffen -- steht der erste Kandidat nicht mehr zur
--- Verfuegung (tot, ausser Reichweite, weg), rutscht es von selbst weiter.
--- Letzte Klausel ist `[@player]`, damit der Klick nie ins Leere geht.
---
--- Dasselbe Muster benutzt Cell in Utilities\QuickCast.lua
--- (`SetAttribute("macrotext1", "/cast [@"..unit..",nodead] "..leftCast)`).
---
--- Im Kampf ist SetAttribute auf einem geschuetzten Knopf gesperrt, deshalb
--- die Abfrage. Nachgezogen wird bei PLAYER_REGEN_ENABLED.
-- Makrotext ist auf 255 Zeichen begrenzt. Gerechnet wird gegen den FERTIGEN
-- Text, nicht gegen die Kette allein: "/cast " davor und "[@player] " danach
-- zaehlen mit. Im Probelauf ergab ein 40er-Schlachtzug sonst 256 Zeichen --
-- genau die sechs Zeichen von "/cast ", die ich vergessen hatte.
local MAKRO_GRENZE = 255
local MAKRO_KOPF   = "/cast "
local MAKRO_SCHLUSS = "[@player] "
local function UpdateMacro(buff)
    local eintrag = buffsProvidedByMe[buff]
    if not eintrag then return end
    if InCombatLockdown() then return end

    local zauber = eintrag[1]
    local ziele = {}
    for unit in pairs(unaffected[buff] or {}) do
        ziele[#ziele + 1] = unit
    end
    sort(ziele, function(a, b)
        local ga, na = EinheitRang(a)
        local gb, nb = EinheitRang(b)
        if ga ~= gb then return ga < gb end
        return na < nb
    end)

    local fest = #MAKRO_KOPF + #MAKRO_SCHLUSS + #zauber
    local kette = ""
    for _, unit in ipairs(ziele) do
        local klausel = ("[@%s,help,nodead]"):format(unit)
        if fest + #kette + #klausel > MAKRO_GRENZE then break end
        kette = kette .. klausel
    end

    buttons[buff]:SetAttribute("type1", "macro")
    buttons[buff]:SetAttribute("macrotext1",
        MAKRO_KOPF .. kette .. MAKRO_SCHLUSS .. zauber)
end

local function UpdateButtons()
    for _, buff in pairs(buffOrder) do
        if available[buff] then
            -- Ziel des Klicks nachziehen, solange es erlaubt ist.
            UpdateMacro(buff)
            local n = F.Getn(unaffected[buff])
            if n == 0 then
                buttons[buff].count:SetText("")
                buttons[buff]:SetAlpha(0.5)
                buttons[buff]:StopGlow()
            else
                buttons[buff].count:SetText(n)
                buttons[buff]:SetAlpha(1)
                if unaffected[buff][myUnit] then
                    -- color, N, frequency, length, thickness
                    buttons[buff]:StartGlow("Pixel", {1, 0.19, 0.19, 1}, 8, 0.25, P.Scale(8), P.Scale(2))
                else
                    buttons[buff]:StopGlow()
                end
            end
        end
    end
end

local function RepointButtons()
    if InCombatLockdown() then
        buffTrackerFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    else
        local point, relativePoint, offsetX, offsetY, firstX, firstY
        if CellDB["tools"]["buffTracker"][2] == "left-to-right" then
            point, relativePoint = "BOTTOMLEFT", "BOTTOMRIGHT"
            offsetX, offsetY = 3, 0
            firstX, firstY = 0, 0
        elseif CellDB["tools"]["buffTracker"][2] == "right-to-left" then
            point, relativePoint = "BOTTOMRIGHT", "BOTTOMLEFT"
            offsetX, offsetY = -3, 0
            firstX, firstY = 0, 0
        elseif CellDB["tools"]["buffTracker"][2] == "top-to-bottom" then
            point, relativePoint = "TOPLEFT", "BOTTOMLEFT"
            offsetX, offsetY = 0, -3
            firstX, firstY = 0, -18
        elseif CellDB["tools"]["buffTracker"][2] == "bottom-to-top" then
            point, relativePoint = "BOTTOMLEFT", "TOPLEFT"
            offsetX, offsetY = 0, 3
            firstX, firstY = 0, 0
        end

        local last
        for _, k in pairs(buffOrder) do
            P.ClearPoints(buttons[k])
            if available[k] then
                buttons[k]:Show()
                if last then
                    P.Point(buttons[k], point, last, relativePoint, offsetX, offsetY)
                else
                    P.Point(buttons[k], point, firstX, firstY)
                end
                last = buttons[k]
            else
                buttons[k]:Hide()
                buttons[k]:Reset()
            end
        end

        last = nil
        for _, icon in pairs(fakeIcons) do
            P.ClearPoints(icon)
            if last then
                P.Point(icon, point, last, relativePoint, offsetX, offsetY)
            else
                P.Point(icon, point, buffTrackerFrame, point, firstX, firstY)
            end
            last = icon
        end
    end
end

local function ResizeButtons()
    if InCombatLockdown() then
        buffTrackerFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    else
        local size = CellDB["tools"]["buffTracker"][3]
        for _, i in pairs(fakeIcons) do
            P.Size(i, size, size)
        end
        for _, b in pairs(buttons) do
            P.Size(b, size, size)
            b:Runden(size)
        end

        local n = F.Getn(buttons)
        if strfind(CellDB["tools"]["buffTracker"][2], "left") then
            buffTrackerFrame:SetSize(n * P.Scale(size) + (n - 1) * P.Scale(3), P.Scale(size + 18))
        else
            buffTrackerFrame:SetSize(P.Scale(size), n * P.Scale(size) + (n - 1) * P.Scale(3) + P.Scale(18))
        end
    end
end

-------------------------------------------------
-- fade out
-------------------------------------------------
local fadeOuts = {}
for _, b in pairs(buttons) do
    tinsert(fadeOuts, b)
end
A.ApplyFadeInOutToParent(buffTrackerFrame, function()
    return CellDB["tools"]["fadeOut"] and not buffTrackerFrame.moverText:IsShown()
end, unpack(fadeOuts))

---------------------------------------------------------------------
-- find aura
---------------------------------------------------------------------
local GetAuraDataBySpellName = C_UnitAuras.GetAuraDataBySpellName

local function UnitBuffExists(unit, buff)
    local names = buffs[buff]["names"]

    -- REIHENFOLGE IST HIER ENTSCHEIDEND -- und ich hatte sie erst falsch.
    --
    -- Erster Anlauf: bei gesperrter API SOFORT auf die Buchfuehrung
    -- umschalten und die echte Abfrage gar nicht erst versuchen. Das war
    -- falsch und hat die Anzeige unzuverlaessig gemacht:
    --   * "ContextuallySecret" (gemessen: Stufe 2) heisst NICHT "im Kampf
    --     immer gesperrt". ShouldAurasBeSecret kann wahr sein, waehrend die
    --     einzelne Abfrage noch antwortet -- dieser Weg wurde abgeschnitten.
    --   * Die Buchfuehrung kennt nur, was beim Schnappschuss dalag. Wer
    --     spaeter dazukam oder dessen Eintrag ablief, galt schlagartig als
    --     ungebufft. Die Zahlen sprangen.
    --
    -- Richtig ist: erst fragen, dann raten. Die Buchfuehrung darf ein
    -- "nicht gefunden" nur ERGAENZEN, niemals ein gefundenes Ergebnis
    -- ueberschreiben.

    -- 1. Die echte Abfrage. In pcall, weil sie unter der Sperre werfen kann.
    for _, name in next, names do
        local ok, aura = pcall(GetAuraDataBySpellName, unit, name, "HELPFUL")
        if ok and aura then
            -- Fuer eine unerwartet geheime Aura gilt: vorhanden, aber die
            -- Quelle ist nicht feststellbar.
            if F.IsAuraNonSecret(aura) then
                return true, aura.sourceUnit == "player"
            else
                return true
            end
        end
    end

    -- 2. Nichts gefunden UND die Sperre ist aktiv? Dann kann "nicht
    --    gefunden" auch "nicht lesbar" bedeuten. Jetzt -- und nur jetzt --
    --    antwortet die Buchfuehrung. Gruppenbuffs laufen lange und liegen
    --    deshalb praktisch immer im Schnappschuss vom Kampfbeginn.
    --    ACHTUNG: "L" ist in dieser Datei die Sprachtabelle (Z. 2).
    local Buch = Cell.ledger
    if Buch and Buch.Gesperrt and type(Buch.ForEach) == "function"
       and Buch.Gesperrt() then
        local gefunden, vonMir = false, false
        pcall(Buch.ForEach, unit, "HELPFUL", function(e)
            if gefunden or not e or e.name == nil then return end
            for _, name in next, names do
                if e.name == name then
                    gefunden = true
                    vonMir = (e.sourceUnit == "player")
                    return
                end
            end
        end)
        if gefunden then return true, vonMir end
    end

    -- 3. Weder gelesen noch gebucht: wirklich nicht da.
end

---------------------------------------------------------------------
-- missing buffs
---------------------------------------------------------------------
local missingBuffsFromMe = {}
local hasBuffFromMe = {}

local function UpdateMissingBuffs(unit, buff)
    missingBuffsFromMe[unit] = missingBuffsFromMe[unit] or {}
    tinsert(missingBuffsFromMe[unit], buff)
end

local function ShowMissingBuffs(unit)
    I.HideMissingBuffs(unit)

    if not missingBuffsFromMe[unit] then return end

    local num = #missingBuffsFromMe[unit]
    if num == 0 then return end

    if myClass == "PALADIN" or myClass == "WARRIOR" then
        if hasBuffFromMe[unit] then return end
    end

    if num == 1 or myClass == "PRIEST" then
        for _, buff in next, missingBuffsFromMe[unit] do
            I.ShowMissingBuff(unit, buffsProvidedByMe[buff][2])
        end
    else
        I.ShowMissingBuff(unit, 254882)
    end
end

-------------------------------------------------
-- check
-------------------------------------------------
local function CheckUnit(unit, updateBtn)
    -- print("CheckUnit", unit)
    if not hasBuffProvider then return end

    if missingBuffsFromMe[unit] then wipe(missingBuffsFromMe[unit]) end
    hasBuffFromMe[unit] = nil

    if UnitIsConnected(unit) and UnitIsVisible(unit) and not UnitIsDeadOrGhost(unit) then
        local required
        if Cell.hasSpellRanks then
            -- Forever kennt die Retail-Spezialisierungen nicht (gemessen: specId 1487,
            -- steht in keiner der Retail-Tabellen). Zugeordnet wird nach Klasse.
            required = requiredBuffs[UnitClassBase(unit)]
        else
            local guid = UnitGUID(unit)
            -- LGI indexes its cache by GUID; a secret GUID would throw on the table lookup.
            if Cell.isMidnight and F.IsSecretValue and F.IsSecretValue(guid) then return end
            local info = LGI:GetCachedInfo(guid)
            local spec = info and info.specId
            required = spec and requiredBuffs[spec]
            if not required then
                required = klassenBuff[UnitClassBase(unit)]
            end
        end

        for buff, hasProvider in next, available do
            if hasProvider then
                if requiredByEveryone[buff] or required == buff
                   or (type(required) == "table" and required[buff]) then
                    local exists, providedByMe = UnitBuffExists(unit, buff)
                    if exists then
                        unaffected[buff][unit] = nil
                        if providedByMe then
                            hasBuffFromMe[unit] = true
                        end
                    else
                        unaffected[buff][unit] = true
                        if buffsProvidedByMe[buff] then
                            UpdateMissingBuffs(unit, buff)
                        end
                    end
                end
            else
                unaffected[buff][unit] = nil
            end
        end
    else
        for k, t in next, unaffected do
            t[unit] = nil
        end
    end

    ShowMissingBuffs(unit)

    if updateBtn then UpdateButtons() end
end

local function IterateAllUnits()
    Reset("available")
    myUnit = ""

    local class, level
    for unit in F.IterateGroupMembers() do
        if UnitIsConnected(unit) and UnitIsVisible(unit) then
            class = UnitClassBase(unit)
            level = UnitLevel(unit)
            if classBuffs[class] then
                for buff, lvl in pairs(classBuffs[class]) do
                    if not available[buff] and level >= lvl then
                        available[buff] = true
                        hasBuffProvider = true
                    end
                end
            end

            if UnitIsUnit("player", unit) then
                myUnit = unit
            end
        end
    end

    -- Im Optionsfenster abgeschaltete Buffs ausblenden
    local toggles = CellDB["tools"]["buffTracker"][5]
    if type(toggles) == "table" then
        hasBuffProvider = false
        for buff in pairs(available) do
            if toggles[buff] == false then available[buff] = false end
            if available[buff] then hasBuffProvider = true end
        end
    end

    RepointButtons()
    Reset("unaffected")

    for unit in F.IterateGroupMembers() do
        CheckUnit(unit)
    end

    UpdateButtons()
end

-------------------------------------------------
-- events
-------------------------------------------------
function buffTrackerFrame:UnitUpdated(event, guid, unit, info)
    -- print(event, guid, unit, info.specId)
    if unit == "player" then
        if UnitIsUnit("player", myUnit) then CheckUnit(myUnit, true) end
    elseif UnitIsPlayer(unit) then -- ignore pets
        CheckUnit(unit, true)
    end
end

function buffTrackerFrame:PLAYER_ENTERING_WORLD()
    buffTrackerFrame:UnregisterEvent("PLAYER_ENTERING_WORLD")
    EnsureBuffToggles()
    buffTrackerFrame:GROUP_ROSTER_UPDATE()
end

local timer
function buffTrackerFrame:GROUP_ROSTER_UPDATE(immediate)
    if timer then timer:Cancel() end
    if IsInGroup() then
        buffTrackerFrame:RegisterEvent("READY_CHECK")
        buffTrackerFrame:RegisterEvent("UNIT_FLAGS")
        buffTrackerFrame:RegisterEvent("PLAYER_UNGHOST")
        buffTrackerFrame:RegisterEvent("UNIT_AURA")
    else
        buffTrackerFrame:UnregisterEvent("READY_CHECK")
        buffTrackerFrame:UnregisterEvent("UNIT_FLAGS")
        buffTrackerFrame:UnregisterEvent("PLAYER_UNGHOST")
        buffTrackerFrame:UnregisterEvent("UNIT_AURA")

        Reset()
        RepointButtons()
        return
    end

    if immediate then
        IterateAllUnits()
    else
        timer = C_Timer.NewTimer(3, IterateAllUnits)
    end
end

function buffTrackerFrame:READY_CHECK()
    buffTrackerFrame:GROUP_ROSTER_UPDATE(true)
end

function buffTrackerFrame:UNIT_FLAGS()
    buffTrackerFrame:GROUP_ROSTER_UPDATE()
end

function buffTrackerFrame:PLAYER_UNGHOST()
    buffTrackerFrame:GROUP_ROSTER_UPDATE()
end

function buffTrackerFrame:UNIT_AURA(unit)
    if IsInRaid() then
        if unit:find("^raid%d+$") then
            CheckUnit(unit, true)
        end
    else
        if unit:find("^party%d$") or unit == "player" then
            CheckUnit(unit, true)
        end
    end
end

function buffTrackerFrame:PLAYER_REGEN_ENABLED()
    buffTrackerFrame:UnregisterEvent("PLAYER_REGEN_ENABLED")
    RepointButtons()
    ResizeButtons()
    -- Im Kampf war SetAttribute gesperrt: die Klickziele stehen noch auf dem
    -- Stand von Kampfbeginn. Jetzt nachziehen.
    for _, buff in pairs(buffOrder) do
        if available[buff] then UpdateMacro(buff) end
    end
end

buffTrackerFrame:SetScript("OnEvent", function(self, event, ...)
    self[event](self, ...)
end)

-------------------------------------------------
-- functions
-------------------------------------------------
local function UpdateTools(which)
    if not which or which == "buffTracker" then
        if CellDB["tools"]["buffTracker"][1] then
            buffTrackerFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
            buffTrackerFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
            LGI.RegisterCallback(buffTrackerFrame, "GroupInfo_Update", "UnitUpdated")

            if not enabled and which == "buffTracker" then -- already in world, manually enabled
                buffTrackerFrame:GROUP_ROSTER_UPDATE(true)
            end
            enabled = true
            if Cell.vars.showMover then
                ShowMover(true)
            end
        else
            buffTrackerFrame:UnregisterAllEvents()
            LGI.UnregisterCallback(buffTrackerFrame, "GroupInfo_Update")

            Reset()
            myUnit = ""

            enabled = false
            ShowMover(false)

            -- missingBuffs indicator
            for unit in F.IterateGroupMembers() do
                I.HideMissingBuffs(unit, true)
            end
        end

        RepointButtons()
        ResizeButtons()
    end

    if not which or which == "fadeOut" then
        if CellDB["tools"]["fadeOut"] and not buffTrackerFrame.moverText:IsShown() then
            buffTrackerFrame:SetAlpha(0)
        else
            buffTrackerFrame:SetAlpha(1)
        end
    end

    if not which then -- position
        P.LoadPosition(buffTrackerFrame, CellDB["tools"]["buffTracker"][4])
    end
end
Cell.RegisterCallback("UpdateTools", "BuffTracker_UpdateTools", UpdateTools)

local function UpdatePixelPerfect()
    -- P.Resize(buffTrackerFrame)

    for _, i in pairs(fakeIcons) do
        i:UpdatePixelPerfect()
    end

    for _, b in pairs(buttons) do
        b:UpdatePixelPerfect()
    end
end
Cell.RegisterCallback("UpdatePixelPerfect", "BuffTracker_UpdatePixelPerfect", UpdatePixelPerfect)