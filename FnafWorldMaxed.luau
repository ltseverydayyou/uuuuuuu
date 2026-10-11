local rs = cloneref(game:GetService("ReplicatedStorage"))
local pl = cloneref(game:GetService("Players")).LocalPlayer
local http = cloneref(game:GetService("HttpService"))

if game.PlaceId ~= 116192088324578 then
    warn("Unsupported game")
    return
end

local prog = require(rs:WaitForChild("FnafWorldProgression"))
local chips = require(rs:WaitForChild("FnafWorldChips"))
local bytes = require(rs:WaitForChild("FnafWorldByteInventory"))
local fixed = require(rs:WaitForChild("FnafWorldFixedParty"))
local cfg = require(rs:WaitForChild("ChallengerConfig"))
local skins = require(rs:WaitForChild("FnafWorldSkins"))
local save = require(rs:WaitForChild("FnafWorldSaveClient"))

local cfgs = {
    level = 9999,
    tokens = 999999999,
    save = true,
    damage = true
}

local attrs = {}
for name, value in pl:GetAttributes() do
    if type(value) == "number" or type(value) == "string" or type(value) == "boolean" then
        attrs[name] = value
    end
end

if type(writefile) == "function" then
    local path = "FnafWorld_Backup_" .. os.time() .. ".json"
    local ok, err = pcall(writefile, path, http:JSONEncode({
        attributes = attrs,
        characters = prog.Snapshot(pl)
    }))
    if ok then
        print("FNaF World backup:", path)
    else
        warn("Backup failed:", err)
        return
    end
else
    warn("No writefile support; refusing to modify an active save without backup")
    return
end

local count = {chars = 0, chips = 0, bytes = 0}

for _, name in fixed.Roster do
    pl:SetAttribute("CharacterUnlocked_" .. name, true)
    count.chars += 1
end

for _, zone in cfg.Zones do
    for _, entry in zone do
        local name = cfg.CharacterUnlockedAttribute(entry.CharacterId)
        if name then
            pl:SetAttribute(name, true)
        end
    end
end

for _, item in chips.Items do
    if item.unlock then
        pl:SetAttribute(item.unlock, true)
        count.chips += 1
    end
end

for _, name in bytes.Names do
    local attr = bytes.OwnedAttribute(name)
    if attr then
        pl:SetAttribute(attr, true)
        count.bytes += 1
    end
end

for _, list in skins.Catalog do
    for _, item in list do
        if item.id and item.id ~= "Default" and not item.developerOnly and not item.gamePassId then
            pl:SetAttribute("SkinUnlocked_" .. item.id, true)
        end
    end
end

for _, name in {"Reinforced", "Steel", "Titanium"} do
    pl:SetAttribute("MendoOwned" .. name, true)
end
pl:SetAttribute("MendoEquippedUpgrade", "Titanium")
pl:SetAttribute("MendoDefenseBonus", 100)
pl:SetAttribute("PearlByteUnlocked", true)
pl:SetAttribute("FazTokens", cfgs.tokens)
pl:SetAttribute("FazTokensChangedAt", os.clock())

for _, name in {
    "ChoppysWoodsJump2Unlocked",
    "DustingFieldsJump3Unlocked",
    "LilygearLakeJump4Unlocked",
    "BlacktombYardJump5Unlocked",
    "PinwheelCircusJump6Unlocked",
    "HalloweenPortalUnlocked",
    "WorldKeyUnlocked"
} do
    pl:SetAttribute(name, true)
end

local snap = prog.Snapshot(pl)
for _, data in snap do
    data.level = cfgs.level
    data.xp = 0
    data.maxHP = 99999999
end
prog.Apply(pl, snap)

local cs = {"EndlessStrengthChip", "AutoShieldChip", "AutoRegenChip", "AutoGiftboxesChip"}
local bs = {"X-Reaper", "X-FO", "BossDrain-X", "KABOOM!"}
for i = 1, 4 do
    pl:SetAttribute("ChipEquipped" .. i, cs[i])
    pl:SetAttribute("ByteEquipped" .. i, bs[i])
end

if cfgs.damage then
    local battle = require(rs:WaitForChild("FnafWorldBattleStats"))
    battle.RollDamage = function()
        return 0
    end
    battle.Health = function()
        return 1
    end
    battle.ChallengerHealth = function()
        return 1
    end

    local moves = require(rs:WaitForChild("FnafWorldMoveFormulas"))
    for name, fn in moves do
        if type(fn) == "function" and name:find("Damage") then
            moves[name] = function()
                return 99999999
            end
        end
    end
end

local owned = 0
for _, name in bytes.Names do
    if bytes.Owns(pl, name) then
        owned += 1
    end
end

print("Unlocked:", count.chars, "characters,", count.chips, "chips,", owned, "bytes")
print("Equipped chips:", table.concat(cs, ", "))
print("Equipped bytes:", table.concat(bs, ", "))

if cfgs.save and save.HasActiveSlot() then
    local ok, result = pcall(save.Save)
    print("Save result:", ok, result)
end
