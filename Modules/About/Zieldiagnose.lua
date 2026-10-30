local _, Cell = ...
local F = Cell.funcs

--[[
Zieldiagnose (Forever) -- /cell ziel

Druckt in einem Rutsch, was der Zielrahmen gerade sieht: welche Einheit er
haelt, was die Einheiten-API dazu herausgibt und was davon geheim ist, welche
Indikatoren in der Zielliste ueberhaupt eingeschaltet sind, und welche Farbe
am Balken steht.

Gedacht zum Messen statt Mutmassen: jede Abfrage ist einzeln abgesichert,
die Ausgabe nennt immer die Quelle.
]]

local function Geheim(wert)
    return not F.IsValueNonSecret(wert)
end

-- "wert" | "GEHEIM" | "-" (nicht vorhanden) | "FEHLER"
local function Wert(fn, ...)
    if type(fn) ~= "function" then return "- (API fehlt)" end
    local ok, v = pcall(fn, ...)
    if not ok then return "FEHLER" end
    if v == nil then return "nil" end
    if Geheim(v) then return "|cffff8800GEHEIM|r" end
    return tostring(v)
end

local function Sagen(text)
    print("|cff7fff7fCell|r " .. text)
end

local function Zeile(name, wert)
    Sagen(("  %-22s %s"):format(name, wert))
end

-- Gemerkter Zustand: nil, GEHEIM oder der Wert selbst.
local function Stand(wert)
    if wert == nil then return "nil" end
    if Geheim(wert) then return "|cffff8800GEHEIM|r" end
    return tostring(wert)
end

local function ListeZaehlen(liste)
    if type(liste) ~= "table" then return nil end
    local an, gesamt, namen = 0, 0, {}
    for _, t in pairs(liste) do
        if type(t) == "table" and t["indicatorName"] then
            gesamt = gesamt + 1
            if t["enabled"] then
                an = an + 1
                namen[#namen + 1] = t["indicatorName"]
            end
        end
    end
    table.sort(namen)
    return an, gesamt, namen
end

function Cell.Zieldiagnose()
    Sagen("|cffffd700Zieldiagnose|r  " .. (Cell.version or "?"))

    local knopf = Cell.unitButtons and Cell.unitButtons.target
    if not knopf then
        Sagen("Kein Zielrahmen-Knopf vorhanden.")
        return
    end

    local unit = knopf.states and knopf.states.displayedUnit
    -- Wo steht der grosse Rahmen, und woraus ergibt sich das? Die Lage
    -- haengt an der gemessenen Ausdehnung der Gruppe; stimmt sie nicht,
    -- steht der Rahmen zu weit aussen oder zu weit innen.
    local haupt = Cell.frames and Cell.frames.mainFrame
    local ziel = Cell.frames and Cell.frames.targetFrame
    if haupt and ziel and F.ZielBlockMasse then
        local okM, bw, bh = pcall(F.ZielBlockMasse)
        Zeile("Gruppenblock gemessen",
            okM and bw and (math.floor(bw + 0.5) .. " x " .. math.floor((bh or 0) + 0.5))
            or "-")
        local hl, ht = haupt:GetLeft(), haupt:GetTop()
        local zl, zt = ziel:GetLeft(), ziel:GetTop()
        if hl and ht and zl and zt then
            Zeile("Zielrahmen steht bei",
                math.floor(zl - hl + 0.5) .. " / " .. math.floor(zt - ht + 0.5)
                .. " (zur Ecke des Hauptrahmens)")
        end
        local lt = Cell.vars.currentLayoutTable and Cell.vars.currentLayoutTable["target"]
        if lt then
            Zeile("Seite / Mitglieder-Seite",
                tostring(lt["attachTo"]) .. " / "
                .. (lt["memberTargets"] and tostring(lt["memberSide"] or "RIGHT") or "aus"))
        end
    end

    Zeile("Einheit des Knopfes", tostring(unit))
    Zeile("Knopf gezeigt", tostring(knopf:IsShown()))
    Zeile("Knopf sichtbar", tostring(knopf:IsVisible()))
    Zeile("Attribut unit", tostring(knopf:GetAttribute("unit")))
    local st = knopf.states or {}
    Zeile("states.class", Stand(st.class))
    Zeile("states.name", Stand(st.name))
    Zeile("states.fullName", Stand(st.fullName))
    Zeile("states.isPlayer", Stand(st.isPlayer))
    Zeile("states.guid", Stand(st.guid))
    Zeile("Indikatoren bereit", tostring(knopf._indicatorsReady))

    -- Laeuft der Vollaufbau ueberhaupt, und wie weit kommt er?
    Sagen("|cffffd700Vollaufbau|r (UnitButton_UpdateAll)")
    Zeile("Durchlaeufe", tostring(knopf._laufNr or 0))
    Zeile("Stand", tostring(knopf._laufStand))
    if knopf._laufZeit then
        Zeile("letzter vollstaendig", ("vor %.1f s"):format(GetTime() - knopf._laufZeit))
    else
        Zeile("letzter vollstaendig", "nie")
    end
    Zeile("Abbruch unsichtbar", tostring(knopf._abbruchUnsichtbar or 0))
    Zeile("Aufbaufehler", knopf._lastUpdateError and ("|cffff3333" .. knopf._lastUpdateError .. "|r") or "keiner")
    Zeile("Ereignisfehler", knopf._lastEventError and ("|cffff3333" .. knopf._lastEventError .. "|r") or "keiner")
    Zeile("_updateRequired", tostring(knopf._updateRequired))

    if not unit or not UnitExists(unit) then
        Sagen("Kein Ziel -- bitte etwas anvisieren und erneut aufrufen.")
        return
    end

    Sagen("|cffffd700Einheiten-API|r (GEHEIM = vom Client verborgen)")
    Zeile("UnitName", Wert(UnitName, unit))
    Zeile("UnitLevel", Wert(UnitLevel, unit))
    Zeile("UnitCreatureType", Wert(UnitCreatureType, unit))
    Zeile("UnitCreatureFamily", Wert(UnitCreatureFamily, unit))
    Zeile("UnitClassification", Wert(UnitClassification, unit))
    Zeile("UnitIsBossMob", Wert(UnitIsBossMob, unit))
    Zeile("UnitSelectionType", Wert(UnitSelectionType, unit))
    Zeile("UnitThreatSituation", Wert(UnitThreatSituation, "player", unit))
    Zeile("UnitAffectingCombat (Ziel)", Wert(UnitAffectingCombat, unit))
    Zeile("UnitAffectingCombat (ich)", Wert(UnitAffectingCombat, "player"))
    Zeile("UnitReaction", Wert(UnitReaction, unit, "player"))
    -- Woraus sich die Balkenfarbe ergibt, und ob die Ereignisse da sind, die
    -- einen Wechsel melden koennten.
    Zeile("gemerkte Gesinnung", tostring(knopf._gesinnung))
    local fehlend = {}
    for _, e in ipairs({"UNIT_FACTION", "UNIT_THREAT_LIST_UPDATE"}) do
        if Cell.unavailableEvents and Cell.unavailableEvents[e] then
            fehlend[#fehlend+1] = e
        end
    end
    Zeile("fehlende Ereignisse", #fehlend > 0 and table.concat(fehlend, ", ") or "keine")
    Zeile("UnitIsFriend", Wert(UnitIsFriend, "player", unit))
    Zeile("UnitCanAttack", Wert(UnitCanAttack, "player", unit))
    Zeile("UnitIsPlayer", Wert(UnitIsPlayer, unit))
    Zeile("UnitIsUnit(.., player)", Wert(UnitIsUnit, unit, "player"))
    Zeile("UnitInParty", Wert(UnitInParty, unit))
    Zeile("UnitInRaid", Wert(UnitInRaid, unit))
    Zeile("UnitClassBase", Wert(UnitClassBase, unit))
    Zeile("UnitIsConnected", Wert(UnitIsConnected, unit))
    Zeile("UnitIsTapDenied", Wert(UnitIsTapDenied, unit))

    -- UnitClass liefert zwei Werte; die Marke ist die zweite.
    local ok, _, marke = pcall(UnitClass, unit)
    Zeile("UnitClass (Marke)", ok and (marke == nil and "nil"
        or (Geheim(marke) and "|cffff8800GEHEIM|r" or tostring(marke))) or "FEHLER")
    if C_ClassColor and C_ClassColor.GetClassColor and marke ~= nil then
        local ok2, farbe = pcall(C_ClassColor.GetClassColor, marke)
        if ok2 and farbe then
            Zeile("C_ClassColor -> r", Geheim(farbe.r) and "|cffff8800GEHEIM|r" or tostring(farbe.r))
        else
            Zeile("C_ClassColor", "FEHLER")
        end
    else
        Zeile("C_ClassColor", "- (API fehlt oder keine Marke)")
    end

    Sagen("|cffffd700Was am Balken steht|r")
    Zeile("gewaehlter Zweig", tostring(knopf._farbQuelle))
    Zeile("eigene Klasse", tostring(Cell.vars and Cell.vars.playerClass))
    local balken = knopf.widgets and knopf.widgets.healthBar
    if balken then
        local ok3, r, g, b, a = pcall(balken.GetStatusBarColor, balken)
        if ok3 then
            Zeile("Balkenfarbe", ("%.2f / %.2f / %.2f  (Alpha %.2f)"):format(r or 0, g or 0, b or 0, a or 0))
        else
            Zeile("Balkenfarbe", "FEHLER")
        end
    end

    Sagen("|cffffd700Indikatoren|r")
    local layout = Cell.vars and Cell.vars.currentLayoutTable
    local zAn, zGesamt, zNamen = ListeZaehlen(layout and layout["targetIndicators"])
    local gAn, gGesamt = ListeZaehlen(layout and layout["indicators"])
    if zAn then
        Zeile("Zielliste", ("%d von %d an"):format(zAn, zGesamt))
        Sagen("  " .. (#zNamen > 0 and table.concat(zNamen, ", ") or "(keiner)"))
    else
        Zeile("Zielliste", "fehlt -- Zielrahmen folgt der Gruppenliste")
    end
    if gAn then Zeile("Gruppenliste", ("%d von %d an"):format(gAn, gGesamt)) end

    for _, name in ipairs({"nameText", "unitInfo", "classification", "castBar"}) do
        local i = knopf.indicators and knopf.indicators[name]
        if i then
            local pruefe = Cell.iFuncs and Cell.iFuncs.IndikatorAktiv
            local aktiv = pruefe and pruefe(knopf, name)
            local txt = ("sichtbar=%s"):format(tostring(i:IsShown()))
            if i.text and i.text.GetText then
                local ok4, t = pcall(i.text.GetText, i.text)
                if ok4 then txt = txt .. ("  Text=%q"):format(tostring(t)) end
            end
            if aktiv ~= nil then txt = txt .. "  aktiv=" .. tostring(aktiv) end
            Zeile(name, txt)
        else
            Zeile(name, "nicht vorhanden")
        end
    end

    Sagen("Ende der Diagnose.")
end

-------------------------------------------------
-- Klickzauber-Diagnose  /cell klick
-------------------------------------------------
-- Die Eingabezeile des Chats schneidet /run bei 255 Zeichen ab -- lange
-- Messbefehle gehen dort nicht. Darum steht hier, was am Knopf wirklich
-- haengt: die gespeicherte Belegung je Satz und daneben das Attribut, das
-- der sichere Knopf dazu traegt.
local function SatzTabelle(ziel)
    local klasse = Cell.vars and Cell.vars.playerClass
    if not klasse then return nil end
    if ziel then
        return CellDB["clickCastingsTarget"] and CellDB["clickCastingsTarget"][klasse]
    end
    local kc = CellDB["clickCastings"] and CellDB["clickCastings"][klasse]
    if not kc then return nil end
    local schluessel = kc["useCommon"] and "common" or Cell.vars.playerSpecID
    return kc[schluessel], schluessel
end

-- Zu "type-shiftR" gehoeren "spell-shiftR", "action-shiftR" usw.
local function Abgeleitet(taste, art)
    return (taste:gsub("type", art, 1))
end

-- Alle Maustasten, die Cell belegen kann: <modifier>type1..5.
local MODIFIKATOREN = {"", "shift-", "ctrl-", "alt-", "ctrl-shift-",
                       "alt-shift-", "alt-ctrl-", "alt-ctrl-shift-"}

local function Zusatz(knopf, taste)
    local text = ""
    for _, art in ipairs({"spell", "action", "macrotext", "item"}) do
        local w = knopf:GetAttribute(Abgeleitet(taste, art))
        if w ~= nil then text = text .. ("  %s=%s"):format(art, tostring(w)) end
    end
    return text
end

local function KnopfZeigen(ueberschrift, knopf, tabelle)
    Sagen("|cffffd700" .. ueberschrift .. "|r")
    if not knopf then Zeile("Knopf", "nicht vorhanden") return end
    Zeile("Knopf", knopf:GetName() or "ohne Namen")
    Zeile("istZielSatz", tostring(knopf.istZielSatz))

    local imSatz = {}
    if type(tabelle) == "table" then
        for _, t in pairs(tabelle) do
            if type(t) == "table" and type(t[1]) == "string" then
                local taste = t[1]
                imSatz[taste] = true
                Zeile(taste, ("gespeichert=%s/%s  Attribut %s=%s%s")
                    :format(tostring(t[2]), tostring(t[3]), taste,
                            tostring(knopf:GetAttribute(taste)), Zusatz(knopf, taste)))
            end
        end
    else
        Zeile("Belegung", "keine im Satz")
    end

    -- Was sonst noch am Knopf haengt. Steht hier etwas, ist es Altlast:
    -- eine Taste, die der Knopf aus einem anderen Satz behalten hat.
    for _, mod in ipairs(MODIFIKATOREN) do
        for i = 1, 5 do
            local taste = mod .. "type" .. i
            local gesetzt = knopf:GetAttribute(taste)
            if gesetzt ~= nil and not imSatz[taste] then
                Zeile(taste, ("|cffff7727ALTLAST|r %s=%s%s")
                    :format(taste, tostring(gesetzt), Zusatz(knopf, taste)))
            end
        end
    end
end

-- Mausrad- und Tastaturbelegungen laufen ueber sichere Snippets. Ob der
-- Client die uebersetzen kann, wird nicht geraten, sondern versucht --
-- und zwar in drei Stufen, denn "kein Fehler" heisst noch nicht
-- "gewirkt": auf Forever nimmt der Client das Snippet an, und alles,
-- was es spaeter ausloest, scheitert in RestrictedExecution.lua.
--   1. uebersetzt  -- der Aufruf kommt ohne Fehler zurueck
--   2. gewirkt     -- ein im Snippet gesetztes Attribut steht danach da
--   3. Bindung     -- SetBindingClick im Snippet laeuft durch; genau das
--                     braucht das Mausrad
-- Der Probeknopf braucht einen Namen: SetBindingClick nimmt den Namen des
-- Klickziels, und ohne ihn meldet RestrictedFrames.lua "Invalid click
-- target name" -- ein Fehler des Tests, nicht des Clients.
local probeKnopf
local function SnippetsPruefen()
    local merker = _G.loadstring_untainted ~= nil
    if not _G.SecureHandlerExecute then return merker, false, false, false end

    local rahmen = CreateFrame("Frame", nil, nil, "SecureHandlerBaseTemplate")
    local uebersetzt = pcall(_G.SecureHandlerExecute, rahmen, "local a = 1") and true or false

    -- Dieselbe Messung, an der auch die Weiche haengt (F.SnippetsMoeglich).
    local gewirkt = F.SnippetsMoeglich and F.SnippetsMoeglich() or false

    -- Tastenbindungen lassen sich im Kampf grundsaetzlich nicht setzen;
    -- dann sagt der Versuch nichts aus.
    local bindung
    if InCombatLockdown() then
        bindung = nil
    else
        probeKnopf = probeKnopf or CreateFrame("Button", "CellSnippetProbeButton",
            nil, "SecureHandlerBaseTemplate,SecureActionButtonTemplate")
        bindung = pcall(_G.SecureHandlerExecute, probeKnopf,
            [[self:SetBindingClick(true, "MOUSEWHEELUP", self, "SCROLLUP") self:ClearBindings()]])
            and true or false
    end
    return merker, uebersetzt, gewirkt, bindung
end

function Cell.Klickdiagnose()
    Sagen("|cffffd700Klickzauber-Diagnose|r  " .. (Cell.version or "?"))

    local merker, uebersetzt, gewirkt, bindung = SnippetsPruefen()
    Zeile("loadstring_untainted", merker and "vorhanden" or "fehlt")
    Zeile("Snippet uebersetzt", uebersetzt and "ja" or "nein")
    Zeile("Snippet gewirkt", gewirkt and "|cff77ff77ja|r" or "|cffff7727nein|r")
    Zeile("Tastenbindung im Snippet",
        bindung == nil and "nicht pruefbar (Kampf)"
        or (bindung and "|cff77ff77ja|r" or "|cffff7727nein|r"))
    Zeile("Mausrad/Tastatur belegbar",
        gewirkt and "|cff77ff77ja|r" or "|cffff7727nein -- Cell sperrt sie|r")

    local gruppe, schluessel = SatzTabelle(false)
    Zeile("Gruppensatz", tostring(schluessel))
    local einKnopf
    F.IterateAllUnitButtons(function(b)
        if not einKnopf and not b.istZielSatz and b:IsShown() then einKnopf = b end
    end, true)
    KnopfZeigen("Gruppenrahmen", einKnopf, gruppe)
    KnopfZeigen("Zielrahmen", Cell.unitButtons and Cell.unitButtons.target, (SatzTabelle(true)))

    Sagen("Ende der Diagnose.")
end

-------------------------------------------------
-- Auren-Diagnose  /cell auren
-------------------------------------------------
-- Im Kampf zeichnet nicht Cell, sondern Blizzards Aurencontainer. Der
-- filtert nach Kennung. Hier steht, WELCHE Kennungen er bekommen hat --
-- und was die API gerade ueber Ersetzungen sagt.
local function Kennungen(menge)
    if type(menge) ~= "table" then return "-", 0 end
    local liste, n = {}, 0
    for id in pairs(menge) do
        n = n + 1
        if n <= 12 then liste[#liste + 1] = tostring(id) end
    end
    table.sort(liste)
    local text = table.concat(liste, " ")
    if n > 12 then text = text .. " ... (" .. n .. ")" end
    return text, n
end

-- Der Chat liest "|R" als Ende einer Farbe. Ein Filterstring wie
-- "HARMFUL|RAID" kaeme sonst als "HARMFULAID" an.
local function Sichtbar(text)
    return (tostring(text):gsub("|", "||"))
end

-- "/cell auren 17 indicator1": die Kennung, nach der gesucht wird, und
-- optional eine Art, auf die die Ausgabe eingegrenzt wird.
function Cell.Aurendiagnose(rest)
    Sagen("|cffffd700Auren-Diagnose|r  " .. (Cell.version or "?"))
    local suchId, nurArt
    for wort in tostring(rest or ""):gmatch("%S+") do
        local zahl = tonumber(wort)
        if zahl then suchId = zahl else nurArt = wort:lower() end
    end

    -- Was sagt die API gerade? Beim Laden kann sie noch nichts wissen.
    if suchId then
        local ersatz, name = "-", ""
        if F.ErsetzenderZauber then
            local e, n = F.ErsetzenderZauber(suchId)
            if e then ersatz, name = tostring(e), " (" .. tostring(n) .. ")" end
        end
        Zeile("Ersatz fuer " .. suchId, ersatz .. name)
    end

    local A = Cell.auraNative
    if not (A and A._behaelter) then
        Sagen("Kein nativer Aurencontainer auf diesem Client.")
        return
    end

    -- Erst sammeln: Container mit Einheit zuerst, denn nur die zeichnen
    -- gerade etwas. Die ohne Einheit sind Rahmen auf Vorrat und werden
    -- nur gezaehlt.
    local mitEinheit, ohne, gesamt = {}, 0, 0
    local jeArt = {}
    for _, c in pairs(A._behaelter) do
        gesamt = gesamt + 1
        local art = tostring(c._cellArt)
        jeArt[art] = (jeArt[art] or 0) + 1
        local knopf = c._cellButton
        local einheit = knopf and knopf.states and knopf.states.displayedUnit
        if not nurArt or art:lower():find(nurArt, 1, true) then
            if einheit then
                mitEinheit[#mitEinheit + 1] = {art = art, einheit = tostring(einheit), c = c}
            else
                ohne = ohne + 1
            end
        end
    end
    table.sort(mitEinheit, function(a, b)
        if a.einheit == b.einheit then return a.art < b.art end
        return a.einheit < b.einheit
    end)

    local gezeigt = 0
    for _, e in ipairs(mitEinheit) do
        local c = e.c
        local text, n = Kennungen(c._cellIds)
        local treffer = ""
        if suchId and type(c._cellIds) == "table" then
            treffer = c._cellIds[suchId] and "  |cff77ff77<- " .. suchId .. " drin|r"
                or "  |cffff7727<- " .. suchId .. " FEHLT|r"
        end
        Zeile(e.art, ("%s  Filter=%s  Kennungen=%d  %s%s")
            :format(e.einheit, Sichtbar(c._cellFilter), n, text, treffer))
        gezeigt = gezeigt + 1
        if gezeigt >= 20 then
            Sagen("  ... weitere mit Einheit ausgelassen")
            break
        end
    end
    if gezeigt == 0 then Sagen("Kein Container mit Einheit.") end
    Zeile("Container gesamt", gesamt .. " (ohne Einheit: " .. ohne .. ")")
    local arten = {}
    for art, n in pairs(jeArt) do arten[#arten + 1] = art .. "=" .. n end
    table.sort(arten)
    Zeile("je Art", table.concat(arten, "  "))

    Sagen("Ende der Diagnose.")
end
