local ADDON_NAME, ns = ...
local Kinds = ns.Kinds

-- While skill ups come faster than one per RAPID_SECONDS, only every
-- RAPID_POINTS points in a skill are announced.
local RAPID_SECONDS = 15
local RAPID_POINTS = 5

local SKILL_LINES = {
    -- Weapons and defense
    43, 44, 45, 46, 54, 55, 95, 136, 160, 162, 172, 173, 176, 226, 228, 229,
    3014, -- Feral Combat
    -- Professions
    129, 164, 165, 171, 182, 185, 186, 197, 202, 333, 356, 393,
}

local ranks = {}
local announcedRanks = {}
local lastSkillAnnouncement = -RAPID_SECONDS

local function UpdateSkills()
    for _, id in ipairs(SKILL_LINES) do
        local info = C_SkillInfo.GetSkillLineInfoByID(id)
        local rank = info and info.rank or 0
        local oldRank = ranks[id] or 0
        ranks[id] = rank

        if oldRank == 0 or rank < oldRank then
            -- Login, newly learned or unlearned: a starting point, not a skill up.
            announcedRanks[id] = rank
        elseif rank > oldRank then
            local rapid = GetTime() - lastSkillAnnouncement < RAPID_SECONDS
            if not rapid or rank - announcedRanks[id] >= RAPID_POINTS then
                announcedRanks[id] = rank
                lastSkillAnnouncement = GetTime()
                ns.Announce(Kinds.Skill, info.name .. " " .. rank)
            end
        end
    end
end

-- Skill events come in bursts, so wait for them to settle. The chat message
-- itself can be hidden from addons, which is why ranks are compared instead.
local skillUpdatePending = false
local function QueueSkillUpdate()
    if skillUpdatePending then return end
    skillUpdatePending = true
    C_Timer.After(0.2, function()
        skillUpdatePending = false
        UpdateSkills()
    end)
end

local function OnBossKill(encounterID, name)
    local kills = ns.charDB.bossKills
    if kills[encounterID] then return end
    kills[encounterID] = true
    ns.Announce(Kinds.Boss, name)
end

-- PLAYER_DEAD can fire more than once per death, so announce once per life.
local dead = false
local function OnDeath()
    if dead then return end
    dead = true
    ns.Announce(Kinds.Death)
end

-- PLAYER_ALIVE also fires when releasing to a ghost, so check after that settles.
local function OnAlive()
    C_Timer.After(1, function()
        if not UnitIsDeadOrGhost("player") then dead = false end
    end)
end

local handlers = {
    PLAYER_ENTERING_WORLD = QueueSkillUpdate,
    SKILL_LINES_CHANGED = QueueSkillUpdate,
    CHAT_MSG_SKILL = QueueSkillUpdate,
    PLAYER_LEVEL_UP = function(level) ns.Announce(Kinds.LevelUp, "Level " .. level) end,
    QUEST_TURNED_IN = function() ns.Announce(Kinds.Quest) end,
    PLAYER_DEAD = OnDeath,
    PLAYER_ALIVE = OnAlive,
    PLAYER_UNGHOST = OnAlive,
    -- Both can fire for one kill; OnBossKill only counts the first.
    BOSS_KILL = OnBossKill,
    ENCOUNTER_END = function(encounterID, name, _, _, success)
        if success == 1 then OnBossKill(encounterID, name) end
    end,
}

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, event, ...)
    if event ~= "ADDON_LOADED" then
        handlers[event](...)
    elseif ... == ADDON_NAME then
        self:UnregisterEvent("ADDON_LOADED")
        CEngineerCompletedDB = CEngineerCompletedDB or {}
        CEngineerCompletedCharDB = CEngineerCompletedCharDB or {}
        ns.db = CEngineerCompletedDB
        ns.charDB = CEngineerCompletedCharDB
        ns.charDB.bossKills = ns.charDB.bossKills or {}
        ns.charDB.items = ns.charDB.items or {}
        ns.RegisterSettings()
        for name in pairs(handlers) do
            self:RegisterEvent(name)
        end
        ns.StartCollection()
    end
end)
