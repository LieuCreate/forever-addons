-- Wayfinder: Data.lua
-- The kinds of places shown on the map. Places come from QuestieDB (the NPC and object database Questie ships, read
-- through its public API: LibQuestieDB.Npc / .Object), so they follow Forever's own spawn data.

Wayfinder = Wayfinder or {}
local WF = Wayfinder
WF.VERSION = "0.1"

local ICON = "Interface\\Icons\\"
local TRACK = "Interface\\Minimap\\Tracking\\"   -- the minimap tracking icons: drawn by Blizzard to read at 16-24 px
-- order matters: an NPC goes in the first kind it matches (an innkeeper who also sells food is an innkeeper)
-- flag = a QuestieDB npcFlags name; sub = exact subnames; subFind = a word in the subname; object = an object name
WF.KINDS = {
  { id = "inn",     label = "Innkeepers",        icon = TRACK .. "Innkeeper", native = true,    flag = "INNKEEPER",     on = true,
    why = "Set your hearthstone and rest." },
  { id = "class",   label = "Your class trainer", icon = TRACK .. "Class", native = true,               flag = "TRAINER",       on = true, classTrainer = true,
    why = "New spells every two levels." },
  { id = "repair",  label = "Repair",             icon = TRACK .. "Repair", native = true,          flag = "REPAIR",        on = true,
    why = "Repairs your gear (and buys your junk)." },
  { id = "mail",    label = "Mailboxes",          icon = TRACK .. "Mailbox", native = true,         object = "Mailbox",     on = true,
    why = "Mail and auction house earnings." },
  { id = "flight",  label = "Flight masters",     icon = TRACK .. "FlightMaster", native = true,    flag = "FLIGHT_MASTER", on = false,
    why = "Off by default: Leatrix Maps already shows them." },
  { id = "prof",    label = "Profession trainers", icon = TRACK .. "Profession", native = true,     flag = "TRAINER",       on = true, profTrainer = true,
    why = "Learn and level your professions." },
  { id = "bank",    label = "Banks",              icon = TRACK .. "Banker", native = true,          flag = "BANKER",        on = true,
    why = "Your bank and bags." },
  { id = "auction", label = "Auction house",      icon = TRACK .. "Auctioneer", native = true,      flag = "AUCTIONEER",    on = true,
    why = "Buy and sell with other players." },
  { id = "goods",   label = "General goods",      icon = ICON .. "INV_Crate_01",   -- v7: a crate (blind test read the bag as a bank)
    sub = { ["General Goods"] = true, ["General Supplies"] = true, ["Trade Supplies"] = true, ["Trade Goods"] = true }, on = true,
    why = "Bags, thread, flux, vials: crafting and travel supplies." },
  { id = "food",    label = "Food and drink",     icon = TRACK .. "Food", native = true,
    sub = { ["Food & Drink"] = true, ["Baker"] = true, ["Butcher"] = true, ["Fruit Vendor"] = true, ["Mushroom Vendor"] = true,
            ["Cheese Vendor"] = true, ["Bartender"] = true, ["Food & Drink Vendor"] = true }, on = true,
    why = "Food and water for between fights." },
  { id = "reagent", label = "Class supplies",     icon = TRACK .. "Reagents", native = true,
    sub = { ["Reagents"] = true, ["Reagent Vendor"] = true, ["Poison Supplies"] = true, ["Poison Vendor"] = true,
            ["Arrows & Bullets"] = true, ["Ammunition"] = true, ["Bowyer"] = true, ["Gunsmith"] = true }, on = true,
    why = "Reagents, poisons and ammunition." },
  { id = "weapon",  label = "Weapon masters",     icon = TRACK .. "Ammunition", native = true,      subFind = "Weapon Master", on = true,
    why = "Learn new weapon skills." },
  { id = "stable",  label = "Stable masters",     icon = TRACK .. "StableMaster", native = true,   flag = "STABLEMASTER",  on = false,
    why = "Store hunter pets." },
}
WF.KIND = {}
for i, k in ipairs(WF.KINDS) do k.order = i; WF.KIND[k.id] = k end
-- v9: which kind a group shows as its big icon. Rare, sought-after places first; repair last (in game most vendors
-- repair, so v8 showed an anvil on nearly every pin in Orgrimmar).
WF.SHOW_FIRST = { inn = 1, flight = 2, bank = 3, auction = 4, class = 5, prof = 6, weapon = 7, stable = 8, mail = 9,
  reagent = 10, food = 11, goods = 12, repair = 13 }
for _, k in ipairs(WF.KINDS) do k.prio = WF.SHOW_FIRST[k.id] or (20 + k.order) end

-- icons drawn for the minimap (crisp at 16-24 px, no frame) vs painted spell/item icons (cropped round + ringed)
function WF.IsNativeIcon(path) return type(path) == "string" and (path:find("^Interface\\Minimap\\") ~= nil or path:find("^Interface\\GossipFrame\\") ~= nil) end
-- class supplies: a rogue's supplier sells poisons
WF.SUPPLY_ICON = { ROGUE = "Interface\\Minimap\\Tracking\\Poisons" }

-- profession trainer icon from the subname ("Blacksmithing Trainer", "Journeyman Leatherworker"...)
WF.PROF_ICONS = {
  { "Alchemy", "Trade_Alchemy" }, { "Alchemist", "Trade_Alchemy" }, { "Blacksmith", "Trade_BlackSmithing" },
  { "Enchant", "Trade_Engraving" }, { "Engineer", "Trade_Engineering" }, { "Herbalis", "Trade_Herbalism" },
  { "Leatherwork", "Trade_LeatherWorking" }, { "Mining", "Trade_Mining" }, { "Miner", "Trade_Mining" },
  { "Skinning", "INV_Misc_Pelt_Wolf_01" }, { "Skinner", "INV_Misc_Pelt_Wolf_01" }, { "Tailor", "Trade_Tailoring" },
  { "Cook", "INV_Misc_Food_15" }, { "Chef", "INV_Misc_Food_15" }, { "First Aid", "Spell_Holy_SealOfSacrifice" },
  { "Fishing", "Trade_Fishing" }, { "Fisherman", "Trade_Fishing" },
}
WF.NOT_PROF = { "Weapon Master", "Pet Trainer", "Riding", "Portal Trainer", "Class Trainer" }

WF.CLASS_NAME = { WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest",
  SHAMAN = "Shaman", MAGE = "Mage", WARLOCK = "Warlock", DRUID = "Druid" }
WF.CLASS_ICON = { WARRIOR = "INV_Sword_27", PALADIN = "Spell_Holy_HolyBolt", HUNTER = "INV_Weapon_Bow_07", ROGUE = "Ability_Stealth",
  PRIEST = "Spell_Holy_PowerWordShield", SHAMAN = "Spell_Nature_BloodLust", MAGE = "Spell_Frost_FrostBolt02",
  WARLOCK = "Spell_Shadow_DeathCoil", DRUID = "Ability_Druid_CatForm" }

-- places closer than this many map pixels (at normal zoom) share one pin, so no two icons overlap
WF.CLUSTER_PX = 26
