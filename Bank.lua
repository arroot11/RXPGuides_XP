local _, ns = ...

local bank = { quests = {}, dirty = true }
ns.Bank = bank

local function readable(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end

function bank:Invalidate()
    self.dirty = true
end

function bank:Refresh()
    if not self.dirty then return end
    self.dirty = false
    self.quests, self.xp, self.unknown = {}, 0, 0
    self.available = false
    local seen = {}
    local function add(id, title, complete)
        id, title, complete = readable(id), readable(title), readable(complete)
        if type(id) ~= "number" or seen[id] or not complete then return end
        seen[id] = true
        local xp
        if GetQuestLogRewardXP then xp = readable(GetQuestLogRewardXP(id)) end
        if type(xp) ~= "number" or xp < 0 then
            xp = nil
            self.unknown = self.unknown + 1
        else
            self.xp = self.xp + xp
        end
        self.quests[#self.quests + 1] = { id = id, title = type(title) == "string" and title or ("Quest " .. id), xp = xp }
    end

    if C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo then
        self.available = true
        local count = readable(C_QuestLog.GetNumQuestLogEntries())
        if type(count) ~= "number" then self.available = false return end
        for i = 1, count do
            local info = C_QuestLog.GetInfo(i)
            if info and not readable(info.isHeader) and not readable(info.isTask) then
                local id = readable(info.questID)
                if type(id) == "number" then
                    local complete
                    if C_QuestLog.ReadyForTurnIn then
                        complete = C_QuestLog.ReadyForTurnIn(id)
                    elseif C_QuestLog.IsComplete then
                        complete = C_QuestLog.IsComplete(id)
                    end
                    add(id, info.title, readable(complete) == true)
                end
            end
        end
    elseif GetNumQuestLogEntries and GetQuestLogTitle then
        self.available = true
        local count = readable(GetNumQuestLogEntries())
        if type(count) ~= "number" then self.available = false return end
        for i = 1, count do
            local title, _, _, header, _, complete, _, id = GetQuestLogTitle(i)
            if not header and readable(complete) == 1 then add(id, title, true) end
        end
    end
end

function bank:Count()
    return #self.quests
end
