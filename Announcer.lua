local ADDON_NAME, ns = ...

-- setting: key in CEngineerCompletedDB. duration: clip length in seconds.
ns.Kinds = {
    LevelUp = { setting = "levelUp", clip = "LevelUp", duration = 2, text = "Level up: completed." },
    Skill = { setting = "skill", clip = "LevelUp", duration = 2, text = "Level up: completed." },
    Quest = { setting = "quest", clip = "Quest", duration = 2, text = "Quest: completed." },
    Death = { setting = "death", clip = "Death", duration = 3.2, text = "Dying on my HCIM: completed." },
    Boss = { setting = "boss", clip = "Boss", duration = 2, text = "Combat task: completed." },
    Epic = { setting = "epic", clip = "Collection", duration = 2.5, text = "Collection log slot: completed." },
    DungeonUnique = { setting = "dungeonUnique", clip = "Collection", duration = 2.5, text = "Collection log slot: completed." },
    MountPet = { setting = "mountPet", clip = "Collection", duration = 2.5, text = "Collection log slot: completed." },
}

-- Clips play one at a time, so they never overlap or cut each other off.
local queue = {}
local queuedDetail = {}
local playing = false

local function PlayNext()
    while not playing and #queue > 0 do
        local kind = table.remove(queue, 1)
        local detail = queuedDetail[kind]
        queuedDetail[kind] = nil

        if ns.db.chat then
            print("|cffffd100C Engineer:|r " .. kind.text .. (detail ~= "" and " (" .. detail .. ")" or ""))
        end

        local path = ("Interface\\AddOns\\%s\\Sounds\\%s\\%s.ogg"):format(ADDON_NAME, ns.db.volume, kind.clip)
        if PlaySoundFile(path, "Master") then
            playing = true
            C_Timer.After(kind.duration, function()
                playing = false
                PlayNext()
            end)
        end
    end
end

-- Plays regardless of the kind's toggle. A kind already waiting isn't queued twice.
function ns.Play(kind, detail)
    if not queuedDetail[kind] then
        table.insert(queue, kind)
    end
    queuedDetail[kind] = detail or ""
    PlayNext()
end

function ns.Announce(kind, detail)
    if ns.db[kind.setting] then
        ns.Play(kind, detail)
    end
end
