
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

local function KnopfZeigen(ueberschrift, knopf, tabelle)
    Sagen("|cffffd700" .. ueberschrift .. "|r")
    if not knopf then Zeile("Knopf", "nicht vorhanden") return end
    Zeile("Knopf", knopf:GetName() or "ohne Namen")
    Zeile("istZielSatz", tostring(knopf.istZielSatz))
    if type(tabelle) ~= "table" then Zeile("Belegung", "keine") return end
    for _, t in pairs(tabelle) do
        if type(t) == "table" and type(t[1]) == "string" then
            local taste = t[1]
            local gesetzt = knopf:GetAttribute(taste)
            local text = ("gespeichert=%s/%s  Attribut %s=%s")
                :format(tostring(t[2]), tostring(t[3]), taste, tostring(gesetzt))
            for _, art in ipairs({"spell", "action", "macrotext", "item"}) do
                local w = knopf:GetAttribute(Abgeleitet(taste, art))
                if w ~= nil then text = text .. ("  %s=%s"):format(art, tostring(w)) end
            end
            Zeile(taste, text)
        end
    end
end

function Cell.Klickdiagnose()
    Sagen("|cffffd700Klickzauber-Diagnose|r  " .. (Cell.version or "?"))

    local platz = F.AssistentenPlatz and F.AssistentenPlatz()
    Zeile("Assistent moeglich", tostring(F.AssistentMoeglich and F.AssistentMoeglich()))
    Zeile("Assistenten-Platz", tostring(platz))
    if platz then
        local art, kennung, unterart = "-", "-", "-"
        local ok, a, b2, c = pcall(GetActionInfo, platz)
        if ok then art, kennung, unterart = tostring(a), tostring(b2), tostring(c) end
        Zeile("GetActionInfo(Platz)", art .. " / " .. kennung .. " / " .. unterart)
    end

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
