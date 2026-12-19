local _, ns = ...

local guide = {}
ns.Guide = guide

function guide:Read()
    local data = RXPCData
    if type(data) ~= "table" then return nil end
    local group, name, step = data.currentGuideGroup, data.currentGuideName, data.currentStep
    if type(group) ~= "string" or type(name) ~= "string" then return nil end
    step = tonumber(step)
    if not step or step < 1 then return nil end
    return { key = group .. "\031" .. name, name = name, step = step }
end

function guide:Reset()
    self.current = nil
    self.samples = {}
    self.started = nil
    self.startXP = nil
    self.fullStep = false
end

function guide:Update()
    local current = self:Read()
    local tracker = ns.Tracker
    local now, xp = tracker:Elapsed(), tracker.totalXP
    if not current or tracker.pausedAt then
        self.current, self.started, self.startXP = nil, nil, nil
        self.fullStep = false
        return
    end
    if not self.current or current.key ~= self.current.key then
        self.samples = {}
        self.current, self.started, self.startXP = current, now, xp
        self.fullStep = false
        return
    end
    if current.step ~= self.current.step then
        -- Only adjacent forward moves provide a usable step duration.
        if self.fullStep and current.step == self.current.step + 1 and now > self.started then
            self.samples[#self.samples + 1] = {
                seconds = now - self.started,
                xp = math.max(0, xp - self.startXP),
            }
            if #self.samples > 20 then table.remove(self.samples, 1) end
        elseif current.step < self.current.step then
            self.samples = {}
        end
        self.current, self.started, self.startXP = current, now, xp
        self.fullStep = true
    end
end

function guide:Estimate(remainingXP)
    if not self.current or #self.samples < 3 then return nil end
    local seconds, xp = 0, 0
    for _, sample in ipairs(self.samples) do
        seconds = seconds + sample.seconds
        xp = xp + sample.xp
    end
    if seconds <= 0 or xp <= 0 then return nil end
    local averageXP = xp / #self.samples
    local averageSeconds = seconds / #self.samples
    return remainingXP / averageXP * averageSeconds, math.ceil(remainingXP / averageXP)
end
