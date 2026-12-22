-- the key that opens Cookie Slicer in game (mod 1.7.1): End by default, a saved F8 moves once
print("open key")
Keyboard = Keyboard or {}
Keyboard.KEY_END, Keyboard.KEY_F8, Keyboard.KEY_K = 207, 66, 37
local saves, settingsSaves = 0, 0
local opt = { v = nil }
function opt:getValue() return self.v end
function opt:setValue(v) self.v = v end
PZAPI = { ModOptions = {
    create = function() return { addKeyBind = function(_, id, name, default) opt.v, opt.name, opt.default = default, name, default; return opt end } end,
    save = function() saves = saves + 1 end } }
CookieSlicer = { settings = {}, saveSettings = function() settingsSaves = settingsSaves + 1 end }
local CS = CookieSlicer
dofile(MOD_LUA .. "/client/CookieSlicer_Key.lua")
check(opt.default == 207 and CS.openKey() == 207 and opt.name ~= nil and opt.name ~= "UI_CookieSlicer_Key", "K1 a new player: End, with its name in the options (" .. tostring(opt.name) .. ")")
check(CS.moveOldKey() == false and CS.settings.keymove == 1 and saves == 0 and CS.openKey() == 207, "K2 nothing to move for a new player")
CS.settings = { keyhint = 1 }
opt.v = 66
check(CS.moveOldKey() == true and CS.openKey() == 207 and saves == 1 and CS.settings.keyhint == 0 and CS.settings.keymove == 1,
    "K3 a player whose saved key is still F8: moved to End once, saved, the 'press End' note shows again")
opt.v = 66
check(CS.moveOldKey() == false and CS.openKey() == 66 and saves == 1, "K4 choosing F8 again afterwards is kept")
CS.settings = {}
opt.v = 37
check(CS.moveOldKey() == false and CS.openKey() == 37 and saves == 1, "K5 a key the player chose themselves is left alone")
CS.settings = {}
opt.v = 66
PZAPI.ModOptions.save = function() error("disk full") end
check(pcall(CS.moveOldKey) and CS.settings.keymove == 1, "K6 saving fails: no error reaches the game, not tried again")
CS.keyOption = nil
check(CS.openKey() == 207, "K7 no options screen: End")
