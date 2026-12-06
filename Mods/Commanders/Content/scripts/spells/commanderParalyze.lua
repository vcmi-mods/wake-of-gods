-- Keep the core Paralyze spell and its immunity checks. Only commander casts
-- use the original WoG duration and mark the successful paralysis of this hit.
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local function commanderCaster(mechanics)
    if mechanics:getSpell():getJsonKey() ~= "core:paralyze" then return nil end
    local caster = mechanics:getUnitCaster()
    if caster and caster:isCommander() then return caster end
    return nil
end

function Script:convertBonuses(mechanics)
    local bonuses = Base.convertBonuses(self, mechanics)
    if commanderCaster(mechanics) then
        for _, bonus in pairs(bonuses) do bonus.turns = 3 end
    end
    return bonuses
end

function Script:apply(mechanics, server, target)
    Base.apply(self, mechanics, server, target)
    local caster = commanderCaster(mechanics)
    if not caster or not caster:isAlive() then return end
    if not caster:hasBonuses({type = "COMBAT_EVENT_TRIGGER", subtype = "core:deathStare"}) then return end
    for _, dest in ipairs(target) do
        if dest.unit and dest.unit:isAlive() then
            -- The next physical attack packet removes UNTIL_ATTACK before
            -- after-attack spells and triggers execute. No persistent Lua state.
            server:addUnitBonus(mechanics:getBattle(), caster, {
                type = "NONE", val = 1, duration = "UNTIL_ATTACK", hidden = true,
                sourceType = "OTHER", stacking = "wogCommanderDidParalyze"
            }, false)
            return
        end
    end
end

return Script
