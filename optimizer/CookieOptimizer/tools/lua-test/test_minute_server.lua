print("minute spread on the dedicated server")
IS_SERVER = true
dofile(MOD_LUA .. "/shared/03_CookieMinuteSpread.lua")
local f = function() end
Events.EveryOneMinute.Add(f)
check(CookieMinuteSpread == nil and Events.EveryOneMinute._list[1] == f, "M13 dedicated server: the file does nothing")
