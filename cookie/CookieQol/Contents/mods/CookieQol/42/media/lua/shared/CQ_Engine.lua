-- Cookie QoL: engine-part recipes follow the sandbox (output / time / skill level)
local function routes()
    local s = SandboxVars and SandboxVars.CookieQol
    if not s then return nil end
    return {
        { recipe = "CQEngineWeld",  out = s.EngineWeldOutput,  time = s.EngineWeldTime,  level = s.EngineWeldLevel },
        { recipe = "CQEngineMech",  out = s.EngineMechOutput,  time = s.EngineMechTime,  level = s.EngineMechLevel },
        { recipe = "CQEngineElec",  out = s.EngineElecOutput,  time = s.EngineElecTime,  level = s.EngineElecLevel },
        { recipe = "CQEngineSmith", out = s.EngineSmithOutput, time = s.EngineSmithTime, level = s.EngineSmithLevel },
    }
end

local function apply(r)
    local recipe = getScriptManager():getCraftRecipe(r.recipe)
    if not recipe then
        print("[CookieQol] recipe missing: " .. r.recipe)
        return
    end
    local out, time, level = tonumber(r.out), tonumber(r.time), tonumber(r.level)

    if out and time then
        recipe:getOutputs():clear()
        recipe:Load(r.recipe, string.format("{ time = %d, outputs { item %d Base.EngineParts, } }",
            math.floor(time), math.floor(out)))
    end

    if level and recipe:getRequiredSkillCount() > 0 then
        local perk = recipe:getRequiredSkill(0):getPerk()
        recipe:clearRequiredSkills()
        if level > 0 then recipe:addRequiredSkill(perk, math.floor(level)) end
    end
end

Events.OnInitGlobalModData.Add(function()
    local list = routes()
    if not list then return end
    for _, r in ipairs(list) do apply(r) end
end)
