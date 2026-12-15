-- Cookie QoL: wood handling (planks to the floor, lighter wood, faster sawing)
CQWood = CQWood or {}
RecipeCodeOnCreate = RecipeCodeOnCreate or {}

local WEIGHT = { 1.0, 2 / 3, 0.5, 0.3 }
local SPEED = { 1.0, 2.0, 3.0 }
local PLANK = "Base.Plank"
local LOGS = { "Base.Log", "Base.LogStacks2", "Base.LogStacks3", "Base.LogStacks4" }
local BRANCHES = { "Base.LargeBranch", "Base.TreeBranch2", "Base.Firewood", "Base.FirewoodBundle" }

local original = {}   -- fullType -> weight before we touched it

local function opt(name, fallback)
    local sv = SandboxVars and SandboxVars.CookieQol
    if sv and sv[name] ~= nil then return sv[name] end
    return fallback
end
CQWood.opt = opt

function CQWood.speedFactor()
    return SPEED[opt("WoodSawSpeed", 1)] or 1.0
end

local function setScriptWeight(fullType, factor)
    local script = getScriptManager():FindItem(fullType)
    if not script then
        print("[CookieQol] no item script " .. fullType)
        return
    end
    original[fullType] = original[fullType] or script:getActualWeight()
    local ok, err = pcall(script.setActualWeight, script, original[fullType] * factor)
    if not ok then print("[CookieQol] cannot set weight " .. fullType .. ": " .. tostring(err)) end
end

function CQWood.applyWeights()
    setScriptWeight(PLANK, WEIGHT[opt("WoodPlankWeight", 1)] or 1)
    local lf = WEIGHT[opt("WoodLogWeight", 1)] or 1
    for _, t in ipairs(LOGS) do setScriptWeight(t, lf) end
    local bf = WEIGHT[opt("WoodBranchWeight", 1)] or 1
    for _, t in ipairs(BRANCHES) do setScriptWeight(t, bf) end
end

-- items already in the bag keep their own copy of the weight, so refresh them
function CQWood.refreshCarried()
    if isServer() then return end
    for n = 0, getNumActivePlayers() - 1 do
        local p = getSpecificPlayer(n)
        local inv = p and p:getInventory()
        if inv then
            for fullType, w in pairs(original) do
                local script = getScriptManager():FindItem(fullType)
                local want = script and script:getActualWeight()
                local list = want and inv:getAllTypeRecurse(fullType)
                if list then
                    for i = 0, list:size() - 1 do
                        local it = list:get(i)
                        if not it:isCustomWeight() and it:getActualWeight() ~= want then
                            it:setActualWeight(want)
                            it:setWeight(want)
                        end
                    end
                end
            end
        end
    end
end

-- planks land at the player's feet instead of the bag
function RecipeCodeOnCreate.CQPlanksToFloor(data, character)
    if not opt("WoodDropPlanks", true) or not data or not character then return end
    local square = character:getCurrentSquare()
    local inv = character:getInventory()
    if not square or not inv then return end
    local made = data:getAllCreatedItems()
    for i = 0, made:size() - 1 do
        local it = made:get(i)
        if it and it:getFullType() == PLANK and inv:contains(it) then
            inv:Remove(it)
            sendRemoveItemFromContainer(inv, it)
            square:AddWorldInventoryItem(it, ZombRandFloat(0.1, 0.9), ZombRandFloat(0.1, 0.9), 0.0)
        end
    end
    if ISInventoryPage and ISInventoryPage.dirtyUI then ISInventoryPage.dirtyUI() end
end

local sawNames = { SawLogs = true, SawLargeBranch = true, CQSawLog = true, CQSawBranch = true }
local durationHooked = false

function CQWood.hookDuration()
    if durationHooked or not ISHandcraftAction then return end
    durationHooked = true
    local base = ISHandcraftAction.getDuration
    function ISHandcraftAction:getDuration()
        local d = base(self)
        local f = CQWood.speedFactor()
        if d <= 1 or f <= 1.0 then return d end
        local name = self.craftRecipe and self.craftRecipe:getName()
        if name and sawNames[name] then return d / f end
        return d
    end
end

Events.OnLoadedMapZones.Add(function() if not isServer() then CQWood.applyWeights() end end)
Events.OnGameStart.Add(CQWood.applyWeights)
Events.OnGameStart.Add(CQWood.refreshCarried)
Events.OnGameStart.Add(CQWood.hookDuration)
Events.OnServerStarted.Add(CQWood.applyWeights)
Events.OnServerStarted.Add(CQWood.hookDuration)
