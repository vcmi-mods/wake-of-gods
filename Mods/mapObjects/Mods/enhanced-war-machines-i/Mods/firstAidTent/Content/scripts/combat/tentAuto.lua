local Base = require("battleEvent/battleEvent")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script
local MASTERY = "wake-of-gods.mapobjects.enhanced-war-machines-i.firstaidtent:tentMastery"
local KEY = "wake-of-gods.mapobjects.enhanced-war-machines-i.firstaidtent:tentAuto"
local SPELL = "wake-of-gods.mapobjects.enhanced-war-machines-i.firstaidtent:ewmFirstAid"
local CAP = KEY .. ".charge"
local USED = KEY .. ".used"
local function noSkill(unit)
    return unit:getBonusesValue({type="BATTLE_EVENT_TRIGGER", subtype=MASTERY}) == 0
end
local function ownCasts(unit)
    return unit:getBonuses({type="CASTS"}):filter(function(b)
        return b:getSource() == ENUM.BonusSource.creatureAbility
            and (b:getStacking() == CAP or b:getStacking() == USED)
    end)
end
local function addCharge(server,battle,unit,key,value)
    server:addUnitBonus(battle,unit,{
        type="CASTS", val=value, duration=ENUM.BonusDuration.oneBattle,
        sourceType=ENUM.BonusSource.creatureAbility, sourceID=unit:getCreature():getJsonKey(),
        stacking=key, hidden=true
    },true)
end
function Script:onBattleSetup(server, battle, unit)
    if noSkill(unit) then
        -- The original level-one tent retains its native automatic turn.
        if unit:getCreature():getJsonKey() == "core:firstAidTent" then return end
        server:addUnitBonus(battle, unit, {
            type="NOT_ACTIVE", val=1, duration=ENUM.BonusDuration.oneBattle,
            sourceType=ENUM.BonusSource.creatureAbility, sourceID=unit:getCreature():getJsonKey(),
            stacking=KEY, hidden=true
        }, false)
        return
    end
    -- Retain HEALER so native AI and ordinary healing remain available.
    -- The extra unit-spell action targets fallen stacks by hex.
    if ownCasts(unit):size() > 0 then return end
    server:addUnitBonus(battle,unit,{
        type="SPELLCASTER", subtype=SPELL, val=3, duration=ENUM.BonusDuration.oneBattle,
        sourceType=ENUM.BonusSource.creatureAbility, sourceID=unit:getCreature():getJsonKey(),
        stacking=KEY .. ".spell", hidden=true
    },true)
    addCharge(server,battle,unit,CAP,1)
end
function Script:onUnitSpellcast(server,battle,unit,other,payload)
    if not unit:isAlive() or noSkill(unit) or not payload or not payload.spell
        or payload.spell:getJsonKey() ~= SPELL then return end
    local list = ownCasts(unit)
    for i=1,list:size() do
        if list:getBonus(i):getStacking() == USED then return end
    end
    if list:size() > 0 then addCharge(server,battle,unit,USED,0) end
end
function Script:onRoundStart(server, battle, unit)
    if not unit:isAlive() then return end
    if not noSkill(unit) then
        local list=ownCasts(unit)
        local cap,spent=0,false
        for i=1,list:size() do
            local b=list:getBonus(i)
            if b:getStacking()==CAP then cap=math.max(cap,b:getVal()) end
            if b:getStacking()==USED then spent=true end
        end
        if spent and cap>0 then
            server:removeUnitBonuses(battle,unit,list)
            addCharge(server,battle,unit,CAP,cap+1)
        end
        return
    end
    if unit:getCreature():getJsonKey()=="core:firstAidTent" then return end
    if battle:getUnitController(unit) ~= unit:getOwner() then return end
    local best, missing = nil, 0
    for _, target in ipairs(battle:getUnitsIf(function(t)
        return t:isValidTarget(false) and not t:hasBonuses({type="SIEGE_WEAPON"})
            and t:getSide() == unit:getSide()
            and battle:getUnitController(t) == unit:getOwner()
    end)) do
        local wounds = target:getMaxHealth() - target:getFirstHPleft()
        if wounds > missing or (wounds == missing and wounds > 0 and target:unitID() < best:unitID()) then
            best, missing = target, wounds
        end
    end
    if not best then return end
    server:castSpell(battle, unit, LIBRARY:getSpellByName(SPELL), {best}, 0)
end
return Script
