local _, ns = ...
local Kinds = ns.Kinds

-- Announces the first time a character gets each epic, each dungeon unique, and
-- every new mount or pet. Items are found by looking for new ones in the bags,
-- because loot messages can be hidden from addons and rolls arrive late.

local LOGIN_SECONDS = 5
local LAST_EQUIPMENT_SLOT = 19

local checked = {} -- item IDs already looked at this session
local loggingIn = true
local bankOpen = false

local function CheckItem(itemID)
    if checked[itemID] then return end
    checked[itemID] = true

    -- Read these now: the item's details can take a moment to load.
    local silent = loggingIn or bankOpen
    local _, instanceType = IsInInstance()
    local inDungeon = instanceType == "party" or instanceType == "raid"

    Item:CreateFromItemID(itemID):ContinueOnItemLoad(function()
        local name, _, quality, _, _, _, _, _, _, _, _, _, _, bindType = C_Item.GetItemInfo(itemID)
        local equippable = (C_Item.GetItemInventoryTypeByID(itemID) or 0) ~= 0
        if not name or not equippable or quality < Enum.ItemQuality.Rare then return end

        local items = ns.charDB.items
        local isNew = not items[itemID]
        items[itemID] = true
        if silent or not isNew then return end

        if quality >= Enum.ItemQuality.Epic then
            ns.Announce(Kinds.Epic, name)
        elseif inDungeon and bindType == Enum.ItemBind.OnAcquire then
            -- Boss blues bind on pickup; random world drops bind on equip.
            ns.Announce(Kinds.DungeonUnique, name)
        end
    end)
end

local function CheckBags(first, last)
    for bag = first, last do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local itemID = C_Container.GetContainerItemID(bag, slot)
            if itemID then CheckItem(itemID) end
        end
    end
end

local function CheckOwned()
    CheckBags(Enum.BagIndex.Backpack, Enum.BagIndex.ReagentBag)
    if bankOpen then
        CheckBags(Enum.BagIndex.CharacterBankTab_1, Enum.BagIndex.AccountBankTab_9)
    end
end

local handlers = {
    -- Whatever is owned at login or sitting in the bank is recorded silently.
    PLAYER_ENTERING_WORLD = function(isInitialLogin, isReloadingUi)
        if not (isInitialLogin or isReloadingUi) then return end
        C_Timer.After(LOGIN_SECONDS, function()
            for slot = 1, LAST_EQUIPMENT_SLOT do
                local itemID = GetInventoryItemID("player", slot)
                if itemID then CheckItem(itemID) end
            end
            CheckOwned()
            loggingIn = false
        end)
    end,
    BAG_UPDATE_DELAYED = CheckOwned,
    BANKFRAME_OPENED = function()
        bankOpen = true
        CheckOwned()
    end,
    BANKFRAME_CLOSED = function() bankOpen = false end,
    NEW_MOUNT_ADDED = function(mountID)
        if loggingIn then return end
        ns.Announce(Kinds.MountPet, (C_MountJournal.GetMountInfoByID(mountID)))
    end,
    NEW_PET_ADDED = function(petID)
        if loggingIn then return end
        ns.Announce(Kinds.MountPet, (select(8, C_PetJournal.GetPetInfoByPetID(petID))))
    end,
}

function ns.StartCollection()
    local frame = CreateFrame("Frame")
    frame:SetScript("OnEvent", function(_, event, ...) handlers[event](...) end)
    for name in pairs(handlers) do
        frame:RegisterEvent(name)
    end
end
