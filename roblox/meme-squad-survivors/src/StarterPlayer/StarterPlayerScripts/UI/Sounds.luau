-- Sound effects + music. Free Creator Store audio picked as placeholders; swap any id here.
local SoundService = game:GetService("SoundService")

local Sounds = {}

Sounds.Ids = {
	coin = 135483737426662, -- picking up seeds / coins
	cash = 134810204798705, -- account coins added (end of run, purchases)
	buy = 81978059279787, -- shop purchase
	reroll = 9114073627, -- shop reroll
	levelup = 112485797063762, -- run level up
	hit = 74500363762909, -- player hurt thud
	kill = 113631083378540, -- hamster pops
	hurt = 112620617966713, -- player takes damage
	waveStart = 81049048264853, -- wave begins
	waveClear = 9047103106, -- wave cleared jingle
	boss = 132266019842296, -- boss appears
	click = 87437544236708, -- button click
	hover = 122592977568483, -- button hover
	error = 91501650514390, -- not enough money / not allowed
	fuse = 3406813517, -- weapon / pet fuse
	hatch = 9113959343, -- egg crack
	reveal = 73774648241042, -- rare item / pet reveal
	musicLobby = 89402602954424,
	-- run music: full-length tracks from the Roblox audio library (APM / DistroKid, free to use in experiences)
	musicBattle1 = 134324160901088, -- Fast Drum & Bass Action Soundtrack (3:21)
	musicBattle2 = 127134798117723, -- Drum & Bass Action OST, Gaming Edition (3:18)
	musicBattle3 = 129308887042999, -- Inside The Machine, APM (3:03)
	musicBattle4 = 133054925243074, -- Time Chasing, APM (2:32)
	musicBoss1 = 125421681778301, -- Epic Boss Fight (4:44)
	musicBoss2 = 80679016797828, -- Bloodmoons Beginning (3:05)
}
Sounds.BATTLE = { "musicBattle1", "musicBattle2", "musicBattle3", "musicBattle4" }
Sounds.BOSS = { "musicBoss1", "musicBoss2" }
Sounds.Volume = { musicLobby = 0.25, musicBattle1 = 0.3, musicBattle2 = 0.3, musicBattle3 = 0.3, musicBattle4 = 0.3, musicBoss1 = 0.34, musicBoss2 = 0.34, hover = 0.25, coin = 0.35, kill = 0.3 }

local cache = {}
local function get(name)
	if cache[name] then return cache[name] end
	local id = Sounds.Ids[name]
	if not id or id == 0 then return nil end
	local s = Instance.new("Sound")
	s.Name = "SFX_" .. name
	s.SoundId = "rbxassetid://" .. id
	s.Volume = Sounds.Volume[name] or 0.6
	s.Parent = SoundService
	cache[name] = s
	return s
end

local lastPlay = {}
function Sounds.play(name, pitch)
	local now = os.clock()
	if lastPlay[name] and now - lastPlay[name] < 0.05 then return end -- avoid stacking 50 coin sounds in one frame
	lastPlay[name] = now
	local s = get(name)
	if not s then return end
	local c = s:Clone()
	c.PlaybackSpeed = pitch or 1
	c.Parent = SoundService
	c:Play()
	c.Ended:Once(function() c:Destroy() end)
	task.delay(8, function() if c.Parent then c:Destroy() end end)
end

local current
function Sounds.music(name)
	-- "musicBattle" picks one run track at random (kept for the whole run); "musicBoss" picks a boss track
	if name == "musicBattle" then
		Sounds.runTrack = Sounds.runTrack or Sounds.BATTLE[math.random(1, #Sounds.BATTLE)]
		name = Sounds.runTrack
	elseif name == "musicBoss" then
		if current and string.find(current.Name, "musicBoss") then return end
		name = Sounds.BOSS[math.random(1, #Sounds.BOSS)]
	elseif name == "musicLobby" then
		Sounds.runTrack = nil -- next run rolls a new track
	end
	if current and current.Name == "SFX_" .. tostring(name) then return end
	if current then current:Stop() end
	current = name and get(name)
	if current then
		current.Looped = true
		current:Play()
	end
end

return Sounds
