-- BarPlan: Warlock plans (Affliction, Demonology, Destruction). Sources: foreverchanges.pro (live client data), Warcraft
-- Tavern Warlock leveling (level-by-level orders), Blizzard's Warlock deep dive. Forever: Curses of Agony and Doom are now
-- Banes, and one Bane plus one Curse can sit on the same target, so every spec has a Bane key (2) and a Curse key (4).
local BP = BarPlan
local S, A, I, N, R, M = BP.S, BP.A, BP.I, BP.N, BP.R, BP.M

local MAX = BP.TreeMax(
  "Improved Life Tap 2, Suppression 5, Improved Corruption 5, Grim Reach 2, Soul Harvest 2, Improved Drains 3, Improved Bane of Agony 2, Fel Concentration 3, Amplify Curse 1, Pandemic 3, Malevolence 5, Nightfall 2, Curse of Exhaustion 1, Siphon Life 1, Soul Siphon 3, Shadow Mastery 5, Wrack 1",
  "Improved Health Funnel 2, Improved Imp 3, Demonic Embrace 5, Unholy Power 5, Demonic Aegis 2, Improved Voidwalker 3, Fel Vitality 3, Demonic Energies 2, Improved Sayaad 3, Demonic Sacrifice 1, Master Summoner 2, Decimation 2, Fel Domination 1, Demonic Brand 3, Improved Felhunter 3, Soul Link 1, Demonic Knowledge 3, Master Demonologist 5, Demonic Pact 1",
  "Destructive Reach 2, Improved Shadow Bolt 5, Bane 5, Molten Skin 5, Cataclysm 3, Aftermath 5, Ruin 5, Shadowburn 1, Intensity 3, Agonizing Flames 3, Conflagrate 1, Pyroclasm 2, Bane of Havoc 1, Fire and Brimstone 3, Shadow and Flame 5, Incinerate 1")
local WHY = {
  ["Improved Corruption"] = "Instant Corruption.", ["Suppression"] = "Fewer resists.", ["Unholy Power"] = "Your demon hits harder.", ["Demonic Energies"] = "Demon perk.",
  ["Improved Drains"] = "Stronger Drain spells.", ["Amplify Curse"] = "A stronger next Curse.", ["Improved Bane of Agony"] = "Stronger Bane of Agony.",
  ["Pandemic"] = "Your damage over time can crit.", ["Improved Life Tap"] = "More mana from Life Tap.", ["Siphon Life"] = "A healing damage over time.",
  ["Soul Siphon"] = "Drains grow with your effects on the target.", ["Shadow Mastery"] = "Shadow spells hit harder.", ["Wrack"] = "Channel: your damage over time ticks twice as fast.",
  ["Malevolence"] = "More damage.", ["Fel Concentration"] = "Less pushback on drains.", ["Nightfall"] = "Corruption can make Shadow Bolt instant.", ["Improved Shadow Bolt"] = "Shadow Bolt crits weaken the target.",
  ["Fel Vitality"] = "Tougher demon.", ["Master Summoner"] = "Faster, cheaper summons.", ["Improved Sayaad"] = "Stronger Succubus or Incubus.", ["Demonic Brand"] = "Searing Pain brands the pet's target.",
  ["Demonic Sacrifice"] = "Sacrifice your demon for a 2 hour buff.", ["Fel Domination"] = "Instant summon.", ["Soul Link"] = "Your demon takes some of your damage.",
  ["Demonic Knowledge"] = "Your stats grow with your demon's.", ["Demonic Embrace"] = "More Stamina.", ["Master Demonologist"] = "A bonus for each demon.",
  ["Demonic Pact"] = "Keep Demonic Sacrifice when you summon another demon.", ["Bane"] = "Faster Shadow Bolt and Immolate.", ["Cataclysm"] = "Cheaper Destruction spells.",
  ["Aftermath"] = "Conflagrate can daze.", ["Shadowburn"] = "Instant finisher.", ["Ruin"] = "Bigger crits.", ["Conflagrate"] = "Consume Immolate for a big hit.",
  ["Agonizing Flames"] = "Fire hits harder.", ["Bane of Havoc"] = "Copies your damage to a second target.", ["Fire and Brimstone"] = "Conflagrate perk.",
  ["Shadow and Flame"] = "Bigger spells.", ["Incinerate"] = "Your nuke from 40 (+25% on Immolate).", ["Improved Imp"] = "Stronger Imp.",
}

local PET_ATTACK = M("Pet Attack", "#showtooltip\n/cleartarget [dead][help]\n/petattack", 1, "S", "F sends your demon in. Voidwalker tanks, so send it first.", "Ability_GhoulFrenzy")
local MAIN = {
  A("Corruption", 4, "S", "On every mob (instant with the talent).", "Spell_Shadow_AbominationExplosion"),
  A("Bane of Agony", 8, "S", "Your Bane: open with it. One Bane and one Curse can both be on a mob.", "Spell_Shadow_CurseOfSargeras"),
  A("Immolate", 1, "S", "Fire damage over time.", "Spell_Fire_Immolation"),
  A({ "Curse of the Elements", "Curse of Weakness" }, 4, "A", "Your Curse (next to the Bane): Weakness early, Elements from 20 on tough mobs.", "Spell_Shadow_ChillTouch"),
  A("Shadow Bolt", 1, "S", "Q: your nuke.", "Spell_Shadow_ShadowBolt"),
  A({ "Drain Life", "Shadow Bolt" }, 14, "S", "E: Drain Life to heal while you finish the mob.", "Spell_Shadow_LifeDrain02"),
  S("Life Tap", 6, "S", "R: health into mana. Use it when your health is higher than your mana.", "Spell_Shadow_BurningSpirit"),
  PET_ATTACK,
  S({ "Death Coil", "Shadow Ward" }, 32, "S", "Z: your 'it went wrong' key. Death Coil (42) fears and heals you.", "Spell_Shadow_DeathCoil"),
  S("Howl of Terror", 40, "A", "X: everything near you runs (your escape).", "Spell_Shadow_DeathScream"),
  S("Fear", 8, "S", "C: one mob runs in fear.", "Spell_Shadow_Possession"),
  A("Drain Soul", 10, "S", "V: finish the mob with Drain Soul for a Soul Shard.", "Spell_Shadow_Haunting"),
}
local SHIFT = {
  nil, nil,
  R("combat", "A", "Shift-3."),
  nil,
  A("Searing Pain", 18, "A", "Fast Fire hit (lots of threat).", "Spell_Fire_SoulBurn"),
  S("Hellfire", 30, "B", "Burn everything around you (and yourself).", "Spell_Fire_Incinerate"),
  S("Rain of Fire", 20, "B", "AoE on a pack.", "Spell_Shadow_RainOfFire"),
  S("Health Funnel", 12, "A", "Heal your demon.", "Spell_Shadow_LifeDrain"),
  S("Shadow Ward", 32, "B", "Absorb Shadow damage.", "Spell_Shadow_AntiShadow"),
  S({ "Curse of Exhaustion", "Curse of Tongues" }, 26, "B", "Curse of Exhaustion (Affliction talent) slows; Tongues slows casts.", "Spell_Shadow_GrimWard"),
  S("Banish", 28, "B", "Take a Demon or Elemental out of the fight.", "Spell_Shadow_Cripple"),
  A("Soul Fire", 48, "B", "A huge Fire hit (costs a Soul Shard).", "Spell_Fire_Fireball02"),
}
local ALT = {
  S("Summon Imp", 1, "B", "Alt-1: Imp.", "Spell_Shadow_SummonImp"),
  S("Summon Voidwalker", 10, "A", "Alt-2: Voidwalker, the leveling tank.", "Spell_Shadow_SummonVoidWalker"),
  S({ "Summon Succubus", "Summon Incubus" }, 20, "B", "Alt-3: Succubus or Incubus.", "Spell_Shadow_SummonSuccubus"),
  S("Summon Felhunter", 30, "B", "Alt-4: Felhunter (its Spell Lock interrupts).", "Spell_Shadow_SummonFelHunter"),
  S({ "Demon Armor", "Demon Skin" }, 1, "B", "Alt-Q: your armor.", "Spell_Shadow_RagingScream"),
  S("Create Healthstone", 10, "B", "Alt-E: make a Healthstone (Ctrl-E uses it).", "INV_Stone_04"),
  S("Create Soulstone", 18, "B", "Alt-R: make a Soulstone (Ctrl-V puts it on you).", "Spell_Shadow_SoulGem"),
  S({ "Create Spellstone", "Create Firestone" }, 28, "B", "Alt-F: a weapon imbue (stacks with Wizard Oil in Forever).", "INV_Misc_Gem_Sapphire_01"),
  R("utility", "B", "Alt-Z."),
  S("Ritual of Summoning", 20, "B", "Alt-X: summon a party member.", "Spell_Shadow_Twilight"),
  BP.HEARTH,
  S({ "Summon Dreadsteed", "Summon Felsteed" }, 40, "A", "Your class mount. Shift-Space presses it too.", "Spell_Nature_Swiftness"),
}
local ITEMS = BP.ItemBar({ [2] = BP.MANA_POT, [11] = BP.WATER, [12] = I("soulstone", "B", "Ctrl-V: put your Soulstone on yourself before a risky pull.") })

local function plan(p, main, shift)
  p.bars = { main = BP.Bar(MAIN, main), shift = BP.Bar(SHIFT, shift), ctrl = ITEMS, alt = ALT }
  p.talentWhy = WHY
  return p
end

BP.PLANS.WARLOCK = { specs = {
  plan({
    id = "aff", tree = "Affliction", name = "Affliction Warlock", who = "leveling 1-60  ·  the easiest leveling spec  ·  Wrack at 47",
    talents = BP.Order(MAX, {
      { "Affliction", "Improved Corruption", 5 }, { "Affliction", "Suppression", 3 }, { "Demonology", "Unholy Power", 5 }, { "Demonology", "Demonic Energies", 2 },
      { "Affliction", "Improved Drains", 3 }, { "Affliction", "Amplify Curse", 1 }, { "Affliction", "Improved Bane of Agony", 2 },
      { "Affliction", "Suppression", 2 }, { "Affliction", "Pandemic", 3 }, { "Affliction", "Improved Life Tap", 1 }, { "Affliction", "Siphon Life", 1 },
      { "Affliction", "Soul Siphon", 3 }, { "Affliction", "Improved Life Tap", 1 }, { "Affliction", "Shadow Mastery", 5 }, { "Affliction", "Wrack", 1 },
      { "Affliction", "Malevolence", 5 }, { "Affliction", "Fel Concentration", 3 }, { "Affliction", "Nightfall", 2 }, { "Destruction", "Improved Shadow Bolt", 3 },
    }),
    notes = {
      "Pull with Bane of Agony (2), then Corruption (1) and Immolate (3); wand until 30, then Drain Life (E). Life Tap (R) when health is above mana.",
      "Order from Warcraft Tavern (41/7/3). Siphon Life from 37, Curse of the Elements from 40 on tough mobs, Wrack when health and mana are high.",
    },
  }, nil, {
    [1] = S("Amplify Curse", "T", "A", "Talent at 25: a stronger next Curse.", "Spell_Shadow_Contagion"),
    [2] = A("Siphon Life", "T", "S", "Talent: a damage over time that heals you.", "Spell_Shadow_Requiem"),
    [4] = A("Wrack", "T", "A", "Talent at 47: channel; your damage over time ticks twice as fast.", "Spell_Shadow_ShadowWordPain"),
  }),
  plan({
    id = "demo", tree = "Demonology", name = "Demonology Warlock", who = "your demon does the work  ·  Soul Link  ·  Demonic Pact at 40",
    talents = BP.Order(MAX, {
      { "Demonology", "Unholy Power", 5 }, { "Demonology", "Demonic Energies", 2 }, { "Demonology", "Fel Vitality", 3 }, { "Demonology", "Master Summoner", 2 },
      { "Demonology", "Improved Sayaad", 3 }, { "Demonology", "Demonic Brand", 3 }, { "Demonology", "Demonic Sacrifice", 1 }, { "Demonology", "Fel Domination", 1 },
      { "Demonology", "Soul Link", 1 }, { "Demonology", "Demonic Knowledge", 3 }, { "Demonology", "Demonic Embrace", 1 }, { "Demonology", "Master Demonologist", 5 },
      { "Demonology", "Demonic Pact", 1 },
      { "Affliction", "Improved Corruption", 5 }, { "Affliction", "Improved Life Tap", 2 }, { "Affliction", "Suppression", 5 }, { "Affliction", "Improved Drains", 3 },
      { "Affliction", "Pandemic", 3 }, { "Affliction", "Malevolence", 2 },
    }),
    notes = {
      "Searing Pain (E) on the demon's target for Demonic Brand, then Bane, Corruption, Immolate, Drain Life. Re-brand before it runs out.",
      "Warcraft Tavern levels as Affliction until 27, then respecs into this. This plan is the build after that respec (31/0/20 at 60).",
    },
  }, { [6] = A({ "Searing Pain", "Drain Life" }, 14, "S", "E: Searing Pain on the demon's target (Demonic Brand) once you have the talent.", "Spell_Fire_SoulBurn") },
     { [1] = S("Demonic Sacrifice", "T", "A", "Talent: sacrifice your demon for a 2 hour buff (Demonic Pact keeps it).", "Spell_Shadow_PsychicScream"),
       [2] = S("Soul Link", "T", "A", "Talent at 30: your demon takes part of your damage.", "Spell_Shadow_GatherShadows"),
       [4] = S("Fel Domination", "T", "A", "Talent: your next summon is instant.", "Spell_Nature_RemoveCurse"),
       [5] = A("Drain Life", 14, "A", "Heal while you finish the mob.", "Spell_Shadow_LifeDrain02") }),
  plan({
    id = "destro", tree = "Destruction", name = "Destruction Warlock", who = "burst damage  ·  Conflagrate at 25  ·  Incinerate at 40",
    talents = BP.Order(MAX, {
      { "Destruction", "Bane", 5 }, { "Destruction", "Cataclysm", 3 }, { "Destruction", "Aftermath", 2 }, { "Destruction", "Shadowburn", 1 },
      { "Destruction", "Aftermath", 3 }, { "Destruction", "Ruin", 1 }, { "Destruction", "Conflagrate", 1 }, { "Destruction", "Ruin", 2 },
      { "Destruction", "Agonizing Flames", 3 }, { "Destruction", "Bane of Havoc", 1 }, { "Destruction", "Fire and Brimstone", 3 },
      { "Destruction", "Shadow and Flame", 5 }, { "Destruction", "Incinerate", 1 },
      { "Affliction", "Suppression", 5 }, { "Affliction", "Improved Life Tap", 2 }, { "Affliction", "Improved Corruption", 5 },
      { "Demonology", "Improved Imp", 3 }, { "Affliction", "Amplify Curse", 1 }, { "Affliction", "Pandemic", 3 }, { "Affliction", "Malevolence", 1 },
    }),
    notes = {
      "Curse of the Elements (4) on big mobs, Immolate (3), Conflagrate (E) before Immolate runs out, Shadow Bolt or Incinerate (Q), Shadowburn to finish.",
      "Order from Warcraft Tavern (31/17/3). Destruction has the weakest sustain: Life Tap between pulls, wand when low on mana.",
    },
  }, { [5] = A({ "Incinerate", "Shadow Bolt" }, 1, "S", "Q: Shadow Bolt; Incinerate (talent at 40) is +25% on a burning mob.", "Spell_Fire_Burnout"),
       [6] = A({ "Conflagrate", "Searing Pain", "Immolate" }, "T", "S", "E: Conflagrate (talent at 25) before Immolate runs out.", "Spell_Fire_Fireball") },
     { [1] = A("Shadowburn", "T", "A", "Talent at 20: instant finisher (costs a Soul Shard).", "Spell_Shadow_ScourgeBuild"),
       [2] = S("Bane of Havoc", "T", "A", "Talent at 35: a second target takes a copy of your damage.", "Spell_Fire_Ragnaros_Lavabolt"),
       [4] = A("Drain Life", 14, "A", "Heal while you finish the mob.", "Spell_Shadow_LifeDrain02") }),
} }
