local addonName, ns = ...
local tracker, guide, bank = ns.Tracker, ns.Guide, ns.Bank
local events = CreateFrame("Frame")
local panel, settings
local rates, eta, guideEta, bankLine
local appliedEdge, appliedBackground, appliedFont

local function syncTheme()
    local anchor = _G.RXPFrame
    if not panel or not anchor then return end

    -- RestedXP updates these frame properties when its theme changes.
    local backdrop = anchor.backdrop and anchor.backdrop.edge
    if backdrop and panel.SetBackdrop then
        if appliedEdge ~= backdrop.edgeFile or appliedBackground ~= backdrop.bgFile then
            panel:SetBackdrop(backdrop)
            appliedEdge, appliedBackground = backdrop.edgeFile, backdrop.bgFile
        end
    end
    local source = anchor.BottomFrame or anchor.Footer
    if source and source.GetBackdropColor and panel.SetBackdropColor then
        panel:SetBackdropColor(source:GetBackdropColor())
        if source.GetBackdropBorderColor and panel.SetBackdropBorderColor then
            panel:SetBackdropBorderColor(source:GetBackdropBorderColor())
        end
    end
    local text = anchor.Footer and anchor.Footer.text
    if text and text.GetFont then
        local font, _, flags = text:GetFont()
        if font and font ~= appliedFont then
            rates:SetFont(font, 10, flags or "")
            eta:SetFont(font, 10, flags or "")
            guideEta:SetFont(font, 10, flags or "")
            bankLine:SetFont(font, 10, flags or "")
            appliedFont = font
        end
        if text.GetTextColor then
            local r, g, b, a = text:GetTextColor()
            rates:SetTextColor(r, g, b, a)
            eta:SetTextColor(r, g, b, a)
            guideEta:SetTextColor(r, g, b, a)
            bankLine:SetTextColor(r, g, b, a)
        end
    end
end

local function number(value)
    if not value then return "--" end
    if value >= 1000000 then return string.format("%.2fm", value / 1000000) end
    if value >= 1000 then return string.format("%.1fk", value / 1000) end
    return string.format("%.0f", value)
end

local function duration(seconds)
    if not seconds or seconds < 0 then return "--" end
    if seconds > 359999 then return "99h+" end
    seconds = math.ceil(seconds)
    if seconds >= 3600 then
        return string.format("%dh %02dm", math.floor(seconds / 3600), math.floor(seconds % 3600 / 60))
    end
    return string.format("%dm %02ds", math.floor(seconds / 60), seconds % 60)
end

local function attach()
    local anchor = _G.RXPFrame
    if not panel or not anchor then return end
    if panel:GetParent() == anchor then return end
    panel:SetParent(anchor)
    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
    panel:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -2)
    panel:SetHeight(60)
    panel:SetFrameLevel(anchor:GetFrameLevel() + 5)
end

local function refresh()
    if not panel then return end
    attach()
    syncTheme()
    bank:Refresh()
    local xpRate, killRate = tracker:Rates(settings.window * 60)
    local snap = tracker:Snapshot()
    local remaining = snap and math.max(0, snap.maximum - snap.xp)
    local etaSeconds = remaining and xpRate and xpRate > 0 and remaining / xpRate * 3600 or nil
    rates:SetText("XP/h  " .. number(xpRate) .. "     Kills/h  " .. number(killRate))
    eta:SetText("Level ETA  " .. duration(etaSeconds))
    local seconds, steps = guide:Estimate(remaining or 0)
    if tracker.pausedAt then
        guideEta:SetText("Tracking paused")
    elseif seconds and remaining then
        guideEta:SetText("Guide ETA  " .. duration(seconds) .. "  (~" .. steps .. " steps)")
    elseif guide.current then
        guideEta:SetText("Step " .. guide.current.step .. "  |  Learning pace")
    else
        guideEta:SetText("Guide ETA  --")
    end
    if not bank.available then
        bankLine:SetText("Completed quest XP  --")
    else
        local amount = bank.unknown > 0 and (bank.xp > 0 and number(bank.xp) .. "+" or "--") or number(bank.xp)
        bankLine:SetText("Completed quest XP  " .. amount .. "  |  " .. bank:Count() .. " ready")
    end
end

local function createPanel()
    panel = CreateFrame("Frame", "RXPXPCompanionFrame", UIParent,
        BackdropTemplateMixin and "BackdropTemplate" or nil)
    panel:SetSize(235, 60)
    panel:EnableMouse(true)
    local function line(y, r, g, b)
        local label = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetPoint("TOPLEFT", 7, -y)
        label:SetPoint("TOPRIGHT", -7, -y)
        label:SetJustifyH("LEFT")
        label:SetWordWrap(false)
        label:SetTextColor(r, g, b)
        return label
    end
    rates = line(5, 0.94, 0.94, 1)
    eta = line(18, 0.94, 0.94, 1)
    guideEta = line(31, 0.45, 0.88, 0.78)
    bankLine = line(44, 0.94, 0.94, 1)

    panel:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("RestedXP Companion")
        if guide.current then
            GameTooltip:AddLine(guide.current.name .. "  |  Step " .. guide.current.step, 1, 1, 1, true)
        end
        GameTooltip:AddLine("Rates use a " .. settings.window .. " minute window.", 1, 1, 1, true)
        GameTooltip:AddLine("Guide ETA uses observed completed steps.", 1, 1, 1, true)
        if bank.available then
            GameTooltip:AddLine("Ready to turn in", 0.45, 0.88, 0.78)
            for i = 1, math.min(bank:Count(), 10) do
                local quest = bank.quests[i]
                GameTooltip:AddDoubleLine(quest.title, quest.xp and number(quest.xp) .. " XP" or "--")
            end
            if bank:Count() > 10 then GameTooltip:AddLine("More: /rxpxp bank", 1, 1, 1) end
            local snap = tracker:Snapshot()
            if snap and bank.unknown == 0 then
                GameTooltip:AddLine("XP to next level after turn-ins: " ..
                    number(math.max(0, snap.maximum - snap.xp - bank.xp)), 1, 1, 1, true)
            end
        end
        GameTooltip:AddLine("/rxpxp for commands", 0.7, 0.75, 0.85)
        GameTooltip:Show()
    end)
    panel:SetScript("OnLeave", function() GameTooltip:Hide() end)
    attach()
    if not settings.visible or not _G.RXPFrame then panel:Hide() end
end

local function help()
    print("|cff59e6c7RXP XP|r /rxpxp show, hide, pause, reset, bank, window 5|15|60")
end

SLASH_RXPXP1 = "/rxpxp"
SlashCmdList.RXPXP = function(input)
    if not settings then return end
    local command, arg = (input or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    if command == "show" or command == "hide" then
        settings.visible = command == "show"
        if settings.visible and _G.RXPFrame then panel:Show() else panel:Hide() end
    elseif command == "pause" then
        tracker:TogglePause()
        guide:Reset()
        guide:Update()
    elseif command == "reset" then
        tracker:Reset()
        guide:Reset()
        guide:Update()
    elseif command == "bank" then
        bank:Invalidate()
        bank:Refresh()
        if not bank.available then
            print("Quest log unavailable.")
        else
            print("Ready quests: " .. bank:Count() .. " | Banked XP: " ..
                number(bank.xp) .. (bank.unknown > 0 and " + unknown rewards" or ""))
            for _, quest in ipairs(bank.quests) do
                print(quest.title .. " - " .. (quest.xp and number(quest.xp) .. " XP" or "XP unavailable"))
            end
        end
    elseif command == "window" then
        local minutes = tonumber(arg)
        if minutes == 5 or minutes == 15 or minutes == 60 then
            settings.window = minutes
        else
            help()
        end
    else
        help()
    end
    refresh()
end

events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_LOGIN" then
        RXPXPSettings = type(RXPXPSettings) == "table" and RXPXPSettings or {}
        settings = RXPXPSettings
        if settings.window ~= 5 and settings.window ~= 15 and settings.window ~= 60 then settings.window = 15 end
        if settings.visible == nil then settings.visible = true end
        tracker:Reset()
        guide:Reset()
        guide:Update()
        createPanel()
        events:RegisterEvent("PLAYER_XP_UPDATE")
        events:RegisterEvent("PLAYER_LEVEL_UP")
        events:RegisterEvent("CHAT_MSG_COMBAT_XP_GAIN")
        events:RegisterEvent("QUEST_LOG_UPDATE")
        events:RegisterEvent("QUEST_TURNED_IN")
        refresh()
    elseif event == "PLAYER_XP_UPDATE" then
        if unit == "player" then tracker:UpdateXP() end
    elseif event == "PLAYER_LEVEL_UP" then
        tracker:UpdateXP()
        bank:Invalidate()
    elseif event == "CHAT_MSG_COMBAT_XP_GAIN" then
        tracker:OnXPMessage(unit)
    elseif event == "QUEST_LOG_UPDATE" or event == "QUEST_TURNED_IN" then
        bank:Invalidate()
    end
end)

local tick = 0
events:SetScript("OnUpdate", function(_, elapsed)
    if not settings then return end
    tick = tick + elapsed
    if tick < 1 then return end
    tick = 0
    if panel and _G.RXPFrame and panel:GetParent() ~= _G.RXPFrame then
        attach()
        if settings.visible then panel:Show() end
    end
    tracker:UpdateXP()
    guide:Update()
    refresh()
end)
