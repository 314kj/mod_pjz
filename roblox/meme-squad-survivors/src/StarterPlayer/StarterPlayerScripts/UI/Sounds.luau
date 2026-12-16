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
	musicBattle = 1842261711,
}
Sounds.Volume = { musicLobby = 0.25, musicBattle = 0.22, hover = 0.25, coin = 0.35, kill = 0.3 }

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
	if current and current.Name == "SFX_" .. tostring(name) then return end
	if current then current:Stop() end
	current = name and get(name)
	if current then
		current.Looped = true
		current:Play()
	end
end

return Sounds
