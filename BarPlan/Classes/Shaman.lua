-- BarPlan: Shaman plans (Enhancement, Elemental, Restoration). Sources: foreverchanges.pro (live client data), Method
-- and Icy Veins Shaman leveling, Warcraft Tavern, Icy Veins 12 Nov hotfix notes. Forever: Call of the Elements (20) drops
-- your four preset totems in one cast (key 4), Fire Nova is a spell that needs a Fire totem down, imbues last an hour,
-- shocks share a 6 s cooldown, Lava Burst and Elemental Mastery are gone. Blizzard has big Shaman talent changes due in
-- early 2027, so expect this plan to need an update then.
local BP = BarPlan
local S, A, I, N, R = BP.S, BP.A, BP.I, BP.N, BP.R

local MAX = BP.TreeMax(
  "Convection 5, Concussion 5, Elemental Devastation 3, Reverberation 5, Elemental Alacrity 3, Call of Flame 3, Elemental Focus 1, Elemental Warding 3, Trial by Fire 2, Eye of the Storm 3, Earthbound 1, Elemental Reach 2, Call of Thunder 1, Lightning Overload 3, Elemental Fury 5, Lightning Mastery 1",
  "Earth's Grasp 2, Thundering Strikes 5, Ancestral Knowledge 5, Guardian Totems 2, Mental Dexterity 3, Improved Lightning Shield 3, Elemental Weapons 3, Shamanistic Focus 1, Anticipation 3, Toughness 5, Flurry 5, Stormstrike 1, Improved Ghost Wolf 2, Spirit Weapons 1, Mental Quickness 2, Improved Stormstrike 2, Maelstrom Weapon 5, Rage of the Farseer 1",
  "Improved Healing Wave 5, Tidal Focus 5, Mindfulness 3, Natural Grace 3, Totemic Focus 5, Improved Reincarnation 2, Ancestral Healing 3, Healing Focus 3, Water Shield 1, Tidal Mastery 5, Restorative Totems 5, Mana Tide Totem 1, Healing Way 3, Nature's Swiftness 1, Purification 5, Riptide 1")
local WHY = {
  ["Thundering Strikes"] = "More crit.", ["Mental Dexterity"] = "Attack power from Intellect.", ["Improved Lightning Shield"] = "Stronger Lightning Shield.",
  ["Shamanistic Focus"] = "Big discount on shocks and Lightning Shield.", ["Elemental Weapons"] = "Stronger imbues.", ["Anticipation"] = "More dodge.",
  ["Stormstrike"] = "Your big hit from 25 (8 s cooldown).", ["Flurry"] = "Faster swings after a crit.", ["Improved Stormstrike"] = "Stormstrike perk.",
  ["Spirit Weapons"] = "Less threat in melee.", ["Mental Quickness"] = "Cheaper instants.", ["Improved Ghost Wolf"] = "Ghost Wolf indoors and faster.",
  ["Maelstrom Weapon"] = "Swings make Lightning Bolt faster and cheaper.", ["Rage of the Farseer"] = "30% faster attacks for 25 s.", ["Toughness"] = "More armor.",
  ["Ancestral Knowledge"] = "More mana.", ["Tidal Focus"] = "Cheaper heals, more hit.", ["Mindfulness"] = "Spell perk.", ["Natural Grace"] = "Faster casts.",
  ["Water Shield"] = "A mana shield (one shield at a time).", ["Convection"] = "Cheaper shocks and Lightning.", ["Elemental Alacrity"] = "Faster Lightning Bolt.",
  ["Concussion"] = "Lightning and Earth Shock hit harder.", ["Elemental Focus"] = "Free spells after a crit.", ["Elemental Warding"] = "Less elemental damage taken.",
  ["Earthbound"] = "Earthbind Totem roots for 5 s when cast.", ["Eye of the Storm"] = "Less pushback.", ["Call of Flame"] = "Fire totems hit harder.",
  ["Call of Thunder"] = "More Lightning crit.", ["Lightning Overload"] = "Lightning can fire twice.", ["Elemental Devastation"] = "Melee crit after a spell crit.",
  ["Elemental Fury"] = "Bigger elemental crits.", ["Lightning Mastery"] = "Faster Lightning Bolt, no Chain Lightning cooldown for 15 s.",
  ["Elemental Reach"] = "Longer range.", ["Reverberation"] = "Shocks come back sooner.", ["Improved Healing Wave"] = "Faster Healing Wave.",
  ["Totemic Focus"] = "Cheaper totems.", ["Mana Tide Totem"] = "Mana for the party.", ["Ancestral Healing"] = "Crit heals add armor.", ["Healing Focus"] = "Less pushback on heals.",
  ["Healing Way"] = "Healing Wave stacks.", ["Nature's Swiftness"] = "Your next nature spell is instant.", ["Tidal Mastery"] = "More crit on heals and lightning.",
  ["Purification"] = "Stronger heals.", ["Riptide"] = "Heal over time (12 s cooldown).", ["Restorative Totems"] = "Stronger healing totems.",
}

local MAIN = {
  A("Flame Shock", 10, "S", "Fire damage over time. Shocks share a 6 s cooldown.", "Spell_Fire_FlameShock"),
  S("Fire Nova", 12, "A", "AoE around your Fire totem (it needs one down).", "Spell_Fire_SealOfFire"),
  S("Searing Totem", 10, "A", "Your Fire totem: drop it, then fight next to it.", "Spell_Fire_SearingTotem"),
  S({ "Call of the Elements", "Strength of Earth Totem", "Stoneskin Totem" }, 4, "S", "4: all four of your preset totems in one cast (20).", "Spell_Shaman_DropAll_01"),
  A("Lightning Bolt", 1, "S", "Q: your pull and your nuke.", "Spell_Nature_Lightning"),
  A({ "Chain Lightning", "Lightning Bolt" }, 1, "S", "E: Chain Lightning (32) on two or more.", "Spell_Nature_ChainLightning"),
  S({ "Lesser Healing Wave", "Healing Wave" }, 1, "S", "R: quick heal between hits.", "Spell_Nature_HealingWaveLesser"),
  A("Earth Shock", 4, "S", "F: Earth Shock interrupts a cast.", "Spell_Nature_EarthShock"),
  S({ "Grounding Totem", "Stoneclaw Totem" }, 8, "S", "Z: 'it went wrong' totem (Stoneclaw taunts, Grounding eats a spell).", "Spell_Nature_StoneClawTotem"),
  S("Ghost Wolf", 20, "S", "X: move fast (outdoors; Improved Ghost Wolf makes it work indoors).", "Spell_Nature_SpiritWolf"),
  A({ "Frost Shock", "Earthbind Totem" }, 6, "S", "C: slow the mob (Frost Shock at 20, Earthbind Totem until then).", "Spell_Frost_FrostShock"),
  S({ "Water Shield", "Lightning Shield" }, 8, "S", "V: your shield. Keep it up (one shield at a time).", "Spell_Nature_LightningShield"),
}
local SHIFT = {
  nil, nil,
  R("combat", "A", "Shift-3."),
  S("Totemic Recall", 20, "A", "Destroy your totems and get some mana back.", "Spell_Shaman_TotemRecall"),
  S("Purge", 12, "A", "Take a buff off an enemy.", "Spell_Nature_Purge"),
  S({ "Cure Disease", "Cure Poison" }, 16, "A", "Remove disease or poison.", "Spell_Nature_RemoveDisease"),
  S("Healing Stream Totem", 20, "A", "Water totem: healing over time.", "INV_Spear_04"),
  S("Mana Spring Totem", 26, "A", "Water totem: mana.", "Spell_Nature_ManaRegenTotem"),
  S("Tremor Totem", 18, "B", "Breaks Fear, Charm and Sleep.", "Spell_Nature_TremorTotem"),
  S("Totemic Call", 22, "B", "Pull your totems to you (30 s).", "Spell_Shaman_TotemRecall"),
  S("Magma Totem", 26, "B", "Fire AoE totem.", "Spell_Fire_SelfDestruct"),
  S({ "Chain Heal", "Healing Wave" }, 1, "A", "The big heal (Chain Heal at 40).", "Spell_Nature_HealingWaveGreater"),
}
local ALT = {
  S({ "Windfury Weapon", "Flametongue Weapon", "Rockbiter Weapon" }, 1, "B", "Alt-1: your weapon imbue (60 minutes in Forever).", "Spell_Nature_Cyclone"),
  R("utility", "B", "Alt-2."),
  S({ "Windfury Totem", "Grace of Air Totem" }, 32, "B", "Alt-3: Air totem for melee groups.", "Spell_Nature_Windfury"),
  S({ "Strength of Earth Totem", "Stoneskin Totem" }, 4, "B", "Alt-4: Earth totem.", "Spell_Nature_EarthBindTotem"),
  S("Ancestral Spirit", 12, "B", "Alt-Q: bring a friend back.", "Spell_Nature_Regenerate"),
  S("Water Walking", 28, "B", "Alt-E: walk on water.", "Spell_Frost_WindWalkOn"),
  S("Water Breathing", 22, "B", "Alt-R: breathe underwater.", "Spell_Shadow_DemonBreath"),
  S("Astral Recall", 30, "B", "Alt-F: a second hearthstone.", "Spell_Nature_AstralRecal"),
  S("Far Sight", 26, "B", "Alt-Z: scout ahead.", "Spell_Nature_FarSight"),
  S("Frostbrand Weapon", 20, "B", "Alt-X: the slowing imbue.", "Spell_Frost_FrostBrand"),
  BP.HEARTH, BP.MOUNT,
}
local ITEMS = BP.ItemBar({ [2] = BP.MANA_POT, [11] = BP.WATER })

local function plan(p, main, shift, alt)
  p.bars = { main = BP.Bar(MAIN, main), shift = BP.Bar(SHIFT, shift), ctrl = ITEMS, alt = BP.Bar(ALT, alt) }
  p.talentWhy = WHY
  return p
end

BP.PLANS.SHAMAN = { specs = {
  plan({
    id = "enh", tree = "Enhancement", name = "Enhancement Shaman", who = "leveling 1-60  ·  melee with a slow two-hander  ·  the strongest leveling spec",
    talents = BP.Order(MAX, {
      { "Enhancement", "Thundering Strikes", 5 }, { "Enhancement", "Mental Dexterity", 3 }, { "Enhancement", "Improved Lightning Shield", 2 },
      { "Enhancement", "Shamanistic Focus", 1 }, { "Enhancement", "Elemental Weapons", 3 }, { "Enhancement", "Anticipation", 1 },
      { "Enhancement", "Stormstrike", 1 }, { "Enhancement", "Flurry", 4 }, { "Enhancement", "Improved Stormstrike", 2 }, { "Enhancement", "Flurry", 1 },
      { "Enhancement", "Spirit Weapons", 1 }, { "Enhancement", "Mental Quickness", 2 }, { "Enhancement", "Improved Ghost Wolf", 2 },
      { "Restoration", "Tidal Focus", 5 }, { "Restoration", "Mindfulness", 3 }, { "Restoration", "Natural Grace", 2 }, { "Restoration", "Water Shield", 1 },
      { "Enhancement", "Maelstrom Weapon", 5 }, { "Enhancement", "Rage of the Farseer", 1 }, { "Enhancement", "Toughness", 5 }, { "Enhancement", "Ancestral Knowledge", 1 },
    }),
    notes = {
      "Lightning Bolt (E) to pull, then melee: Stormstrike (Q, talent at 25), Earth Shock or Flame Shock on cooldown, Lightning Bolt with Maelstrom stacks.",
      "Rockbiter until 30, then Windfury Weapon (Alt-1). Method milestones: Shamanistic Focus 20, Stormstrike 25, Improved Stormstrike 30, then Mindfulness and Water Shield.",
      "Since 12 Nov: Strength and Attack Power, Stormstrike on an 8 s cooldown. Improved Ghost Wolf moved to tier 4, so older 'take it before 20' advice is out of date.",
    },
  }, { [5] = A({ "Stormstrike", "Lightning Bolt" }, 1, "S", "Q: Stormstrike (talent at 25) on cooldown; Lightning Bolt until then.", "Ability_Shaman_Stormstrike"),
       [6] = A("Lightning Bolt", 1, "S", "E: Lightning Bolt to pull, and again at 5 Maelstrom stacks.", "Spell_Nature_Lightning") },
     { [1] = S("Rage of the Farseer", "T", "A", "Talent: 30% faster attacks for 25 s.", "Spell_Nature_BloodLust") }),
  plan({
    id = "ele", tree = "Elemental Combat", name = "Elemental Shaman", who = "caster  ·  lightning and shocks  ·  Lightning Mastery at 40",
    talents = BP.Order(MAX, {
      { "Elemental Combat", "Convection", 5 }, { "Elemental Combat", "Elemental Alacrity", 3 }, { "Elemental Combat", "Concussion", 2 },
      { "Elemental Combat", "Elemental Focus", 1 }, { "Elemental Combat", "Concussion", 3 }, { "Elemental Combat", "Elemental Warding", 1 },
      { "Elemental Combat", "Earthbound", 1 }, { "Elemental Combat", "Eye of the Storm", 3 }, { "Elemental Combat", "Call of Flame", 1 },
      { "Elemental Combat", "Call of Thunder", 1 }, { "Elemental Combat", "Lightning Overload", 3 }, { "Elemental Combat", "Elemental Devastation", 1 },
      { "Elemental Combat", "Elemental Fury", 5 }, { "Elemental Combat", "Lightning Mastery", 1 },
      { "Restoration", "Tidal Focus", 5 }, { "Restoration", "Mindfulness", 3 }, { "Restoration", "Natural Grace", 2 }, { "Restoration", "Water Shield", 1 },
      { "Elemental Combat", "Elemental Reach", 2 }, { "Elemental Combat", "Call of Flame", 2 }, { "Elemental Combat", "Reverberation", 5 },
    }),
    notes = {
      "Lightning Bolt (Q), Flame Shock (1), Chain Lightning (E) on two or more; Earthbind Totem (C) roots with Earthbound. Watch your mana: Water Shield (V) helps.",
      "Warcraft Tavern: viable but runs short on mana. Icy Veins' order still has Lava Burst and Elemental Mastery, which are gone; this one follows the live tree.",
    },
  }, nil, { [1] = S("Lightning Mastery", "T", "A", "Talent at 40: faster Lightning Bolt and no Chain Lightning cooldown for 15 s.", "Spell_Lightning_LightningBolt01") }),
  plan({
    id = "resto", tree = "Restoration", name = "Restoration Shaman", who = "healer  ·  dual spec at 40  ·  Riptide at 40",
    talents = BP.Order(MAX, {
      { "Restoration", "Improved Healing Wave", 5 }, { "Restoration", "Tidal Focus", 5 }, { "Restoration", "Water Shield", 1 },
      { "Restoration", "Totemic Focus", 4 }, { "Restoration", "Mana Tide Totem", 1 }, { "Restoration", "Ancestral Healing", 3 },
      { "Restoration", "Healing Focus", 1 }, { "Restoration", "Nature's Swiftness", 1 }, { "Restoration", "Healing Way", 3 },
      { "Restoration", "Tidal Mastery", 1 }, { "Restoration", "Purification", 5 }, { "Restoration", "Riptide", 1 },
      { "Restoration", "Tidal Mastery", 4 }, { "Restoration", "Restorative Totems", 5 }, { "Restoration", "Natural Grace", 3 },
      { "Restoration", "Mindfulness", 3 }, { "Restoration", "Healing Focus", 2 }, { "Enhancement", "Ancestral Knowledge", 3 },
    }),
    notes = {
      "Healing: Lesser Healing Wave (R), Chain Heal (Shift-V, 40), Riptide (3, talent at 40), Mana Tide Totem (Shift-2). Water Shield (V) keeps your mana up.",
      "Warcraft Tavern: wait for dual spec at 40 unless you heal dungeons while leveling. No guide publishes a Restoration order; this one follows the live tree.",
    },
  }, { [3] = S({ "Riptide", "Searing Totem" }, 10, "S", "3: Riptide (talent at 40): heal over time, 12 s cooldown.", "Spell_Nature_Riptide") },
     { [1] = S("Nature's Swiftness", "T", "A", "Talent at 30: your next nature spell is instant.", "Spell_Nature_RavenForm"),
       [2] = S("Mana Tide Totem", "T", "A", "Talent at 25: mana for the party.", "Spell_Frost_SummonWaterElemental") }),
} }
