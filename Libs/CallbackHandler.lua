local addonName, Cell = ...

local callbacks = {}

function Cell.RegisterCallback(eventName, onEventFuncName, onEventFunc)
    if not callbacks[eventName] then callbacks[eventName] = {} end
    callbacks[eventName][onEventFuncName] = onEventFunc
end

function Cell.UnregisterCallback(eventName, onEventFuncName)
    if not callbacks[eventName] then return end
    callbacks[eventName][onEventFuncName] = nil
end

function Cell.UnregisterAllCallbacks(eventName)
    if not callbacks[eventName] then return end
    callbacks[eventName] = nil
end

function Cell.Fire(eventName, ...)
    if not callbacks[eventName] then return end

    -- Forever: Bisher lief hier ein ungeschuetztes onEventFunc(...). Ein einziger
    -- fehlschlagender Rueckruf brach damit die GANZE Kette ab -- alle noch nicht
    -- aufgerufenen Rueckrufe desselben Ereignisses wurden uebersprungen.
    -- Da pairs() keine feste Reihenfolge hat, traf es bei jedem Laden andere:
    -- mal blieb die Frame-Position ungesetzt, mal die Optionen, mal die
    -- Belegungen -- obwohl alles korrekt in der Datenbank stand.
    -- Jeder Rueckruf laeuft jetzt einzeln; Fehler werden gesammelt statt
    -- den Rest mitzureissen.
    for onEventFuncName, onEventFunc in pairs(callbacks[eventName]) do
        local ok, err = pcall(onEventFunc, ...)
        if not ok then
            Cell.callbackErrors = Cell.callbackErrors or {}
            local key = tostring(eventName) .. " / " .. tostring(onEventFuncName)
            Cell.callbackErrors[key] = (Cell.callbackErrors[key] or 0) + 1
            if Cell.callbackErrors[key] <= 3 then
                print(("|cffff6600Cell:|r Rueckruf |cffffff00%s|r fehlgeschlagen: %s")
                    :format(key, tostring(err)))
            end
        end
    end
end