local ADDON, CP = ...

CP.Tracker = { cooldowns = {}, controls = {}, recentBreaks = {} }
local Tracker = CP.Tracker

local AURA_APPLIED = { SPELL_AURA_APPLIED = true, SPELL_AURA_REFRESH = true }
local AURA_REMOVED = { SPELL_AURA_REMOVED = true, SPELL_AURA_BROKEN = true, SPELL_AURA_BROKEN_SPELL = true }

function Tracker:RecordUse(sourceName, spellID, targetGUID, spellName)
    local _, class
    for _, member in ipairs(CP:GetRoster()) do
        if member.name == sourceName then class = member.class break end
    end
    local ability = class and CP.Data:GetAbility(class, spellID)
    if not ability and class and spellName then
        for _, candidate in ipairs(CP.Data.ABILITIES[class] or {}) do
            if candidate.name == spellName then ability = candidate break end
        end
    end
    if not ability then return end
    self.cooldowns[sourceName .. ":" .. ability.spell] = GetTime() + ability.cooldown
    CP:Fire("TRACKER_UPDATED")
end

function Tracker:CooldownRemaining(player, spellID)
    return math.max(0, (self.cooldowns[player .. ":" .. spellID] or 0) - GetTime())
end

function Tracker:AssignmentForTarget(destGUID)
    if not destGUID then return end
    for mark, assignment in pairs(CP.db.assignments) do
        local unit = "target"
        if UnitGUID(unit) == destGUID and GetRaidTargetIndex(unit) == tonumber(mark) then
            return assignment, tonumber(mark)
        end
    end
end

function Tracker:WarnBreak(destGUID, destName, spellID, breakerName)
    local assignment, mark = self:AssignmentForTarget(destGUID)
    if not assignment or not CP.db.warnBreaks then return end
    local key = tostring(destGUID) .. ":" .. tostring(spellID)
    if GetTime() - (self.recentBreaks[key] or 0) < 2 then return end
    self.recentBreaks[key] = GetTime()
    local markName = CP.Data.MARKS[9 - mark] and CP.Data.MARKS[9 - mark].name or tostring(mark)
    RaidNotice_AddMessage(RaidWarningFrame, markName .. " control broke! " .. (breakerName and ("(" .. breakerName .. ")") or ""), ChatTypeInfo.RAID_WARNING)
    PlaySound(SOUNDKIT.RAID_WARNING, "Master")
end

function Tracker:OnCombatLog()
    local _, subevent, _, sourceGUID, sourceName, _, _, destGUID, destName, _, _, spellID, spellName = CombatLogGetCurrentEventInfo()
    if subevent == "SPELL_CAST_SUCCESS" and sourceName and spellID then
        self:RecordUse(sourceName, spellID, destGUID, spellName)
        if sourceGUID == UnitGUID("player") then
            -- Send our canonical ability ID so other clients do not need rank maps.
            local _, class = UnitClass("player")
            local canonical = CP.Data:GetAbility(class, spellID)
            if not canonical then
                for _, candidate in ipairs(CP.Data.ABILITIES[class] or {}) do
                    if candidate.name == spellName then canonical = candidate break end
                end
            end
            if canonical then CP.Comms:Send("U;" .. canonical.spell .. "," .. (destGUID or "none")) end
        end
    elseif AURA_APPLIED[subevent] and CP.Data:IsControlSpell(spellName) then
        self.controls[destGUID] = { spell = spellID, source = sourceName, applied = GetTime() }
    elseif AURA_REMOVED[subevent] then
        if self.controls[destGUID] and (subevent == "SPELL_AURA_BROKEN" or subevent == "SPELL_AURA_BROKEN_SPELL") then
            self:WarnBreak(destGUID, destName, spellID, sourceName)
        end
        self.controls[destGUID] = nil
    end
end

function Tracker:AnnounceAssignments()
    local channel = CP:GroupChannel()
    if not channel then CP:Print("join a group to announce assignments.") return end
    local rows = {}
    for _, markData in ipairs(CP.Data.MARKS) do
        local a = CP.db.assignments[markData.index]
        if a then
            local abilityName = "control"
            for class, abilities in pairs(CP.Data.ABILITIES) do
                local found = CP.Data:GetAbility(class, a.spell)
                if found then abilityName = found.name break end
            end
            table.insert(rows, "{rt" .. markData.index .. "} " .. a.player .. ": " .. abilityName)
        end
    end
    if #rows == 0 then CP:Print("no assignments to announce.") return end
    SendChatMessage("ControlPlane: " .. table.concat(rows, "  |  "), channel)
end

CP:On("INITIALIZED", function() CP.events:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED") end)
CP:On("COMBAT_LOG_EVENT_UNFILTERED", function() Tracker:OnCombatLog() end)
CP:On("REMOTE_ABILITY_USED", function(player, spell, target) Tracker:RecordUse(player, spell, target) end)
