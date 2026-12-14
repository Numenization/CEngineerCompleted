local _, ns = ...

local category

local function AddCheckbox(key, name, default, tooltip)
    -- Also fills in the default when the saved value is missing.
    local setting = Settings.RegisterAddOnSetting(category, "CEngineerCompleted_" .. key, key, ns.db,
        Settings.VarType.Boolean, name, default)
    Settings.CreateCheckbox(category, setting, tooltip)
end

local function GetVolumeOptions()
    local options = Settings.CreateControlTextContainer()
    -- Values are folder names under Sounds.
    options:Add("VeryQuiet", "Very quiet")
    options:Add("Quiet", "Quiet")
    options:Add("Normal", "Normal")
    options:Add("Loud", "Loud")
    options:Add("VeryLoud", "Very loud")
    return options:GetData()
end

function ns.RegisterSettings()
    category = Settings.RegisterVerticalLayoutCategory("C Engineer: Completed")

    local volume = Settings.RegisterAddOnSetting(category, "CEngineerCompleted_volume", "volume", ns.db,
        Settings.VarType.String, "Volume", "Normal")
    Settings.CreateDropdown(category, volume, GetVolumeOptions, "How loud the announcements are. Plays a sample when changed.")
    volume:SetValueChangedCallback(function() ns.Play(ns.Kinds.LevelUp, "volume sample") end)

    AddCheckbox("chat", "Chat messages", false, "Show a chat message with each announcement. Only you can see it.")
    AddCheckbox("levelUp", "Level ups", true, "Announce when you gain a level.")
    AddCheckbox("skill", "Skill ups", true, "Announce when a profession, weapon or defense skill goes up. Rapid gains are announced every 5 points.")
    AddCheckbox("quest", "Quests", true, "Announce when you turn in a quest.")
    AddCheckbox("death", "Deaths", true, "Announce when you die.")
    AddCheckbox("boss", "First boss kills", true, "Announce the first time each character kills a dungeon or raid boss.")

    AddCheckbox("epic", "New epics", true, "Announce the first time each character gets an epic weapon or piece of armor.")
    AddCheckbox("dungeonUnique", "New dungeon uniques", true, "Announce the first time each character gets a rare (blue) bind-on-pickup weapon or piece of armor in a dungeon or raid.")
    AddCheckbox("mountPet", "New mounts and pets", true, "Announce when you add a mount or pet to your collection.")

    Settings.RegisterAddOnCategory(category)
end

SLASH_CENGINEERCOMPLETED1 = "/cec"
SlashCmdList.CENGINEERCOMPLETED = function(message)
    if message:trim():lower() == "test" then
        for _, name in ipairs({ "LevelUp", "Quest", "Death", "Boss", "Epic" }) do
            ns.Play(ns.Kinds[name], "test")
        end
    elseif InCombatLockdown() then
        print("|cffffd100C Engineer:|r settings can't be opened in combat.")
    else
        Settings.OpenToCategory(category:GetID())
    end
end
