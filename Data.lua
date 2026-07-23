local ADDON, CP = ...

CP.Data = {}

CP.Data.CLASS_COLORS = {
    WARRIOR = "c79c6e", PALADIN = "f58cba", HUNTER = "abd473",
    ROGUE = "fff569", PRIEST = "ffffff", SHAMAN = "0070de",
    MAGE = "69ccf0", WARLOCK = "9482c9", DRUID = "ff7d0a",
}

-- kind: interrupt, hard (breaks on damage), soft (short/disorient), stun.
-- creatures omitted means the spell works on normal creature types.
CP.Data.ABILITIES = {
    WARRIOR = {
        { spell = 6552,  name = "Pummel",             kind = "interrupt", cooldown = 10, range = 5 },
        { spell = 72,    name = "Shield Bash",        kind = "interrupt", cooldown = 12, range = 5 },
        { spell = 5246,  name = "Intimidating Shout", kind = "soft",      cooldown = 180, range = 8 },
    },
    PALADIN = {
        { spell = 853,   name = "Hammer of Justice",  kind = "stun",      cooldown = 60, range = 10 },
        { spell = 20066, name = "Repentance",         kind = "hard",      cooldown = 60, range = 20,
          creatures = { Humanoid = true, Demon = true, Undead = true, Dragonkin = true, Giant = true } },
    },
    HUNTER = {
        { spell = 1499,  name = "Freezing Trap",      kind = "hard",      cooldown = 30, range = 40,
          creatures = { Beast = true, Humanoid = true, Undead = true, Demon = true, Dragonkin = true, Giant = true, Elemental = true } },
        { spell = 19503, name = "Scatter Shot",       kind = "soft",      cooldown = 30, range = 15 },
        { spell = 34490, name = "Silencing Shot",     kind = "interrupt", cooldown = 20, range = 35 },
    },
    ROGUE = {
        { spell = 1766,  name = "Kick",               kind = "interrupt", cooldown = 10, range = 5 },
        { spell = 6770,  name = "Sap",                kind = "hard",      cooldown = 0, range = 5, outOfCombat = true,
          creatures = { Humanoid = true, Beast = true, Demon = true, Dragonkin = true } },
        { spell = 2094,  name = "Blind",              kind = "hard",      cooldown = 180, range = 10 },
        { spell = 408,   name = "Kidney Shot",        kind = "stun",      cooldown = 20, range = 5 },
    },
    PRIEST = {
        { spell = 8122,  name = "Psychic Scream",     kind = "soft",      cooldown = 30, range = 8 },
        { spell = 15487, name = "Silence",            kind = "interrupt", cooldown = 45, range = 30 },
        { spell = 9484,  name = "Shackle Undead",     kind = "hard",      cooldown = 0, range = 30,
          creatures = { Undead = true } },
    },
    SHAMAN = {
        { spell = 8042,  name = "Earth Shock",        kind = "interrupt", cooldown = 6, range = 20 },
    },
    MAGE = {
        { spell = 2139,  name = "Counterspell",       kind = "interrupt", cooldown = 24, range = 30 },
        { spell = 118,   name = "Polymorph",          kind = "hard",      cooldown = 0, range = 30,
          creatures = { Humanoid = true, Beast = true, Critter = true } },
    },
    WARLOCK = {
        { spell = 5782,  name = "Fear",               kind = "hard",      cooldown = 0, range = 20,
          creatures = { Humanoid = true, Beast = true } },
        { spell = 710,   name = "Banish",             kind = "hard",      cooldown = 0, range = 30,
          creatures = { Demon = true, Elemental = true } },
        { spell = 19647, name = "Spell Lock",         kind = "interrupt", cooldown = 24, range = 30, pet = true },
        { spell = 30283, name = "Shadowfury",         kind = "stun",      cooldown = 20, range = 30 },
    },
    DRUID = {
        { spell = 2637,  name = "Hibernate",          kind = "hard",      cooldown = 0, range = 30,
          creatures = { Beast = true, Dragonkin = true } },
        { spell = 339,   name = "Entangling Roots",   kind = "hard",      cooldown = 0, range = 30, outdoors = true },
        { spell = 16979, name = "Feral Charge",       kind = "interrupt", cooldown = 15, range = 25 },
        { spell = 5211,  name = "Bash",               kind = "stun",      cooldown = 60, range = 5 },
        { spell = 33786, name = "Cyclone",            kind = "hard",      cooldown = 0, range = 20 },
    },
}

CP.Data.MARKS = {
    { index = 8, name = "Skull",    icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8" },
    { index = 7, name = "Cross",    icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_7" },
    { index = 6, name = "Square",   icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_6" },
    { index = 5, name = "Moon",     icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_5" },
    { index = 4, name = "Triangle", icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_4" },
    { index = 3, name = "Diamond",  icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_3" },
    { index = 2, name = "Circle",   icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_2" },
    { index = 1, name = "Star",     icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1" },
}

function CP.Data:GetAbility(class, spellID)
    for _, ability in ipairs(self.ABILITIES[class] or {}) do
        if ability.spell == spellID then return ability end
    end
end

function CP.Data:IsEligible(ability, creatureType)
    if not ability.creatures or not creatureType or creatureType == "Not specified" then return true end
    return ability.creatures[creatureType] == true
end

function CP.Data:IsControlSpell(spellName)
    if not spellName then return false end
    for _, abilities in pairs(self.ABILITIES) do
        for _, ability in ipairs(abilities) do
            if ability.name == spellName and ability.kind ~= "interrupt" and ability.kind ~= "stun" then return true end
        end
    end
    return false
end
