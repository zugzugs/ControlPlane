local ADDON, CP = ...

CP.Comms = { peers = {}, throttle = 0 }
local Comms = CP.Comms

local function Send(prefix, message, channel, target)
    if C_ChatInfo and C_ChatInfo.SendAddonMessage then
        C_ChatInfo.SendAddonMessage(prefix, message, channel, target)
    elseif SendAddonMessage then
        SendAddonMessage(prefix, message, channel, target)
    end
end

function Comms:Send(message, target)
    local channel = target and "WHISPER" or CP:GroupChannel()
    if channel then Send(CP.prefix, message, channel, target) end
end

function Comms:Hello()
    self:Send("H;" .. CP.version)
end

function Comms:SerializeAssignments()
    local rows = {}
    for mark, assignment in pairs(CP.db.assignments) do
        local safeName = tostring(assignment.player or ""):gsub("[;|]", "")
        table.insert(rows, table.concat({ mark, safeName, assignment.spell or 0 }, ","))
    end
    table.sort(rows)
    return table.concat(rows, "|")
end

function Comms:SendAssignments()
    if not CP:IsLeader() then return end
    self:Send("A;" .. self:SerializeAssignments())
end

function Comms:ReceiveAssignments(payload, sender)
    local authorized = false
    for _, member in ipairs(CP:GetRoster()) do
        if member.name == sender and (UnitIsGroupLeader(member.unit) or UnitIsGroupAssistant(member.unit)) then
            authorized = true
            break
        end
    end
    if not authorized then return end
    local assignments = {}
    for row in payload:gmatch("[^|]+") do
        local mark, player, spell = row:match("^(%d+),([^,]+),(%d+)$")
        if mark then assignments[tonumber(mark)] = { player = player, spell = tonumber(spell) } end
    end
    CP.db.assignments = assignments
    CP:Fire("ASSIGNMENTS_CHANGED")
end

local function OnAddonMessage(prefix, message, channel, sender)
    if prefix ~= CP.prefix or sender == CP:PlayerName("player") then return end
    local kind, payload = message:match("^(%u);?(.*)$")
    if kind == "H" then
        Comms.peers[sender] = { version = payload, seen = GetTime() }
    elseif kind == "A" then
        Comms:ReceiveAssignments(payload, sender)
    elseif kind == "U" then
        local spell, targetGUID = payload:match("^(%d+),(.+)$")
        CP:Fire("REMOTE_ABILITY_USED", sender, tonumber(spell), targetGUID)
    end
end

CP:On("INITIALIZED", function()
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
        C_ChatInfo.RegisterAddonMessagePrefix(CP.prefix)
    elseif RegisterAddonMessagePrefix then
        RegisterAddonMessagePrefix(CP.prefix)
    end
    CP.events:RegisterEvent("CHAT_MSG_ADDON")
end)
CP:On("CHAT_MSG_ADDON", OnAddonMessage)
CP:On("GROUP_ROSTER_UPDATE", function() C_Timer.After(1, function() Comms:Hello() end) end)
