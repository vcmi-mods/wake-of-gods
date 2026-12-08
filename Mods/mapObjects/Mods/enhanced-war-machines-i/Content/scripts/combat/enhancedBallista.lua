local Base = require("battleEvent/battleEvent")
local BattleLog = require("battleLog")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script
local MASTERY = "wake-of-gods.mapobjects.enhanced-war-machines-i:artilleryMastery"
local LOG = "enhanced-war-machines-i.battleLog."
local BALLISTA = "core:ballista"

function Script:mastery(unit)
    return math.max(0, math.min(3, unit:getBonusesValue({type = "BATTLE_EVENT_TRIGGER", subtype = MASTERY})))
end

function Script:level(unit)
    return math.max(1, math.min(5, self.val or 1))
end

function Script:extraDamage(damage, level, mastery)
    return math.floor(math.max(0, damage) * math.max(0, (level + mastery - 1) * 20) / 100)
end

-- GrayFace script054.erm FU902: damage based on HP actually lost, not raw damage.
-- The extra damage is a separate hit, preserving native Artillery and hero specialty.
function Script:onAfterAttack(server, battle, unit, other, payload)
    if not payload or not payload.ranged or payload.isCounter or not (unit:getCreature():getJsonKey() == BALLISTA or unit:getCreature():getJsonKey():match("^wake%-of%-gods%.mapobjects%.enhanced%-war%-machines%-i:ballistaLevel[2-5]$")) then return end
    local mastery = self:mastery(unit)
    local level = self:level(unit)
    for _, entry in ipairs(payload.targets or {}) do
        local target = entry.unit
        if target and target:isAlive() and target:getSide() ~= unit:getSide() then
            local lost = math.max(0, math.min(entry.damage or 0, (entry.healthBeforeAttack or 0) - target:getAvailableHealth()))
            local extra = self:extraDamage(lost, level, mastery)
            if extra > 0 then
                local dealt, killed = server:damageUnit(battle, target, extra)
                if dealt > 0 then
                    server:appendLog(battle, {append = {LOG .. "damage"}, replaceNumbers = {dealt}})
                    BattleLog.creaturesPerish(server, battle, target, killed or 0)
                end
            end
            if mastery > 0 and target:isAlive() and not target:hasBonuses({type = "SIEGE_WEAPON"}) then
                self:reduceSpeed(server, battle, target, mastery)
            end
        end
    end
end

function Script:reduceSpeed(server, battle, target, mastery)
    local filter = {type = "STACKS_SPEED"}
    local current = target:getBonusesValue(filter)
    if current <= 1 then return end
    local base = target:getBonuses({type = "STACKS_SPEED", sourceType = ENUM.BonusSource.creatureAbility}):filter(function(b)
        return b:getSourceID() == target:getCreature():getJsonKey()
    end):totalValue()
    if base <= 0 then return end
    local slowed = target:getBonuses({type = "STACKS_SPEED", sourceType = ENUM.BonusSource.spellEffect}):filter(function(b)
        return b:getSourceID() == "core:slow"
    end):size() > 0
    local floor = math.max(1, math.floor(base / (slowed and 3 or 2)))
    -- Do not turn temporary spell speed into a permanent movement penalty.
    local stable = target:getBonuses(filter):filter(function(b)
        return b:getSource() ~= ENUM.BonusSource.spellEffect
    end):totalValue()
    local remaining = math.max(0, stable - math.max(1, math.floor(base / 2)))
    local loss = math.min(mastery, remaining, math.max(0, current - floor))
    if loss <= 0 then return end
    server:addUnitBonus(battle, target, {
        type = "STACKS_SPEED", val = -loss, valueType = ENUM.BonusValueType.additiveValue,
        duration = ENUM.BonusDuration.oneBattle, sourceType = ENUM.BonusSource.creatureAbility,
        sourceID = BALLISTA, hidden = true
    }, true)
    local actual = current - target:getBonusesValue(filter)
    if actual > 0 then server:appendLog(battle, {append = {LOG .. "speed"}, replaceNumbers = {actual}}) end
end

return Script
