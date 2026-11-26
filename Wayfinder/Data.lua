-- Wayfinder: Data.lua
-- The kinds of places shown on the map. Places come from QuestieDB (the NPC and object database Questie ships, read
-- through its public API: LibQuestieDB.Npc / .Object), so they follow Forever's own spawn data.

Wayfinder = Wayfinder or {}
local WF = Wayfinder
WF.VERSION = "0.1"

local ICON = "Interface\\Icons\\"
-- order matters: an NPC goes in the first kind it matches (an innkeeper who also sells food is an innkeeper)
-- flag = a QuestieDB npcFlags name; sub = exact subnames; subFind = a word in the subname; object = an object name
WF.KINDS = {
  { id = "inn",     label = "Innkeepers",        icon = ICON .. "Spell_Nature_Sleep",            flag = "INNKEEPER",     on = true,
    why = "Set your hearthstone and rest." },
  { id = "class",   label = "Your class trainer", icon = nil,                                      flag = "TRAINER",       on = true, classTrainer = true,
    why = "New spells every two levels." },
  { id = "repair",  label = "Repair",             icon = ICON .. "Trade_BlackSmithing",            flag = "REPAIR",        on = true,
    why = "Repairs your gear (and buys your junk)." },
  { id = "mail",    label = "Mailboxes",          icon = ICON .. "INV_Letter_15",                  object = "Mailbox",     on = true,
    why = "Mail and auction house earnings." },
  { id = "flight",  label = "Flight masters",     icon = ICON .. "Ability_Mount_Wyvern_01",        flag = "FLIGHT_MASTER", on = false,
    why = "Off by default: Leatrix Maps already shows them." },
  { id = "prof",    label = "Profession trainers", icon = ICON .. "INV_Misc_Note_01",             flag = "TRAINER",       on = true, profTrainer = true,
    why = "Learn and level your professions." },
  { id = "bank",    label = "Banks",              icon = ICON .. "INV_Misc_Bag_10_Blue",           flag = "BANKER",        on = true,
    why = "Your bank and bags." },
  { id = "auction", label = "Auction house",      icon = ICON .. "INV_Misc_Coin_02",               flag = "AUCTIONEER",    on = true,
    why = "Buy and sell with other players." },
  { id = "goods",   label = "General goods",      icon = ICON .. "INV_Misc_Bag_09",
    sub = { ["General Goods"] = true, ["General Supplies"] = true, ["Trade Supplies"] = true, ["Trade Goods"] = true }, on = true,
    why = "Bags, thread, flux, vials: crafting and travel supplies." },
  { id = "food",    label = "Food and drink",     icon = ICON .. "INV_Misc_Food_15",
    sub = { ["Food & Drink"] = true, ["Baker"] = true, ["Butcher"] = true, ["Fruit Vendor"] = true, ["Mushroom Vendor"] = true,
            ["Cheese Vendor"] = true, ["Bartender"] = true, ["Food & Drink Vendor"] = true }, on = true,
    why = "Food and water for between fights." },
  { id = "reagent", label = "Class supplies",     icon = ICON .. "INV_Misc_Dust_02",
    sub = { ["Reagents"] = true, ["Reagent Vendor"] = true, ["Poison Supplies"] = true, ["Poison Vendor"] = true,
            ["Arrows & Bullets"] = true, ["Ammunition"] = true, ["Bowyer"] = true, ["Gunsmith"] = true }, on = true,
    why = "Reagents, poisons and ammunition." },
  { id = "weapon",  label = "Weapon masters",     icon = ICON .. "INV_Sword_04",                   subFind = "Weapon Master", on = true,
    why = "Learn new weapon skills." },
  { id = "stable",  label = "Stable masters",     icon = ICON .. "Ability_Hunter_BeastCall",       flag = "STABLEMASTER",  on = false,
    why = "Store hunter pets." },
}
WF.KIND = {}
for i, k in ipairs(WF.KINDS) do k.order = i; WF.KIND[k.id] = k end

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
