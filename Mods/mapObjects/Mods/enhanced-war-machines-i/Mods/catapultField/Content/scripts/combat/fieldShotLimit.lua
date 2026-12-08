local Base = require("battleEvent/battleEvent")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script
local KEY = "enhanced-war-machines-i.catapultfield.fired"
function Script:onAfterAttack(server, battle, unit, other, payload)
    if not payload or not payload.ranged or not unit:isAlive() then return end
    local list = unit:getBonuses({type="NONE"}):filter(function(b) return b:getStacking() == KEY end)
    local count = 0
    for i=1,list:size() do count = math.max(count,list:getBonus(i):getVal()) end
    if list:size()>0 then server:removeUnitBonuses(battle,unit,list) end
    count = count + 1
    local source = unit:getCreature():getJsonKey()
    server:addUnitBonus(battle,unit,{type="NONE",val=count,stacking=KEY,duration=ENUM.BonusDuration.oneBattle,sourceType=ENUM.BonusSource.creatureAbility,sourceID=source,hidden=true},true)
    if count >= (self.val or 0) then
        local shooter = unit:getBonuses({type="SHOOTER"}):filter(function(b) return b:getStacking() == "enhanced-war-machines-i.catapultfield.shooter" end)
        if shooter:size()>0 then server:removeUnitBonuses(battle,unit,shooter) end
        server:addUnitBonus(battle,unit,{type="FORGETFULL",val=100,valueType=ENUM.BonusValueType.independentMax,duration=ENUM.BonusDuration.oneBattle,sourceType=ENUM.BonusSource.creatureAbility,sourceID=source,hidden=true},false)
        server:addUnitBonus(battle,unit,{type="NOT_ACTIVE",val=1,duration=ENUM.BonusDuration.oneBattle,sourceType=ENUM.BonusSource.creatureAbility,sourceID=source,hidden=true},false)
    end
end
return Script
