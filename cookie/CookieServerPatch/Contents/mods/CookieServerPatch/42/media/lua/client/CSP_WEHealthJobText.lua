-- CookieServerPatch: health panel job label guard. Client side.
-- target: vanilla ISHealthPanel 42.22.2 + Wound Expansion (3819438691) 1.1.6, option "Ledger Layout"
-- save-bound: no
--
-- What it fixes, seen while bandaging:
--   "MOD:Wound Expansion" WE_HealthPanel.lua:359 bad argument #1 to 'match'
-- Vanilla ISHealthBodyPartListBox:doDrawItem draws the job label of the action that is
-- running or queued on a body part (ISHealthPanel.lua:597 and :603; the comment on 603
-- is vanilla's own "jobType is a hack"). jobType stays nil until a timed action starts
-- its anim, so an ISInventoryTransferAction queued first (taking the bandage out of a
-- bag or off the floor) makes vanilla draw a nil label. The game's drawText takes nil,
-- but Wound Expansion's "Ledger Layout" (on by default) records the draw calls of the
-- row and runs string.match on the recorded text, so the row throws for as long as that
-- action is queued, and the health panel stops drawing the parts below it.
--
-- Fix: before vanilla reads them, give exactly those two actions an empty job label in
-- place of nil, and put nil back as soon as the row is drawn, also when the row throws.
-- An empty label draws the same as no label and the action's own startActionAnim still
-- writes the real label when it runs, so the panel looks the same as without the patch.
-- Wound Expansion itself is not touched: strip() is a file-local of theirs, out of
-- reach, and CSP must not copy their code.

if isServer() then return end

local TAG = "[CookieServerPatch] we-health-jobtext"
local MOD_ID = "WoundExpansion"
local installed = false
local modCheckedOnce = false
local blanks = 0
local nextReport = 1
local errorsLogged = 0

local function weActive()
    local mods = getActivatedMods()
    return mods ~= nil and mods:contains(MOD_ID)
end

-- the actions vanilla draws a job label for on this row, when that label is nil
local function nilLabelActions(self, item)
    local panel = self.parent
    if type(panel) ~= "table" then return nil end
    local list = nil
    local bodyPart = item and item.item and item.item.bodyPart
    local onPart = nil
    if bodyPart ~= nil and type(panel.bodyPartAction) == "table" then
        onPart = panel.bodyPartAction[bodyPart]
    end
    if type(onPart) == "table" and onPart.jobType == nil then
        return { onPart }
    end
    -- the queue is read for this row on the same terms as ISHealthPanel.lua:599-601: only
    -- when the part has no action of its own, and only when the first queued action is the
    -- one this row belongs to. Rows that draw no job label are left alone.
    if onPart ~= nil then return nil end
    local who = panel.otherPlayer or panel.character
    local queue = nil
    if who ~= nil and type(ISTimedActionQueue) == "table" then
        queue = ISTimedActionQueue.getTimedActionQueue(who)
    end
    local first = nil
    if type(queue) == "table" and type(queue.queue) == "table" then
        first = queue.queue[1]
    end
    if type(first) == "table" and first.jobType == nil
            and type(panel.actions) == "table" and panel.actions[first] == bodyPart then
        list = { first }
    end
    return list
end

local function install()
    if installed then return true end
    if type(ISHealthBodyPartListBox) ~= "table" then return false end
    if ISHealthBodyPartListBox.CookieJobTextGuarded then
        installed = true
        return true
    end
    local original = ISHealthBodyPartListBox.doDrawItem
    if type(original) ~= "function" then return false end
    if not weActive() then
        -- the mod list can still be empty while the client files load: ask once more on
        -- OnGameStart before giving up for good
        if not modCheckedOnce then
            modCheckedOnce = true
            return false
        end
        installed = true
        print(TAG .. " off (" .. MOD_ID .. " not active)")
        return true
    end

    function ISHealthBodyPartListBox:doDrawItem(y, item, alt)
        local blanked = nilLabelActions(self, item)
        if blanked == nil then
            return original(self, y, item, alt)
        end
        for i = 1, #blanked do
            blanked[i].jobType = ""
        end
        blanks = blanks + 1
        if blanks >= nextReport then
            print(TAG .. " empty job label " .. tostring(blanks) .. "x")
            nextReport = nextReport * 10
        end
        local ok, result = pcall(original, self, y, item, alt)
        for i = 1, #blanked do
            blanked[i].jobType = nil
        end
        if not ok then
            if errorsLogged < 5 then
                errorsLogged = errorsLogged + 1
                print(TAG .. " row error: " .. tostring(result))
            end
            error(result)
        end
        return result
    end

    ISHealthBodyPartListBox.CookieJobTextGuarded = true
    installed = true
    print(TAG .. " on")
    return true
end

if not install() then
    Events.OnGameStart.Add(install)
end
