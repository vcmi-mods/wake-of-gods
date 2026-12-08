-- One roll per incoming physical hit. The damage cap patch permits exact zero.
local Base = require("battleEvent/battleEvent")
local Script = setmetatable({}, { __index = Base })
Script.__index = Script
local MARKER = "dracolichPhysicalDodgeTemporary"

function Script:onBeforeAttacked(server, battle, unit, other, payload)
    if not other or not unit:isAlive() then return end
    local chance = self.val or 20
    if chance <= 0 or (chance < 100 and server:rngInt(1, 100) > chance) then return end
    server:addUnitBonus(battle, unit, {
        type = "DAMAGE_RECEIVED_CAP", val = 1, duration = "UNTIL_BEING_ATTACKED",
        stacking = MARKER, hidden = true
    }, false)
    local count = unit:getCount()
    server:appendLog(battle, {
        append = { count == 1 and self.messageSingular or self.messagePlural },
        replaceStrings = { unit:getCreature():getNameTextID(count) }
    })
end

function Script:onAfterAttacked(server, battle, unit, other, payload)
    local markers = unit:getBonuses({type = "DAMAGE_RECEIVED_CAP"}):filter(function(bonus)
        return bonus:getStacking() == MARKER
    end)
    if markers:size() > 0 then server:removeUnitBonuses(battle, unit, markers) end
end

return Script
