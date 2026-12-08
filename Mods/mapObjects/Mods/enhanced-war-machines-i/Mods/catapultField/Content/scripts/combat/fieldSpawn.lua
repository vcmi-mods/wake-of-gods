local Base = require("battleEvent/battleEvent")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script
local PREFIX = "wake-of-gods.mapobjects.enhanced-war-machines-i.catapultfield:fieldCatapult"
function Script:onBattleStart(server, battle, unit, other)
    if battle:hasFortifications() or not unit:isAlive() or unit:isSummoned() or unit:isCommander() or unit:hasBonuses({type="SIEGE_WEAPON"}) then return end
    local side = unit:getSide()
    local existing = battle:getUnitsIf(function(u)
        local k = u:getCreature():getJsonKey()
        return u:getSide() == side and (k == "core:catapult" or k:sub(1,#PREFIX) == PREFIX)
    end)
    if #existing > 0 then return end
    local skill = math.max(0, math.min(3, unit:getBonusesValue({type="BATTLE_EVENT_TRIGGER",subtype="wake-of-gods.mapobjects.enhanced-war-machines-i.catapultfield:fieldSpawn"})))
    if skill == 0 then return end
    local creature = LIBRARY:getCreatureByName(PREFIX .. skill)
    if not creature then return end
    local hex = battle:getAvailableHex(creature, side, unit:getPosition())
    if not hex:isValid() then return end
    local created = server:addUnit(battle, {count=1, type=creature, side=side, position=hex, summoned=true})
    if not created then return end
    server:addUnitBonus(battle,created,{type="SHOOTER",val=1,stacking="enhanced-war-machines-i.catapultfield.shooter",duration=ENUM.BonusDuration.oneBattle,sourceType=ENUM.BonusSource.creatureAbility,sourceID=creature:getJsonKey(),hidden=true},true)
    server:refreshBattleUnits(battle)
end
return Script
