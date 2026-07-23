local ADDON, CP = ...

ControlPlane = CP
CP.version = "1.0.0"
CP.prefix = "CTRLPLN1"
CP.events = CreateFrame("Frame")
CP.callbacks = {}

local defaults = {
    enabled = true,
    locked = false,
    scale = 1,
    showMinimap = true,
    warnBreaks = true,
    announceAssignments = true,
    x = 0,
    y = 100,
    assignments = {},
}

local function CopyDefaults(source, destination)
    if type(destination) ~= "table" then destination = {} end
    for key, value in pairs(source) do
        if type(value) == "table" then
            destination[key] = CopyDefaults(value, destination[key])
        elseif destination[key] == nil then
            destination[key] = value
        end
    end
    return destination
end

function CP:Print(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cff69ccf0ControlPlane:|r " .. tostring(message))
end

function CP:On(event, callback)
    self.callbacks[event] = self.callbacks[event] or {}
    table.insert(self.callbacks[event], callback)
end

function CP:Fire(event, ...)
    for _, callback in ipairs(self.callbacks[event] or {}) do
        callback(...)
    end
end

function CP:PlayerName(unit)
    local name, realm = UnitName(unit or "player")
    if realm and realm ~= "" then return name .. "-" .. realm end
    return name
end

function CP:IsLeader()
    return not IsInGroup() or UnitIsGroupLeader("player") or UnitIsGroupAssistant("player")
end

function CP:GroupChannel()
    if IsInRaid() then return "RAID" end
    if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
    if IsInGroup() then return "PARTY" end
end

function CP:GetRoster()
    local roster = {}
    local count = IsInRaid() and GetNumGroupMembers() or math.max(GetNumSubgroupMembers(), 0)
    if not IsInGroup() then count = 0 end
    for i = 1, count do
        local unit = IsInRaid() and ("raid" .. i) or ("party" .. i)
        if UnitExists(unit) then
            local _, class = UnitClass(unit)
            table.insert(roster, { unit = unit, name = self:PlayerName(unit), class = class, online = UnitIsConnected(unit) })
        end
    end
    local _, playerClass = UnitClass("player")
    local playerName = self:PlayerName("player")
    local found = false
    for _, member in ipairs(roster) do if member.name == playerName then found = true end end
    if not found then table.insert(roster, 1, { unit = "player", name = playerName, class = playerClass, online = true }) end
    table.sort(roster, function(a, b) return a.name < b.name end)
    return roster
end

function CP:Initialize()
    ControlPlaneDB = CopyDefaults(defaults, ControlPlaneDB)
    ControlPlaneCharDB = ControlPlaneCharDB or { learned = {} }
    self.db = ControlPlaneDB
    self.charDB = ControlPlaneCharDB
    self:Fire("INITIALIZED")
    self:Print("loaded. Type |cffffffff/cp|r to open; |cffffffff/cp help|r for commands.")
end

CP.events:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" and ... == ADDON then CP:Initialize() end
    CP:Fire(event, ...)
end)
CP.events:RegisterEvent("ADDON_LOADED")
CP.events:RegisterEvent("GROUP_ROSTER_UPDATE")
CP.events:RegisterEvent("PLAYER_TARGET_CHANGED")
CP.events:RegisterEvent("PLAYER_ENTERING_WORLD")

SLASH_CONTROLPLANE1 = "/controlplane"
SLASH_CONTROLPLANE2 = "/cp"
SlashCmdList.CONTROLPLANE = function(input)
    local command, rest = input:match("^(%S*)%s*(.-)$")
    command = command:lower()
    if command == "reset" then
        CP.db.x, CP.db.y, CP.db.scale = 0, 100, 1
        if CP.UI then CP.UI:ApplyPosition() end
        CP:Print("window position reset.")
    elseif command == "lock" then
        CP.db.locked = not CP.db.locked
        CP:Print(CP.db.locked and "window locked." or "window unlocked.")
    elseif command == "clear" then
        CP.db.assignments = {}
        CP:Fire("ASSIGNMENTS_CHANGED")
        if CP.Comms then CP.Comms:SendAssignments() end
    elseif command == "announce" then
        if CP.Tracker then CP.Tracker:AnnounceAssignments() end
    elseif command == "help" then
        CP:Print("/cp — toggle window; /cp lock; /cp clear; /cp announce; /cp reset")
    else
        CP.UI:Toggle()
    end
end

