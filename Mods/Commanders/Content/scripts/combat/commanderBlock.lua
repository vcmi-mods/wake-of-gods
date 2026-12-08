local Base = require("battleEvent/battleEvent")
local Script = setmetatable({}, { __index = Base })
Script.__index = Script
local MARKER = "wogCommanderBlockTemporary"

function Script:onBeforeAttacked(server, battle, unit, other, payload)
    if not other or not unit:isAlive() then return end
    if server:rngInt(1, 100) > self.val then return end
    server:addUnitBonus(battle, unit, {
        type = "DAMAGE_RECEIVED_CAP", val = 1, duration = "UNTIL_BEING_ATTACKED",
        stacking = MARKER, hidden = true
    }, false)
    server:appendLog(battle, {
        append = { "wake-of-gods.commanders.battleLog.block" },
        replaceStrings = { unit:getCreature():getNameTextID(1) }
    })
end

function Script:onAfterAttacked(server, battle, unit, other, payload)
    local markers = unit:getBonuses({type = "DAMAGE_RECEIVED_CAP"}):filter(function(bonus)
        return bonus:getStacking() == MARKER
    end)
    if markers:size() > 0 then server:removeUnitBonuses(battle, unit, markers) end
end

return Script
