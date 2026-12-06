-- Original NPCDeathStare skips the hit that triggered paralysis.
-- Preserve the core commander scaling, immunity and animation.
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

function Script:killsIn(server, battle, unit, other, payload)
    if self.situation == "commander" and unit:isCommander() then
        local marker = unit:getBonuses({type = "NONE"}):filter(function(bonus)
            return bonus:getStacking() == "wogCommanderDidParalyze"
        end)
        if marker:size() > 0 then return 0 end
    end
    return Base.killsIn(self, server, battle, unit, other, payload)
end

return Script
