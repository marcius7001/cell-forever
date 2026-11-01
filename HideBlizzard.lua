local _, Cell = ...
local F = Cell.funcs

-- stolen from elvui
local hiddenParent = CreateFrame("Frame", nil, _G.UIParent)
hiddenParent:SetAllPoints()
hiddenParent:Hide()

local function HideFrame(frame)
    if not frame then return end

    frame:UnregisterAllEvents()
    frame:Hide()
    frame:SetParent(hiddenParent)

    local health = frame.healthBar or frame.healthbar
    if health then
        health:UnregisterAllEvents()
    end

    local power = frame.manabar
    if power then
        power:UnregisterAllEvents()
    end

    local spell = frame.castBar or frame.spellbar
    if spell then
        spell:UnregisterAllEvents()
    end

    local altpowerbar = frame.powerBarAlt
    if altpowerbar then
        altpowerbar:UnregisterAllEvents()
    end

    local buffFrame = frame.BuffFrame
    if buffFrame then
        buffFrame:UnregisterAllEvents()
    end

    local petFrame = frame.PetFrame
    if petFrame then
        petFrame:UnregisterAllEvents()
    end
end

function F.HideBlizzardParty()
    -- Forever/Midnight: UIParent ist ein geschuetzter Frame. Ein Addon, das
    -- dessen Events abmeldet, verdirbt (taintet) ihn -- danach lehnt der Client
    -- spaetere RegisterEvent-Aufrufe darauf ab und schreibt sie Cell zu.
    -- Cells eigene Frames brauchen das nicht.
    -- _G.UIParent:UnregisterEvent("GROUP_ROSTER_UPDATE")

    -- Midnight 12.0.0+ may have different party frame structure
    if _G.CompactPartyFrame then
        _G.CompactPartyFrame:UnregisterAllEvents()
        _G.CompactPartyFrame:SetParent(hiddenParent)
    end

    if _G.PartyFrame then
        _G.PartyFrame:UnregisterAllEvents()
        _G.PartyFrame:SetScript("OnShow", nil)
        if _G.PartyFrame.PartyMemberFramePool then
            for frame in _G.PartyFrame.PartyMemberFramePool:EnumerateActive() do
                HideFrame(frame)
            end
        end
        HideFrame(_G.PartyFrame)
    else
        -- Legacy party frame fallback
        for i = 1, 4 do
            HideFrame(_G["PartyMemberFrame"..i])
            HideFrame(_G["CompactPartyMemberFrame"..i])
        end
        if _G.PartyMemberBackground then
            HideFrame(_G.PartyMemberBackground)
        end
    end
end

function F.HideBlizzardRaid()
    -- Forever/Midnight: UIParent ist ein geschuetzter Frame. Ein Addon, das
    -- dessen Events abmeldet, verdirbt (taintet) ihn -- danach lehnt der Client
    -- spaetere RegisterEvent-Aufrufe darauf ab und schreibt sie Cell zu.
    -- Cells eigene Frames brauchen das nicht.
    -- _G.UIParent:UnregisterEvent("GROUP_ROSTER_UPDATE")

    if _G.CompactRaidFrameContainer then
        _G.CompactRaidFrameContainer:UnregisterAllEvents()
        _G.CompactRaidFrameContainer:SetParent(hiddenParent)
    end
end

function F.HideBlizzardRaidManager()
    if CompactRaidFrameManager_SetSetting then
        CompactRaidFrameManager_SetSetting("IsShown", "0")
    end

    if _G.CompactRaidFrameManager then
        _G.CompactRaidFrameManager:UnregisterAllEvents()
        _G.CompactRaidFrameManager:SetParent(hiddenParent)
    end
end
-------------------------------------------------
-- Einheitenrahmen von Blizzard
-------------------------------------------------
--[[
Spieler, Ziel, Ziel des Ziels und Fokus. Gerufen von den Cell-Einheiten-
rahmen (RaidFrames/Groups/Einheitenrahmen.lua), sobald einer davon steht.

Hier wird bewusst kein frame:Hide() gerufen. Ein Lua-Hide auf einem
geschuetzten Rahmen verdirbt den Rahmenbaum; die geschuetzten Aura-Koepfe
melden dann beim Kampfbeginn ADDON_ACTION_BLOCKED. Stattdessen derselbe Weg,
den Cell_UnitFrames geht:

  * RegisterStateDriver(... "visibility", "hide") -- der sichere Weg,
  * SetParent auf den versteckten Halter -- wirkt auch dann, wenn Blizzard
    den Rahmen selbst wieder zeigt,
  * hooksecurefunc auf SetParent, damit er dort bleibt.

Beides ist im Kampf verboten, darum wird aufgeschoben und bei
PLAYER_REGEN_ENABLED nachgeholt.

Umkehrbar: die Ereignisse des Rahmens bleiben angemeldet (kein
UnregisterAllEvents), darum genuegt zum Zurueckholen der alte Elternrahmen.
]]
local EINHEITENRAHMEN = {
    ["player"] = function() return _G.PlayerFrame end,
    ["target"] = function() return _G.TargetFrame end,
    ["targettarget"] = function() return _G.TargetFrameToT end,
    ["focus"] = function() return _G.FocusFrame end,
}

local versteckt = {}    -- rahmen -> urspruenglicher Elternrahmen
local gehakt = {}       -- rahmen -> true (hooksecurefunc nur einmal)
local offen = {}        -- schluessel -> gewuenschter Zustand, im Kampf gemerkt

local function ElternHalten(self)
    if InCombatLockdown() then return end
    if versteckt[self] and self:GetParent() ~= hiddenParent then
        self:SetParent(hiddenParent)
    end
end

local function EinheitenrahmenAnwenden(schluessel, ausblenden)
    local hole = EINHEITENRAHMEN[schluessel]
    local frame = hole and hole()
    if not frame then return end

    if InCombatLockdown() then
        offen[schluessel] = ausblenden
        return
    end
    offen[schluessel] = nil

    if ausblenden then
        if versteckt[frame] then return end
        versteckt[frame] = frame:GetParent() or _G.UIParent
        RegisterStateDriver(frame, "visibility", "hide")
        frame:SetParent(hiddenParent)
        if not gehakt[frame] then
            hooksecurefunc(frame, "SetParent", ElternHalten)
            gehakt[frame] = true
        end
    else
        local eltern = versteckt[frame]
        if not eltern then return end
        versteckt[frame] = nil
        UnregisterStateDriver(frame, "visibility")
        frame:SetParent(eltern)
        -- Der Zustandstreiber hat ihn ausgeblendet. Ziel, Ziel des Ziels und
        -- Fokus hat Blizzard unter einer Einheitenwache -- die stellt gleich
        -- richtig, wenn es die Einheit nicht gibt.
        frame:Show()
    end
end

function F.BlizzardEinheitenrahmen(schluessel, ausblenden)
    EinheitenrahmenAnwenden(schluessel, ausblenden and true or false)
end

local nachKampf = CreateFrame("Frame")
nachKampf:RegisterEvent("PLAYER_REGEN_ENABLED")
nachKampf:SetScript("OnEvent", function()
    local nachzuholen = {}
    for schluessel, zustand in pairs(offen) do
        nachzuholen[schluessel] = zustand
    end
    wipe(offen)
    for schluessel, zustand in pairs(nachzuholen) do
        EinheitenrahmenAnwenden(schluessel, zustand)
    end
end)
