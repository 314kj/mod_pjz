-- Stubs of the game's UI for test_ui.lua and render_ui.py (on top of prelude.lua): ISPanel
-- records what the window draws, the real client files of the mod are loaded on it, and
-- UI_SCENE(name) puts the game in a state (main menu, in game with a problem, all fine ...).
DRAWS = {}
UIFont = { Small = "Small", Medium = "Medium", Large = "Large", Massive = "Massive" }
FONT_H = { Small = 16, Medium = 20, Large = 26, Massive = 48 }
FONT_W = { Small = 7, Medium = 9, Large = 12, Massive = 24 }

-- letters, not bytes: Thai is 3 bytes a letter, and the marks above / below a letter take no room
local function letters(s)
    local n, i, len = 0, 1, #s
    while i <= len do
        local b = string.byte(s, i)
        if b < 128 then
            n, i = n + 1, i + 1
        elseif b < 224 then
            n, i = n + 1, i + 2
        elseif b < 240 then
            local b2, b3 = string.byte(s, i + 1) or 0, string.byte(s, i + 2) or 0
            local mark = b == 224 and ((b2 == 184 and (b3 == 177 or (b3 >= 180 and b3 <= 186))) or (b2 == 185 and b3 >= 135 and b3 <= 142))
            if not mark then n = n + 1 end
            i = i + 3
        else
            n, i = n + 1, i + 4
        end
    end
    return n
end

MEASURE = nil -- render_ui.py puts a real font's measure here
local TM = {
    getFontHeight = function(self, f) return FONT_H[f] or 16 end,
    MeasureStringX = function(self, f, s)
        s = tostring(s)
        if MEASURE then return MEASURE(f, s) end
        return letters(s) * (FONT_W[f] or 7)
    end,
}
function getTextManager() return TM end

SCREEN_W, SCREEN_H = 1920, 1080
MOUSE_X, MOUSE_Y = -1000, -1000
local CORE = setmetatable({
    getScreenWidth = function() return SCREEN_W end,
    getScreenHeight = function() return SCREEN_H end,
}, { __index = function() return function() return nil end end }) -- any other option of the game: nil
function getCore() return CORE end
PLAYER = nil
function getPlayer() return PLAYER end
Keyboard = { KEY_END = 207, KEY_F8 = 66, getKeyName = function(k) return k == 207 and "End" or ("Key" .. tostring(k)) end }
CLIP = nil
Clipboard = { setClipboard = function(s) CLIP = s end }
function require() end

UI_LIST = {}
ISPanel = {}
ISPanel.__index = ISPanel
function ISPanel:derive(name)
    local o = {}
    setmetatable(o, self)
    self.__index = self
    o.Type = name
    return o
end
function ISPanel:new(x, y, w, h)
    local o = { x = x, y = y, width = w, height = h, visible = true }
    setmetatable(o, self)
    self.__index = self
    return o
end
function ISPanel:initialise() end
function ISPanel:addToUIManager() UI_LIST[self] = true end
function ISPanel:removeFromUIManager() UI_LIST[self] = nil end
function ISPanel:bringToTop() end
function ISPanel:setVisible(v) self.visible = v end
function ISPanel:isVisible() return self.visible end
function ISPanel:setX(v) self.x = v end
function ISPanel:setY(v) self.y = v end
function ISPanel:setWidth(v) self.width = v end
function ISPanel:setHeight(v) self.height = v end
function ISPanel:getMouseX() return MOUSE_X - self.x end
function ISPanel:getMouseY() return MOUSE_Y - self.y end
function ISPanel:setCapture() end
local function rec(t) DRAWS[#DRAWS + 1] = t end
function ISPanel:render()
    local b, e = self.backgroundColor, self.borderColor
    rec({ k = "rect", x = 0, y = 0, w = self.width, h = self.height, a = b.a, r = b.r, g = b.g, b = b.b })
    rec({ k = "border", x = 0, y = 0, w = self.width, h = self.height, a = e.a, r = e.r, g = e.g, b = e.b })
end
function ISPanel:drawRect(x, y, w, h, a, r, g, b) rec({ k = "rect", x = x, y = y, w = w, h = h, a = a, r = r, g = g, b = b }) end
function ISPanel:drawRectBorder(x, y, w, h, a, r, g, b) rec({ k = "border", x = x, y = y, w = w, h = h, a = a, r = r, g = g, b = b }) end
function ISPanel:drawText(s, x, y, r, g, b, a, font)
    rec({ k = "text", s = tostring(s), x = x, y = y, r = r, g = g, b = b, a = a, font = font, w = TM:MeasureStringX(font, s) })
end
function ISPanel:drawTextCentre(s, x, y, r, g, b, a, font)
    local w = TM:MeasureStringX(font, s)
    rec({ k = "text", s = tostring(s), x = x - w / 2, y = y, r = r, g = g, b = b, a = a, font = font, w = w })
end
function ISPanel:drawTextureScaled(tex, x, y, w, h, a, r, g, b)
    rec({ k = "tex", name = tex.name, x = x, y = y, w = w, h = h, a = a, r = r, g = g, b = b })
end
-- a texture exists only when its file is in the mod (MISSING_TEX lists the others)
MISSING_TEX = {}
function getTexture(path)
    local f = io and io.open and io.open(MOD_LUA .. "/../../" .. path, "rb")
    if f then f:close() end
    if io and io.open and not f then MISSING_TEX[#MISSING_TEX + 1] = path; return nil end
    return { name = string.match(path, "([^/]+)%.png$") }
end
function ISPanel:setStencilRect(x, y, w, h) rec({ k = "clip", x = x, y = y, w = w, h = h }) end
function ISPanel:clearStencilRect() rec({ k = "unclip" }) end

SENT = {}
function sendClientCommand(player, module, command, args) SENT[#SENT + 1] = command end

-- the mod's own client files, the real ones (the game's options all answer nil here)
-- in the game's order (Join.lua pulls the window in early with require)
for _, f in ipairs({ "Core", "Errors", "Health", "UI", "Heavy", "Key", "Look", "Shader", "Texts", "Tune" }) do
    dofile(MOD_LUA .. "/client/CookieSlicer_" .. f .. ".lua")
end
local CS = CookieSlicer

local function helper(more)
    local pc = { fresh = true, present = true, helper = "1.8.0", join_fast = "1", heap_live_mb = "3300", heap_used_mb = "3600", heap_max_mb = "6144",
        heap_committed_mb = "4600", heap_recommend_mb = "6144", heap_safe_mb = "10240", heap_peak_mb = "3900", soft_max_mb = "5000",
        ram_free_mb = "6250", ram_total_mb = "16300", cpu_total = "41", main_thread = "63",
        speed_classes = "3", speed_now = "1", speed_next = "1", speed_ev_fast = "97", speed_ev_searched = "100", speed_err_cut = "1204",
        speed_main = "1", speed_ent_fast = "8310", smooth_classes = "2", chunk_ms = "4", zombies3d = "510", chunks_done = "2140",
        chunks_waited = "312", ramsave_now = "1", ramsave_next = "1", stall_watch = "on", stalls = "0", gc = "ZGC", gc_next = "default",
        gc_ms_per_min = "120", logo_skip = "on", logo_next = "1", boot_ms = "8400", rec = "idle" }
    for k, v in pairs(more or {}) do pc[k] = v end
    return pc
end

-- name: "menu" (main menu, no helper) | "fine" (in game, all well) | "ram" (in game: game RAM
-- almost full, a mod raising errors, freezes) | "other" (another optimizer runs too) | "admin"
function UI_SCENE(name)
    if CookieSlicerWindow.instance then CookieSlicerWindow.instance:onClose() end
    if CookieSlicerMini.instance then CookieSlicerMini.hide() end
    PLAYER = name ~= "menu" and { setHaloNote = function() end } or nil
    CS.fps = { n = 0, avg = 0, min = 0 }
    CS.pc = { fresh = false, present = false }
    CS.errors = { total = 0, perMin = 0, spam = false }
    CS.measure, CS.speedAsked, CS.ramsaveAsked, CS.keepAsked, CS.gcAsked, CS.logoAsked, CS.heapPick = nil, nil, nil, nil, nil, nil, nil
    CookiePace = nil
    CookieMinuteSpread = { stats = function() return { wrapped = 19, waited = 44, calls = 310, worstMs = 38 } end }
    CS.settings.mini, CS.settings.page = 0, "ov"
    -- the game's options (nil in the stub core): "Balanced" is chosen, three options are on
    local on = { tiered = true, clothes = true, uifps = true }
    CS.tuneIsGood = function(item) return on[item.id] == true end
    CS.tuneToggle = function(id) on[id] = not on[id]; return false end
    CS.tuneCurrentPreset = function() return "balanced" end
    CS.tuneEstimate = function() return { changed = true, saving = 0.2 } end
    CS.tuneRemaining = function() return 0 end
    if name == "menu" then return end
    CS.fps = { n = 60, avg = 58, min = 49 }
    CS.pc = helper()
    if name == "ram" then
        CS.fps = { n = 60, avg = 47, min = 21 }
        CS.pc = helper({ heap_live_mb = "5430", heap_used_mb = "5600", heap_recommend_mb = "8192", heap_peak_mb = "5530", stalls = "6",
            stall_worst_ms = "1800", stall_total_ms = "5100", stall_last_ms = "900", stall_last_mod = "java:IsoChunk.load",
            stall_top = "-:4:3900,SomeMod:2:1200" })
        CS.errors = { total = 1412, perMin = 240, spam = true, top = { mod = "LifestyleHobbies", file = "LSHobbies.lua", line = 412 } }
        CS.measure = { before = 39, after = 47, mainBefore = 82 }
    elseif name == "other" then
        CS.pc = helper({ others = "chad", others_keep = "0", aside = "speed,smooth,loadbox,logo", helper = "1.6.0" })
    elseif name == "admin" then
        CookiePace = { isAdmin = function() return true end, wantProbe = function() end, adminOff = false, sandboxOn = true,
            LIST = { { mod = "A", file = "a.lua", line = 10 } }, paced = {}, on = true, active = false, frameMs = 16,
            rate = { near = 10, seen = 20, unseen = 30, crowd = 0 }, probe = { last = { runs = 30, skips = 70 } },
            EVERY_SEEN = 3, EVERY_UNSEEN = 7, EVERY_CROWD = 15, zombies = 60, crowd = false, setAdminOff = function() end }
    end
end

-- the Heavy mods tab: puts made-up measurements in place (after UI_SCENE). state: "off" |
-- "armed" | "early" | "quiet" | "me" | "cmp" | "cmpnone" | "server" | "srvoff" | "srvarmed" | "srvnone"
function UI_HEAVY(state)
    if T_NOW < 1e12 then T_NOW = 1797940000000 end -- a real date
    local H = CS.heavy
    for _, k in ipairs({ "mine", "armAt", "srv", "srvAt", "askAt", "waitFrom", "sel", "kept", "base", "baseRead", "before" }) do H[k] = nil end
    H.seg = "me"
    FILES["CookieSlicer_measure_client.txt"], FILES["CookieSlicer_heavy_base.txt"] = nil, nil
    CookieProfiler, getActivatedMods = nil, nil
    if state == "off" then return end
    if state == "armed" then FILES["CookieSlicer_measure_client.txt"] = "once\n"; return end
    local function mod(n, ms, mx, ev, sl) return { n = n, w = "", ms = ms, mx = mx, mv = ms * 0.7, st = ms * 0.3, ev = ev, sl = sl or 0 } end
    if string.sub(state, 1, 3) == "srv" or state == "server" then
        H.seg = "server"
        if state == "srvnone" then H.waitFrom, H.askAt = T_NOW - 9000, T_NOW; return end
        local a = { on = state == "server", armed = state == "srvarmed", online = 4 }
        if a.on then
            a.view = { sec = 720, frames = 7056, ms = 345000, restN = 44, restMs = 21000, slowN = 3, slowMs = 250, move = 0, stand = 720,
                mods = { mod("NPC mod", 148000, 180, "OnTick", 2), mod("Animals mod", 77000, 90, "OnTick", 1), mod("Shop mod", 42000, 60, "OnClientCommand"),
                    mod("Car mod", 28000, 30, "EveryOneMinute"), mod("Map mod", 9000, 20, "LoadGridsquare"), mod("Bag mod", 7000, 12, "OnFillContainer"),
                    mod("Weather mod", 5000, 8, "EveryTenMinutes"), mod("Radio mod", 4000, 8, "EveryTenMinutes") },
                players = { { n = "Player A", c = 4080, ms = 108, top = "ShopMod" }, { n = "Player B", c = 1440, ms = 36, top = "X" },
                    { n = "Player C", c = 1140, ms = 24, top = "X" }, { n = "Player D", c = 720, ms = 12, top = "X" } } }
        end
        H.askAt = T_NOW
        Events.OnServerCommand._fire("CookieSlicerHeavy", "status", a)
        return
    end
    local strip = {}
    for i = 1, 60 do strip[i] = 18 + (i * 7) % 13 end
    strip[20], strip[34], strip[52] = 120, 180, 310
    local v = { sec = 720, frames = 33840, ms = 330000, restN = 0, restMs = 0, slowN = 3, slowMs = 100, move = 300, stand = 420, strip = strip,
        mods = { mod("NPC mod", 100800, 240, "OnZombieUpdate", 1), mod("Animals mod", 64800, 60, "OnTick", 1), mod("vanilla", 50000, 9, "class render"),
            mod("Car mod", 43200, 30, "OnTick", 1), mod("Map mod", 28800, 30, "LoadGridsquare"), mod("Bag mod", 21600, 12, "class render"),
            mod("Weather mod", 14400, 8, "EveryTenMinutes"), mod("Radio mod", 6400, 8, "EveryTenMinutes") },
        slow = { { ago = 24, ms = 310, mods = { { n = "NPC mod", ms = 240 }, { n = "Animals mod", ms = 60 } } }, { ago = 78, ms = 180, mods = { { n = "Car mod", ms = 90 } } },
            { ago = 120, ms = 120, mods = {} } } }
    if state == "early" then v.sec, v.frames, v.mods, v.slow, v.slowN = 12, 500, {}, {}, 0 end
    if state == "early" or state == "quiet" then strip[20], strip[34], strip[52] = 20, 20, 20 end
    if state == "quiet" then
        for _, m in ipairs(v.mods) do m.ms = m.ms / 10 end
        v.slow, v.slowN = {}, 0
    end
    CookieProfiler = { side = "client", view = function() return v end, reset = function() v.sec = 0 end }
    getActivatedMods = function()
        local l = { "\\ZombieBuddy", "\\IBProfiler", "\\CookieSlicer", "\\A" }
        return { size = function() return #l end, get = function(self, i) return l[i + 1] end }
    end
    if string.sub(state, 1, 3) == "cmp" then
        H.seg = "cmp"
        if state == "cmp" then
            FILES["CookieSlicer_heavy_base.txt"] = "at=" .. string.format("%.0f", T_NOW - 2 * 86400000) .. "\nfps=39.0\nmod=22.00 NPC mod\nmod=9.00 Animals mod\nmod=4.00 Car mod\nmod=7.00 Old mod\n"
        end
    end
end
