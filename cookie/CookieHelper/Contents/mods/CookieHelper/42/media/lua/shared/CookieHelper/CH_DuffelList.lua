-- The vanilla duffel-style bags that can also be worn low on the back.
-- Each has a "<name>_CHLB" twin in scripts/CH_LowerBackBags.txt.
CH_Duffel = CH_Duffel or {}

CH_Duffel.bags = {
    "Bag_DuffelBag", "Bag_DuffelBagTINT", "Bag_WeaponBag", "Bag_InmateEscapedBag",
    "Bag_MoneyBag", "Bag_WorkerBag", "Bag_ShotgunBag", "Bag_MedicalBag",
    "Bag_ShotgunSawnoffBag", "Bag_ShotgunDblBag", "Bag_ShotgunDblSawnoffBag",
    "Bag_FoodCanned", "Bag_FoodSnacks", "Bag_ToolBag", "Bag_Military", "Bag_BurglarBag",
    "Bag_Police", "Bag_SWAT", "Bag_Sheriff", "Bag_BreakdownBag", "Bag_TennisBag",
    "Bag_BaseballBag",
}

CH_Duffel.toLow = {}   -- "Bag_X"      -> "Bag_X_CHLB"
CH_Duffel.toBack = {}  -- "Bag_X_CHLB" -> "Bag_X"
for _, name in ipairs(CH_Duffel.bags) do
    local low = name .. "_CHLB"
    CH_Duffel.toLow[name] = low
    CH_Duffel.toBack[low] = name
end

-- Hook the vanilla bags up to their twins so the Wear menu offers both slots.
Events.OnGameBoot.Add(function()
    local sm = ScriptManager.instance
    for _, name in ipairs(CH_Duffel.bags) do
        local item = sm:FindItem(name)
        if item then
            item:DoParam("ClothingItemExtra = " .. CH_Duffel.toLow[name])
            item:DoParam("ClothingItemExtraOption = CHLowerBack")
            item:DoParam("clothingExtraSubmenu = CHBack")
        end
    end
end)
