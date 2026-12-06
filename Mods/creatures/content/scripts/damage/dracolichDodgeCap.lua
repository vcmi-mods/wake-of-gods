-- Preserve earlier damage caps; only the per-hit Dodge marker yields zero.
local Script = setmetatable({}, {__index = Base})
Script.__index = Script
function Script:getDamageCap(info)
    local cap = Base.getDamageCap(self, info)
    if not self:hasBonusOfType(info.defenderBonuses, "DAMAGE_RECEIVED_CAP") then return cap end
    local markers = info.defender:getBonuses({type = "DAMAGE_RECEIVED_CAP"}):filter(function(bonus)
        return bonus:getStacking() == "dracolichPhysicalDodgeTemporary"
    end)
    if markers:size() > 0 then return 0 end
    return cap
end
Script:declareBonus("DAMAGE_RECEIVED_CAP")
return Script
