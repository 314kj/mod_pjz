-- Cookie QoL: right-click a log / large branch -> saw several in one go
require "CQ_Wood"

local KINDS = {
    { item = "Base.Log",         recipe = "CQSawLog",    key = "Log" },
    { item = "Base.LargeBranch", recipe = "CQSawBranch", key = "Branch" },
}

local function sameType(items, fullType)
    local out = {}
    for _, it in ipairs(ISInventoryPane.getActualItems(items)) do
        if it:getFullType() == fullType then out[#out + 1] = it end
    end
    return out
end

-- how many of this recipe the player can do right now, plus the logic to start it with
local function prepare(player, kind, sample)
    local recipe = getScriptManager():getCraftRecipe(kind.recipe)
    if not recipe then return nil end
    local logic = HandcraftLogic.new(player, nil, nil)
    logic:setContainers(ISInventoryPaneContextMenu.getContainers(player))
    logic:setRecipeFromContextClick(recipe, sample)
    if not logic:canPerformCurrentRecipe() then return nil end
    return logic, logic:getPossibleCraftCount(true)
end

local function sawMany(playerNum, kind, sample, qty)
    local player = getSpecificPlayer(playerNum)
    if not player then return end
    local logic = prepare(player, kind, sample)
    if logic then ISEntityUI.HandcraftStartMultiple(player, logic, false, qty, true) end
end

local function onMenu(playerNum, context, items)
    local player = getSpecificPlayer(playerNum)
    if not player then return end
    for _, kind in ipairs(KINDS) do
        local picked = sameType(items, kind.item)
        if #picked > 0 then
            local logic, canDo = prepare(player, kind, picked[1])
            if logic and canDo and canDo > 1 then
                local drop = CQWood.opt("WoodDropPlanks", true)
                local text = getText("ContextMenu_CQ_Saw" .. kind.key .. (drop and "Drop" or ""), canDo)
                local opt = context:addOption(text, playerNum, sawMany, kind, picked[1], canDo)
                opt.iconTexture = picked[1]:getTexture()
            end
        end
    end
end

Events.OnFillInventoryObjectContextMenu.Add(onMenu)
