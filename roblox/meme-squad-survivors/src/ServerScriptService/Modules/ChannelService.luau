-- Channels: 12 numbered lobby servers, max 24 players each.
-- Each channel is a reserved server of this place. The reserve code for channel N is stored once in a
-- DataStore; live player counts are shared through MemoryStore so every server can show the list.
-- Players arriving from the Roblox site land in a normal public server, shown as "Main" (channel 0).
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local ChannelService = {}
ChannelService.COUNT = 12
ChannelService.MAX = 24
ChannelService.current = 0 -- this server's channel (0 = main public server)
ChannelService.push = nil

local map, codes
pcall(function() map = MemoryStoreService:GetSortedMap("MSS_Channels_v1") end)
pcall(function() codes = DataStoreService:GetDataStore("MSS_ChannelCodes_v1") end)

local cache = { list = {}, at = 0 }

local function myCount()
	return #Players:GetPlayers()
end

-- the channel number travels in TeleportData when players move between channels
Players.PlayerAdded:Connect(function(player)
	if ChannelService.current ~= 0 or game.PrivateServerId == "" then return end
	local data = player:GetJoinData()
	local td = data and data.TeleportData
	if type(td) == "table" and tonumber(td.channel) then
		ChannelService.current = math.clamp(math.floor(tonumber(td.channel)), 1, ChannelService.COUNT)
	end
end)

local function heartbeat()
	if not map then return end
	local key = ChannelService.current == 0 and ("main_" .. game.JobId) or ("ch" .. ChannelService.current)
	pcall(function()
		map:SetAsync(key, { count = myCount(), job = game.JobId, t = os.time(), ch = ChannelService.current }, 45)
	end)
end

function ChannelService.list(force)
	if not force and os.clock() - cache.at < 5 then return cache.list end
	local counts = {}
	for i = 1, ChannelService.COUNT do counts[i] = 0 end
	local main = 0
	if map then
		local ok, res = pcall(function() return map:GetRangeAsync(Enum.SortDirection.Ascending, 100) end)
		if ok then
			for _, e in ipairs(res) do
				local v = e.value
				if v.ch and v.ch >= 1 and v.ch <= ChannelService.COUNT then
					counts[v.ch] = math.max(counts[v.ch], v.count)
				elseif v.ch == 0 then
					main += v.count
				end
			end
		end
	end
	-- this server always knows its own live count
	if ChannelService.current >= 1 then counts[ChannelService.current] = myCount() end
	local list = {}
	for i = 1, ChannelService.COUNT do
		table.insert(list, { ch = i, count = counts[i], max = ChannelService.MAX, mine = i == ChannelService.current })
	end
	cache.list = { channels = list, current = ChannelService.current, main = main + (ChannelService.current == 0 and myCount() or 0), here = myCount(), online = map ~= nil and not RunService:IsStudio() }
	cache.at = os.clock()
	return cache.list
end

-- reserve code for channel ch (created once, then shared by every server).
-- ReserveServer yields, so it must run OUTSIDE the UpdateAsync callback (callbacks may not yield).
local codeCache = {}
local function codeFor(ch)
	if codeCache[ch] then return codeCache[ch] end
	if not codes then return nil end
	local ok, existing = pcall(function() return codes:GetAsync("ch" .. ch) end)
	if ok and existing then codeCache[ch] = existing return existing end
	local okR, fresh = pcall(function() return TeleportService:ReserveServer(game.PlaceId) end)
	if not okR or not fresh then warn("[Channel] ReserveServer failed:", fresh) return nil end
	local final = fresh
	pcall(function()
		codes:UpdateAsync("ch" .. ch, function(old)
			if old then final = old return nil end -- another server won the race: use its code
			return fresh
		end)
	end)
	codeCache[ch] = final
	return final
end

-- move a group (a player and their party) to channel ch
function ChannelService.move(group, ch)
	ch = math.floor(tonumber(ch) or 0)
	if ch < 1 or ch > ChannelService.COUNT then return false, "ไม่มี channel นี้" end
	if ch == ChannelService.current then return false, "อยู่ channel นี้แล้ว" end
	local info = ChannelService.list(true)
	local c = info.channels[ch]
	if c.count + #group > ChannelService.MAX then return false, "channel " .. ch .. " เต็มแล้ว (" .. c.count .. "/" .. ChannelService.MAX .. ")" end
	if RunService:IsStudio() then
		return false, "ย้าย channel ใช้ได้ในเกมจริงเท่านั้น (Studio ย้ายเซิร์ฟเวอร์ไม่ได้)"
	end
	local code = codeFor(ch)
	if not code then return false, "ย้าย channel ไม่สำเร็จ ลองใหม่อีกครั้ง" end
	local options = Instance.new("TeleportOptions")
	options.ReservedServerAccessCode = code
	options:SetTeleportData({ channel = ch })
	local ok, err = pcall(function() TeleportService:TeleportAsync(game.PlaceId, group, options) end)
	if not ok then return false, "ย้ายไม่สำเร็จ: " .. tostring(err) end
	return true, "กำลังย้ายไป channel " .. ch .. "..."
end

task.spawn(function()
	while true do
		heartbeat()
		local info = ChannelService.list(true)
		if ChannelService.push then
			for _, p in ipairs(Players:GetPlayers()) do ChannelService.push(p, "Channels", info) end
		end
		task.wait(15)
	end
end)

return ChannelService
