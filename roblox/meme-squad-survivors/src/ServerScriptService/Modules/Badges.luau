-- Roblox badges (เหรียญตรา). Create each badge in Creator Dashboard > Engagement > Badges,
-- then paste its id here. While an id is 0 the badge is only remembered in save data (nothing is awarded).
local BadgeService = game:GetService("BadgeService")

local Badges = {}

Badges.LIST = {
	Welcome = { id = 2852795021353495, name = "Welcome, Hamster Hunter!", th = "ยินดีต้อนรับนักล่าแฮม" },
	FirstRun = { id = 1193251377135820, name = "First Run", th = "จบรอบแรก" },
	Wave10 = { id = 0, name = "Wave 10 Survivor", th = "รอดถึง wave 10" },
	Wave20 = { id = 0, name = "Wave 20 Champion", th = "รอดถึง wave 20" },
	BossSlayer = { id = 4208134483087847, name = "Boss Slayer", th = "ล้มบอสตัวแรก" },
	Diff5 = { id = 0, name = "Hard Mode Hero", th = "ผ่านความโหดระดับ 5" },
	Diff10 = { id = 0, name = "Hamster Nightmare", th = "ผ่านความโหดระดับ 10" },
	Collector10 = { id = 0, name = "Pet Collector", th = "สะสมสัตว์เลี้ยง 10 แบบ" },
	CollectorAll = { id = 956433617026459, name = "Master Collector", th = "สะสมครบ 96 แบบ" },
	Endless30 = { id = 500199801666417, name = "Endless Runner", th = "Endless ถึง wave 30" },
}

Badges.DataService = nil -- set by Main
Badges.onAwarded = nil -- function(player, key, def)

function Badges.award(player, key)
	local def = Badges.LIST[key]
	local d = Badges.DataService and Badges.DataService.get(player)
	if not (def and d) then return end
	d.badges = d.badges or {} -- badges really given by Roblox
	d.badgeSeen = d.badgeSeen or {} -- toast already shown
	if d.badges[key] then return end
	local firstTime = not d.badgeSeen[key]
	d.badgeSeen[key] = d.badgeSeen[key] or os.time()
	if def.id ~= 0 then
		-- no id yet = not marked as given, so it is awarded later once the id is filled in
		d.badges[key] = os.time()
		task.spawn(function()
			pcall(function()
				if not BadgeService:UserHasBadgeAsync(player.UserId, def.id) then BadgeService:AwardBadge(player.UserId, def.id) end
			end)
		end)
	end
	if firstTime and Badges.onAwarded then Badges.onAwarded(player, key, def) end
end

-- check everything that can be derived from save data
function Badges.check(player)
	local d = Badges.DataService and Badges.DataService.get(player)
	if not d then return end
	Badges.award(player, "Welcome")
	local st = d.stats or {}
	if (st.runs or 0) >= 1 then Badges.award(player, "FirstRun") end
	if (st.bestWave or 0) >= 10 then Badges.award(player, "Wave10") end
	if (st.bestWave or 0) >= 20 then Badges.award(player, "Wave20") end
	if (st.maxDiff or 0) >= 5 then Badges.award(player, "Diff5") end
	if (st.maxDiff or 0) >= 10 then Badges.award(player, "Diff10") end
	if (st.bosses or 0) >= 1 then Badges.award(player, "BossSlayer") end
	if (st.bestEndless or 0) >= 30 then Badges.award(player, "Endless30") end
	local n = 0
	for _ in pairs(d.collection or {}) do n += 1 end
	if n >= 10 then Badges.award(player, "Collector10") end
	if n >= 96 then Badges.award(player, "CollectorAll") end
end

return Badges
