-- Cookie Helper: move a worn duffel between "back" and "lower back".
-- - key press (default ';') toggles the duffel you are wearing
-- - putting on a second back bag nudges the worn duffel down to the lower back first
require "TimedActions/ISTimedActionQueue"
require "TimedActions/ISClothingExtraAction"
require "CookieHelper/CH_DuffelList"

local BACK = ItemBodyLocation.BACK
local KEY_NAME = "Duffel Bag Swap"

CH_DuffelSwap = ISClothingExtraAction:derive("CH_DuffelSwap")

function CH_DuffelSwap:new(character, item, targetType)
    local o = ISClothingExtraAction.new(self, character, item, "Base." .. targetType)
    o.targetType = targetType
    o.maxTime = character:isTimedActionInstant() and 1 or 30
    o.stopOnWalk = false
    return o
end

-- the other slot must be free, otherwise the swap would kick a bag off
local function slotFree(character, location)
    return character:getWornItem(location) == nil
end

local function makeSwap(character)
    local up = character:getWornItem(BACK)
    local low = character:getWornItem(CH_Slots.LowerBack)
    if up and CH_Duffel.toLow[up:getType()] and not low then
        return CH_DuffelSwap:new(character, up, CH_Duffel.toLow[up:getType()])
    end
    if low and CH_Duffel.toBack[low:getType()] and not up then
        return CH_DuffelSwap:new(character, low, CH_Duffel.toBack[low:getType()])
    end
    return nil
end

local function isDuffelFor(item, map)
    return item and map[item:getType()] ~= nil
end

-- wrap the queue: a duffel that is about to be put on the back while the back is busy
-- goes to the lower back; a bag that wants the back while a duffel sits there pushes it down.
local queueAdd = ISTimedActionQueue.add
ISTimedActionQueue.add = function(action)
    if action and action.Type == "ISWearClothing" and action.character and action.item then
        local ch, item = action.character, action.item
        local occupant = ch:getWornItem(BACK)
        if isDuffelFor(item, CH_Duffel.toLow) and occupant and occupant ~= item
                and slotFree(ch, CH_Slots.LowerBack) then
            return queueAdd(ISClothingExtraAction:new(ch, item, "Base." .. CH_Duffel.toLow[item:getType()]))
        end
        if item:canBeEquipped() == BACK and isDuffelFor(occupant, CH_Duffel.toLow)
                and slotFree(ch, CH_Slots.LowerBack) then
            queueAdd(CH_DuffelSwap:new(ch, occupant, CH_Duffel.toLow[occupant:getType()]))
        end
    end
    return queueAdd(action)
end

local function onKey(key)
    if not getCore():isKey(KEY_NAME, key) then return end
    local p = getSpecificPlayer(0)
    if not p or p:isDead() then return end
    local swap = makeSwap(p)
    if swap then ISTimedActionQueue.add(swap) end
end

Events.OnGameBoot.Add(function()
    keyBinding = keyBinding or {}
    local haveGroup, haveKey = false, false
    for _, b in ipairs(keyBinding) do
        if b.value == "[Cookie Helper]" then haveGroup = true end
        if b.value == KEY_NAME then haveKey = true end
    end
    if not haveGroup then table.insert(keyBinding, { value = "[Cookie Helper]" }) end
    if not haveKey then table.insert(keyBinding, { value = KEY_NAME, key = Keyboard.KEY_SEMICOLON }) end
end)

Events.OnGameStart.Add(function() Events.OnKeyStartPressed.Add(onKey) end)
