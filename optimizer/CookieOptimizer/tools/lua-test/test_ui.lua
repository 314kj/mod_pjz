-- the window since mod 1.8.0 (tabs on top, one size, scrolling, mini bar): the real
-- CookieSlicer_UI.lua drawn on stubs of the game's UI (ui_stubs.lua)
print("window")
dofile(TEST_DIR .. "/ui_stubs.lua")
local CS = CookieSlicer
local W = CookieSlicerWindow

local function open(scene, sw, sh)
    SCREEN_W, SCREEN_H = sw or 1920, sh or 1080
    UI_SCENE(scene)
    W.toggle()
    return W.instance
end
local function draw(w, page)
    if page then w.page = page end
    MOUSE_X, MOUSE_Y = -1000, -1000
    w:render()
    DRAWS = {}
    w:render()
end
local function hitOf(w, fn, arg)
    for _, h in ipairs(w.hits) do
        if h.fn == fn and (arg == nil or h.arg == arg) then return h end
    end
end
local function click(w, fn, arg)
    local h = hitOf(w, fn, arg)
    if not h then return false end
    w:onMouseDown(h.x + 1, h.y + 1)
    w:onMouseUp(h.x + 1, h.y + 1)
    return true
end
local function drew(text)
    for _, d in ipairs(DRAWS) do
        if d.k == "text" and string.find(d.s, text, 1, true) then return true end
    end
    return false
end

local w = open("fine")
check(w.width == 1040 and w.height == 640, "U1 1920 x 1080: the window is 1040 x 640 (was up to 1780 wide)")
w = open("fine", 1366, 768)
check(w.width <= 1366 - 40 and w.height <= 768 - 40, "U2 1366 x 768: it fits the screen (" .. w.width .. " x " .. w.height .. ")")
w = open("fine", 2560, 1440)
check(w.F.body == UIFont.Medium and w.width <= 2560 - 40, "U3 2560 x 1440: the bigger text, still on the screen (" .. w.width .. " x " .. w.height .. ")")

-- every tab in every state: no error, nothing drawn past the window's sides, every text exists
local bad, n = {}, 0
for _, size in ipairs({ { 1920, 1080 }, { 1366, 768 } }) do
    for _, scene in ipairs({ "menu", "fine", "ram", "other", "admin" }) do
        w = open(scene, size[1], size[2])
        for _, page in ipairs({ "ov", "smooth", "heavy", "ram", "shader", "check", "about", "admin" }) do
            local ok, err = pcall(draw, w, page)
            n = n + 1
            if not ok then bad[#bad + 1] = scene .. "/" .. page .. ": " .. tostring(err) end
            for _, d in ipairs(DRAWS) do
                if d.k == "text" and (d.x < 0 or d.x + d.w > w.width + 1) then
                    bad[#bad + 1] = scene .. "/" .. page .. " " .. size[1] .. ": text past the edge: " .. d.s
                end
            end
        end
    end
end
check(#bad == 0, "U4 " .. n .. " views (5 states x 8 tabs x 2 screens) draw, no text past the window's sides" .. (bad[1] and (": " .. bad[1]) or ""))
check(#MISSING_TEXT == 0, "U5 every text the window asks for exists" .. (MISSING_TEXT[1] and (": " .. MISSING_TEXT[1]) or ""))

-- overview: the top line says what is wrong, the button fixes it
w = open("ram")
draw(w, "ov")
check(drew(getText("UI_CookieSlicer_Ov_T_ram_heap")) and hitOf(w, W.onFix, 8192) ~= nil, "U6 game RAM almost full: the top line says so and offers the 8 GB button")
FILES = {}
click(w, W.onFix, 8192)
check(string.find(FILES["CookieSlicer_request.txt"] or "", "heap_mb=8192", 1, true) ~= nil, "U7 the button asks the helper for 8 GB")
w = open("fine")
draw(w, "ov")
check(drew(getText("UI_CookieSlicer_Ov_T_fine")) and hitOf(w, W.onFix) == nil, "U8 all well: says so, no button")
w = open("menu")
draw(w, "ov")
check(drew(getText("UI_CookieSlicer_Ov_T_menu")) and not drew(getText("UI_CookieSlicer_Mini")), "U9 main menu: 'not in a game yet', no mini bar button")
check(W.overviewKey("tune", false) == "menu" and W.overviewKey("ram_pc", false) == "ram_pc" and W.overviewKey("tune", true) == "tune",
    "U10 on the main menu only what the PC itself shows is reported")
local word, warn = W.gaugeWord("ram", { heap_live_mb = "5430", heap_max_mb = "6144" })
local word2, warn2 = W.gaugeWord("main", { main_thread = "63" })
check(warn == true and warn2 == false and word ~= word2 and W.gaugeWord("cpu", {}) == nil, "U11 the word under a gauge: a warning when almost full, none without a number")

-- tabs
w = open("fine")
draw(w)
local tabs = 0
for _, h in ipairs(w.hits) do if h.fn == W.onPage then tabs = tabs + 1 end end
check(tabs >= 6 and hitOf(w, W.onPage, "admin") == nil, "U12 six tabs for a player, no Admin tab")
click(w, W.onPage, "ram")
check(w.page == "ram" and CS.settings.page == "ram", "U13 a click on a tab opens it and it is remembered")
w = open("admin")
draw(w)
check(hitOf(w, W.onPage, "admin") ~= nil, "U14 an admin in game gets the Admin tab")
click(w, W.onPage, "admin")
draw(w)
check(w.page == "admin" and CS.settings.page ~= "admin" and drew(getText("UI_CookieSlicer_Pace_switch")), "U15 it shows the admin switches and is not remembered")
UI_SCENE("fine")
CS.settings.page = "speed"
W.toggle()
check(W.instance.page == "smooth", "U16 a page saved by 1.7.1 (Speed Slicer) opens the tab that has its content")
UI_SCENE("fine")
CS.settings.page = "admin"
W.toggle()
draw(W.instance)
check(W.instance.page == "ov", "U17 a player never lands on the Admin tab")

-- rows
w = open("fine")
draw(w, "smooth")
FILES = {}
check(click(w, W.onSpeed, false) and string.find(FILES["CookieSlicer_request.txt"] or "", "speed=0", 1, true) ~= nil, "U18 the 'Faster game' row is a switch (off asks the helper)")
check(click(w, W.onLogo, false) and string.find(FILES["CookieSlicer_request.txt"] or "", "logo=0", 1, true) ~= nil, "U19 'Skip the logos' is a switch now")
check(hitOf(w, W.onToggle, "lighting") ~= nil and hitOf(w, W.onZombies3d, 300) ~= nil and hitOf(w, W.onPreset, "smooth") ~= nil,
    "U20 the levels, the game's options and zombies in 3D are all there")
local h = hitOf(w, W.onSpeed, false) or hitOf(w, W.onSpeed, true)
MOUSE_X, MOUSE_Y = w.x + h.x + 20, w.y + h.y + 4
DRAWS = {}
w:render()
local note = "(event" -- a piece of the long explanation that the short line does not have
check(drew(note), "U21 the long explanation shows under the mouse, not on the page")
MOUSE_X, MOUSE_Y = -1000, -1000
DRAWS = {}
w:render()
check(not drew(note), "U22 and is gone when the mouse leaves")

-- scrolling
w = open("ram", 1366, 768)
draw(w, "smooth")
check(w.maxScroll > 0, "U23 a tab with more than fits can scroll (" .. w.maxScroll .. " px)")
local top = w.headH + 2 + w.tabH
local outside = 0
for _, hh in ipairs(w.hits) do
    if hh.y >= top + 1 and (hh.y < top or hh.y + hh.h > w.height) then outside = outside + 1 end
end
check(outside == 0, "U24 rows scrolled out of view do not take clicks")
w:onMouseWheel(1)
local s1 = w.scroll.smooth
w:onMouseWheel(1000)
draw(w)
check(s1 > 0 and w.scroll.smooth == w.maxScroll, "U25 the wheel scrolls and stops at the end")
w:onMouseWheel(-100000)
check(w.scroll.smooth == 0, "U26 and at the top")
w = open("fine")
draw(w, "about")
check(w.maxScroll == 0 and w.height == 640, "U27 a short tab: same window size, nothing to scroll")

-- check tab
w = open("ram")
draw(w, "check")
local items = CS.healthItems()
local warns = 0
for _, it in ipairs(items) do if it.level == "warn" then warns = warns + 1 end end
check(warns == 2 and items[1].id == "err" and items[1].level == "warn", "U28 check list: the mod raising errors comes first, 2 warnings (errors, freezes)")
check(click(w, W.onCopy) and string.find(CLIP or "", "LifestyleHobbies", 1, true) ~= nil, "U29 'copy for the admins' puts the mod's name on the clipboard")
UI_SCENE("fine")
warns = 0
for _, it in ipairs(CS.healthItems()) do if it.level == "warn" then warns = warns + 1 end end
check(warns == 0, "U30 all well: no warnings")
w = open("other")
draw(w, "check")
FILES = {}
check(click(w, W.onKeepMine, true) and string.find(FILES["CookieSlicer_request.txt"] or "", "keep_mine=1", 1, true) ~= nil,
    "U31 another optimizer: the item and its switch are on the check list")

-- mini bar
w = open("ram")
draw(w)
click(w, W.onMini)
local m = CookieSlicerMini.instance
check(W.instance == nil and m ~= nil and CS.settings.mini == 1, "U32 'Mini bar': the window closes, the small strip shows")
local p = CookieSlicerMini.parts()
check(p.fps == "47" and p.level == "heavy" and p.ram ~= nil and string.find(p.ram, "88", 1, true) ~= nil, "U33 it shows FPS, the level and game RAM (" .. p.fps .. " / " .. p.word .. " / " .. tostring(p.ram) .. ")")
pcall(function() m:render() end)
m:onMouseDown(5, 5)
m:onMouseUp(5, 5)
check(W.instance ~= nil and CookieSlicerMini.instance == nil, "U34 a click on it opens the window again")
W.toggle()
check(W.instance == nil and CookieSlicerMini.instance ~= nil, "U35 closing with the key brings the strip back")
W.toggle()
draw(W.instance)
click(W.instance, W.onCloseAll)
check(W.instance == nil and CookieSlicerMini.instance == nil and CS.settings.mini == 0, "U36 the Close button closes both")
UI_SCENE("menu")
CS.settings.mini = 1
W.toggle()
W.toggle()
check(CookieSlicerMini.instance == nil, "U37 no strip on the main menu")
SCREEN_W, SCREEN_H = 1920, 1080

-- TH | EN in the header
UI_SCENE("fine")
CS.settings.mini = 0
CS.gameThai = nil
CS.setLang("auto")
local thaiGame = getText("UI_CookieSlicer_Sub") ~= CS.TEXTS_EN.Sub
w = open("fine")
draw(w, "smooth")
local enSub, enRow = CS.TEXTS_EN.Sub, CS.TEXTS_EN.Sm_speedD
if thaiGame then
    check(CS.langShown() == "TH" and drew(getText("UI_CookieSlicer_Sub")) and not drew(enRow), "U38 Thai game: the window starts in Thai")
    check(click(w, W.onLang, "EN") and CS.settings.lang == "EN", "U39 a click on EN is remembered")
    draw(w, "smooth")
    check(CS.langShown() == "EN" and drew(enSub) and drew(enRow) and not drew(getText("UI_CookieSlicer_Sm_speedD")), "U40 and the whole page is in English")
    draw(w, "check")
    check(drew(CS.TEXTS_EN.Chk_copy or "\0") or drew(CS.TEXTS_EN.Tab_check), "U41 the check list too")
    check(click(w, W.onLang, "TH") and CS.settings.lang == "TH", "U42 a click on TH goes back")
    draw(w, "smooth")
    check(drew(getText("UI_CookieSlicer_Sm_speedD")) and not drew(enRow), "U43 and the page is Thai again")
    check(CS.text("Y_ram", 88, "x") == string.gsub(getText("UI_CookieSlicer_Y_ram", 88, "x"), "", "") , "U44 numbers go into a text the same way in both")
    CS.settings.lang = "EN"
    check(CS.text("Y_ram", 88, "x") == "88% used, x", "U45 English: '88% used, x'")
else
    check(CS.langShown() == "EN" and drew(enSub), "U38 English game: the window is in English")
    check(hitOf(w, W.onLang, "TH") == nil and hitOf(w, W.onLang, "EN") == nil, "U39 Thai cannot be chosen (the game's English letters have no Thai)")
    local tip = false
    for _, t in ipairs(w.tips) do
        if type(t.id) == "table" and t.id[1] == getText("UI_CookieSlicer_Lang_thTitle") then tip = true end
    end
    check(tip, "U40 and the mouse over TH says why")
    CS.settings.lang = "TH"
    draw(w, "smooth")
    check(CS.langShown() == "EN" and drew(enRow), "U41 a saved 'TH' in an English game still shows English")
end
CS.setLang("auto")

-- the Overview's tiles and the icons
w = open("ram")
draw(w, "ov")
local texes = 0
for _, d in ipairs(DRAWS) do if d.k == "tex" then texes = texes + 1 end end
check(drew(getText("UI_CookieSlicer_Tile_speed")) and hitOf(w, W.onToggle, "weapons") ~= nil and hitOf(w, W.onRamSave) ~= nil and #w:tiles() >= 12,
    "U46 Overview: every switch is a tile (" .. #w:tiles() .. " tiles)")
FILES = {}
check(click(w, W.onSpeed, false) and string.find(FILES["CookieSlicer_request.txt"] or "", "speed=0", 1, true) ~= nil, "U47 a click on a tile switches it")
check(io == nil or texes >= 20, "U48 the tabs, numbers and tiles have their pictures (" .. texes .. " drawn)")
for _, page in ipairs({ "smooth", "ram", "check", "about", "shader" }) do draw(w, page) end
check(#MISSING_TEX == 0, "U49 every picture the window asks for is in the mod" .. (#MISSING_TEX > 0 and (": " .. table.concat(MISSING_TEX, ", ")) or ""))

-- faster join (helper 1.8.0)
w = open("fine")
CS.pc.helper = "1.7.0"
CS.pc.join_fast = nil
draw(w, "smooth")
check(hitOf(w, W.onJoinFast, false) == nil and hitOf(w, W.onJoinFast, true) == nil, "U50 an older helper: no 'Faster join' row")
CS.pc.helper = "1.8.0"
CS.pc.join_fast = "1"
FILES = {}
FILES["CookieSlicer_join.txt"] = "t=1\ntotal_s=223\nsteam_s=0\nworkshop_s=41\nscripts_s=30\nfiles_s=80\nlua_s=49\nworld_s=50\nassets_s=14\nslowest=files\nitems=2\nwarm=done\n"
draw(w, "smooth")
check(click(w, W.onJoinFast, false) and string.find(FILES["CookieSlicer_request.txt"] or "", "join=0", 1, true) ~= nil,
    "U51 helper 1.8.0: 'Faster join' is a switch (off asks the helper)")
local j = CS.lastJoin()
check(j ~= nil and j.total == 223 and j.slowest == "files" and j.slowestS == 80 and j.items == 2 and CS.minSec(223) == "3:43",
    "U52 the last join is read from the helper's report (3:43, longest part: checking the mods' files)")
local items = CS.healthItems()
local said, saidItems = false, false
for _, it in ipairs(items) do
    if it.id == "join" then
        if string.find(it.title, "3:43", 1, true) and string.find(it.title, "1:20", 1, true) and it.level == "info" then said = true end
        for _, s in ipairs(it.sub) do if string.find(s, "0:41", 1, true) then saidItems = true end end
    end
end
check(said and saidItems, "U53 the Check list says how long the last join took, the longest part, and Steam's downloads")
FILES["CookieSlicer_join.txt"] = "total_s=abc\n"
check(CS.lastJoin() == nil, "U54 a broken report is ignored")
FILES["CookieSlicer_join.txt"] = nil
CS.joinAsked = nil -- the click above is long ago
draw(w, "ov")
check(hitOf(w, W.onJoinFast, false) ~= nil, "U55 Overview has the 'Faster join' tile")
CS.pc.join_fast = "0"
draw(w, "ov")
check(hitOf(w, W.onJoinFast, true) ~= nil, "U56 switched off: the tile offers to switch it on")
