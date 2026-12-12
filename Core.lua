local ADDON_NAME = ...

local LEVEL_UP = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Sounds\\LevelUp.ogg"

local function Announce(path)
    return PlaySoundFile(path, "Master")
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LEVEL_UP")
frame:SetScript("OnEvent", function()
    Announce(LEVEL_UP)
end)

-- /cec plays the level up sound, to check that audio works without levelling.
SLASH_CENGINEERCOMPLETED1 = "/cec"
SlashCmdList.CENGINEERCOMPLETED = function()
    if Announce(LEVEL_UP) then
        print("C Engineer: playing the level up sound.")
    else
        print("C Engineer: the sound didn't play. Check that game sound is on, and restart WoW if you just installed the addon.")
    end
end
