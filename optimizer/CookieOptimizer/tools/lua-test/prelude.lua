-- Stubs of the game for the Lua tests (Lua 5.1, like the game's Kahlua). No game needed.
T_NOW = 1000000          -- the fake clock (ms); tests move it
T_FAILS, T_OKS = 0, 0
function check(ok, what)
    if ok then T_OKS = T_OKS + 1 else T_FAILS = T_FAILS + 1 end
    print((ok and "  ok   " or "  FAIL ") .. what)
end
function getTimestampMs() return T_NOW end
IS_SERVER = false
function isServer() return IS_SERVER end
function isClient() return true end
GAME_SPEED = 1
function getGameSpeed() return GAME_SPEED end
SandboxVars = { CookieSlicer = {} }

-- Events.<Name>.Add / .Remove like the game's: a table per event with the two functions
local function newEvent()
    local list = {}
    local ev = {}
    ev.Add = function(fn) list[#list + 1] = fn end
    ev.Remove = function(fn)
        for i = #list, 1, -1 do if list[i] == fn then table.remove(list, i) end end
    end
    ev._list = list
    -- the game calls every handler in order; an error in one is logged and the next still runs
    ev._fire = function(a, b, c, d)
        local snapshot = {}
        for i, fn in ipairs(list) do snapshot[i] = fn end
        local errors = 0
        for _, fn in ipairs(snapshot) do
            local ok, err = pcall(fn, a, b, c, d)
            if not ok then errors = errors + 1; ev._lastError = err end
        end
        return errors
    end
    return ev
end
Events = setmetatable({}, { __index = function(t, k) local e = newEvent(); rawset(t, k, e); return e end })

-- files in Zomboid/Lua
FILES = {}
function getFileWriter(name, create, append)
    local buf = {}
    return { write = function(self, s) buf[#buf + 1] = s end,
             writeln = function(self, s) buf[#buf + 1] = s .. "\n" end,
             close = function(self) FILES[name] = table.concat(buf) end }
end
function getFileReader(name, create)
    local s = FILES[name]
    if not s then return nil end
    local lines, i = {}, 0
    for l in string.gmatch(s, "([^\n]*)\n?") do lines[#lines + 1] = l end
    return { readLine = function(self) i = i + 1; return lines[i] end, close = function(self) end }
end

-- getText: the real texts of the mod (TEXTS is filled by the runner from Translate/<lang>/UI.json)
TEXTS = TEXTS or {}
MISSING_TEXT = {}
function getText(key, a, b, c, d)
    local s = TEXTS[key]
    if not s then MISSING_TEXT[#MISSING_TEXT + 1] = key; return key end
    local args = { a, b, c, d }
    -- like the game: %1..%4 are the arguments, %% is one percent sign
    return (string.gsub(s, "%%([%d%%])", function(n)
        if n == "%" then return "%" end
        return tostring(args[tonumber(n)] or ("%" .. n))
    end))
end
