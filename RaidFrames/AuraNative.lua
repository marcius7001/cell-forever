-- Cell: native Aurenanzeige ueber Blizzards CustomAuraContainerTemplate
--
-- Warum, kurz (ausfuehrlich in Tools\Forever-API-Befunde.md):
--   Waehrend InCombatLockdown() wirft jeder Auren-Lesezugriff fuer getainteten
--   Code. Cells Indikatoren bleiben deshalb im Kampf leer. Blizzard bietet
--   dafuer einen Container an: das Addon sagt nur, WELCHE Zauber es sehen will,
--   und haengt leere Widgets ein. Gefuellt werden sie aus untaintetem Code --
--   mit echtem Symbol und echter Restzeit, auch im Kampf.
--
-- Gemessen mit /fdiag container auf diesem Client:
--   AddAuraGroup mit includeSpellIDs, SetAuraGroupCandidateFilters, SetUnit
--   werden angenommen; initializeFrame wird aufgerufen; der Knopf bietet
--   SetIcon, SetDurationCooldown, SetDurationText.
--
-- Das Layout macht der Container selbst. Entscheidend -- und leicht falsch
-- zu machen: NICHT SetSize aufrufen und NICHT SetAllPoints auf
-- einen Cell-Rahmen setzen. Der Container wird mit einem einzelnen SetPoint
-- verankert und ueber SetFlowLayout* eingerichtet; seine Groesse ergibt sich
-- aus dem Inhalt und kommt als Geheimwert zurueck.
--
-- Der Container kann Stapelzahlen und Entzauber-Raender: Der Knopf bietet
-- SetApplicationCount, AddDispelTypeTexture und SetDispelTypeText;
-- candidateFilters kennt includeDispelTypes / excludeDispelTypes mit den
-- Schluesseln Magic, Curse, Disease, Poison, Bleed (abgelesen in
-- DandersFrames\Frames\AuraContainer.lua und DandersFrames\Features\Auras.lua).
-- Gegengeprueft wird das mit /fdiag container.

local _, Cell = ...
local F = Cell.funcs
local P = Cell.pixelPerfectFuncs

local A = {}
Cell.auraNative = A

local behaelter = {}     -- [ankerWidget] = container
local proButton = {}     -- [unitButton]  = { container, ... }
local unterstuetzt
local aktiv = true

local GRUPPE = "cell"

--- Ein Wert, der gefahrlos in string.format darf.
---
--- WARUM DAS NOETIG IST: `tostring` entfernt die Geheimhaltung NICHT. Es
--- liefert eine geheime Zeichenkette zurueck, und `string.format` traegt die
--- Geheimhaltung weiter. Heraus kommt eine Zeile, die sich spaeter nicht
--- einmal mehr durchsuchen laesst (`attempt to index local 'z' (a secret
--- string value)`). Steht so in Tools\Forever-API-Bibliothek.md, Kapitel 4.
---
--- Geprueft wird mit Cells eigenem `F.IsValueNonSecret` (Utils.lua), nicht
--- mit einem Nachbau.
local function Klartext(v)
    if v == nil then return "nil" end
    if F and F.IsValueNonSecret and not F.IsValueNonSecret(v) then return "geheim" end
    local ok, t = pcall(tostring, v)
    if not ok then return "?" end
    -- Auch das Ergebnis pruefen: tostring auf einem Geheimwert gibt eine
    -- geheime Zeichenkette zurueck, ohne zu werfen.
    if F and F.IsValueNonSecret and not F.IsValueNonSecret(t) then return "geheim" end
    return t
end



-------------------------------------------------
-- Verfuegbarkeit
-------------------------------------------------

-- Keine Client-Abfrage: Bis f1.51.0 stand hier "nur auf Forever". Der
-- Midnight-Client kennt CustomAuraContainerTemplate aber genauso
-- (gemessen: AddAuraGroup und SetUnit sind Funktionen), und er hat
-- dasselbe Problem -- im Kampf meldet C_Secrets.ShouldAurasBeSecret
-- auch dort "geheim", und Cells eigener Abgleich steht still. Also
-- wird nicht nach dem Client gefragt, sondern das Template probiert.
function A.Moeglich()
    if unterstuetzt ~= nil then return unterstuetzt end
    if InCombatLockdown() then return false end

    local ok, c = pcall(CreateFrame, "AuraContainer", nil, UIParent, "CustomAuraContainerTemplate")
    if not ok or not c then unterstuetzt = false return false end
    unterstuetzt = type(c.AddAuraGroup) == "function" and type(c.SetUnit) == "function"
    pcall(function() c:Hide() end)
    return unterstuetzt
end

-------------------------------------------------
-- Cells Einstellungen uebersetzen
-------------------------------------------------

--- Cells Zauberliste in eine Menge von IDs. Eintraege sind Zahlen oder
--- "id:rang" -- auf Forever hat jeder Rang eine eigene Kennung.
local function ZauberMenge(auras)
    if type(auras) ~= "table" then return nil end
    local map, n = {}, 0
    for _, e in ipairs(auras) do
        local id
        if type(e) == "number" then
            id = e
        elseif type(e) == "string" then
            id = tonumber(e:match("^(%d+)"))
        end
        if id then map[id] = true; n = n + 1 end
    end
    if n == 0 then return nil end
    -- Ersetzte Zauber: auf der Einheit liegt die Aura des Ersatzes, und
    -- der Container filtert nach Kennung. Ohne den Ersatz in der Liste
    -- bliebe die Anzeige im Kampf leer.
    if F.ErsetzungenErgaenzen then
        local _, dazu = F.ErsetzungenErgaenzen(map)
        n = n + (dazu or 0)
    end
    return map, n
end
A.ZauberMenge = ZauberMenge

--- Filterstring. "PLAYER" laesst Blizzard nur eigene Auren durch -- damit
--- laesst sich Cells castBy = "me" abbilden, ohne sourceUnit zu lesen (das
--- waere im Kampf ein Geheimwert). "RAID" bei Debuffs heisst: nur, was der
--- Spieler selbst entfernen kann.
local function FilterString(auraType, castBy, nurEntzauberbar)
    local f = (auraType == "debuff") and "HARMFUL" or "HELPFUL"
    if nurEntzauberbar then f = f .. "|RAID" end
    if castBy == "me" then f = f .. "|PLAYER" end
    return f
end
A.FilterString = FilterString

--- Cells Ausrichtung in Flussrichtung und Startecke.
--- Der Name einer Flussrichtung in AnchorUtil.FlowDirection. DandersFrames
--- benutzt "Right"/"Left"/"Up"/"Down"; trifft der Name nicht, liefert die
--- Tabelle nil und SetFlowLayoutGrowthDirection wird gar nicht erst gerufen
--- -- die Ausrichtung bliebe dann stumm auf der Vorgabe stehen. Deshalb hier
--- beide Schreibweisen probieren statt eine zu raten.
local function Richtung(name)
    local FD = AnchorUtil and AnchorUtil.FlowDirection
    if not (FD and name) then return nil end
    local v = FD[name]
    if v ~= nil then return v end
    v = FD[name .. "ward"]
    if v ~= nil then return v end
    return FD[name:upper()]
end

local function Fluss(orientation)
    if orientation == "right-to-left" then
        return "TOPRIGHT", "Left", "Down", true
    elseif orientation == "top-to-bottom" then
        return "TOPLEFT", "Down", "Right", false
    elseif orientation == "bottom-to-top" then
        return "BOTTOMLEFT", "Up", "Right", false
    end
    return "TOPLEFT", "Right", "Down", true   -- left-to-right
end

--- Waagerechter und senkrechter Anteil einer Rahmenecke, 0..1.
local function Ecke(punkt)
    punkt = punkt or "TOPLEFT"
    local x = punkt:find("LEFT") and 0 or (punkt:find("RIGHT") and 1 or 0.5)
    local y = punkt:find("BOTTOM") and 0 or (punkt:find("TOP") and 1 or 0.5)
    return x, y
end

--- Der Eintrag eines Indikators aus der aktuellen Layouttabelle.
local function LayoutEintrag(name)
    local t = Cell.vars and Cell.vars.currentLayoutTable
    if not (t and t["indicators"]) then return nil end
    for _, e in ipairs(t["indicators"]) do
        if e["indicatorName"] == name then return e end
    end
    return nil
end
A.LayoutEintrag = LayoutEintrag


--- Symbolgroesse aus einem Layout-Eintrag, als Breite UND Hoehe.
--- Die Debuff-Reihe traegt dort {{normal}, {gross}}, alle anderen
--- Indikatoren {breite, hoehe}.
---
--- WARUM ZWEI WERTE: die Cooldown-Reihen stehen in Defaults\Layout_Defaults.lua
--- auf {12, 20} und sind damit NICHT quadratisch. Cell reicht beide getrennt
--- durch (I.Cooldowns_SetSize in Built-in.lua); nur s[1] zu nehmen, machte
--- aus 12x20 ein 12x12.
local function Groesse(e, vorgabe)
    local v = vorgabe or 16
    local s = e and e["size"]
    if type(s) ~= "table" then return P.Scale(v), P.Scale(v) end
    local b, h = s[1], s[2]
    if type(b) == "table" then b, h = b[1], b[2] end
    b = tonumber(b) or v
    h = tonumber(h) or b
    -- Auf ganze Bildschirmpixel runden wie Cells eigene Symbole (P.Size).
    -- Sonst liegen Symbol und Rand zwischen Pixeln und wirken unscharf.
    return P.Scale(b), P.Scale(h)
end


--- Cells beide Abstandsschieber sind BILDSCHIRMACHSEN, nicht Flussachsen:
--- spacing[1] ist waagerecht, spacing[2] senkrecht. Nachgelesen in
--- Indicators\Base.lua: Icons_SetSpacing legt sie auf spacingX/spacingY,
--- und Icons_SetOrientation setzt bei waagerechter Ausrichtung spacingX
--- entlang der Zeile und spacingY zwischen die Zeilen -- bei senkrechter
--- genau umgekehrt.
--- Die Flusslayout-Tabelle will dagegen Flussachsen: elementSpacing entlang
--- der Zeile, lineSpacing zwischen den Zeilen. Dieses Feldpaar nutzen
--- DBM-Core\modules\AuraTracking.lua und MaxDps\Helper.lua, beide
--- nachweislich laufend. Die Felder elementSpacingX/Y sind dort nirgends in
--- Gebrauch; sie bleiben als Bildschirmachsen besetzt, damit sie unter
--- jeder der beiden Lesarten stimmen.
local function Abstand(e)
    local s = e and e["spacing"]
    local x = (type(s) == "table" and tonumber(s[1])) or 0
    local y = (type(s) == "table" and tonumber(s[2])) or x
    x, y = P.Scale(x), P.Scale(y)   -- auf Pixel, wie Groesse
    local _, _, _, waagerecht = Fluss(e and e["orientation"])
    if waagerecht then
        return { laengs = x, quer = y, x = x, y = y }
    end
    return { laengs = y, quer = x, x = x, y = y }
end

--- Kein Abstand, als Tabelle. Anmelden und Einrichten indizieren `abstand`,
--- eine nackte 0 wirft dort ("attempt to index a number value") -- genau
--- daran ist der Hervorhebungs-Container der Entzauber-Anzeige gestorben,
--- und zwar still, weil Cells eigene Hervorhebung weiterzeichnete.
local KEIN_ABSTAND = { laengs = 0, quer = 0, x = 0, y = 0 }

-------------------------------------------------
-- Knopf gestalten
-------------------------------------------------

--- Blizzards Vorgabeformat schreibt die Restzeit als "5 min" aus. Gewuenscht
--- ist nur die blanke Zahl: unter einer Minute Sekunden, darueber Minuten,
--- beides ohne Einheit. Eine Stundenstufe braucht es nicht -- laenger als
--- 60 Minuten laeuft kein Buff, eine Stunde steht also als "60" da.
--- Nachgebaut ueber C_StringUtil.CreateNumericRuleFormatter; dieselbe
--- Schnittstelle nutzt DandersFrames (Features\Auras.lua, Format "NUMBER").
-- Je Schwelle ein eigener Formatierer, denn die Schwelle steckt als
-- Leer-Stufe im Formatierer selbst.
local formatierer = {}
local function Formatierer(grenze)
    local schluessel = grenze or "immer"
    local vorhanden = formatierer[schluessel]
    if vorhanden ~= nil then return vorhanden or nil end
    formatierer[schluessel] = false
    if not (C_StringUtil and C_StringUtil.CreateNumericRuleFormatter
            and Enum and Enum.NumericRuleFormatRounding) then
        return nil
    end
    local ok, f = pcall(function()
        local auf = Enum.NumericRuleFormatRounding.Up
        local fmt = C_StringUtil.CreateNumericRuleFormatter()
        fmt:AddBreakpoint({ threshold = 0, step = 1, rounding = auf, min = 1,
                            format = "%d" })
        if grenze then
            -- "Text zur Dauer anzeigen: < N sek" -- oberhalb von N bleibt das
            -- Feld leer. Eine Stufe mit leerer Beschriftung genuegt dafuer;
            -- Minutenstufen braucht es dann gar nicht mehr.
            fmt:AddBreakpoint({ threshold = grenze + 0.001, step = 1,
                                format = "" })
            return fmt
        end
        -- Gemessen mit /fdiag format: components{div=60} schneidet immer ab,
        -- und zwar unabhaengig von rounding -- am Haltepunkt wie in der
        -- Komponente, alle sechs Varianten liefern 3599 -> 59. Aufrunden
        -- laesst sich ueber eine Division also nicht erreichen.
        --
        -- Deshalb ohne Division: eine Stufe je Minute mit fester Beschriftung.
        -- Die Schwelle liegt einen Wimpernschlag ueber der vollen Minute,
        -- damit Stufe k den Bereich (60*(k-1), 60*k] abdeckt -- genau das
        -- Aufrunden, das fehlt. 60 Minuten reichen, laenger laeuft kein Buff;
        -- alles darueber faellt automatisch in die oberste Stufe.
        for k = 2, 60 do
            fmt:AddBreakpoint({ threshold = 60 * (k - 1) + 0.001, step = 1,
                                min = 1, format = tostring(k) })
        end
        return fmt
    end)
    if ok and f then formatierer[schluessel] = f end
    return formatierer[schluessel] or nil
end

--- Die Optionstabelle fuer SetDurationText. Neuere Clients erwarten eine
--- Bindung aus C_DurationUtil, aeltere nehmen den Formatierer direkt.
local bindungen = {}
local function TextOptionen(grenze)
    local fmt = Formatierer(grenze)
    if not fmt then return nil end
    if C_AuraContainerUtil and type(C_AuraContainerUtil.ProcessCustomAuraButtonDurationTextOptions) == "function" then
        local schluessel = grenze or "immer"
        local b = bindungen[schluessel]
        if b == nil then
            b = false
            if C_DurationUtil and C_DurationUtil.CreateDurationTextBinding then
                local ok, neuB = pcall(C_DurationUtil.CreateDurationTextBinding)
                if ok and neuB then
                    pcall(neuB.SetFormatter, neuB, fmt)
                    pcall(neuB.SetEnabled, neuB, true)
                    b = neuB
                end
            end
            bindungen[schluessel] = b
        end
        if b then return { binding = b } end
        return nil
    end
    return { formatter = fmt }
end
A.TextOptionen = TextOptionen

--- Dem Knopf sagen, womit er seine Restzeit beschriften soll.
local function TextOptionenSetzen(knopf, fs, grenze)
    local opt = TextOptionen(grenze)
    if not (opt and pcall(knopf.SetDurationText, knopf, fs, opt)) then
        pcall(knopf.SetDurationText, knopf, fs)
    end
end

--- Cells Einstellung "Text zur Dauer anzeigen" ist kein Ja/Nein, sondern ein
--- Auswahlfeld. Daraus wird: zeigen ja/nein, und ab welcher Restzeit nichts
--- mehr dasteht.
---   false  -> gar nicht
---   true   -> immer
---   >= 1   -> nur unterhalb dieser Sekundenzahl ("< 15/10/5 sek")
---   < 1    -> Anteil der Gesamtdauer ("< 75/50/30/25 %"). Das kann der
---             Container nicht leisten: er beschriftet aus der Restzeit, die
---             Gesamtdauer der Aura ist im Kampf nicht lesbar. Deshalb wie
---             "immer" -- lieber zu viel anzeigen als zu wenig.
local function Dauergrenze(e)
    local v = e and e["showDuration"]
    if v == nil or v == false then return false, nil end
    if v == true then return true, nil end
    local n = tonumber(v)
    if n and n >= 1 then return true, n end
    return true, nil
end

--- Cell legt unter ["font"] zwei Eintraege ab: [1] Stapelzahl, [2] Dauer.
--- Welcher gefragt ist, sagt der Aufrufer; ohne Angabe die Dauer.
local function Schrift(e, welche)
    local f = e and e["font"]
    local i = welche or 2
    if type(f) == "table" and type(f[i]) == "table" then return f[i] end
    return nil
end

--- Die eingebauten Reihen mit Zauberliste. Sie sind gebaut wie die
--- Debuff-Reihe (Frame mit I.CreateAura_BarIcon-Kindern, siehe
--- I.CreateDefensiveCooldowns in Built-in.lua), werden aber aus HandleBuff
--- in UnitButton.lua gefuettert -- also HELPFUL statt HARMFUL.
--- Die ID-Mengen stehen fertig in Indicator_DefaultSpells.lua
--- (I.GetDefensiveIds/GetExternalIds), Raenge und Forever-eigene Fassungen
--- eingerechnet. "allCooldowns" ist die reine Vereinigung der beiden
--- (ebenfalls in HandleBuff) und hat keine eigene Liste.
---
--- NICHT dabei: crowdControls. Es ist zwar auch eine Reihe mit Zauberliste,
--- zeichnet aber I.CreateAura_BorderIcon mit nach Entzauberart gefaerbtem
--- Rand bzw. Wischer (BorderIcon_SetCooldown in Base.lua), und sein Treffer
--- wird in HandleDebuff aus der Debuff-Liste gestrichen -- was unseren
--- Debuff-Container gar nicht erreicht. Beides braucht eigene Arbeit und
--- eine Entscheidung; siehe Tools\Cell-Fahrplan.md.
local REIHEN = {
    defensiveCooldowns = { num = 2, ids = "GetDefensiveIds" },
    externalCooldowns  = { num = 2, ids = "GetExternalIds" },
    allCooldowns       = { num = 2, ids = "vereinigung" },
}
A.REIHEN = REIHEN

--- Die ID-Menge einer Reihe, IMMER als frische Kopie.
--- WARUM KOPIE: I.GetDefensiveIds() liefert Cells eigene Tabelle zurueck,
--- und die wird bei jeder Einstellungsaenderung gewipet
--- (Indicator_DefaultSpells.lua). Hineinschreiben wuerde den Filter des
--- anderen Indikators mit verseuchen; eine Referenz halten hiesse darauf zu
--- wetten, dass Blizzard die Tabelle nicht kopiert -- ungemessen.
--- `zwischen` ist ein Zwischenspeicher je Durchlauf: A.Aktualisieren geht
--- ueber alle Container, und bei 40 Rahmen waere das sonst 40-mal dieselbe
--- Menge neu gebaut. Darin steht die Menge oder `false` fuer "leer".
--- ACHTUNG: mit Zwischenspeicher bekommen alle Container EINES Durchlaufs
--- dieselbe Tabelle. Das ist unbedenklich, weil niemand sie veraendert und
--- sie je Durchlauf neu entsteht -- aber die Zusage lautet "frisch je
--- Durchlauf", nicht "frisch je Container".
--- Rueckgabe: die Menge, oder nil wenn sie leer waere.
local function ReihenIds(art, zwischen)
    local r = REIHEN[art]
    if not r then return nil end
    if zwischen then
        local gemerkt = zwischen[art]
        if gemerkt ~= nil then return gemerkt or nil end
    end
    local I = Cell.iFuncs
    local menge, n = {}, 0
    local function dazu(quelle)
        if type(quelle) ~= "table" then return end
        for id in pairs(quelle) do
            if not menge[id] then menge[id] = true; n = n + 1 end
        end
    end
    if I then
        if r.ids == "vereinigung" then
            if I.GetDefensiveIds then dazu(I.GetDefensiveIds()) end
            if I.GetExternalIds  then dazu(I.GetExternalIds())  end
        else
            local f = I[r.ids]
            if f then dazu(f()) end
        end
    end
    if n == 0 then menge = nil end
    if menge and F.ErsetzungenErgaenzen then F.ErsetzungenErgaenzen(menge) end
    if zwischen then zwischen[art] = menge or false end
    return menge
end
A.ReihenIds = ReihenIds

--- Zeigt Cell bei diesem Indikator die Stapelzahl?
--- Die eingebaute Debuff-Reihe und die Cooldown-Reihen haben dafuer keinen
--- Schalter: BarIcon_SetCooldown (Indicators\Base.lua) beschriftet
--- frame.stack bedingungslos. Sichtbar wird die Zahl dort erst ab 2, weil
--- _StackText (ebenda) bei 0 und 1 einen Leerstring liefert --
--- ob Blizzards SetApplicationCount eine "1" schreibt, ist ungemessen.
--- Custom-Symbolreihen haben "showStack". Die Entzauber-Anzeige kennt keine
--- Stapelzahl.
local function StapelZeigen(e, art)
    if art == "dispels" then return false end
    if art == "debuffs" then return true end
    if REIHEN[art] then return true end
    return (e and e["showStack"]) and true or false
end

--- Die Stapelzahl beschriftet der Knopf selbst, ueber
--- SetApplicationCount(fontString, optionen); abgeschaltet wird mit
--- ClearApplicationCount. So in DBM-Core\modules\AuraTracking.lua (626)
--- und MaxDps\Helper.lua (3317).
local function StapelSetzen(knopf, fs, an)
    if not (knopf and fs) then return end
    if an then
        fs:Show()
        if not pcall(knopf.SetApplicationCount, knopf, fs, {}) then
            pcall(knopf.SetApplicationCount, knopf, fs)
        end
    else
        pcall(knopf.ClearApplicationCount, knopf)
        pcall(function() fs:SetText("") fs:Hide() end)
    end
end

--- Schrift, Rahmenpunkt und Farbe aus dem Layout uebernehmen. Cells eigener
--- Helfer macht das pixelgenau und versteht die Schriftnamen aus dem Menue;
--- greift er nicht, bleibt ein einfacher Notnagel.
local function SchriftSetzen(fs, knopf, schrift)
    if not (fs and schrift) then return end
    local I = Cell.iFuncs
    if I and I.SetFont then
        if pcall(I.SetFont, fs, knopf, unpack(schrift)) then return end
    end
    local groesse = tonumber(schrift[2]) or 11
    pcall(function() fs:SetFont(GameFontNormalSmall:GetFont(), groesse, "OUTLINE") end)
end

--- Die Dauer-Schrift an- oder abschalten. Blizzard beschriftet die
--- FontString selbst und darf sie auch zeigen; deshalb sitzt sie in einem
--- eigenen Traegerrahmen, ueber den sie sich trotzdem jederzeit ausblenden
--- laesst. DandersFrames loest es genauso (dfDurHolder:SetShown).
local function TextZeigen(c, an)
    if not c then return end
    c._zeigeText = an and true or false
    if c._traeger then
        for _, t in ipairs(c._traeger) do
            pcall(function() t:SetShown(c._zeigeText) end)
        end
    end
end

local function KnopfBauen(knopf, breite, hoehe, c)
    if not knopf or knopf._cellFertig then return end
    knopf._cellFertig = true
    if c then
        c._knoepfe = c._knoepfe or {}
        c._knoepfe[#c._knoepfe + 1] = knopf
    end

    -- Ohne eigene Groesse bleibt der Knopf 0x0 und alles darin unsichtbar.
    local gb, gh = breite or 16, hoehe or breite or 16
    pcall(function() knopf:SetSize(gb, gh) end)
    -- Klicks bleiben aus: Cells Schwarzlisten-Kuerzel braucht die Zauber-ID
    -- des angeklickten Symbols (Debuffs_EnableBlacklistShortcut in
    -- Indicators\Built-in.lua), und die gibt der Knopf nicht her. Siehe
    -- Tools\Cell-UI-Treue.md.
    pcall(function() knopf:SetMouseClickEnabled(false) end)
    -- Der Tooltip dagegen kommt vom Knopf selbst, sobald er die Maus
    -- bemerkt -- genau so schaltet DBM ihn (DBM-Core/modules/AuraTracking.lua,
    -- ConfigureButton: SetMouseMotionEnabled(not HideTooltip)). Damit folgt
    -- Cells Haken "Tooltip anzeigen".
    pcall(function() knopf:SetMouseMotionEnabled(c and c._tooltip or false) end)

    -- Rand genau 1 Bildschirmpixel, nicht 1 UI-Einheit
    local px = P.Scale(1)
    local rand = knopf:CreateTexture(nil, "BACKGROUND")
    rand:SetPoint("TOPLEFT", -px, px)
    rand:SetPoint("BOTTOMRIGHT", px, -px)
    rand:SetColorTexture(0, 0, 0, 1)

    -- Zuschnitt wie Cells eigene Symbole (F.GetTexCoord): 12 % Rand weg und
    -- bei nicht quadratischen Symbolen das Seitenverhaeltnis ausgeglichen.
    local symbol = knopf:CreateTexture(nil, "ARTWORK")
    symbol:SetAllPoints(knopf)
    symbol:SetTexCoord(unpack(F.GetTexCoord(gb, gh)))
    knopf._cellSymbol = symbol
    pcall(knopf.SetIcon, knopf, symbol)

    local ok, cd = pcall(CreateFrame, "Cooldown", nil, knopf, "CooldownFrameTemplate")
    if ok and cd then
        cd:SetAllPoints(knopf)
        cd:SetHideCountdownNumbers(true)
        cd.noCooldownCount = true
        -- Der abgedunkelte Laufzeitkreis haengt an Cells Einstellung
        -- "Animation anzeigen": dort schaltet BarIcon_ShowAnimation genau
        -- diesen Cooldown-Rahmen an und aus (Indicators\Base.lua).
        pcall(function()
            cd:SetDrawSwipe(c and c._wischer or false)
            cd:SetDrawEdge(false)
            cd:SetDrawBling(false)
        end)
        if c then
            c._kuehlungen = c._kuehlungen or {}
            c._kuehlungen[#c._kuehlungen + 1] = cd
        end
        pcall(knopf.SetDurationCooldown, knopf, cd)
    end

    local traeger = CreateFrame("Frame", nil, knopf)
    traeger:SetAllPoints(knopf)
    pcall(function() traeger:SetFrameLevel(knopf:GetFrameLevel() + 1) end)
    if c then
        c._traeger = c._traeger or {}
        c._traeger[#c._traeger + 1] = traeger
        traeger:SetShown(c._zeigeText and true or false)
    end

    local text = traeger:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    text:SetPoint("BOTTOM", knopf, "BOTTOM", 0, -1)
    text:SetTextColor(1, 0.9, 0.3)
    if c then
        c._texte = c._texte or {}
        c._texte[#c._texte + 1] = { fs = text, knopf = knopf }
        SchriftSetzen(text, knopf, c._schrift)
    end
    TextOptionenSetzen(knopf, text, c and c._grenze)

    -- Stapelzahl. Eigener Traegerrahmen wie beim Dauertext, damit der
    -- Kuehlungsrahmen sie nicht verdeckt -- aber ohne dessen Schalter: sie
    -- haengt an einer eigenen Einstellung.
    local stapelTraeger = CreateFrame("Frame", nil, knopf)
    stapelTraeger:SetAllPoints(knopf)
    pcall(function() stapelTraeger:SetFrameLevel(knopf:GetFrameLevel() + 2) end)
    local stapel = stapelTraeger:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    stapel:SetPoint("TOPRIGHT", knopf, "TOPRIGHT", 2, 1)
    if c then
        c._stapel = c._stapel or {}
        c._stapel[#c._stapel + 1] = { fs = stapel, knopf = knopf }
        SchriftSetzen(stapel, knopf, c._stapelSchrift)
    end
    StapelSetzen(knopf, stapel, c and c._zeigeStapel)
end

-------------------------------------------------
-- Entzauberarten
-------------------------------------------------

--- Die Schluessel, die candidateFilters kennt. Sie decken sich mit Cells
--- fuenf Kaestchen im Entzauber-Indikator.
--- Abgelesen in DandersFrames\\Features\\Auras.lua (DISPEL_TYPES).
local ENTZAUBERARTEN = { "Magic", "Curse", "Disease", "Poison", "Bleed" }

--- "HARMFUL", und mit dem Raid-Filterwort nur das, was ich selbst entfernen
--- kann. Das Wort steht in AuraUtil.AuraFilters; "RAID" ist der Rueckfall.
local function DispelFilter(e)
    local f = e["filters"] or {}
    if not f["dispellableByMe"] then return "HARMFUL" end
    local AF = AuraUtil and AuraUtil.AuraFilters
    return "HARMFUL|" .. ((AF and AF.Raid) or "RAID")
end

--- Aus den fuenf Kaestchen wird includeDispelTypes. Sind alle an, braucht es
--- keinen Filter; ist keines an, soll gar nichts erscheinen.
--- Rueckgabe: Filtertabelle (oder nil), und ob ueberhaupt etwas gewaehlt ist.
--- Cells Schwarzlisten liegen als Feld von Zauber-IDs in CellDB. Beide --
--- debuffBlacklist und dispelBlacklist -- haben dieselbe Form, also ein
--- Helfer fuer beide. Rueckgabe: { [id] = true } oder nil, wenn leer.
---
--- Wofuer sie in Cell stehen (Modules\Indicators\Indicators.lua Z. 1821,
--- UnitButton.lua Z. 1267 und 1305-1309):
---   debuffBlacklist -- der Debuff wird gar nicht angezeigt.
---   dispelBlacklist -- "Highlight Filter (blacklist)": das SYMBOL erscheint,
---                      die HERVORHEBUNG nicht. Die Liste gehoert deshalb
---                      ausschliesslich an den Hervorhebungs-Container.
local function Schwarzliste(schluessel)
    local bl = CellDB and CellDB[schluessel]
    if type(bl) ~= "table" then return nil end
    local aus = {}
    for _, id in ipairs(bl) do
        local n = tonumber(id)
        if n then aus[n] = true end
    end
    return next(aus) and aus or nil
end

--- Filtertabelle fuer den Hervorhebungs-Container: die Entzauberarten wie
--- beim Symbol-Container, zusaetzlich aber Cells Hervorhebungs-Schwarzliste.
local function LeisteFilter(cf)
    local excl = Schwarzliste("dispelBlacklist")
    if not excl then return cf or {} end
    local t = {}
    if cf then for k, v in pairs(cf) do t[k] = v end end
    t.excludeSpellIDs = excl
    return t
end

local function DispelArten(e)
    local f = e["filters"] or {}
    local arten, alle, etwas = {}, true, false
    for _, n in ipairs(ENTZAUBERARTEN) do
        if f[n] then arten[n] = true; etwas = true else alle = false end
    end
    if not etwas then return nil, false end
    if alle then return nil, true end
    return { includeDispelTypes = arten }, true
end

--- Die Aufzaehlung der Entzauberarten. Sie heisst auf verschiedenen
--- Ausbaustufen verschieden, deshalb wie DandersFrames (Frames\\Border.lua,
--- FindDispelTypeEnum) suchen statt raten: eine Tabelle in Enum, die Magic,
--- Curse, Disease und Poison als Zahlen fuehrt und keine Rollen (Tank/Healer)
--- -- ein Name mit "dispel" darin gewinnt.
local entzauberEnum
local function EntzauberEnum()
    if entzauberEnum ~= nil then return entzauberEnum or nil end
    local gefunden
    if type(Enum) == "table" then
        for name, t in pairs(Enum) do
            if type(t) == "table" and type(t.Magic) == "number"
                and type(t.Curse) == "number" and type(t.Disease) == "number"
                and type(t.Poison) == "number"
                and t.Tank == nil and t.Healer == nil then
                if tostring(name):lower():find("dispel") then gefunden = t break end
                if not gefunden then gefunden = t end
            end
        end
    end
    -- Rueckfall auf die Werte aus der Spieldatenbank (SpellDispelType)
    entzauberEnum = gefunden or
        { None = 0, Magic = 1, Curse = 2, Disease = 3, Poison = 4, Enrage = 9, Bleed = 11 }
    return entzauberEnum
end

--- Eine Farbe je Entzauberart -- aus Cells eigener Einstellung, damit die
--- Rhomben so aussehen wie in Cells eigener Anzeige.
local function EntzauberFarbe(name)
    local I = Cell.iFuncs
    if I and I.GetDebuffTypeColor then
        local r, g, b = I.GetDebuffTypeColor(name)
        if r then return r, g, b end
    end
    return 0.8, 0, 0
end

--- Fuer den Stil "eigenes Bild behalten" braucht Blizzard beides: eine
--- Farbtabelle nach Namen UND eine Farbkurve ueber die Zahlenwerte der
--- Aufzaehlung. Ohne die bleibt der Rhombus ungefaerbt.
--- Beides abgelesen in DandersFrames\\Frames\\Border.lua
--- (GetDispelColorMap / GetDispelColorCurve).
local farbKarte, farbKurve
local function FarbKarte()
    if farbKarte ~= nil then return farbKarte or nil end
    farbKarte = false
    if not CreateColor then return nil end
    local karte = {}
    for _, n in ipairs({ "Magic", "Curse", "Disease", "Poison", "Bleed", "Enrage" }) do
        karte[n] = CreateColor(EntzauberFarbe(n))
    end
    local r, g, b = EntzauberFarbe("none")
    karte.None = CreateColor(r, g, b)
    karte[""] = karte.None
    farbKarte = karte
    return farbKarte
end

local function FarbKurve()
    if farbKurve ~= nil then return farbKurve or nil end
    farbKurve = false
    if not (C_CurveUtil and C_CurveUtil.CreateColorCurve and CreateColor) then return nil end
    local E = EntzauberEnum()
    local punkte = {}
    for _, n in ipairs({ "None", "Magic", "Curse", "Disease", "Poison", "Bleed", "Enrage" }) do
        local x = E[n]
        if type(x) == "number" then
            local r, g, b = EntzauberFarbe(n == "None" and "none" or n)
            punkte[#punkte + 1] = { x, CreateColor(r, g, b, 1) }
        end
    end
    if #punkte == 0 then return nil end
    table.sort(punkte, function(a, b) return a[1] < b[1] end)
    local ok, kurve = pcall(C_CurveUtil.CreateColorCurve)
    if not ok or not kurve then return nil end
    if kurve.SetType and Enum and Enum.LuaCurveType then
        pcall(kurve.SetType, kurve, Enum.LuaCurveType.Linear)
    end
    for _, pkt in ipairs(punkte) do
        if not pcall(kurve.AddPoint, kurve, pkt[1], pkt[2]) then return nil end
    end
    farbKurve = kurve
    return farbKurve
end

--- Cells eigene Entzauber-Symbole ueber den Stil CustomAsset.
---
--- Die Karte muss so aussehen wie in BetterBlizzFrames
--- (forever\\modules\\auras.lua, UniformDispelMap und ApplyDispelRegistrations):
---   * geschluesselt nach den NAMEN der Entzauberarten
---     "None" "Magic" "Curse" "Disease" "Poison" "Bleed" "Enrage"
---   * jeder Wert eine TABELLE { asset = <Atlasname oder Texturpfad> },
---     keine nackte Zeichenkette.
--- Nach den Zahlenwerten der Aufzaehlung geschluesselt oder mit nackten
--- Pfaden wird die Karte angenommen, zeichnet aber nichts. Dieselbe
--- Schluesselung wie FarbKarte() darueber.
local CELL_DEBUFF_PFAD = "Interface\\AddOns\\Cell\\Media\\Debuffs\\"
local symbolKarte
local function SymbolKarte()
    if symbolKarte ~= nil then return symbolKarte or nil end
    symbolKarte = false
    local karte = {}
    -- Cell liefert eigene Dateien fuer Magic, Curse, Disease, Poison, Bleed.
    for _, n in ipairs({ "Magic", "Curse", "Disease", "Poison", "Bleed" }) do
        karte[n] = { asset = CELL_DEBUFF_PFAD .. n }
    end
    -- Wut hat bei Cell keine eigene Datei -- Blutung kommt dem am naechsten.
    karte.Enrage = { asset = CELL_DEBUFF_PFAD .. "Bleed" }
    -- Ohne Entzauberart der neutrale Rhombus.
    karte.None = { asset = CELL_DEBUFF_PFAD .. "Rhombus" }
    symbolKarte = karte
    return symbolKarte
end

--- Cells "Icon Stil" auf Blizzards Stil-Aufzaehlung abbilden.
---   rhombus  -> PreserveAsset: unser eigenes Bild bleibt, Blizzard faerbt
---               nur nach Entzauberart ein. Das entspricht Cell genau.
---   blizzard -> CustomAsset mit Cells eigenen Dateien je Entzauberart;
---               faellt der Stil aus, Icon bzw. Border von Blizzard.
---   none     -> gar kein Container.
--- Rueckgabe: Stil, festes Bild, ob Blizzard einfaerben soll, Zusatzfelder.
local function DispelStil(iconStyle)
    local E = Enum and Enum.CustomAuraButtonDispelTypeTextureStyle
    if not E then return nil end

    if iconStyle == "rhombus" and E.PreserveAsset ~= nil then
        -- eigenes Bild behalten, Blizzard faerbt nach Entzauberart ein
        return E.PreserveAsset,
               "Interface\\AddOns\\Cell\\Media\\Debuffs\\Rhombus", true
    end

    -- "blizzard" heisst bei Cell NICHT Blizzards Kunst, sondern Cells
    -- eigene Dateien je Entzauberart (Dispels_SetDispel_Blizzard in
    -- Indicators\\Built-in.lua setzt Media\\Debuffs\\<Art>). Der Stil
    -- CustomAsset mit einer nach Namen geschluesselten Bildkarte bildet genau
    -- das ab.
    -- Umschaltbar nur zur Laufzeit ueber /fdiag -- BEWUSST nicht in den
    -- gespeicherten Daten: ein gespeicherter Schalter auf einen stummen Weg
    -- wuerde die Anzeige ueber jedes Neuladen hinweg abwuergen; so setzt ein
    -- Neuladen ihn garantiert zurueck.
    local karte = (A.symbolModus ~= "blizzard") and E.CustomAsset ~= nil
                  and SymbolKarte() or nil
    if karte then
        return E.CustomAsset, nil, false, { customDispelAssetMap = karte }
    end

    -- Faellt CustomAsset aus, bleibt Blizzards eigenes Zeichen. Das ist
    -- gemessen sichtbar und damit der brauchbare Rueckfall.
    if E.Icon ~= nil then return E.Icon end
    return E.Border
end

--- Nur fuer die Diagnose: was wuerde fuer die Entzauber-Anzeige gesetzt?
--- Steht bewusst hier unten -- weiter oben waeren DispelFilter und Co. noch
--- keine Locals, und der Rumpf wuerde ins Leere greifen.
function A.DispelWerte(e)
    e = e or LayoutEintrag("dispels") or {}
    local cf, etwas = DispelArten(e)
    return {
        filter = DispelFilter(e),
        arten = cf and cf.includeDispelTypes or nil,
        etwas = etwas,
        stil = DispelStil(e["iconStyle"]),
        farbkarte = FarbKarte() ~= nil,
        farbkurve = FarbKurve() ~= nil,
        enumName = (function()
            local E = EntzauberEnum()
            local t = {}
            for _, n in ipairs({"None","Magic","Curse","Disease","Poison","Bleed","Enrage"}) do
                if E[n] ~= nil then t[#t+1] = n .. "=" .. tostring(E[n]) end
            end
            return table.concat(t, " ")
        end)(),
        iconStyle = e["iconStyle"],
        enabled = e["enabled"],
        grund = A.dispelGrund,
        -- Cells "Highlight Filter (blacklist)": gilt NUR fuer die
        -- Hervorhebung, nicht fuer die Symbole.
        leisteAus = (function()
            local x = Schwarzliste("dispelBlacklist")
            if not x then return 0 end
            local n = 0
            for _ in pairs(x) do n = n + 1 end
            return n
        end)(),
        hervorhebung = e["highlightType"],
    }
end

--- Die Hervorhebung ueber die Gesundheitsleiste legen. Geometrie und
--- Zeichenebene nachgebaut aus Cells Dispels_UpdateHighlight
--- (Indicators\\Built-in.lua), damit sie aussieht wie gewohnt.
--- Der Verlauf steckt im Alphakanal der Textur, nicht im Aufruf.
--- Cell macht ihn mit SetGradient(..., Farbe@1, Farbe@0) -- das setzt aber die
--- Farbe selbst, und im Kampf faerbt Blizzard ein, flach. Beides schliesst
--- sich aus. Media\\gradient.tga traegt dieselbe Kurve im Alphakanal: unten
--- voll, oben durchsichtig. Eine flache Einfaerbung darueber ergibt das
--- gleiche Bild wie Cells SetGradient.
local VERLAUF      = "Interface\\AddOns\\Cell\\Media\\gradient.tga"
--- Fuer "gradient-half" liegt die Kurve in der unteren Haelfte der Datei und
--- die obere ist ganz durchsichtig. So deckt die Textur immer die ganze
--- Leiste ab und es muss nichts gerechnet werden -- Groessen kommen auf 12.0
--- als Geheimwerte zurueck, mit denen sich nicht rechnen laesst.
local VERLAUF_HALB = "Interface\\AddOns\\Cell\\Media\\gradient_half.tga"

local function HervorhebungLegen(tex, leiste, art)
    if not (tex and leiste) then return end
    pcall(function()
        tex:ClearAllPoints()
        tex:SetAlpha(1)
        if art == "current" or art == "current+" then
            -- laeuft mit dem Fuellstand mit, volle Deckung wie in Cell.
            -- Cell setzt hier -7, um UNTER der Leistenfuellung zu liegen; das
            -- geht nur innerhalb desselben Rahmens. Unsere Textur sitzt in
            -- einem eigenen Traeger darueber, also zaehlt dort die
            -- Rahmenebene -- Unterebene 2 wie bei den anderen.
            tex:SetAllPoints(leiste:GetStatusBarTexture())
            tex:SetTexture(Cell.vars and Cell.vars.texture)
            tex:SetDrawLayer("ARTWORK", 2)
        elseif art == "entire" then
            -- ganze Leiste, halbdurchsichtig. SetAlpha wirkt neben der
            -- Einfaerbung und wird von ihr nicht ueberschrieben.
            tex:SetAllPoints(leiste)
            tex:SetTexture(Cell.vars and Cell.vars.whiteTexture)
            tex:SetAlpha(0.5)
            tex:SetDrawLayer("ARTWORK", 2)
        elseif art == "gradient-half" then
            -- Genau Cells Geometrie (Indicators\Built-in.lua Z. 697-701):
            -- die Textur deckt nur die UNTERE Haelfte der Leiste ab. Das ist
            -- reines Verankern, keine Rechnung -- geht also auch mit den
            -- geheimen Groessen auf 12.0. Darueber die volle Rampe, nicht die
            -- halbe Datei: die Haelfte macht hier die Geometrie.
            tex:SetPoint("BOTTOMLEFT", leiste)
            tex:SetPoint("TOPRIGHT", leiste, "RIGHT")
            tex:SetTexture(VERLAUF)
            tex:SetDrawLayer("ARTWORK", 2)
        else -- gradient
            tex:SetAllPoints(leiste)
            tex:SetTexture(VERLAUF)
            tex:SetDrawLayer("ARTWORK", 2)
        end
        -- Cell unterscheidet current und current+ AUSSCHLIESSLICH ueber den
        -- Zeichenmodus (Built-in.lua Z. 721: SetBlendMode("ADD")). Das hat
        -- bei uns gefehlt -- current+ sah aus wie current.
        tex:SetBlendMode(art == "current+" and "ADD" or "BLEND")
    end)
end

--- Knopf fuer die Hervorhebung. Er ist selbst unsichtbar und traegt nur die
--- Textur ueber der Gesundheitsleiste. Er sitzt in einem eigenen Container
--- mit genau EINEM Platz -- so wie DandersFrames je Entzauber-Aufgabe eine
--- eigene Aurengruppe anlegt (Features\\Dispel.lua, dispelFilterRecords mit
--- onInit je Knopf). Damit haelt dieser Knopf immer den ersten passenden
--- Debuff, und Blizzard gibt ihn frei, sobald keiner mehr da ist.
local function LeisteKnopfBauen(knopf, _, _, c)
    if not knopf or knopf._cellFertig then return end
    knopf._cellFertig = true
    pcall(function() knopf:SetSize(1, 1) end)
    pcall(function() knopf:SetMouseClickEnabled(false) end)
    pcall(function() knopf:SetMouseMotionEnabled(false) end)
    if not (c and c._leiste) then return end

    local traeger = CreateFrame("Frame", nil, knopf)
    traeger:SetAllPoints(c._leiste)
    traeger:SetAlpha(0)

    -- Zeichenreihenfolge festnageln statt hoffen: der Traeger kommt deutlich
    -- ueber die Gesundheitsleiste, unabhaengig davon, wo der Aurenknopf
    -- einsortiert ist. Wie DandersFrames (holder:SetFrameLevel(hbLvl + 15)).
    pcall(function()
        local lvl = c._leiste:GetFrameLevel()
        if type(lvl) == "number" then traeger:SetFrameLevel(lvl + 15) end
        traeger:SetFrameStrata(c._leiste:GetFrameStrata())
    end)

    local h = traeger:CreateTexture(nil, "ARTWORK", nil, 2)
    HervorhebungLegen(h, c._leiste, c._highlightArt)

    local E = Enum and Enum.CustomAuraButtonDispelTypeTextureStyle
    local opts = {
        style = (E and E.PreserveAsset) or nil,
        showWhenHarmful = true,
        showWhenHelpful = false,
        showIcon = false,
        customDispelColorMap = FarbKarte(),
        customDispelColorCurve = FarbKurve(),
    }
    local ok, err = pcall(knopf.AddDispelTypeTexture, knopf, h, opts)
    if ok then
        traeger:SetAlpha(1)
        c._texturen = c._texturen or {}
        c._texturen[#c._texturen + 1] = h
        c._highlightGebunden = "eigener Knopf"
    else
        traeger:Hide()
        c._highlightGebunden = false
        c._highlightFehler = tostring(err)
    end
end

--- Knopf fuer die Entzauber-Anzeige: kein Aurensymbol, sondern das Zeichen
--- der Entzauberart. Blizzard setzt Bild und Farbe selbst, wir stellen nur
--- die Textur.
local function DispelKnopfBauen(knopf, breite, hoehe, c)
    if not knopf or knopf._cellFertig then return end
    knopf._cellFertig = true
    if c then
        c._knoepfe = c._knoepfe or {}
        c._knoepfe[#c._knoepfe + 1] = knopf
    end

    local gr = breite or 12
    pcall(function() knopf:SetSize(gr, hoehe or gr) end)
    pcall(function() knopf:SetMouseClickEnabled(false) end)
    pcall(function() knopf:SetMouseMotionEnabled(false) end)

    -- Im Probelauf erschien das Entzauberzeichen nur an Knoepfen, an denen
    -- auch SetIcon gerufen wurde. Der Knopf bekommt deshalb ein Aurensymbol
    -- -- durchsichtig, denn Cell zeigt hier die Entzauberart und nicht die
    -- Aura. Kostet nichts und macht den Knopf vollstaendig.
    local leer = knopf:CreateTexture(nil, "BACKGROUND")
    leer:SetAllPoints(knopf)
    leer:SetAlpha(0)
    local okIcon = pcall(knopf.SetIcon, knopf, leer)

    -- Zeichen auf OVERLAY in einem eigenen Traeger, der bei Alpha 0 startet
    -- und erst nach angenommener Bindung auf 1 geht. Genau der Aufbau, den
    -- DandersFrames fuer sein "badge" nutzt (Features\Dispel.lua).
    local traeger = CreateFrame("Frame", nil, knopf)
    traeger:SetAllPoints(knopf)
    traeger:SetAlpha(0)
    local tex = traeger:CreateTexture(nil, "OVERLAY")
    tex:SetAllPoints(knopf)
    if c and c._dispelBild then pcall(function() tex:SetTexture(c._dispelBild) end) end

    -- showIcon absichtlich NICHT setzen: DandersFrames laesst das Feld bei
    -- seinem Zeichen weg, und was es bei Stil "Icon" bewirkt, ist ungeklaert.
    local opts = {
        style = c and c._dispelStil,
        showWhenHarmful = true,
        showWhenHelpful = false,
    }
    -- Nur beim Stil "eigenes Bild behalten" -- dort faerbt Blizzard unsere
    -- Textur ein und braucht dafuer Farbtabelle und Farbkurve.
    if c and c._dispelFaerben then
        opts.customDispelColorMap = FarbKarte()
        opts.customDispelColorCurve = FarbKurve()
        opts.showIcon = false
    end
    -- Bildkarte fuer den Stil CustomAsset
    if c and c._dispelZusatz then
        for k, v in pairs(c._dispelZusatz) do opts[k] = v end
    end

    local gesetzt, fehler = false
    if type(knopf.AddDispelTypeTexture) == "function" then
        pcall(function()
            if knopf.ClearDispelTypeTextures then knopf:ClearDispelTypeTextures() end
        end)
        gesetzt, fehler = pcall(knopf.AddDispelTypeTexture, knopf, tex, opts)
    elseif type(knopf.SetAuraBorder) == "function" then
        gesetzt, fehler = pcall(knopf.SetAuraBorder, knopf, tex, opts)
    else
        fehler = "weder AddDispelTypeTexture noch SetAuraBorder"
    end
    if c then
        c._dispelFehler = fehler
        c._dispelIcon = okIcon
    end
    if gesetzt then traeger:SetAlpha(1) else traeger:Hide() end

    -- Sicherheitsnetz: gibt es die Methode auf diesem Client doch nicht,
    -- blieben sonst leere Knoepfe ueber Cells stummgeschalteter Anzeige
    -- stehen. Dann lieber den Container zurueckziehen und Cell wieder
    -- zeichnen lassen -- ausserhalb des Kampfes ist das immer noch richtig.
    if gesetzt then
        if c then c._dispelOk = true end
    else
        if c then
            c._dispelOk = false
            pcall(function() c:Hide() end)
            A.Entstummen(c._cellAnker)
        end
    end
end

-------------------------------------------------
-- Container anlegen
-------------------------------------------------

--- Richtet den Container ein: Verankerung und Flusslayout. Kein SetSize --
--- der Container zieht sich selbst auf den Inhalt.
local function Einrichten(c, button, e, symB, symH, abstand, anzahl)
    local pos = e["position"]
    local anker = button
    if pos and pos[2] == "healthBar" and button.widgets and button.widgets.healthBar then
        anker = button.widgets.healthBar
    end

    local flowEcke, hName, vName, waagerecht = Fluss(e["orientation"])

    local proReihe = tonumber(e["numPerLine"]) or anzahl or 1
    if proReihe < 1 then proReihe = 1 end
    local reihen = math.ceil((anzahl or 1) / proReihe)
    if reihen < 1 then reihen = 1 end

    -- Laengs = entlang der Zeile, quer = ueber die Zeilen hinweg. Welches
    -- Symbolmass dabei welche Richtung fuellt, haengt an der Ausrichtung --
    -- bei nicht quadratischen Symbolen ist das ein Unterschied.
    c._abstandLaengs, c._abstandQuer = abstand.laengs, abstand.quer
    local sLaengs = waagerecht and symB or symH
    local sQuer   = waagerecht and symH or symB
    local laengs = proReihe * sLaengs + math.max(0, proReihe - 1) * abstand.laengs
    local quer   = reihen   * sQuer   + math.max(0, reihen   - 1) * abstand.quer
    local breite = waagerecht and laengs or quer
    local hoehe  = waagerecht and quer   or laengs

    -- Cell verankert seinen Indikatorrahmen mit pos[1] und legt die Symbole
    -- darin aus. Unser Container hat keine feste Groesse -- sie ergibt sich
    -- aus dem Inhalt und kommt als Geheimwert zurueck -- also laesst sich
    -- pos[1] nicht einfach uebernehmen: gewachsen wird ab der Flussecke.
    -- Deshalb wird die Flussecke verankert und um den Abstand beider Ecken
    -- im gedachten Rechteck versetzt. Damit liegt die erste Aura genau dort,
    -- wo Cell sie auch hinlegen wuerde, egal wie Position und Ausrichtung
    -- zueinander stehen.
    local zx, zy = Ecke(pos and pos[1])
    local fx, fy = Ecke(flowEcke)
    local dx = (fx - zx) * breite
    local dy = (fy - zy) * hoehe

    pcall(function()
        c:ClearAllPoints()
        -- Versatz auf Pixel gerundet (wie Cells P.Point); dx/dy koennen bei
        -- mittiger Verankerung halbe Symbolbreiten sein
        c:SetPoint(flowEcke, anker, (pos and pos[3]) or "TOPLEFT",
                   P.Scale((pos and pos[4]) or 0) + P.Scale(dx),
                   P.Scale((pos and pos[5]) or 0) + P.Scale(dy))
    end)

    if c.SetFlowLayoutAnchorPoint then
        pcall(c.SetFlowLayoutAnchorPoint, c, flowEcke)
    end
    if c.SetFlowLayoutGrowthDirection then
        local h, v = Richtung(hName), Richtung(vName)
        if h ~= nil and v ~= nil then
            pcall(c.SetFlowLayoutGrowthDirection, c, h, v)
        end
    end
    if c.SetFlowLayoutMaximumLineSize then
        pcall(c.SetFlowLayoutMaximumLineSize, c, laengs)
    end
end

local function Anmelden(c, filter, map, cf, symB, symH, abstand, anzahl, bauer)
    bauer = bauer or KnopfBauen
    local opts = {
        maxFrameCount = anzahl,
        initializeFrame = function(knopf) bauer(knopf, symB, symH, c) end,
        layout = {
            elementWidth    = symB,
            elementHeight   = symH,
            elementSpacing  = abstand.laengs,
            lineSpacing     = abstand.quer,
            elementSpacingX = abstand.x,
            elementSpacingY = abstand.y,
            groupSpacing    = 0,
            gapX            = 0,
        },
    }
    if map then
        opts.candidateFilters = { includeSpellIDs = map }
    elseif cf then
        opts.candidateFilters = cf
    end
    -- Fuer die Diagnose merken, WAS der Container bekommen hat. Ohne das
    -- laesst sich nicht unterscheiden, ob eine Kennung fehlt oder ob der
    -- Container sie nur nicht findet.
    c._cellIds = map
    c._cellFilter = filter
    return pcall(c.AddAuraGroup, c, GRUPPE, filter, opts)
end

--- Der Vorschaurahmen im Optionsfenster bekommt keinen Container: dort soll
--- Cells eigene Darstellung sichtbar bleiben, damit man seine Einstellungen
--- noch sieht.
local function IstVorschau(button)
    if not button then return true end
    local n
    pcall(function() n = button:GetName() end)
    if type(n) == "string" and (n:find("Preview") or n:find("preview")) then
        return true
    end
    -- NICHT ueber button.states pruefen: I.CreateDebuffs laeuft waehrend des
    -- Rahmenbaus, da ist states noch nicht gesetzt -- die Debuff-Container
    -- wuerden dann nie angelegt, waehrend die spaeter erzeugten
    -- Custom-Indikatoren durchkaemen.
    return false
end

--- Cells eigene Anzeige stummschalten, sobald ein Container sie ersetzt --
--- sonst zeichnen beide und man sieht alles doppelt.
local function StummEin(w)
    if not w or w._cellStumm then return end
    w._cellStumm = true
    w._cellShow = w.Show
    w.Show = function() end
    pcall(function() w:Hide() end)
end

local function StummAus(w)
    if w and w._cellStumm then
        w.Show = w._cellShow
        w._cellStumm = nil
        w._cellShow = nil
    end
end

--- Cells eigene Anzeige stilllegen, solange unser Container sie ersetzt.
--- Betrifft NUR den Indikatorrahmen, nicht die Hervorhebung -- die hat einen
--- eigenen Schalter, siehe HervorhebungStummschalten.
local function Stummschalten(widget)
    StummEin(widget)
end

--- Cells Entzauber-Hervorhebung stilllegen -- und zwar GEKOPPELT an ihren
--- Ersatz, nicht an den Symbol-Container.
---
--- Die Hervorhebung haengt nicht am Indikatorrahmen, sondern an
--- parent.widgets.midLevelFrame (I.CreateDispels in Indicators/Built-in.lua).
--- Das Stummschalten des Ankers erreicht sie also nicht, und
--- Dispels_SetDispels ruft beim naechsten Aurenereignis
--- self.highlight:Show() wieder auf -- ohne Eingriff zeichnen Cells
--- Hervorhebung und unser Hervorhebungs-Container PARALLEL.
---
--- An den Ersatz gekoppelt, weil der Hervorhebungs-Container ausfallen kann,
--- waehrend der Symbol-Container steht -- CreateFrame scheitert,
--- AddAuraGroup wirft, oder der Nutzer stellt von "none" auf einen Stil um,
--- nachdem die Container schon stehen. Hinge das Stummschalten am
--- Symbol-Container, waere Cells Hervorhebung bis zum Neuladen tot, OHNE
--- dass etwas an ihrer Stelle zeichnet. Deshalb: stumm nur, wenn der Ersatz
--- nachweislich steht.
local function HervorhebungStummschalten(ankerWidget, ersatzSteht)
    if not ankerWidget then return end
    if ersatzSteht then
        StummEin(ankerWidget.highlight)
    else
        StummAus(ankerWidget.highlight)
    end
end

function A.Entstummen(widget)
    if not widget then return end
    StummAus(widget)
    StummAus(widget.highlight)
end

A._behaelter = behaelter

local function Merken(button, ankerWidget, c, art)
    c._cellArt = art
    c._cellButton = button
    c._cellAnker = ankerWidget
    Stummschalten(ankerWidget)
    behaelter[ankerWidget] = c
    proButton[button] = proButton[button] or {}
    proButton[button][#proButton[button] + 1] = c
end

--- Fuer einen Custom-Indikator mit Zauberliste (Symbolreihen).
function A.Anlegen(button, indicator, indicatorTable)
    if not aktiv or not A.Moeglich() then return nil end
    if not (button and indicator and indicatorTable) then return nil end
    if IstVorschau(button) then return nil end
    if behaelter[indicator] then return behaelter[indicator] end
    if InCombatLockdown() then return nil end

    local map = ZauberMenge(indicatorTable["auras"])
    if not map then return nil end

    local ok, c = pcall(CreateFrame, "AuraContainer", nil, indicator:GetParent(),
        "CustomAuraContainerTemplate")
    if not ok or not c then return nil end

    local breite, hoehe = Groesse(indicatorTable)
    local abstand = Abstand(indicatorTable)
    local anzahl = indicatorTable["num"] or 5

    Einrichten(c, button, indicatorTable, breite, hoehe, abstand, anzahl)
    c._zeigeText, c._grenze = Dauergrenze(indicatorTable)
    c._schrift = Schrift(indicatorTable)
    c._stapelSchrift = Schrift(indicatorTable, 1)
    c._zeigeStapel = StapelZeigen(indicatorTable, indicatorTable["indicatorName"])
    c._tooltip = indicatorTable["showTooltip"] and true or false
    c._wischer = indicatorTable["showAnimation"] and true or false
    if not Anmelden(c, FilterString(indicatorTable["auraType"], indicatorTable["castBy"]),
                    map, nil, breite, hoehe, abstand, anzahl) then
        pcall(function() c:Hide() end)
        return nil
    end

    -- Cells eigener Indikator bleibt bestehen, zeigt aber nichts mehr doppelt:
    -- der Container liegt darueber und wird von Blizzard gefuellt.
    pcall(function() c:SetFrameLevel(indicator:GetFrameLevel() + 1) end)
    Merken(button, indicator, c, indicatorTable["indicatorName"] or "icons")
    return c
end

--- Fuer Cells eingebaute Debuff-Reihe. Sie hat keine Zauberliste, gefiltert
--- wird ueber den Filterstring; die schwarze Liste wandert als
--- excludeSpellIDs mit.
function A.AnlegenDebuffs(button, debuffs, t)
    if not aktiv or not A.Moeglich() then return nil end
    if not (button and debuffs) then return nil end
    if IstVorschau(button) then return nil end
    if behaelter[debuffs] then return behaelter[debuffs] end
    if InCombatLockdown() then return nil end

    local e = t or LayoutEintrag("debuffs") or {}
    local breite, hoehe = Groesse(e)
    local abstand = Abstand(e)
    local anzahl = e["num"] or 3

    local cf
    local excl = Schwarzliste("debuffBlacklist")
    if excl then cf = { excludeSpellIDs = excl } end

    local ok, c = pcall(CreateFrame, "AuraContainer", nil, debuffs:GetParent(),
        "CustomAuraContainerTemplate")
    if not ok or not c then return nil end

    Einrichten(c, button, e, breite, hoehe, abstand, anzahl)
    c._zeigeText, c._grenze = Dauergrenze(e)
    c._schrift = Schrift(e)
    c._stapelSchrift = Schrift(e, 1)
    c._zeigeStapel = StapelZeigen(e, "debuffs")
    c._tooltip = e["showTooltip"] and true or false
    c._wischer = e["showAnimation"] and true or false
    if not Anmelden(c, FilterString("debuff", nil, e["dispellableByMe"]),
                    nil, cf, breite, hoehe, abstand, anzahl) then
        pcall(function() c:Hide() end)
        return nil
    end

    pcall(function() c:SetFrameLevel(debuffs:GetFrameLevel() + 1) end)
    Merken(button, debuffs, c, "debuffs")
    return c
end

--- Fuer die eingebauten Reihen mit Zauberliste: defensive, externe und alle
--- Cooldowns. Gebaut wie A.AnlegenDebuffs -- derselbe Knopf, dieselbe
--- Beschriftung -- nur mit includeSpellIDs statt Schwarzliste und mit
--- HELPFUL statt HARMFUL.
function A.AnlegenReihe(button, indicator, t, art)
    if not aktiv or not A.Moeglich() then return nil end
    if not (button and indicator and art and REIHEN[art]) then return nil end
    if IstVorschau(button) then return nil end
    if behaelter[indicator] then return behaelter[indicator] end
    if InCombatLockdown() then return nil end

    local e = t or LayoutEintrag(art) or {}
    if e["enabled"] == false then return nil end

    -- Ohne Zauber waere die Einschlussliste leer, und das heisst "gar nichts
    -- zulassen" -- der Container stuende sichtbar und stumm ueber Cells
    -- stummgeschalteter Reihe. Genau dieser Fehler hat die Entzauber-Anzeige
    -- schon einmal gekostet. Dann lieber keinen anlegen; Durchkehren holt ihn
    -- nach, sobald Cell seine ID-Mengen gefuellt hat.
    local ids = ReihenIds(art)
    if not ids then return nil end

    local breite, hoehe = Groesse(e)
    local abstand = Abstand(e)
    local anzahl = e["num"] or REIHEN[art].num

    local ok, c = pcall(CreateFrame, "AuraContainer", nil, indicator:GetParent(),
        "CustomAuraContainerTemplate")
    if not ok or not c then return nil end

    Einrichten(c, button, e, breite, hoehe, abstand, anzahl)
    c._zeigeText, c._grenze = Dauergrenze(e)
    c._schrift = Schrift(e)
    c._stapelSchrift = Schrift(e, 1)
    c._zeigeStapel = StapelZeigen(e, art)
    c._tooltip = e["showTooltip"] and true or false
    c._wischer = e["showAnimation"] and true or false
    if not Anmelden(c, "HELPFUL", ids, nil, breite, hoehe, abstand, anzahl) then
        pcall(function() c:Hide() end)
        return nil
    end

    pcall(function() c:SetFrameLevel(indicator:GetFrameLevel() + 1) end)
    Merken(button, indicator, c, art)
    return c
end

--- Fuer Cells Entzauber-Anzeige. Sie zeigt nicht das Aurensymbol, sondern
--- das Zeichen der Entzauberart -- und genau das kann der Knopf selbst.
--- Gefiltert wird ueber den Filterstring (nur selbst entfernbares) und ueber
--- includeDispelTypes (die fuenf Kaestchen).
function A.AnlegenDispels(button, dispels, t)
    -- Bei jedem Ausstieg festhalten, warum -- sonst steht man vor einer
    -- Anzeige, die einfach nichts tut, und muss raten. Auslesen: /fdiag dispel
    local function nein(grund)
        A.dispelGrund = grund
        return nil
    end

    if not aktiv then return nein("abgeschaltet") end
    if not A.Moeglich() then return nein("Container auf diesem Client nicht moeglich") end
    if not (button and dispels) then return nein("kein Rahmen oder Indikator") end
    if IstVorschau(button) then return nein("Vorschaurahmen") end
    if behaelter[dispels] then A.dispelGrund = "steht bereits" return behaelter[dispels] end
    if InCombatLockdown() then return nein("im Kampf angelegt -- geht nicht") end

    local e = t or LayoutEintrag("dispels") or {}
    if e["enabled"] == false then return nein("Indikator ist abgeschaltet") end
    if e["iconStyle"] == "none" then return nein('iconStyle = "none"') end

    local cf, etwas = DispelArten(e)
    if not etwas then return nein("keine Entzauberart angehakt") end

    local stil, bild, faerben, zusatz = DispelStil(e["iconStyle"])
    if stil == nil then
        return nein("Enum.CustomAuraButtonDispelTypeTextureStyle fehlt")
    end

    local breite, hoehe = Groesse(e, 12)
    local abstand = Abstand(e)
    local anzahl = e["num"] or 5

    local ok, c = pcall(CreateFrame, "AuraContainer", nil, dispels:GetParent(),
        "CustomAuraContainerTemplate")
    if not ok or not c then return nein("CreateFrame schlaegt fehl: " .. tostring(c)) end

    c._dispelStil = stil
    c._dispelBild = bild
    c._dispelFaerben = faerben
    c._dispelZusatz = zusatz
    -- Cell legt die Hervorhebung auf midLevelFrame, nicht in den Indikator --
    -- sie ueberlebt das Stummschalten also und laesst sich weiterreichen.
    c._highlightArt = e["highlightType"]
    c._leiste = button.widgets and button.widgets.healthBar

    -- Schon vor dem Anmelden setzen: Blizzard kann initializeFrame noch
    -- waehrend AddAuraGroup rufen, und das Sicherheitsnetz dort braucht den
    -- Anker, um Cells eigene Anzeige wieder freizugeben.
    c._cellAnker = dispels

    Einrichten(c, button, e, breite, hoehe, abstand, anzahl)
    local okA, errA = Anmelden(c, DispelFilter(e), nil, cf, breite, hoehe, abstand, anzahl,
                               DispelKnopfBauen)
    if not okA then
        pcall(function() c:Hide() end)
        return nein("AddAuraGroup wirft: " .. tostring(errA))
    end
    if c._dispelOk == false then
        -- Der Knopf kann keine Entzauberart zeichnen: gar nicht erst
        -- uebernehmen, dann bleibt Cells eigene Anzeige unangetastet.
        pcall(function() c:Hide() end)
        return nein("Knopf kann keine Entzauberart zeichnen (" ..
                    tostring(c._dispelFehler) .. ")")
    end

    pcall(function() c:SetFrameLevel(dispels:GetFrameLevel() + 1) end)
    Merken(button, dispels, c, "dispels")

    -- Zweiter Container, nur fuer die Hervorhebung, mit genau einem Platz.
    if e["highlightType"] and e["highlightType"] ~= "none" then
        local okH, cH = pcall(CreateFrame, "AuraContainer", nil, dispels:GetParent(),
            "CustomAuraContainerTemplate")
        if okH and cH then
            cH._leiste = button.widgets and button.widgets.healthBar
            cH._highlightArt = e["highlightType"]
            pcall(function()
                cH:ClearAllPoints()
                cH:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
            end)
            -- Cells "Highlight Filter (blacklist)" gehoert NUR hierhin:
            -- ein Zauber auf dieser Liste soll sein Symbol behalten, aber die
            -- Leiste nicht mehr einfaerben.
            local okA2 = Anmelden(cH, DispelFilter(e), nil, LeisteFilter(cf),
                                  1, 1, KEIN_ABSTAND, 1, LeisteKnopfBauen)
            if okA2 then
                c._leisteContainer = cH
                proButton[button] = proButton[button] or {}
                proButton[button][#proButton[button] + 1] = cH
                cH._cellArt = "dispels-leiste"
                cH._cellButton = button
            else
                pcall(function() cH:Hide() end)
            end
        end
    end

    -- Erst JETZT entscheiden, ob Cells Hervorhebung schweigen darf: nur wenn
    -- der Ersatz wirklich steht. Schlug oben irgendetwas fehl, zeichnet Cell
    -- weiter -- lieber einfach als gar nicht.
    HervorhebungStummschalten(dispels, c._leisteContainer ~= nil)

    A.dispelGrund = "angelegt"
    return c
end

--- Einstiegspunkt aus HandleIndicators. Cell ruft das fuer jeden Indikator
--- seiner Konfiguration, also mit genau den Einstellungen, die im
--- Optionsfenster stehen. Hier faellt die Entscheidung, welcher Container
--- dazu passt -- die Debuff-Reihe oder eine Symbolreihe mit Zauberliste.
function A.AnlegenFuer(button, indicator, t)
    if not (button and indicator and t) then return nil end
    if t["enabled"] == false then return nil end
    local name = t["indicatorName"]
    if name == "debuffs" then
        return A.AnlegenDebuffs(button, indicator, t)
    end
    if name == "dispels" then
        return A.AnlegenDispels(button, indicator, t)
    end
    if REIHEN[name] then
        return A.AnlegenReihe(button, indicator, t, name)
    end
    if t["type"] == "icons" or t["type"] == "icon" then
        return A.Anlegen(button, indicator, t)
    end
    return nil
end

-------------------------------------------------
-- Einstellungen uebernehmen
-------------------------------------------------

--- Die aktuellen Werte eines Indikators. Fuer Custom-Indikatoren steht die
--- Zauberliste in Cells Laufzeittabelle und ist dort aktueller als im Layout.
local function Werte(art)
    local e = LayoutEintrag(art) or {}
    local auras = e["auras"]
    local ci = Cell.iFuncs and Cell.iFuncs._customIndicators
    if ci then
        for _, gruppe in pairs(ci) do
            local t = gruppe[art]
            if t and t["_auras"] then auras = t["_auras"] break end
        end
    end
    return e, auras
end

--- Anker, an denen das Anlegen schon einmal gescheitert ist.
--- NOETIG, seit Nachziehen auch aus der Kehre laeuft: die Fehlerpfade in den
--- Anlege-Funktionen liegen teils NACH dem CreateFrame, und WoW gibt Rahmen
--- nie wieder frei. Ein Client, der eine Entzauberart nicht zeichnen kann,
--- kann es auch beim hundertsten Versuch nicht -- ohne diese Liste waere das
--- alle 30 Sekunden ein neuer verwaister Rahmen je Anzeige.
--- Schwache Schluessel, damit die Rahmen nicht durch uns am Leben bleiben.
local fehlAnker = setmetatable({}, { __mode = "k" })

--- Nach einer Einstellungsaenderung lohnt ein neuer Versuch -- vielleicht hat
--- der Nutzer genau das abgestellt, woran es lag.
local function FehlschlaegeVergessen()
    for k in pairs(fehlAnker) do fehlAnker[k] = nil end
end

--- Ein Indikator, der im Menue erst eingeschaltet wird, bekommt seinen
--- Container sonst erst beim naechsten Layoutaufbau -- also praktisch erst
--- nach einem Neuladen. Wer ein Haekchen setzt, will es aber sofort sehen.
--- Laeuft ausserdem aus der Kehre, siehe Durchkehren.
local function Nachziehen()
    local FF = Cell.funcs
    if not (FF and FF.IterateAllUnitButtons) then return end
    pcall(FF.IterateAllUnitButtons, function(b)
        if not (b and b._config and b.indicators) then return end
        -- Nur Rahmen, die gerade eine Einheit zeigen. Cell haelt Dutzende
        -- Rahmen auf Vorrat (Bossrahmen, Begleiter, unbenutzte Schlachtzugs-
        -- plaetze); fuer die Container anzulegen kostet Hunderte Rahmen, die
        -- sich nie wieder freigeben lassen. Bekommt so ein Rahmen spaeter
        -- eine Einheit, legt HandleIndicators den Container ohnehin an.
        if not (b.states and b.states.displayedUnit) then return end
        local neu = false
        for _, t in next, b._config do
            local ind = b.indicators[t["indicatorName"]]
            if ind and not behaelter[ind] and not fehlAnker[ind] then
                local ok, c = pcall(A.AnlegenFuer, b, ind, t)
                if ok and c then
                    neu = true
                elseif REIHEN[t["indicatorName"]] or t["indicatorName"] == "debuffs"
                       or t["indicatorName"] == "dispels"
                       or t["type"] == "icons" or t["type"] == "icon" then
                    -- Nur vormerken, wenn der Anker ueberhaupt gemeint war --
                    -- sonst stuende hier nach einem Durchlauf jeder fremde
                    -- Indikator drin.
                    fehlAnker[ind] = true
                end
            end
        end
        if neu then pcall(A.SetzeEinheit, b) end
    end)
end

--- Nach einem Einheitenwechsel liest der Container die vorhandenen Auren
--- NICHT von selbst neu -- er wartet auf das naechste Aurenereignis. Beim
--- Beitritt zur Gruppe stand deshalb alles ungefiltert da, bis jemand einen
--- Buff wirkte. DandersFrames stupst ihn an (NativeBackend:setUnit):
--- ausserhalb des Kampfes Hide/Show, im Kampf UpdateAllAuras.
local function Anstupsen(c)
    if not c then return end
    if not InCombatLockdown() then
        pcall(function() c:Hide() c:Show() end)
    elseif type(c.UpdateAllAuras) == "function" then
        pcall(c.UpdateAllAuras, c)
    end
end
A.Anstupsen = Anstupsen

--- Alle Container an die aktuellen Cell-Einstellungen anpassen. Wird nach
--- jeder Aenderung im Optionsfenster gerufen, damit nichts erst nach einem
--- Neuladen wirkt.
function A.Aktualisieren()
    if not aktiv or InCombatLockdown() then return end

    -- Diese Funktion laeuft nach einer Einstellungsaenderung: alles noch
    -- einmal probieren, auch was zuletzt nicht ging.
    FehlschlaegeVergessen()
    Nachziehen()

    -- Je Durchlauf einmal gebaut, nicht einmal je Rahmen.
    local idZwischen = {}

    for _, c in pairs(behaelter) do
        local art = c._cellArt
        local button = c._cellButton
        if art and button then
            local e, auras = Werte(art)
            local breite, hoehe = Groesse(e)
            local abstand = Abstand(e)
            local anzahl = e["num"] or (REIHEN[art] and REIHEN[art].num)
                           or ((art == "debuffs") and 3 or 5)

            Einrichten(c, button, e, breite, hoehe, abstand, anzahl)
            local zeigen, grenze = Dauergrenze(e)
            TextZeigen(c, zeigen)
            if c._grenze ~= grenze then
                c._grenze = grenze
                if c._texte then
                    for _, z in ipairs(c._texte) do
                        TextOptionenSetzen(z.knopf, z.fs, grenze)
                    end
                end
            end
            c._tooltip = e["showTooltip"] and true or false
            c._wischer = e["showAnimation"] and true or false
            if c._kuehlungen then
                for _, cd in ipairs(c._kuehlungen) do
                    pcall(function() cd:SetDrawSwipe(c._wischer) end)
                end
            end
            c._schrift = Schrift(e)
            if c._texte then
                for _, z in ipairs(c._texte) do
                    SchriftSetzen(z.fs, z.knopf, c._schrift)
                end
            end
            c._stapelSchrift = Schrift(e, 1)
            c._zeigeStapel = StapelZeigen(e, art)
            -- Ein Schalter statt mehrerer Netze: "stilllegen" sammelt die
            -- Entscheidung, umgesetzt wird sie einmal am Ende (_stillgelegt).
            -- Hide und Entstummen direkt in den Zweigen wuerden vom Anstupsen
            -- weiter unten (ausserhalb des Kampfes Hide(); Show()) und vom
            -- Stummschalten am Ende sofort wieder aufgehoben.
            local stilllegen = false
            if c._stapel then
                for _, z in ipairs(c._stapel) do
                    SchriftSetzen(z.fs, z.knopf, c._stapelSchrift)
                    StapelSetzen(z.knopf, z.fs, c._zeigeStapel)
                end
            end

            -- Filter: bei Debuffs ueber den Filterstring, sonst ueber die Liste
            if art == "dispels" then
                local cf, etwas = DispelArten(e)
                pcall(c.SetAuraGroupFilterString, c, GRUPPE, DispelFilter(e))
                -- NICHT "cf or { includeDispelTypes = {} }": Sind alle fuenf
                -- Arten angehakt, liefert DispelArten absichtlich nil -- dann
                -- darf gar nicht gefiltert werden. Eine LEERE Einschlussliste
                -- hiesse "gar keine Art zulassen", also nichts anzeigen. Diese
                -- Aktualisierung laeuft bei jeder Einstellungsaenderung und bei
                -- jedem Kampfende.
                pcall(c.SetAuraGroupCandidateFilters, c, GRUPPE, cf or {})
                -- Hervorhebung nachziehen, falls die Art umgestellt wurde
                local cH = c._leisteContainer
                -- Ohne Ersatz muss Cells Hervorhebung wieder zeichnen duerfen.
                -- Tritt ein, wenn beim Anlegen "none" eingestellt war und der
                -- Nutzer spaeter einen Stil waehlt -- der Container wird dann
                -- nicht nachtraeglich erzeugt.
                HervorhebungStummschalten(c._cellAnker, cH ~= nil
                    and e["highlightType"] ~= "none")
                if cH then
                    cH._highlightArt = e["highlightType"]
                    if cH._texturen then
                        for _, h in ipairs(cH._texturen) do
                            HervorhebungLegen(h, cH._leiste, cH._highlightArt)
                        end
                    end
                    if e["highlightType"] == "none" then
                        pcall(function() cH:Hide() end)
                    else
                        -- Der Hervorhebungs-Container steht nicht in behaelter
                        -- und wird deshalb hier eigens nachgefuehrt -- Filter
                        -- und Anstupsen --, sonst bliebe er nach dem Kampf auf
                        -- dem alten Stand stehen.
                        pcall(cH.SetAuraGroupFilterString, cH, GRUPPE, DispelFilter(e))
                        pcall(cH.SetAuraGroupCandidateFilters, cH, GRUPPE, LeisteFilter(cf))
                        Anstupsen(cH)
                    end
                end
                if not etwas or e["iconStyle"] == "none" then
                    stilllegen = true
                    -- Der Hervorhebungs-Container steht nicht in behaelter und
                    -- bekommt das Merkmal sonst nie -- er zeichnete dann neben
                    -- Cells wieder freigegebener Hervorhebung weiter.
                    if cH then cH._stillgelegt = true; pcall(function() cH:Hide() end) end
                end
            elseif art == "debuffs" then
                pcall(c.SetAuraGroupFilterString, c, GRUPPE,
                    FilterString("debuff", nil, e["dispellableByMe"]))
                local excl = Schwarzliste("debuffBlacklist")
                pcall(c.SetAuraGroupCandidateFilters, c, GRUPPE,
                    excl and { excludeSpellIDs = excl } or {})
            elseif REIHEN[art] then
                -- Eigener Zweig, NICHT der else-Zweig: dort stuende
                -- FilterString(e["auraType"], ...) -- und eingebaute
                -- Eintraege haben kein auraType. Die Zauberliste kommt
                -- ausserdem nicht aus e["auras"], sondern aus Cells
                -- ID-Mengen, die sich bei jeder Einstellungsaenderung
                -- aendern.
                pcall(c.SetAuraGroupFilterString, c, GRUPPE, "HELPFUL")
                local ids = ReihenIds(art, idZwischen)
                c._cellIds = ids
                -- `{ includeSpellIDs = {} }`, NICHT `{}`. Der Unterschied ist
                -- gemessen und steht im Entzauber-Zweig oben: eine leere
                -- EINSCHLUSSLISTE heisst "nichts zulassen", eine leere
                -- FILTERTABELLE heisst "gar nicht filtern". Mit `{}` stuende
                -- bei leerer Zauberliste jeder beliebige Fremdbuff in der
                -- Reihe.
                pcall(c.SetAuraGroupCandidateFilters, c, GRUPPE,
                    { includeSpellIDs = ids or {} })
                -- Leere Menge heisst: der Container zeigt nichts. Dann soll
                -- Cells eigene Reihe wieder zeichnen duerfen.
                if not ids then stilllegen = true end
            else
                pcall(c.SetAuraGroupFilterString, c, GRUPPE,
                    FilterString(e["auraType"], e["castBy"]))
                -- IMMER setzen, auch wenn die Liste leer ist: streicht der
                -- Nutzer den letzten Zauber aus einem Custom-Indikator, bliebe
                -- sonst die alte Einschlussliste in Kraft, und der Container
                -- zeigte sie ueber Cells stummgeschalteter Anzeige weiter.
                -- Und zwar als `{ includeSpellIDs = {} }`, nicht als `{}` --
                -- siehe die Begruendung im Entzauber-Zweig oben.
                local map = ZauberMenge(auras)
                c._cellIds = map
                pcall(c.SetAuraGroupCandidateFilters, c, GRUPPE,
                    { includeSpellIDs = map or {} })
                if not map then stilllegen = true end
            end

            pcall(c.SetAuraGroupMaxFrameCount, c, GRUPPE, anzahl)
            pcall(c.SetAuraGroupLayout, c, GRUPPE, {
                elementWidth    = breite,
                elementHeight   = hoehe,
                elementSpacing  = abstand.laengs,
                lineSpacing     = abstand.quer,
                elementSpacingX = abstand.x,
                elementSpacingY = abstand.y,
                groupSpacing    = 0,
                gapX            = 0,
            })

            -- Schon erzeugte Knoepfe tragen ihre alte Groesse -- und ihre
            -- alte Mauseinstellung.
            if c._knoepfe then
                for _, k in ipairs(c._knoepfe) do
                    pcall(function() k:SetSize(breite, hoehe) end)
                    if k._cellSymbol then
                        k._cellSymbol:SetTexCoord(unpack(F.GetTexCoord(breite, hoehe)))
                    end
                    pcall(function() k:SetMouseMotionEnabled(c._tooltip) end)
                end
            end

            -- Abgeschaltet, oder der Container kann nichts zeigen? Dann
            -- Cells eigener Anzeige das Feld zurueckgeben.
            --
            -- Das Merkmal gehoert AN DEN CONTAINER, nicht in eine lokale
            -- Veraenderliche: zwei Stellen ausserhalb dieser Funktion machen
            -- das Verstecken sonst binnen Sekunden wieder auf -- das
            -- Anstupsen in der Kehre (Hide(); Show()) und das c:Show() in
            -- A.SetzeEinheit. Und weil A.Entstummen Cells Anzeige schon
            -- freigegeben hat, zeichneten dann BEIDE. Beide Stellen fragen
            -- das Merkmal deshalb ab.
            c._stillgelegt = (e["enabled"] == false or stilllegen) or nil
            if c._stillgelegt then
                pcall(function() c:Hide() end)
                A.Entstummen(c._cellAnker)
            else
                Stummschalten(c._cellAnker)
                -- Geaenderte Filter greifen erst beim naechsten Aurenereignis,
                -- also hier anstupsen -- und NACH dem Stummschalten, damit das
                -- Hide/Show des Anstupsens nichts zurueckdreht.
                Anstupsen(c)
            end
        end
    end
end

-------------------------------------------------
-- Betrieb
-------------------------------------------------

--- Im Kampf darf die Einheit NICHT gesetzt werden. DandersFrames ruft
--- SetUnit dort grundsaetzlich nicht, sondern merkt sich den Auftrag als
--- "retarget" und fuehrt ihn bei PLAYER_REGEN_ENABLED aus
--- (Frames\AuraContainer.lua, Handle:SetUnit und Handle:_registerRegen).
--- Genau daran lag die unzuverlaessige Anzeige: UnitButton_UpdateAll laeuft
--- im Kampf staendig, und jedes Umsetzen der Einheit dort lief ins Leere --
--- der Container blieb auf der alten Einheit oder ganz ohne.
local offeneEinheit = setmetatable({}, { __mode = "k" })
local regenRahmen

--- Einheit setzen und NACHPRUEFEN, ob es gewirkt hat. pcall sagt nur, dass
--- der Aufruf nicht geworfen hat -- ob der Container danach wirklich an der
--- gewuenschten Einheit haengt, verraet erst GetUnit. DandersFrames liest
--- genauso zurueck und meldet eine Abweichung als "retarget MISMATCH"
--- (Frames\AuraContainer.lua, SetSlotOwnerUnit).
--- Wichtig: bei Misserfolg bleibt _cellUnit unveraendert, damit der naechste
--- Durchlauf es erneut versucht. Merkten wir uns die Einheit trotzdem, waere
--- der Rahmen fuer immer stumm.
local function EinheitSetzen(c, unit)
    if not (c and unit) then return false end
    if not pcall(c.SetUnit, c, unit) then return false end

    if type(c.GetUnit) == "function" then
        local ok, gebunden = pcall(c.GetUnit, c)
        if ok and type(gebunden) == "string" and gebunden ~= unit then
            c._cellUnitAbweichung = gebunden
            return false
        end
    end

    c._cellUnit = unit
    c._cellUnitAbweichung = nil
    -- Gebunden wird immer, sichtbar nicht: ein stillgelegter Container soll
    -- seine Einheit behalten (sonst fehlt sie ihm beim Zurueckholen), darf
    -- aber nicht wieder auftauchen. Anstupsen macht ausserhalb des Kampfes
    -- Hide(); Show() -- und weil A.Entstummen Cells Anzeige schon
    -- freigegeben hat, zeichneten sonst beide. Die Abfrage sitzt HIER und
    -- nicht bei den Aufrufern, weil EinheitSetzen deren gemeinsame Engstelle
    -- ist: A.SetzeEinheit, EinheitenAbgleichen und NachKampfNachholen --
    -- und nur der erste von dreien hat danach korrigiert.
    if c._stillgelegt then
        pcall(function() c:Hide() end)
    else
        Anstupsen(c)
    end
    return true
end

local function NachKampfNachholen()
    local nochmal
    for c, unit in pairs(offeneEinheit) do
        offeneEinheit[c] = nil
        local da = false
        pcall(function() da = c:IsObjectType("Frame") end)
        if da and unit and not EinheitSetzen(c, unit) then
            -- Nicht durchgekommen: erneut vormerken, statt es zu verlieren.
            nochmal = nochmal or {}
            nochmal[c] = unit
        end
    end
    if nochmal then
        for c, unit in pairs(nochmal) do offeneEinheit[c] = unit end
    end
end

local function EinheitMerken(c, unit)
    offeneEinheit[c] = unit
    if not regenRahmen then
        regenRahmen = CreateFrame("Frame")
        regenRahmen:RegisterEvent("PLAYER_REGEN_ENABLED")
        regenRahmen:SetScript("OnEvent", function()
            pcall(NachKampfNachholen)
        end)
    end
end

function A.SetzeEinheit(button)
    if not aktiv then return end
    local liste = proButton[button]
    if not liste then return end
    local unit = button.states and button.states.displayedUnit
    local imKampf = InCombatLockdown()
    for _, c in ipairs(liste) do
        if not unit then
            pcall(function() c:Hide() end)
        else
            if c._cellUnit ~= unit then
                if imKampf or not EinheitSetzen(c, unit) then
                    -- Im Kampf gar nicht erst versuchen, sonst vormerken --
                    -- auch wenn es ausserhalb des Kampfes nicht geklappt hat.
                    EinheitMerken(c, unit)
                end
            end
            -- Stillgelegte bleiben versteckt: dort zeichnet Cell selbst.
            if c._stillgelegt then c:Hide() else c:Show() end
        end
    end
end

-------------------------------------------------
-- Sicherheitskehre
-------------------------------------------------

--- DandersFrames verlaesst sich nicht darauf, jeden Anlass zum Neulesen zu
--- erwischen. Es kehrt regelmaessig durch: ein Ticker alle 30 Sekunden
--- ("safety sweep"), dazu nach dem Kampf (+2s, "post-combat heal") und nach
--- einem Zonenwechsel (+8s, "zone-in heal") -- jeweils nur ausserhalb des
--- Kampfes und haeppchenweise ueber mehrere Frames verteilt
--- (Frames\AuraContainer.lua, _kickLiveParse und der NewTicker darunter).
---
--- Das ist das Eingestaendnis, dass auch sie nicht alle Faelle kennen. Genau
--- die Absicherung fehlte uns: verschlaeft ein Container etwas, blieb er
--- stumm bis zum naechsten Einheitenwechsel.
local KEHR_ABSTAND = 30      -- Sekunden zwischen zwei Durchlaeufen
-- Container je FRAME, nicht je Durchlauf: schritt() setzt sich mit
-- C_Timer.After(0, schritt) selbst fort. Die Zahl begrenzt also die Last pro
-- Bild. Mit den Cooldown-Reihen gibt es mehr Container -- der Durchlauf wird
-- damit laenger, und genau das ist gewollt. Erhoehen hiesse rucken.
local KEHR_HAEPPCHEN = 8     -- Container je Bild
local kehrLauf = 0

local function AlleContainer()
    local liste = {}
    for _, c in pairs(behaelter) do liste[#liste + 1] = c end
    for _, proListe in pairs(proButton) do
        for _, c in ipairs(proListe) do
            -- Hervorhebungs-Container stehen nicht in behaelter
            if c._cellArt == "dispels-leiste" then liste[#liste + 1] = c end
        end
    end
    return liste
end

--- Jeden Container auf die Einheit seines Rahmens bringen. Das ist der
--- Unterschied zur blossen Kehre: die stupst nur an, bindet aber nichts.
--- Nur ausserhalb der Kampfsperre aufrufen.
local function EinheitenAbgleichen()
    local geaendert = 0
    for button, liste in pairs(proButton) do
        local unit = button and button.states and button.states.displayedUnit
        if unit then
            for _, c in ipairs(liste) do
                if c._cellUnit ~= unit then
                    if EinheitSetzen(c, unit) then geaendert = geaendert + 1 end
                end
            end
        end
    end
    return geaendert
end
A.EinheitenAbgleichen = EinheitenAbgleichen

--- Haeppchenweise durchgehen, damit ein voller Schlachtzug keinen Ruckler gibt.
local function Durchkehren(grund)
    if not aktiv or InCombatLockdown() then return end

    -- Fehlende Container nachlegen. Noetig fuer die Cooldown-Reihen: deren
    -- Filter steht fest, sobald der Container angelegt ist, und die ID-Mengen
    -- dafuer baut Cell in PLAYER_LOGIN (Core.lua) erst mit
    -- I.UpdateDefensives/I.UpdateExternals -- also NACH dem Rahmenbau, der
    -- dort ueber GROUP_ROSTER_UPDATE laeuft. Beim Einloggen waeren die Reihen
    -- sonst dauerhaft ohne Container, weil danach kein UpdateIndicators mehr
    -- feuert.
    pcall(Nachziehen)

    -- Erst binden, dann anstupsen: ein Container ohne Einheit nuetzt kein
    -- noch so haeufiges Neulesen.
    pcall(EinheitenAbgleichen)

    local liste = AlleContainer()
    if #liste == 0 then return end

    kehrLauf = kehrLauf + 1
    local meiner, i = kehrLauf, 0
    local function schritt()
        if kehrLauf ~= meiner then return end        -- ein neuerer Lauf hat uebernommen
        if InCombatLockdown() then return end
        local rest = KEHR_HAEPPCHEN
        while rest > 0 and i < #liste do
            i = i + 1
            local c = liste[i]
            if c and c._cellUnit and not c._stillgelegt then Anstupsen(c) end
            rest = rest - 1
        end
        if i < #liste then
            C_Timer.After(0, schritt)
        else
            A.letzteKehre = { grund = grund, anzahl = #liste, zeit = GetTime() }
        end
    end
    schritt()
end
A.Durchkehren = Durchkehren

local kehrRahmen = CreateFrame("Frame")
kehrRahmen:RegisterEvent("PLAYER_REGEN_ENABLED")
kehrRahmen:RegisterEvent("PLAYER_ENTERING_WORLD")
kehrRahmen:RegisterEvent("PLAYER_REGEN_DISABLED")
kehrRahmen:RegisterEvent("GROUP_ROSTER_UPDATE")
kehrRahmen:SetScript("OnEvent", function(_, ereignis)
    if ereignis == "PLAYER_REGEN_DISABLED" then
        -- DAS ist das entscheidende Zeitfenster: in diesem Handler ist
        -- InCombatLockdown() noch NICHT gesetzt (in dieser Sitzung auf 0,1s
        -- genau nachgemessen und in Tools\Forever-API-Befunde.md notiert).
        -- Hier lassen sich die Einheiten noch binden -- danach den ganzen
        -- Kampf ueber nicht mehr. Ohne das blieb ein Container, der beim
        -- Kampfbeginn keine Einheit hatte, bis zum Kampfende blind.
        pcall(EinheitenAbgleichen)
        return
    end

    if ereignis == "GROUP_ROSTER_UPDATE" then
        if InCombatLockdown() then return end
        C_Timer.After(0.3, function() pcall(Durchkehren, "Aufstellung") end)
        return
    end

    -- Nach dem Zonenwechsel dauert es laenger, bis alles steht.
    local warten = (ereignis == "PLAYER_ENTERING_WORLD") and 8 or 2
    C_Timer.After(warten, function()
        pcall(Durchkehren, ereignis == "PLAYER_ENTERING_WORLD" and "Zonenwechsel" or "Kampfende")
    end)
end)

C_Timer.NewTicker(KEHR_ABSTAND, function()
    pcall(Durchkehren, "Kehre")
end)

--- Wie viele Einheitenwechsel warten gerade auf das Kampfende?
function A.Offen()
    local n = 0
    for _ in pairs(offeneEinheit) do n = n + 1 end
    return n
end

--- Alle Entzauber-Container von Hand anstupsen. Nur zum Eingrenzen: bringt
--- das eine haengende Anzeige zurueck, liegt es am Auffrischen und nicht am
--- Filter. /fdiag dispel stups
function A.Stupsen()
    local n = 0
    for _, liste in pairs(proButton) do
        for _, c in ipairs(liste) do
            if (c._cellArt == "dispels" or c._cellArt == "dispels-leiste")
               and not c._stillgelegt then
                Anstupsen(c)
                n = n + 1
            end
        end
    end
    return n
end

--- Zustand der Entzauber-Container, je Rahmen eine Zeile.
function A.DispelZustand()
    local zeilen = {}
    for button, liste in pairs(proButton) do
        for _, c in ipairs(liste) do
            if c._cellArt == "dispels" or c._cellArt == "dispels-leiste" then
                -- Alles durch Klartext(): Name, Sichtbarkeit und Knopfzahl
                -- kommen auf 12.0 als Geheimwerte, und ein einziger davon
                -- macht die ganze formatierte Zeile geheim.
                local name
                pcall(function() name = button.states and (button.states.name
                    or button.states.displayedUnit) end)
                local sicht, anz = nil, "?"
                pcall(function() sicht = c:IsShown() end)
                if type(c.GetAuraGroupFrameCount) == "function" then
                    local ok, k = pcall(c.GetAuraGroupFrameCount, c, GRUPPE)
                    anz = ok and Klartext(k) or "wirft"
                end
                zeilen[#zeilen + 1] = ("%-14s %-15s Einheit=%-8s sichtbar=%-5s Knoepfe=%s%s")
                    :format(Klartext(name), Klartext(c._cellArt),
                            Klartext(c._cellUnit), Klartext(sicht), anz,
                            (offeneEinheit[c] and ("  |cffff8800wartet auf " ..
                                Klartext(offeneEinheit[c]) .. "|r") or "")
                            .. (c._cellUnitAbweichung and ("  |cffff4444haengt an " ..
                                Klartext(c._cellUnitAbweichung) .. "|r") or ""))
            end
        end
    end
    return zeilen
end

function A.Aktiv(an)
    if an == nil then return aktiv end
    aktiv = an and true or false
    if not aktiv then
        -- Abschalten heisst: Cell zeichnet wieder. Nur zu verstecken genuegt
        -- nicht -- ohne Entstummen bliebe Cells Anzeige tot, die
        -- Hervorhebung eingeschlossen.
        for anker, c in pairs(behaelter) do
            pcall(function() c:Hide() end)
            if c._leisteContainer then pcall(function() c._leisteContainer:Hide() end) end
            A.Entstummen(anker)
        end
    end
    return aktiv
end

function A.Anzahl()
    local n = 0
    for _ in pairs(behaelter) do n = n + 1 end
    return n
end

--- Probelauf fuer die Entzauber-Texturen, ohne auf einen echten Debuff zu
--- warten. Baut einen Container auf dem Bildschirm und haengt an jeden Knopf
--- drei Dinge: das Aurensymbol, ein Entzauberzeichen im Stil "eigenes Bild
--- behalten" (Cells Rhombus, von Blizzard eingefaerbt) und eines im Stil
--- "Symbol". Was erscheint, funktioniert.
---   art = "buff"   -> eigene Buffs (die meisten tragen Entzauberart Magic)
---   art = "debuff" -> eigene Debuffs
function A.Probelauf(art)
    local zeilen = {}
    local function sag(t) zeilen[#zeilen + 1] = t end

    if InCombatLockdown() then
        sag("im Kampf nicht moeglich")
        return zeilen
    end
    if not A.Moeglich() then
        sag("Container auf diesem Client nicht moeglich")
        return zeilen
    end

    if A.probe then
        pcall(function() A.probe:Hide() end)
        A.probe = nil
    end
    if art == "aus" then
        sag("Probelauf ausgeblendet")
        return zeilen
    end

    local helfend = (art ~= "debuff")
    local rahmen = CreateFrame("Frame", nil, UIParent)
    rahmen:SetSize(900, 90)
    rahmen:SetFrameStrata("HIGH")
    rahmen:SetPoint("CENTER", UIParent, "CENTER", 0, 220)

    local hg = rahmen:CreateTexture(nil, "BACKGROUND")
    hg:SetAllPoints(rahmen)
    hg:SetColorTexture(0, 0, 0, 0.6)

    local titel = rahmen:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    titel:SetPoint("TOP", rahmen, "TOP", 0, -4)
    titel:SetText("Entzauber-Probelauf: " .. (helfend and "eigene Buffs" or "eigene Debuffs")
        .. "   (/fdiag dispeltest aus)")

    -- Dateiprobe, ganz ohne Blizzard und ohne Aurenknopf: drei Balken
    -- nebeneinander, Farbe von uns, Alpha 1. Der erste nimmt Cells white.tga
    -- als Kontrolle -- die Datei laedt nachweislich. Ist die Kontrolle da und
    -- die anderen nicht, liegt es an den neuen Dateien und an nichts sonst.
    local proben = {
        { "white (Kontrolle)", Cell.vars and Cell.vars.whiteTexture },
        { "gradient", VERLAUF },
        { "gradient_half", VERLAUF_HALB },
    }
    local dateiBericht = ""
    for i, pr in ipairs(proben) do
        local r = CreateFrame("Frame", nil, rahmen)
        r:SetSize(170, 44)
        r:SetPoint("BOTTOMLEFT", rahmen, "BOTTOMLEFT", 16 + (i - 1) * 180, -60)
        local d = r:CreateTexture(nil, "BACKGROUND")
        d:SetAllPoints(r)
        d:SetColorTexture(0.1, 0.1, 0.1, 1)
        local v = r:CreateTexture(nil, "ARTWORK")
        v:SetAllPoints(r)
        if pr[2] then v:SetTexture(pr[2]) end
        v:SetVertexColor(0.2, 0.6, 1, 1)
        v:SetBlendMode("BLEND")
        local bez = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        bez:SetPoint("BOTTOM", r, "TOP", 0, 2)
        bez:SetText(pr[1])
        local pfad
        pcall(function() pfad = v:GetTexture() end)
        dateiBericht = dateiBericht .. ("%s=%s  "):format(pr[1], tostring(pfad ~= nil))
    end

    local okC, c = pcall(CreateFrame, "AuraContainer", nil, rahmen,
        "CustomAuraContainerTemplate")
    if not okC or not c then
        sag("CreateFrame wirft: " .. tostring(c))
        rahmen:Hide()
        return zeilen
    end

    local E = Enum and Enum.CustomAuraButtonDispelTypeTextureStyle
    local gr = 36
    local zaehler = 0
    local ergebnis = {}

    local function bauen(knopf)
        if knopf._probeFertig then return end
        knopf._probeFertig = true
        zaehler = zaehler + 1
        pcall(function() knopf:SetSize(gr, gr) end)
        pcall(function() knopf:SetMouseClickEnabled(false) end)
        pcall(function() knopf:SetMouseMotionEnabled(false) end)

        -- 1. das Aurensymbol, damit man ueberhaupt sieht, dass etwas ankommt
        local symbol = knopf:CreateTexture(nil, "ARTWORK")
        symbol:SetAllPoints(knopf)
        symbol:SetTexCoord(0.12, 0.88, 0.12, 0.88)
        local okS = pcall(knopf.SetIcon, knopf, symbol)

        local gemeinsam = {
            showWhenHarmful = not helfend,
            showWhenHelpful = helfend,
            showIcon = false,
        }

        -- 2. Cells Rhombus, von Blizzard nach Entzauberart eingefaerbt
        local okR, errR = false, "AddDispelTypeTexture fehlt"
        if type(knopf.AddDispelTypeTexture) == "function" and E and E.PreserveAsset then
            local rh = knopf:CreateTexture(nil, "OVERLAY")
            rh:SetSize(gr * 0.6, gr * 0.6)
            rh:SetPoint("TOP", knopf, "BOTTOM", 0, -2)
            rh:SetTexture("Interface\\AddOns\\Cell\\Media\\Debuffs\\Rhombus")
            local o = {}
            for k, v in pairs(gemeinsam) do o[k] = v end
            o.style = E.PreserveAsset
            o.customDispelColorMap = FarbKarte()
            o.customDispelColorCurve = FarbKurve()
            okR, errR = pcall(knopf.AddDispelTypeTexture, knopf, rh, o)
        end

        -- 3. Blizzards eigenes Zeichen
        local okI, errI = false, "AddDispelTypeTexture fehlt"
        if type(knopf.AddDispelTypeTexture) == "function" and E then
            local ic = knopf:CreateTexture(nil, "OVERLAY")
            ic:SetSize(gr * 0.6, gr * 0.6)
            ic:SetPoint("BOTTOM", knopf, "TOP", 0, 2)
            local o = {}
            for k, v in pairs(gemeinsam) do o[k] = v end
            o.style = E.Icon or E.Border
            okI, errI = pcall(knopf.AddDispelTypeTexture, knopf, ic, o)
        end

        -- customDispelAssetMap ist der richtige Feldname: alle anderen wurden
        -- stumm ignoriert ("angenommen"), nur dieses eine hat sich ueber den
        -- INHALT beschwert. Jetzt die Form finden -- und die Fehlermeldung
        -- diesmal vollstaendig ausgeben statt sie abzuschneiden.
        if zaehler == 1 and E and E.CustomAsset and type(knopf.AddDispelTypeTexture) == "function" then
            local pfad = "Interface\\AddOns\\Cell\\Media\\Debuffs\\"
            local Enz = EntzauberEnum()

            local formen = {
                { "Name -> Pfad", {
                    Magic = pfad .. "Magic", Curse = pfad .. "Curse",
                    Disease = pfad .. "Disease", Poison = pfad .. "Poison",
                    Bleed = pfad .. "Bleed" } },
                { "Zahl -> Pfad", {
                    [Enz.Magic] = pfad .. "Magic", [Enz.Curse] = pfad .. "Curse",
                    [Enz.Disease] = pfad .. "Disease", [Enz.Poison] = pfad .. "Poison",
                    [Enz.Bleed] = pfad .. "Bleed" } },
                { "Name -> {texture=}", {
                    Magic = { texture = pfad .. "Magic" },
                    Curse = { texture = pfad .. "Curse" } } },
                { "Name -> {atlas=}", {
                    Magic = { atlas = "Ping_Chat_Assist" } } },
                { "Name -> Atlasname", { Magic = "Ping_Chat_Assist" } },
            }

            for _, form in ipairs(formen) do
                local t2 = knopf:CreateTexture(nil, "OVERLAY")
                t2:SetSize(1, 1)
                t2:SetPoint("CENTER", knopf, "CENTER")
                local okN, errN = pcall(knopf.AddDispelTypeTexture, knopf, t2, {
                    style = E.CustomAsset,
                    showWhenHarmful = true,
                    showWhenHelpful = false,
                    customDispelAssetMap = form[2],
                })
                if okN then
                    ergebnis[#ergebnis + 1] = ("CustomAsset %s: |cff00ff00angenommen|r"):format(form[1])
                else
                    ergebnis[#ergebnis + 1] = ("CustomAsset %s wirft:"):format(form[1])
                    -- vollstaendig, in Haeppchen -- der Chat schneidet lange
                    -- Zeilen sonst ab, und genau daran ist die Antwort
                    -- beim letzten Versuch verlorengegangen.
                    local txt = tostring(errN)
                    for i = 1, #txt, 85 do
                        ergebnis[#ergebnis + 1] = "     " .. txt:sub(i, i + 84)
                    end
                end
            end
        end

        if zaehler == 1 then
            ergebnis[#ergebnis + 1] = "SetIcon: " .. (okS and "ok" or "wirft")
            ergebnis[#ergebnis + 1] = "Rhombus (PreserveAsset): " ..
                (okR and "ok" or ("wirft: " .. tostring(errR)))
            ergebnis[#ergebnis + 1] = "Blizzard-Zeichen (Icon): " ..
                (okI and "ok" or ("wirft: " .. tostring(errI)))
            ergebnis[#ergebnis + 1] = "zwei Zeichen an einem Knopf: " ..
                ((okR and okI) and "angenommen" or "nur eines")
        end
    end

    pcall(function()
        c:ClearAllPoints()
        c:SetPoint("LEFT", rahmen, "LEFT", 16, -6)
    end)
    if c.SetFlowLayoutAnchorPoint then pcall(c.SetFlowLayoutAnchorPoint, c, "TOPLEFT") end
    if c.SetFlowLayoutGrowthDirection then
        local h, v = Richtung("Right"), Richtung("Down")
        if h ~= nil and v ~= nil then pcall(c.SetFlowLayoutGrowthDirection, c, h, v) end
    end
    if c.SetFlowLayoutMaximumLineSize then
        pcall(c.SetFlowLayoutMaximumLineSize, c, 8 * (gr + 8))
    end

    local okG, errG = pcall(c.AddAuraGroup, c, "probe", helfend and "HELPFUL" or "HARMFUL", {
        maxFrameCount = 8,
        initializeFrame = bauen,
        layout = { elementWidth = gr, elementHeight = gr,
                   elementSpacing = 8, lineSpacing = 8,
                   elementSpacingX = 8, elementSpacingY = 8,
                   groupSpacing = 0, gapX = 0 },
    })
    sag("AddAuraGroup: " .. (okG and "angenommen" or ("wirft: " .. tostring(errG))))
    if not okG then rahmen:Hide() return zeilen end

    pcall(c.SetUnit, c, "player")
    c:Show()
    rahmen:Show()
    A.probe = rahmen

    sag("Farbkarte=" .. tostring(FarbKarte() ~= nil) ..
        "  Farbkurve=" .. tostring(FarbKurve() ~= nil))
    sag("Dateiprobe: " .. dateiBericht)
    sag("Drei Balken UNTEN am Fenster: white ist die Kontrolle. Fehlt nur sie,")
    sag("  stimmt der Test nicht. Fehlen die anderen, laden die neuen Dateien nicht.")
    sag("Fenster steht oben in der Mitte. Was dort erscheint, funktioniert:")
    sag("  oben Blizzards Zeichen, in der Mitte das Aurensymbol, unten Cells Rhombus.")

    -- Blizzard baut die Knoepfe erst, wenn Auren vorliegen
    C_Timer.After(1, function()
        for _, z in ipairs(ergebnis) do
            print("|cffffa500[Probelauf]|r " .. z)
        end
        if zaehler == 0 then
            print("|cffffa500[Probelauf]|r kein Knopf gebaut -- keine passende Aura auf dir")
        else
            print(("|cffffa500[Probelauf]|r %d Knoepfe gebaut"):format(zaehler))
        end
    end)

    return zeilen
end

function A.Bericht(button)
    local zeilen = {}
    zeilen[#zeilen + 1] = "Dauerformat: " ..
        (TextOptionen() and "eigen (nur Zahl, ab 60s Minuten)" or "Blizzard-Vorgabe")
    local liste = proButton[button]
    if not liste then
        zeilen[#zeilen + 1] = "kein Container fuer diesen Rahmen"
        return zeilen
    end
    for i, c in ipairs(liste) do
        -- Knopfzahl, Sichtbarkeit und Breite kommen als Geheimwerte zurueck.
        -- Jeder davon muss durch Klartext(), sonst wird die ganze Zeile geheim.
        local anz = "?"
        if type(c.GetAuraGroupFrameCount) == "function" then
            local ok, n = pcall(c.GetAuraGroupFrameCount, c, GRUPPE)
            anz = ok and Klartext(n) or "wirft"
        end
        local sicht, w
        pcall(function() sicht = c:IsShown() end)
        pcall(function() w = c:GetWidth() end)
        zeilen[#zeilen + 1] = ("%d %s: Knoepfe=%s  sichtbar=%s  Breite=%s  Einheit=%s")
            :format(i, Klartext(c._cellArt), anz, Klartext(sicht),
                    Klartext(w), Klartext(c._cellUnit))
        if c._cellArt == "dispels" then
            local cH = c._leisteContainer
            zeilen[#zeilen + 1] = ("   Bildkarte: %s")
                :format(c._dispelZusatz and "Cells eigene Symbole" or "Blizzards Zeichen")
            zeilen[#zeilen + 1] = ("   Zeichen: Stil=%s  SetIcon=%s  Bindung=%s  Fehler=%s")
                :format(Klartext(c._dispelStil), Klartext(c._dispelIcon),
                        Klartext(c._dispelOk), Klartext(c._dispelFehler))
            zeilen[#zeilen + 1] = ("   Hervorhebung=%s  Art=%s  Fehler=%s")
                :format(cH and Klartext(cH._highlightGebunden) or "kein Container",
                        Klartext(cH and cH._highlightArt),
                        Klartext(cH and cH._highlightFehler))
            if c._highlightFehler then
                zeilen[#zeilen + 1] = "   Hervorhebung wirft: " .. Klartext(c._highlightFehler):sub(1, 100)
            end
        end
        zeilen[#zeilen + 1] = ("   Dauertext=%s  Laufzeitkreis=%s  Schrift=%s")
            :format(c._zeigeText and (c._grenze and ("< " .. c._grenze .. "s") or "immer") or "aus",
                    c._wischer and "an" or "aus",
                    c._schrift and ((Klartext(c._schrift[1])) .. "/" ..
                                    Klartext(c._schrift[2])) or "Vorgabe")
        zeilen[#zeilen + 1] = ("   Stapelzahl=%s  Tooltip=%s  Abstand=%s/%s")
            :format(c._zeigeStapel and "an" or "aus",
                    c._tooltip and "an" or "aus",
                    Klartext(c._abstandLaengs), Klartext(c._abstandQuer))
    end
    return zeilen
end

--- Was gibt ein lebender Aurenknopf ueber sich her? Gemessen, nicht geraten:
--- davon haengt ab, ob Cells Schwarzlisten-Kuerzel (braucht die Zauber-ID
--- des angeklickten Symbols) und die Unterscheidung grosser Debuffs
--- (braucht dieselbe ID je Knopf) ueberhaupt nachbaubar sind.
--- Ausgeben mit /fdiag auraknopf
function A.KnopfBericht()
    local zeilen = {}
    local knopf, art
    for _, liste in pairs(proButton) do
        for _, c in ipairs(liste) do
            if c._knoepfe and c._knoepfe[1] then
                knopf, art = c._knoepfe[1], c._cellArt
                break
            end
        end
        if knopf then break end
    end
    if not knopf then
        zeilen[#zeilen + 1] = "kein Knopf vorhanden -- ist ein Container sichtbar?"
        return zeilen
    end
    zeilen[#zeilen + 1] = "Knopf aus Container: " .. Klartext(art)

    -- Erst die Setzer: vorhanden oder nicht, mehr ist nicht zu messen.
    local setzer = {
        "SetIcon", "SetDurationText", "SetDurationCooldown", "SetApplicationCount",
        "ClearApplicationCount", "SetDispelTypeText", "SetDispelTypeTextures",
        "ClearDispelTypeTextures", "SetBorderColor", "SetDesaturated",
    }
    local da, fehlt = {}, {}
    for _, n in ipairs(setzer) do
        if type(knopf[n]) == "function" then da[#da + 1] = n else fehlt[#fehlt + 1] = n end
    end
    zeilen[#zeilen + 1] = "   vorhanden: " .. table.concat(da, " ")
    if #fehlt > 0 then
        zeilen[#zeilen + 1] = "   |cffff4444fehlt:|r " .. table.concat(fehlt, " ")
    end

    -- Dann die Leser. Hier zaehlt nicht nur, ob es sie gibt, sondern auch
    -- ob der Rueckgabewert lesbar ist -- ein Geheimwert hilft nicht weiter.
    local leser = {
        "GetSpellID", "GetSpellId", "GetAuraData", "GetAuraInstanceID",
        "GetAuraIndex", "GetDispelType", "GetApplicationCount", "GetIcon",
    }
    for _, n in ipairs(leser) do
        if type(knopf[n]) ~= "function" then
            zeilen[#zeilen + 1] = ("   %s: |cff888888fehlt|r"):format(n)
        else
            local ok, v = pcall(knopf[n], knopf)
            if not ok then
                zeilen[#zeilen + 1] = ("   %s: |cffff4444wirft|r"):format(n)
            else
                -- Klartext meldet einen Geheimwert als "geheim" -- genau die
                -- Unterscheidung, auf die es hier ankommt.
                zeilen[#zeilen + 1] = ("   %s: %s"):format(n, Klartext(v))
            end
        end
    end
    return zeilen
end
