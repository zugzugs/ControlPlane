local ADDON, CP = ...

CP.UI = { rows = {}, abilityRows = {} }
local UI = CP.UI

local function SpellTexture(spellID)
    if C_Spell and C_Spell.GetSpellTexture then return C_Spell.GetSpellTexture(spellID) end
    if GetSpellTexture then return GetSpellTexture(spellID) end
end

local function SpellName(spellID)
    if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(spellID) end
    if GetSpellInfo then return GetSpellInfo(spellID) end
    return "Control"
end

local function CreateText(parent, size, justify)
    local text = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    text:SetFont(STANDARD_TEXT_FONT, size or 12, "")
    text:SetJustifyH(justify or "LEFT")
    return text
end

local function SetBackdrop(frame)
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    frame:SetBackdropColor(0.035, 0.045, 0.065, 0.96)
    frame:SetBackdropBorderColor(0.2, 0.55, 0.75, 0.9)
end

function UI:Create()
    if self.frame then return end
    local frame = CreateFrame("Frame", "ControlPlaneFrame", UIParent, "BackdropTemplate")
    self.frame = frame
    frame:SetSize(570, 420)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    SetBackdrop(frame)
    frame:SetScript("OnDragStart", function(f) if not CP.db.locked then f:StartMoving() end end)
    frame:SetScript("OnDragStop", function(f)
        f:StopMovingOrSizing()
        local x, y = f:GetCenter()
        local ux, uy = UIParent:GetCenter()
        CP.db.x, CP.db.y = x - ux, y - uy
    end)

    local title = CreateText(frame, 16)
    title:SetPoint("TOPLEFT", 14, -12)
    title:SetText("|cff69ccf0CONTROL|rPLANE")
    local subtitle = CreateText(frame, 10)
    subtitle:SetPoint("LEFT", title, "RIGHT", 9, -1)
    subtitle:SetText("TBC GROUP CONTROL")
    subtitle:SetTextColor(0.55, 0.62, 0.7)

    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -3, -3)

    self.target = CreateText(frame, 12)
    self.target:SetPoint("TOPLEFT", 14, -42)
    self.target:SetText("Target: none")

    self.coverage = CreateText(frame, 11)
    self.coverage:SetPoint("TOPRIGHT", -14, -44)

    local leftHeader = CreateText(frame, 11)
    leftHeader:SetPoint("TOPLEFT", 14, -69)
    leftHeader:SetText("LIVE CAPABILITIES")
    leftHeader:SetTextColor(0.4, 0.75, 1)
    local rightHeader = CreateText(frame, 11)
    rightHeader:SetPoint("TOPLEFT", 303, -69)
    rightHeader:SetText("MARK ASSIGNMENTS")
    rightHeader:SetTextColor(0.4, 0.75, 1)

    self.abilityContainer = CreateFrame("Frame", nil, frame)
    self.abilityContainer:SetPoint("TOPLEFT", 14, -88)
    self.abilityContainer:SetSize(272, 275)

    self.assignmentContainer = CreateFrame("Frame", nil, frame)
    self.assignmentContainer:SetPoint("TOPLEFT", 303, -88)
    self.assignmentContainer:SetSize(252, 275)

    local announce = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    announce:SetSize(112, 24)
    announce:SetPoint("BOTTOMRIGHT", -14, 13)
    announce:SetText("Announce")
    announce:SetScript("OnClick", function() CP.Tracker:AnnounceAssignments() end)

    local clear = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    clear:SetSize(82, 24)
    clear:SetPoint("RIGHT", announce, "LEFT", -6, 0)
    clear:SetText("Clear")
    clear:SetScript("OnClick", function()
        if not CP:IsLeader() then CP:Print("leader or assistant permission required.") return end
        CP.db.assignments = {}; CP:Fire("ASSIGNMENTS_CHANGED"); CP.Comms:SendAssignments()
    end)

    self.hint = CreateText(frame, 10)
    self.hint:SetPoint("BOTTOMLEFT", 14, 20)
    self.hint:SetText("Click a capability, then a marker to assign")
    self.hint:SetTextColor(0.55, 0.62, 0.7)
    self:ApplyPosition()
end

function UI:ApplyPosition()
    if not self.frame then return end
    self.frame:ClearAllPoints()
    self.frame:SetPoint("CENTER", UIParent, "CENTER", CP.db.x or 0, CP.db.y or 100)
    self.frame:SetScale(CP.db.scale or 1)
end

function UI:Toggle()
    self:Create()
    if self.frame:IsShown() then self.frame:Hide() else self.frame:Show(); self:Refresh() end
end

function UI:ClearRows(rows)
    for _, row in ipairs(rows) do row:Hide() end
end

function UI:AbilityRow(index)
    local row = self.abilityRows[index]
    if row then return row end
    row = CreateFrame("Button", nil, self.abilityContainer, "BackdropTemplate")
    row:SetSize(272, 22)
    row:SetPoint("TOPLEFT", 0, -(index - 1) * 23)
    row:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    row:SetBackdropColor(0.08, 0.1, 0.14, index % 2 == 0 and 0.8 or 0.45)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(18, 18); row.icon:SetPoint("LEFT", 2, 0)
    row.text = CreateText(row, 11); row.text:SetPoint("LEFT", 24, 0)
    row.cd = CreateText(row, 10, "RIGHT"); row.cd:SetPoint("RIGHT", -5, 0)
    row:SetScript("OnClick", function(button)
        UI.selected = { player = button.player, spell = button.spell }
        UI.hint:SetText("Selected " .. button.player .. " — now click a marker")
        UI:Refresh()
    end)
    self.abilityRows[index] = row
    return row
end

function UI:AssignmentRow(index)
    local row = self.rows[index]
    if row then return row end
    local mark = CP.Data.MARKS[index]
    row = CreateFrame("Button", nil, self.assignmentContainer, "BackdropTemplate")
    row:SetSize(252, 31)
    row:SetPoint("TOPLEFT", 0, -(index - 1) * 33)
    row:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    row:SetBackdropColor(0.07, 0.09, 0.12, 0.8)
    row.icon = row:CreateTexture(nil, "ARTWORK"); row.icon:SetTexture(mark.icon)
    row.icon:SetSize(23, 23); row.icon:SetPoint("LEFT", 4, 0)
    row.text = CreateText(row, 11); row.text:SetPoint("LEFT", 33, 0)
    row:SetScript("OnClick", function()
        if not CP:IsLeader() then CP:Print("leader or assistant permission required.") return end
        if UI.selected then
            CP.db.assignments[mark.index] = { player = UI.selected.player, spell = UI.selected.spell }
            UI.selected = nil
        else
            CP.db.assignments[mark.index] = nil
        end
        CP:Fire("ASSIGNMENTS_CHANGED"); CP.Comms:SendAssignments()
    end)
    self.rows[index] = row
    return row
end

function UI:Refresh()
    if not self.frame or not self.frame:IsShown() then return end
    local creature = UnitExists("target") and UnitCreatureType("target") or nil
    local targetName = UnitExists("target") and UnitName("target") or "none"
    self.target:SetText("Target: |cffffffff" .. targetName .. "|r" .. (creature and ("  •  " .. creature) or ""))
    self:ClearRows(self.abilityRows)
    local abilities, interrupts, controls = {}, 0, 0
    for _, member in ipairs(CP:GetRoster()) do
        for _, ability in ipairs(CP.Data.ABILITIES[member.class] or {}) do
            local selfUnavailable = member.unit == "player" and IsPlayerSpell and not IsPlayerSpell(ability.spell)
            local outdoorUnavailable = ability.outdoors and IsOutdoors and not IsOutdoors()
            if CP.Data:IsEligible(ability, creature) and not selfUnavailable and not outdoorUnavailable then
                table.insert(abilities, { member = member, ability = ability })
                if ability.kind == "interrupt" then interrupts = interrupts + 1 else controls = controls + 1 end
            end
        end
    end
    table.sort(abilities, function(a, b)
        if a.ability.kind ~= b.ability.kind then return a.ability.kind < b.ability.kind end
        return a.member.name < b.member.name
    end)
    for index, item in ipairs(abilities) do
        if index > 12 then break end
        local row = self:AbilityRow(index)
        local color = CP.Data.CLASS_COLORS[item.member.class] or "ffffff"
        row.icon:SetTexture(SpellTexture(item.ability.spell))
        row.text:SetText("|cff" .. color .. item.member.name:gsub("%-.*", "") .. "|r  " .. item.ability.name)
        local remaining = CP.Tracker:CooldownRemaining(item.member.name, item.ability.spell)
        row.cd:SetText(remaining > 0 and (math.ceil(remaining) .. "s") or (item.ability.kind == "interrupt" and "KICK" or "CC"))
        row.cd:SetTextColor(remaining > 0 and 1 or 0.35, remaining > 0 and 0.35 or 0.9, 0.35)
        row.player, row.spell = item.member.name, item.ability.spell
        row:SetBackdropColor(UI.selected and UI.selected.player == row.player and UI.selected.spell == row.spell and 0.15 or 0.08, 0.14, 0.18, 0.85)
        row:Show()
    end
    self.coverage:SetText(string.format("|cff66dd88%d interrupts|r  •  |cffbb88ff%d controls|r", interrupts, controls))

    for index, mark in ipairs(CP.Data.MARKS) do
        local row = self:AssignmentRow(index)
        local a = CP.db.assignments[mark.index]
        if a then
            local spellName = SpellName(a.spell)
            row.text:SetText("|cffffffff" .. a.player:gsub("%-.*", "") .. "|r\n|cff8f9aaa" .. (spellName or "Control") .. "|r")
        else
            row.text:SetText("|cff637080Unassigned|r")
        end
        row:Show()
    end
end

CP:On("INITIALIZED", function() UI:Create(); UI.frame:Hide() end)
for _, event in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_TARGET_CHANGED", "ASSIGNMENTS_CHANGED", "TRACKER_UPDATED" }) do
    CP:On(event, function() UI:Refresh() end)
end
