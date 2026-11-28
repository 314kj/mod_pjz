-- CookieServerPatch: Project RV Interior (PROJECTRVInterior42 3.0) keeps the
-- bodies of players who died in a vehicle's room.
--
-- When someone leaves a room (RVServer.GetOutFromRV), RV Interior goes over the
-- room and 5 tiles around it: zombies outside the room are taken out of the
-- world and the top dead body on every tile is removed. A player who died in a
-- room lost the body, and everything on it, as soon as anyone left the room.
--
-- Here, only while that function runs, IsoGridSquare:getDeadBody() passes over
-- players' bodies: on a tile whose top body is a player's it answers with the
-- tile's first body that is not a player's, or "no body". So each exit still
-- removes at most one body per tile, zombie and animal bodies are still cleared
-- one per tile per exit, and a player's body is never removed. The zombies
-- outside the room, the move back to the vehicle and RV's ModData are not
-- touched. Outside a room exit getDeadBody is the game's own.
-- Player body = IsoDeadBody:isZombie() false and isAnimal() false, the same
-- line the game's own corpse removal draws (RemovePlayerCorpsesOnCorpseRemoval);
-- both are saved with the body. isPlayer() is not saved (false after the area
-- reloads), so it is not used. A player who turned and was killed as a zombie
-- leaves a zombie body, removed as before.
--
-- How: RVServer.GetOutFromRV is wrapped at OnServerStarted, after every mod's
-- files have loaded, so this sits outside PhunZones2's own wrap of the same
-- function. Wrapped once.
-- save-bound: no (bodies kept stay ordinary bodies; like players' bodies
-- anywhere, the game's corpse removal passes them over while the server option
-- RemovePlayerCorpsesOnCorpseRemoval is off, so they stay until moved)
--
-- Log: "[CSP] rv-keep-corpses on" at server start, then one line per room
-- exit that kept a body: "[CSP] rv-keep-corpses: kept <n> at <x>,<y>,<z>"
-- (n = tiles whose top body was a player's; x,y,z = the first such tile).
-- To undo: remove this file.

if not isServer() then return end

local TAG = "[CSP] rv-keep-corpses"

local CSPRVKeepCorpses = {}

function CSPRVKeepCorpses.isPlayerBody(body)
    return not body:isZombie() and not body:isAnimal()
end

local installed = false
function CSPRVKeepCorpses.install()
    if installed then return end
    installed = true
    local orig = type(RVServer) == "table" and RVServer.GetOutFromRV or nil
    if type(orig) ~= "function" then
        print(TAG .. ": RVServer.GetOutFromRV not found (Project RV Interior off), patch off")
        return
    end
    local meta = __classmetatables and IsoGridSquare and __classmetatables[IsoGridSquare.class]
    local index = meta and meta.__index
    if type(index) ~= "table" or not index.getDeadBody then
        print(TAG .. ": IsoGridSquare.getDeadBody not found, patch off")
        return
    end

    RVServer.GetOutFromRV = function(player, ...)
        local gameGetDeadBody = index.getDeadBody
        local kept, where = 0, nil
        index.getDeadBody = function(square, ...)
            local body = gameGetDeadBody(square, ...)
            if not body or not CSPRVKeepCorpses.isPlayerBody(body) then return body end
            kept = kept + 1
            if not where then
                where = square:getX() .. "," .. square:getY() .. "," .. square:getZ()
            end
            local bodies = square:getDeadBodys()
            for i = 1, bodies:size() - 1 do
                local other = bodies:get(i)
                if not CSPRVKeepCorpses.isPlayerBody(other) then return other end
            end
            return nil
        end
        local ok, res = pcall(orig, player, ...)
        index.getDeadBody = gameGetDeadBody
        if kept > 0 then
            print(TAG .. ": kept " .. kept .. " at " .. tostring(where))
        end
        if not ok then
            print(TAG .. ": room exit failed: " .. tostring(res))
            error(res)
        end
        return res
    end
    print(TAG .. " on")
end

Events.OnServerStarted.Add(CSPRVKeepCorpses.install)

return CSPRVKeepCorpses
