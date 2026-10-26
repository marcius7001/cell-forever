local _, Cell = ...
local L = Cell.L
local F = Cell.funcs
local P = Cell.pixelPerfectFuncs

local lastShownTab

local optionsFrame = Cell.CreateFrame("CellOptionsFrame", Cell.frames.mainFrame, 500, 401)
Cell.frames.optionsFrame = optionsFrame
PixelUtil.SetPoint(optionsFrame, "CENTER", CellParent, "CENTER", 1, -1)
optionsFrame:SetFrameStrata("DIALOG")
optionsFrame:SetFrameLevel(520)
optionsFrame:SetClampedToScreen(true)
optionsFrame:SetClampRectInsets(0, 0, 40, 0) -- Forever: in Init auf Seitenleiste und Kopfzeile erweitert
optionsFrame:SetMovable(true)

local function RegisterDragForOptionsFrame(frame)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function()
        optionsFrame:StartMoving()
        optionsFrame:SetUserPlaced(false)
    end)
    frame:SetScript("OnDragStop", function()
        optionsFrame:StopMovingOrSizing()
        P.PixelPerfectPoint(optionsFrame)
        P.SavePosition(optionsFrame, CellDB["optionsFramePosition"])
    end)
end

-------------------------------------------------
-- Forever: Fensteraufbau mit Seitenleiste
-------------------------------------------------
-- optionsFrame bleibt der Inhaltsbereich (500 breit), in den die Reiter wie
-- bisher ihre Bereiche legen. Links haengt die Seitenleiste mit den
-- Reiterknoepfen, oben die Kopfzeile, dahinter eine gemeinsame Huelle mit
-- runden Ecken und Schatten (Grafiken aus Media/Rund).
--
-- Ist ein Reiter hoeher, als der Bildschirm erlaubt, scrollt er mit dem
-- Mausrad. Er liegt dazu in "ansicht", die oben und unten abschneidet, zu
-- den Seiten aber Platz laesst: Aussehen, Indikatoren, Layouts, Raid-Debuffs
-- und Ueber legen Vorschauen RECHTS neben das Fenster, Layouts zusaetzlich
-- eine LINKS neben die Seitenleiste -- alle an den Reiter verankert.
-- Abgeschnitten wird nur, solange gescrollt wird.
local SEITE = 140          -- Breite der Seitenleiste
Cell.vars.optionsSidebarWidth = SEITE   -- fuer Vorschauen links neben dem Fenster (Layouts.lua)
local KOPF = 52            -- Hoehe der Kopfzeile
local KNOPF_H = 30         -- Hoehe eines Reiterknopfes
local RAND_UNTEN = 60      -- Abstand zum Bildschirmrand beim Begrenzen
local MEDIEN = "Interface\\AddOns\\Cell\\Media\\"
local SCHRIFT_TITEL = MEDIEN .. "Fonts\\Inter-Medium.ttf"
local SCHRIFT_TEXT = MEDIEN .. "Fonts\\Inter-Regular.ttf"

local FARBE = {
    huelle    = {0.071, 0.078, 0.094},
    seite     = {0.051, 0.059, 0.071},
    rand      = {0.173, 0.188, 0.220},
    linie     = {0.141, 0.157, 0.184},
    textAus   = {0.63, 0.65, 0.71},
    textAn    = {1, 1, 1},
    grau      = {0.51, 0.54, 0.59},
}

-- Flaeche mit runden Ecken: Neun-Teile-Grafik RundNN als Textur (wie
-- DandersUI, Round.lua), eingefaerbt.
local function RundeFlaeche(parent, ebene, sub, radius, farbe, alpha)
    local t = parent:CreateTexture(nil, ebene, nil, sub)
    t:SetTexture(("%sRund\\Rund%02d.tga"):format(MEDIEN, radius))
    t:SetTextureSliceMargins(radius, radius, radius, radius)
    t:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
    t:SetVertexColor(farbe[1], farbe[2], farbe[3], alpha or 1)
    return t
end

local generalBtn, appearanceBtn, clickCastingsBtn, aboutBtn, layoutsBtn, indicatorsBtn, debuffsBtn, utilitiesBtn, closeBtn
local seite, kopf, titel, beschreibung, ansicht, balken, profilText
local ShowTab

-- Reiter -> Rahmen der Module (Cell.CreateFrame in den Modulen)
local REITER = {
    general = "CellOptionsFrame_GeneralTab",
    appearance = "CellOptionsFrame_AppearanceTab",
    layouts = "CellOptionsFrame_LayoutsTab",
    clickCastings = "CellOptionsFrame_ClickCastingsTab",
    indicators = "CellOptionsFrame_IndicatorsTab",
    debuffs = "CellOptionsFrame_RaidDebuffsTab",
    utilities = "CellOptionsFrame_UtilitiesTab",
    about = "CellOptionsFrame_AboutTab",
}

local TITEL = {
    general = L["General"], appearance = L["Appearance"], layouts = L["Layouts"],
    clickCastings = L["Click-Castings"], indicators = L["Indicators"], debuffs = L["Raid Debuffs"],
    utilities = L["Utilities"], about = L["About"],
}

local BESCHREIBUNG = {
    general = "General settings, visibility and tooltips",
    appearance = "Look of the unit buttons and of this window",
    layouts = "Arrangement, size and groups",
    clickCastings = "Spells on mouse clicks and keys",
    indicators = "Icons, bars and texts on the buttons",
    debuffs = "Debuffs in raids and dungeons",
    utilities = "Raid tools and requests",
    about = "Version, profiles, import and export",
}

-- Breite je Reiter. Der Regelfall sind 500 -- eine Spalte von 468 plus
-- Raender. "Aussehen" hat so viele Bloecke, dass der Reiter ueber 1000
-- Bildpunkte lang wurde und auf jedem Bildschirm scrollte; er steht deshalb
-- in zwei Spalten und ist dafuer doppelt so breit.
local BREITE_NORMAL = 500
local tabWidth = {
    ["appearance"] = 984,  -- 16 + 468 + 16 + 468 + 16
}

-- Die drei Reiter mit Satzleiste sind um deren Platz (44 - 5 = 39) hoeher.
local tabHeight = {
    ["general"] = 585,
    ["appearance"] = 655,   -- zweispaltig: 190 + 440 + Rand
    ["layouts"] = 600,   -- wird je Seite nachgezogen (Layouts.lua)
    ["clickCastings"] = 685,   -- Platz fuer den Hinweis unter den gesperrten Bloecken
    ["indicators"] = 646,
    ["debuffs"] = 521,
    ["utilities"] = 400,
    ["about"] = 705,
}

-- Huelle: Hintergrund aller drei Teile, mit Rand, Trennlinien und Schatten
local function HuelleBauen()
    local px = P.Scale(1)
    local huelle = CreateFrame("Frame", nil, optionsFrame)
    huelle:SetPoint("TOPLEFT", optionsFrame, "TOPLEFT", -P.Scale(SEITE), P.Scale(KOPF))
    huelle:SetPoint("BOTTOMRIGHT", optionsFrame, "BOTTOMRIGHT")
    huelle:SetFrameLevel(optionsFrame:GetFrameLevel() - 2)

    local rand = RundeFlaeche(huelle, "BACKGROUND", 0, 8, FARBE.rand)
    rand:SetAllPoints()

    local seitenGrund = RundeFlaeche(huelle, "BACKGROUND", 1, 7, FARBE.seite)
    seitenGrund:SetPoint("TOPLEFT", px, -px)
    seitenGrund:SetPoint("BOTTOMRIGHT", -px, px)

    -- Inhaltsgrund: Rechteck rechts der Seitenleiste, rechts gerundet ueber
    -- eine Maske in Form der ganzen Innenflaeche
    local inhaltGrund = huelle:CreateTexture(nil, "BACKGROUND", nil, 2)
    inhaltGrund:SetColorTexture(FARBE.huelle[1], FARBE.huelle[2], FARBE.huelle[3], 1)
    inhaltGrund:SetPoint("TOPLEFT", P.Scale(SEITE), -px)
    inhaltGrund:SetPoint("BOTTOMRIGHT", -px, px)
    local maske = huelle:CreateMaskTexture()
    maske:SetTexture(MEDIEN .. "Rund\\Rund07.tga", "CLAMP", "CLAMP")
    maske:SetTextureSliceMargins(7, 7, 7, 7)
    maske:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
    maske:SetPoint("TOPLEFT", px, -px)
    maske:SetPoint("BOTTOMRIGHT", -px, px)
    inhaltGrund:AddMaskTexture(maske)

    local trenner = huelle:CreateTexture(nil, "BORDER")
    trenner:SetColorTexture(FARBE.linie[1], FARBE.linie[2], FARBE.linie[3], 1)
    trenner:SetPoint("TOPLEFT", P.Scale(SEITE), -px)
    trenner:SetPoint("BOTTOMLEFT", P.Scale(SEITE), px)
    trenner:SetWidth(px)

    local kopfLinie = huelle:CreateTexture(nil, "BORDER")
    kopfLinie:SetColorTexture(FARBE.linie[1], FARBE.linie[2], FARBE.linie[3], 1)
    kopfLinie:SetPoint("TOPLEFT", P.Scale(SEITE) + px, -P.Scale(KOPF))
    kopfLinie:SetPoint("TOPRIGHT", -px, -P.Scale(KOPF))
    kopfLinie:SetHeight(px)

    -- Schatten wie bei den Einheitenknoepfen (Rundung.lua): Datei fuer
    -- Radius 8, Rand 7 + 2 + 8
    local schatten = CreateFrame("Frame", nil, huelle)
    schatten:SetFrameLevel(math.max(0, huelle:GetFrameLevel() - 1))
    schatten:SetPoint("TOPLEFT", huelle, "TOPLEFT", -7, 5)
    schatten:SetPoint("BOTTOMRIGHT", huelle, "BOTTOMRIGHT", 7, -9)
    local st = schatten:CreateTexture(nil, "BACKGROUND")
    st:SetAllPoints()
    st:SetTexture(MEDIEN .. "Rund\\SchattenRund08.tga")
    st:SetTextureSliceMargins(17, 17, 17, 17)
    st:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
    st:SetAlpha(0.8)
end

-- Kopfzeile: Name und Beschreibung des Reiters, Schliessen
local function KopfBauen()
    kopf = CreateFrame("Frame", nil, optionsFrame)
    kopf:SetPoint("BOTTOMLEFT", optionsFrame, "TOPLEFT")
    kopf:SetPoint("BOTTOMRIGHT", optionsFrame, "TOPRIGHT")
    P.Height(kopf, KOPF)
    kopf:EnableMouse(true)
    RegisterDragForOptionsFrame(kopf)

    titel = kopf:CreateFontString(nil, "OVERLAY")
    titel:SetFont(SCHRIFT_TITEL, 17, "")
    titel:SetTextColor(unpack(FARBE.textAn))
    titel:SetPoint("TOPLEFT", 16, -9)

    beschreibung = kopf:CreateFontString(nil, "OVERLAY")
    beschreibung:SetFont(SCHRIFT_TEXT, 11, "")
    beschreibung:SetTextColor(unpack(FARBE.grau))
    beschreibung:SetPoint("TOPLEFT", titel, "BOTTOMLEFT", 0, -3)

    closeBtn = Cell.CreateButton(kopf, "×", "red-hover", {22, 22}, false, false, "CELL_FONT_SPECIAL", "CELL_FONT_SPECIAL")
    closeBtn:SetPoint("TOPRIGHT", -12, -12)
    closeBtn:SetScript("OnClick", function()
        optionsFrame:Hide()
    end)
end

-- Seitenleiste: Name, Version, Reiterknoepfe, aktives Profil
local function SeiteBauen()
    seite = CreateFrame("Frame", nil, optionsFrame)
    seite:SetPoint("TOPRIGHT", optionsFrame, "TOPLEFT", 0, P.Scale(KOPF))
    seite:SetPoint("BOTTOMRIGHT", optionsFrame, "BOTTOMLEFT")
    P.Width(seite, SEITE)
    seite:EnableMouse(true)
    RegisterDragForOptionsFrame(seite)

    local name = seite:CreateFontString(nil, "OVERLAY")
    name:SetFont(SCHRIFT_TITEL, 17, "")
    name:SetTextColor(unpack(FARBE.textAn))
    name:SetText("Cell")
    name:SetPoint("TOPLEFT", 16, -10)

    local version = seite:CreateFontString(nil, "OVERLAY")
    version:SetFont(SCHRIFT_TEXT, 9, "")
    version:SetTextColor(unpack(FARBE.grau))
    version:SetText(Cell.version or "")
    version:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -3)
    version:SetWidth(P.Scale(SEITE - 24))
    version:SetJustifyH("LEFT")
    version:SetWordWrap(false)

    -- aktives Profil (Profile.lua); Klick oeffnet "Ueber", dort die Profile
    local profil = CreateFrame("Button", nil, seite)
    profil:SetPoint("BOTTOMLEFT", 8, 10)
    profil:SetPoint("BOTTOMRIGHT", -8, 10)
    P.Height(profil, 36)
    local pg = RundeFlaeche(profil, "BACKGROUND", 0, 6, FARBE.rand)
    pg:SetAllPoints()
    local pi = RundeFlaeche(profil, "BACKGROUND", 1, 5, {0.086, 0.098, 0.118})
    pi:SetPoint("TOPLEFT", P.Scale(1), -P.Scale(1))
    pi:SetPoint("BOTTOMRIGHT", -P.Scale(1), P.Scale(1))
    local pl = profil:CreateFontString(nil, "OVERLAY")
    pl:SetFont(SCHRIFT_TEXT, 9, "")
    pl:SetTextColor(unpack(FARBE.grau))
    pl:SetText(L["Profile"])
    pl:SetPoint("TOPLEFT", 10, -5)
    profilText = profil:CreateFontString(nil, "OVERLAY")
    profilText:SetFont(SCHRIFT_TITEL, 12, "")
    profilText:SetTextColor(0.88, 0.89, 0.91)
    profilText:SetPoint("TOPLEFT", pl, "BOTTOMLEFT", 0, -2)
    profilText:SetWidth(P.Scale(SEITE - 36))
    profilText:SetJustifyH("LEFT")
    profilText:SetWordWrap(false)
    profil:SetScript("OnClick", function()
        aboutBtn:Click()
    end)
end

local function ProfilAnzeigen()
    if profilText then
        profilText:SetText(Cell.Profile and Cell.Profile.Aktiv() or "")
    end
end

-- Schrift der Reiterknoepfe: erbt von Cells Titelschrift, nur die Farbe ist
-- eigen. Der Knopf tauscht beim Ueberfahren die Schriftart (Normal/Hervor-
-- gehoben) und setzt damit die Farbe -- ein SetTextColor hielte nicht.
local schriftAus = CreateFont("CELL_FOREVER_SEITE_AUS")
schriftAus:SetFontObject("CELL_FONT_WIDGET_TITLE")
schriftAus:SetTextColor(unpack(FARBE.textAus))
local schriftAn = CreateFont("CELL_FOREVER_SEITE_AN")
schriftAn:SetFontObject("CELL_FONT_WIDGET_TITLE")
schriftAn:SetTextColor(unpack(FARBE.textAn))

-- Reiterknopf im Stil der Seitenleiste: ohne Grund und Rand, Text links,
-- der aktive mit Akzentstrich und hellem Grund
local function SeitenKnopf(b)
    local ar, ag, ab = unpack(Cell.GetAccentColorTable())
    b.color = {0, 0, 0, 0}
    b.hoverColor = {ar, ag, ab, 0.16}
    b:SetBackdropColor(unpack(b.color))
    b:SetBackdropBorderColor(0, 0, 0, 0)
    if b.bg then b.bg:Hide() end           -- Cells graue Knopfflaeche
    b:SetPushedTextOffset(0, 0)
    b:SetNormalFontObject(schriftAus)
    b:SetHighlightFontObject(schriftAn)
    local fs = b:GetFontString()
    fs:ClearAllPoints()
    fs:SetPoint("LEFT", 16, 0)
    fs:SetJustifyH("LEFT")
    b.akzent = b:CreateTexture(nil, "OVERLAY")
    b.akzent:SetColorTexture(ar, ag, ab, 1)
    b.akzent:SetPoint("LEFT")
    P.Size(b.akzent, 3, 16)
    b.akzent:Hide()
end

local function CreateTabButtons()
    local function Knopf(text)
        local b = Cell.CreateButton(seite, text, "accent-hover", {SEITE - 16, KNOPF_H}, false, false, "CELL_FONT_WIDGET_TITLE", "CELL_FONT_WIDGET_TITLE_DISABLE")
        SeitenKnopf(b)
        RegisterDragForOptionsFrame(b)
        return b
    end
    generalBtn = Knopf(L["General"])
    appearanceBtn = Knopf(L["Appearance"])
    layoutsBtn = Knopf(L["Layouts"])
    indicatorsBtn = Knopf(L["Indicators"])
    clickCastingsBtn = Knopf(L["Click-Castings"])
    debuffsBtn = Knopf(L["Raid Debuffs"])
    utilitiesBtn = Knopf(L["Utilities"])
    aboutBtn = Knopf(L["About"])

    -- Reihenfolge wie im Entwurf
    local reihe = {generalBtn, appearanceBtn, layoutsBtn, indicatorsBtn, clickCastingsBtn, debuffsBtn, utilitiesBtn, aboutBtn}
    for i, b in ipairs(reihe) do
        b:SetPoint("TOPLEFT", seite, "TOPLEFT", 8, -P.Scale(KOPF + 6 + (i - 1) * (KNOPF_H + 4)))
    end

    generalBtn.id = "general"
    appearanceBtn.id = "appearance"
    layoutsBtn.id = "layouts"
    clickCastingsBtn.id = "clickCastings"
    indicatorsBtn.id = "indicators"
    debuffsBtn.id = "debuffs"
    utilitiesBtn.id = "utilities"
    aboutBtn.id = "about"

    local function OnEnter(b)
        if b.id == utilitiesBtn.id then
            F.ShowUtilityList(b)
        else
            F.HideUtilityList()
        end
        if utilitiesBtn.timer then
            utilitiesBtn.timer:Cancel()
            utilitiesBtn.timer = nil
        end
    end

    local function OnLeave(b)
        if b.id == utilitiesBtn.id then
            utilitiesBtn.timer = C_Timer.NewTicker(0.5, function()
                if not F.IsUtilityListMouseover() then
                    F.HideUtilityList()
                    utilitiesBtn.timer:Cancel()
                    utilitiesBtn.timer = nil
                end
            end)
        end
    end

    local function Aktiv(_, b)
        b.akzent:Show()
        b:SetNormalFontObject(schriftAn)
    end
    local function Inaktiv(_, b)
        b.akzent:Hide()
        b:SetNormalFontObject(schriftAus)
    end

    Cell.CreateButtonGroup(reihe, ShowTab, Aktiv, Inaktiv, OnEnter, OnLeave)
end

-------------------------------------------------
-- Forever: Hoehe begrenzen und scrollen
-------------------------------------------------
local scrollPos, scrollMax = 0, 0

-- Platz auf dem Bildschirm in Einheiten des Fensters, ohne Kopfzeile
local function MaxHoehe()
    local h = UIParent:GetHeight() * UIParent:GetEffectiveScale() / optionsFrame:GetEffectiveScale()
    return math.floor(h - KOPF - RAND_UNTEN)
end

local function BalkenSetzen(sichtbar, gesamt)
    if scrollMax <= 0 then
        balken:Hide()
        return
    end
    local spur = sichtbar - 16
    local griff = math.max(24, spur * sichtbar / gesamt)
    balken.griff:SetHeight(P.Scale(griff))
    balken.griff:ClearAllPoints()
    balken.griff:SetPoint("TOP", balken, "TOP", 0, -P.Scale((spur - griff) * scrollPos / scrollMax))
    balken:Show()
end

local function Anordnen()
    local f = lastShownTab and _G[REITER[lastShownTab]]
    if not f then return end
    local soll = tabHeight[lastShownTab]
    local maxH = MaxHoehe()
    -- Breite zuerst: Huelle, Kopfzeile und Seitenleiste haengen daran.
    P.Width(optionsFrame, tabWidth[lastShownTab] or BREITE_NORMAL)
    f:ClearAllPoints()
    if soll <= maxH then
        scrollPos, scrollMax = 0, 0
        P.Height(optionsFrame, soll)
        f:SetAllPoints(optionsFrame)
        ansicht:SetClipsChildren(false)
        BalkenSetzen(soll, soll)
    else
        scrollMax = soll - maxH
        scrollPos = math.max(0, math.min(scrollPos, scrollMax))
        P.Height(optionsFrame, maxH)
        f:SetPoint("TOPLEFT", optionsFrame, "TOPLEFT", 0, P.Scale(scrollPos))
        f:SetPoint("TOPRIGHT", optionsFrame, "TOPRIGHT", 0, P.Scale(scrollPos))
        P.Height(f, soll)
        ansicht:SetClipsChildren(true)
        BalkenSetzen(maxH, soll)
    end
end

-- Ein Reiter, dessen Inhalt je Unterseite verschieden lang ist, meldet
-- seine Hoehe selbst (Layouts, Utilities). So bleibt unten kein leerer
-- Streifen stehen und keine Luecke wird groesser als die anderen.
function Cell.ReiterHoeheSetzen(tab, hoehe)
    if not tab or not hoehe or tabHeight[tab] == hoehe then return end
    tabHeight[tab] = hoehe
    if lastShownTab == tab then Anordnen() end
end

local function Mausrad(_, delta)
    if scrollMax <= 0 then return end
    scrollPos = math.max(0, math.min(scrollMax, scrollPos - delta * 40))
    Anordnen()
end

local function AnsichtBauen()
    ansicht = CreateFrame("Frame", nil, optionsFrame)
    ansicht:SetPoint("TOPLEFT", -P.Scale(800), 0)
    ansicht:SetPoint("BOTTOMLEFT", -P.Scale(800), 0)
    ansicht:SetWidth(P.Scale(800 + 500 + 1200))
    ansicht:SetFrameLevel(optionsFrame:GetFrameLevel() + 1)

    for _, name in pairs(REITER) do
        local f = _G[name]
        if f then
            f:SetParent(ansicht)
            f:SetFrameLevel(ansicht:GetFrameLevel() + 1)
            f:EnableMouseWheel(true)
            if f:GetScript("OnMouseWheel") then
                f:HookScript("OnMouseWheel", Mausrad)
            else
                f:SetScript("OnMouseWheel", Mausrad)
            end
        end
    end

    -- schmale Bildlaufleiste am rechten Rand, nur beim Scrollen
    balken = CreateFrame("Frame", nil, optionsFrame)
    balken:SetPoint("TOPRIGHT", -4, -8)
    balken:SetPoint("BOTTOMRIGHT", -4, 8)
    P.Width(balken, 4)
    balken:SetFrameLevel(optionsFrame:GetFrameLevel() + 400)
    local spur = RundeFlaeche(balken, "BACKGROUND", 0, 2, {0.118, 0.129, 0.153})
    spur:SetAllPoints()
    balken.griff = RundeFlaeche(balken, "ARTWORK", 0, 2, {0.306, 0.333, 0.392})
    balken.griff:SetWidth(P.Scale(4))
    balken:Hide()

    -- Utilities setzt die Hoehe je Unterseite selbst (Utilities.lua)
    Cell.RegisterCallback("ShowUtilitySettings", "OptionsFrame_Hoehe", function()
        C_Timer.After(0, function()
            if optionsFrame.height then tabHeight["utilities"] = optionsFrame.height end
            if lastShownTab == "utilities" then Anordnen() end
        end)
    end)
end

ShowTab = function(tab)
    if lastShownTab ~= tab then
        lastShownTab = tab
        scrollPos = 0
        Anordnen()
        titel:SetText(TITEL[tab] or "")
        beschreibung:SetText(BESCHREIBUNG[tab] and L[BESCHREIBUNG[tab]] or "")
        Cell.Fire("ShowOptionsTab", tab)
    end
end

-------------------------------------------------
-- show & hide
-------------------------------------------------
local init
local function Init()
    if not init then
        init = true
        P.Resize(optionsFrame)
        P.Reborder(optionsFrame, true)
        -- Forever: Fensteraufbau mit Seitenleiste; der eigene Hintergrund des
        -- Inhaltsbereichs entfaellt, die Huelle zeichnet ihn
        optionsFrame:SetBackdrop(nil)
        hooksecurefunc(optionsFrame, "UpdatePixelPerfect", function() optionsFrame:SetBackdrop(nil) end)
        optionsFrame:SetClampRectInsets(-P.Scale(SEITE), 0, P.Scale(KOPF), 0)
        HuelleBauen()
        KopfBauen()
        SeiteBauen()
        AnsichtBauen()
        CreateTabButtons()
        F.CreateUtilityList(utilitiesBtn)
    end
end

function F.ShowOptionsFrame()
    Init()

    if optionsFrame:IsShown() then
        optionsFrame:Hide()
        return
    end

    if not lastShownTab then
        generalBtn:Click()
    end

    ProfilAnzeigen()
    optionsFrame:Show()
end

optionsFrame:SetScript("OnShow", function()
    if not P.LoadPosition(optionsFrame, CellDB["optionsFramePosition"]) then
        P.PixelPerfectPoint(optionsFrame)
    end
end)

optionsFrame:SetScript("OnHide", function()
    -- stolen from dbm
    if not InCombatLockdown() and not UnitAffectingCombat("player") and not IsFalling() then
        F.Debug("|cffbbbbbbCellOptionsFrame_OnHide: |cffff7777collectgarbage")
        collectgarbage("collect")
        -- UpdateAddOnMemoryUsage() -- stuck like hell
    end
end)

-- optionsFrame:SetScript("OnShow", function()
--     P.PixelPerfectPoint(optionsFrame)
-- end)

-- for Raid Debuffs import
function F.ShowRaidDebuffsTab()
    Init()
    optionsFrame:Show()
    debuffsBtn:Click()
end

-- for layout import
function F.ShowLayousTab()
    Init()
    optionsFrame:Show()
    layoutsBtn:Click()
end

function F.ShowUtilitiesTab()
    Init()
    optionsFrame:Show()
    utilitiesBtn:Click()
end

-------------------------------------------------
-- InCombatLockdown
-------------------------------------------------
local protectedFrames = {}
function F.ApplyCombatProtectionToFrame(f, x1, y1, x2, y2)
    tinsert(protectedFrames, f)
    Cell.CreateCombatMask(f, x1, y1, x2, y2)

    if InCombatLockdown() then
        f.combatMask:Show()
    end

    f:HookScript("OnShow", function()
        if InCombatLockdown() then
            f.combatMask:Show()
        end
    end)
end

local protectedWidgets = {}
function F.ApplyCombatProtectionToWidget(widget)
    tinsert(protectedWidgets, widget)

    if InCombatLockdown() then
        widget:SetEnabled(false)
    end
end

optionsFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
optionsFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
optionsFrame:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_REGEN_DISABLED" then
        for _, f in pairs(protectedFrames) do
            f.combatMask:Show()
        end
        for _, w in pairs(protectedWidgets) do
            w:SetEnabled(false)
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        for _, f in pairs(protectedFrames) do
            f.combatMask:Hide()
        end
        for _, w in pairs(protectedWidgets) do
            w:SetEnabled(true)
        end
    end
end)

-------------------------------------------------
-- callbacks
-------------------------------------------------
local function UpdatePixelPerfect()
    P.Resize(optionsFrame)
end
Cell.RegisterCallback("UpdatePixelPerfect", "OptionsFrame_UpdatePixelPerfect", UpdatePixelPerfect)