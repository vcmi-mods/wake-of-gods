local Base = require("battleEvent/battleEvent")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script
local CART = "wake-of-gods.mapobjects.enhanced-war-machines-i:cartLevel2"
local CARTS = {}
for level = 2, 5 do CARTS["wake-of-gods.mapobjects.enhanced-war-machines-i:cartLevel" .. level] = true end
local KEY = "enhanced-war-machines-i.credit042"
local FLOOR = "enhanced-war-machines-i.floor042"
local function own(b)
    return b:getSource() == ENUM.BonusSource.creatureAbility
        and (b:getStacking() == KEY or b:getStacking() == FLOOR)
end
local function supported(battle, unit)
    if battle:getUnitController(unit) ~= unit:getOwner() then return false end
    local carts = battle:getUnitsIf(function(cart)
        return cart:getSide() == unit:getSide() and CARTS[cart:getCreature():getJsonKey()] == true
    end)
    if #carts == 0 then return true end
    for _, cart in ipairs(carts) do if cart:isAlive() then return true end end
    return false
end
local function rebase(server, battle, unit, delta)
    if not unit:isAlive() then return end
    local shots = unit:getBonuses({type = "SHOTS"})
    local list = shots:filter(own)
    local credit, floor = 0, nil
    for i = 1, list:size() do
        local b = list:getBonus(i)
        if b:getStacking() == KEY then credit = math.max(credit, b:getVal())
        else floor = b:getVal() end
    end
    if credit == 0 and delta == 0 then return end
    -- A valid credit pair needs no rewrite while the underlying capacity is unchanged.
    local unchanged = credit > 0 and list:size() == 2 and floor ~= nil
        and shots:filter(function(b) return not own(b) end):totalValue() == floor - credit
    if unchanged and delta <= 0 then return end
    if not unchanged and list:size() > 0 then server:removeUnitBonuses(battle, unit, list) end
    local capacity = unchanged and (floor - credit) or unit:getBonusesValue({type = "SHOTS"})
    local function install(value)
        if value == 0 then return end
        server:addUnitBonus(battle, unit, {
            type = "SHOTS", val = capacity + value,
            valueType = ENUM.BonusValueType.independentMax,
            duration = ENUM.BonusDuration.oneBattle, sourceType = ENUM.BonusSource.creatureAbility,
            sourceID = CART, stacking = FLOOR, hidden = true
        }, true)
        server:addUnitBonus(battle, unit, {
            type = "SHOTS", val = value, valueType = ENUM.BonusValueType.independentMax,
            duration = ENUM.BonusDuration.oneBattle, sourceType = ENUM.BonusSource.creatureAbility,
            sourceID = CART, stacking = KEY, hidden = true
        }, true)
    end
    -- Rebase the historical credits first, then count only an effective increase.
    if not unchanged then install(credit) end
    if delta <= 0 then return end
    local before = unit:getBonusesValue({type = "SHOTS"})
    local existing = unit:getBonuses({type = "SHOTS"}):filter(own)
    if existing:size() > 0 then server:removeUnitBonuses(battle, unit, existing) end
    install(credit + delta)
    local after = unit:getBonusesValue({type = "SHOTS"})
    local accepted = math.min(delta, math.max(0, after - before))
    if accepted ~= delta then
        local trial = unit:getBonuses({type = "SHOTS"}):filter(own)
        if trial:size() > 0 then server:removeUnitBonuses(battle, unit, trial) end
        install(credit + accepted)
    end
end
function Script:onAfterAttack(server, battle, unit, other, payload)
    if payload and payload.ranged and unit:isAlive() and supported(battle, unit) then
        rebase(server, battle, unit, 1)
    end
end
function Script:onBeforeAttack(server, battle, unit, other, payload)
    rebase(server, battle, unit, 0)
end
function Script:onActionFinished(server, battle, unit, other, payload)
    rebase(server, battle, unit, 0)
end
function Script:onRoundStart(server, battle, unit, other, payload)
    rebase(server, battle, unit, 0)
end
return Script
