-- Cookie Slicer (client): the key that opens the window in game (mod 1.7.1).
-- Loaded before CookieSlicer_UI.lua, which listens for the key and draws the window.
-- Copyright (c) AKA / Cookie Cheetah. See workshop.txt for the license.
if isServer() then return end

local CS = CookieSlicer
if not CS then return end

-- Options > Mods > Cookie Slicer: the key. End since mod 1.7.1: the game uses F1-F6, F10, F11,
-- Project A-Life F8-F10, Insert, Home, Page Up / Down; F12 is Steam's screenshot key. The game
-- sends no key events to mods while the player types, so End in a text box does not open it.
CS.KEY_DEFAULT = Keyboard.KEY_END
CS.KEY_OLD = Keyboard.KEY_F8 -- the default up to 1.7.0
if PZAPI and PZAPI.ModOptions then
    local opts = PZAPI.ModOptions:create("CookieSlicer", "Cookie Slicer")
    CS.keyOption = opts:addKeyBind("openKey", getText("UI_CookieSlicer_Key"), CS.KEY_DEFAULT)
end

function CS.openKey()
    local k = CS.keyOption and CS.keyOption:getValue()
    if type(k) ~= "number" then k = CS.KEY_DEFAULT end
    return k
end

-- once per player: a saved key that is still the old default (F8) moves to the new one, and the
-- "press <key>" note shows again in game. A key the player chose themselves is left alone.
function CS.moveOldKey()
    if (tonumber(CS.settings.keymove) or 0) >= 1 then return false end
    CS.settings.keymove = 1
    local moved = false
    local o = CS.keyOption
    if o and o:getValue() == CS.KEY_OLD then
        pcall(function()
            o:setValue(CS.KEY_DEFAULT)
            PZAPI.ModOptions:save()
        end)
        moved = o:getValue() == CS.KEY_DEFAULT
        if moved then CS.settings.keyhint = 0 end
    end
    CS.saveSettings()
    return moved
end
