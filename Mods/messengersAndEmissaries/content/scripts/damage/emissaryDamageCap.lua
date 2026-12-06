local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local emissaries = {
    ["wake-of-gods.messengersandemissaries:emissaryOfWar"] = true,
    ["wake-of-gods.messengersandemissaries:emissaryOfPeace"] = true,
    ["wake-of-gods.messengersandemissaries:emissaryOfMana"] = true,
    ["wake-of-gods.messengersandemissaries:emissaryOfLore"] = true
}

function Script:getDamageCap(info)
    local cap = Base.getDamageCap(self, info)
    if emissaries[info.attacker:getCreature():getJsonKey()] then
        return 0
    end
    return cap
end

return Script
