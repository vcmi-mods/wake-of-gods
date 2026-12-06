local Heal = require("spells/heal")
local Script = setmetatable({}, {__index = Heal})
Script.__index = Script
local function skill(caster)
    if not caster then return 0 end
    return math.max(0, math.min(3, caster:getBonusesValue({type="BATTLE_EVENT_TRIGGER", subtype="wake-of-gods.mapobjects.enhanced-war-machines-i.firstaidtent:tentMastery"})))
end
local function level(caster)
    if not caster then return 1 end
    local k = caster:getCreature():getJsonKey()
    return tonumber(k:match("^wake%-of%-gods%.mapobjects%.enhanced%-war%-machines%-i%.firstaidtent:tentLevel([2-5])$")) or 1
end
local function effect(self, mechanics)
    local c = mechanics:getUnitCaster()
    local key = c and c:getCreature():getJsonKey()
    if key ~= "core:firstAidTent" and not (key and key:match("^wake%-of%-gods%.mapobjects%.enhanced%-war%-machines%-i%.firstaidtent:tentLevel[2-5]$")) then
        -- Other creatures using core:firstAid retain native healing parameters.
        return setmetatable({healLevel=self.healLevel, healPower=self.healPower,
            minValue=self.minValue, minFullUnits=self.minFullUnits}, {__index=Heal})
    end
    local s = skill(c)
    local out = setmetatable({healLevel = s > 0 and "resurrect" or "heal", healPower="permanent"}, {__index = Heal})
    function out:getHealAmount(m, unit, server)
        -- The native First Aid skill value includes the hero's specialty scaling.
        -- Keep mastery separate: a larger heal must not grant resurrection rights.
        local base = 25 * (s + 1)
        if c and s > 0 then
            local native = c:getBonusesValue({type="SPECIFIC_SPELL_POWER", subtype="core:firstAid"})
            if native > 0 then base = native end
        end
        return math.floor(base * (80 + 20 * level(c) + s) / 100)
    end
    return out
end
function Script:isValidTarget(m, u) return effect(self,m):isValidTarget(m,u) end
function Script:getHealthChange(m,t) return effect(self,m):getHealthChange(m,t) end
function Script:apply(m,s,t) return effect(self,m):apply(m,s,t) end
return Script
