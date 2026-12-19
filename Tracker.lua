local _, ns = ...

local tracker = {}
ns.Tracker = tracker

local function readableNumber(value)
    if issecretvalue and issecretvalue(value) then return nil end
    if type(value) == "number" then return value end
end

-- Convert localized Blizzard format strings into Lua patterns.
local function formatPattern(format)
    if type(format) ~= "string" then return nil end
    local parts, i = { "^" }, 1
    while i <= #format do
        local rest = format:sub(i)
        local token = rest:match("^%%%d+%$[sd]") or rest:match("^%%[sd]")
        if token then
            local kind = token:sub(-1)
            parts[#parts + 1] = kind == "d" and "%d+" or ".-"
            i = i + #token
        elseif rest:sub(1, 2) == "%%" then
            parts[#parts + 1] = "%%"
            i = i + 2
        else
            local char = format:sub(i, i)
            if char:match("[%^%$%(%)%%%.%[%]%*%+%-%?]") then char = "%" .. char end
            parts[#parts + 1] = char
            i = i + 1
        end
    end
    return table.concat(parts) .. "$"
end

local killPatterns = {}
for _, key in ipairs({
    "COMBATLOG_XPGAIN_FIRSTPERSON",
    "COMBATLOG_XPGAIN_FIRSTPERSON_GROUP",
    "COMBATLOG_XPGAIN_FIRSTPERSON_RAID",
}) do
    local pattern = formatPattern(_G[key])
    if pattern then killPatterns[#killPatterns + 1] = pattern end
end

function tracker:Snapshot()
    local xp = readableNumber(UnitXP("player"))
    local maximum = readableNumber(UnitXPMax("player"))
    local level = readableNumber(UnitLevel("player"))
    if xp and maximum and level and maximum > 0 then
        return { xp = xp, maximum = maximum, level = level }
    end
end

function tracker:Reset()
    self.started = GetTime()
    self.pausedAt = nil
    self.pausedTotal = 0
    self.events = {}
    self.firstEvent = 1
    self.totalXP = 0
    self.totalKills = 0
    self.killsUnavailable = #killPatterns == 0
    self.snapshot = self:Snapshot()
end

function tracker:Elapsed()
    if not self.started then return 0 end
    return math.max(0, (self.pausedAt or GetTime()) - self.started - self.pausedTotal)
end

function tracker:TogglePause()
    if self.pausedAt then
        self.pausedTotal = self.pausedTotal + GetTime() - self.pausedAt
        self.pausedAt = nil
    else
        self:UpdateXP()
        self.pausedAt = GetTime()
    end
    self.snapshot = self:Snapshot()
end

function tracker:Record(xp, kills)
    if self.pausedAt then return end
    self.totalXP = self.totalXP + xp
    self.totalKills = self.totalKills + kills
    self.events[#self.events + 1] = { time = self:Elapsed(), xp = xp, kills = kills }
end

function tracker:UpdateXP()
    local current = self:Snapshot()
    local previous = self.snapshot
    self.snapshot = current
    if not current or not previous or self.pausedAt then return end

    local gain = 0
    if current.level == previous.level then
        gain = current.xp - previous.xp
    elseif current.level == previous.level + 1 then
        gain = previous.maximum - previous.xp + current.xp
    end
    -- Ignore decreases and jumps across multiple levels.
    if gain > 0 then self:Record(gain, 0) end
end

function tracker:OnXPMessage(message)
    if self.pausedAt then return end
    if issecretvalue and issecretvalue(message) then
        self.killsUnavailable = true
        return
    end
    if type(message) ~= "string" then return end
    for _, pattern in ipairs(killPatterns) do
        if message:match(pattern) then
            self:Record(0, 1)
            return
        end
    end
end

function tracker:Rates(window)
    local elapsed = self:Elapsed()
    local cutoff = elapsed - 3600
    local events = self.events
    while self.firstEvent <= #events and events[self.firstEvent].time < cutoff do
        self.firstEvent = self.firstEvent + 1
    end
    local xp, kills = 0, 0
    for i = self.firstEvent, #events do
        if events[i].time >= elapsed - window then
            xp = xp + events[i].xp
            kills = kills + events[i].kills
        end
    end
    -- Compact expired entries periodically while keeping the array dense.
    if self.firstEvent > 256 then
        local recent = {}
        for i = self.firstEvent, #events do recent[#recent + 1] = events[i] end
        self.events, self.firstEvent = recent, 1
    end
    local seconds = math.min(elapsed, window)
    if seconds < 30 then return nil, nil end
    return xp * 3600 / seconds, not self.killsUnavailable and kills * 3600 / seconds or nil
end
