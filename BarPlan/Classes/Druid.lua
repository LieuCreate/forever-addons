-- BarPlan: Druid plans (Feral, Balance, Restoration). Sources: foreverchanges.pro (live client data), method.gg spell
-- list, kami-labs Feral leveling (37/9/5), Warcraft Tavern. Forms swap your main bar: Cat = page 1, Prowl = page 2 (check
-- with /dump C_ActionBar.GetBonusBarOffset() in Prowl), Bear = page 3, Moonkin = page 4. Faerie Fire and Barkskin now
-- work in every form, so they sit on the same key everywhere. Tiger's Fury and Mangle are gone (Shifting Power, Primal Bite).
local BP = BarPlan
local S, A, I, N, R = BP.S, BP.A, BP.I, BP.N, BP.R

local MAX = BP.TreeMax(
  "Starlight Wrath 5, Genesis 5, Moonglow 3, Moon and Stars 2, Nature's Majesty 2, Nature's Reach 2, Improved Entangling Roots 3, Nature's Splendor 1, Insect Swarm 1, Vengeance 5, Improved Starfire 2, Overgrowth 2, Nature's Grace 1, Eclipse 3, Dreamstate 5, Moonkin Form 1",
  "Ferocity 5, Furor 5, Feral Swiftness 2, Feral Instinct 3, Brutal Impact 2, Thick Hide 3, Shredding Attacks 3, Savage Fury 2, Feral Charge 1, Sharpened Claws 2, Predatory Strikes 3, Lacerate 1, Predatory Discipline 1, Blood Frenzy 2, Leader of the Pack 1, Natural Instinct 2, Rend and Tear 5, Natural Reaction 5, Primal Bite 1, Shifting Power 1",
  "Nature's Focus 5, Heart of the Wild 5, Naturalist 5, Reflection 3, Natural Shapeshifter 3, Subtlety 3, Gift of Nature 5, Bloom 1, Tranquil Spirit 5, Improved Rejuvenation 3, Swiftmend 1, Nature's Swiftness 1, Living Spirit 3, Improved Tranquility 2, Improved Regrowth 5, Wild Growth 1")
local WHY = {
  ["Furor"] = "Energy or Rage when you shift.", ["Ferocity"] = "Cheaper Maul, Swipe, Claw and Rake.", ["Feral Swiftness"] = "Faster in Cat Form, also indoors.",
  ["Feral Instinct"] = "Stronger Swipe; harder to see in Prowl.", ["Sharpened Claws"] = "More crit in forms.", ["Feral Charge"] = "Charge in Bear (interrupts) and in Cat (gap closer).",
  ["Savage Fury"] = "Claw, Rake and Maul hit harder.", ["Blood Frenzy"] = "Crits give extra combo points or Rage.", ["Predatory Strikes"] = "More attack power in forms.",
  ["Leader of the Pack"] = "3% crit for your party.", ["Natural Instinct"] = "Bigger melee crits.", ["Natural Reaction"] = "Dodge more; Rage on dodge.",
  ["Primal Bite"] = "Bear's big hit (replaces Mangle).", ["Lacerate"] = "A stacking bear bleed.", ["Thick Hide"] = "More armor.", ["Genesis"] = "Stronger damage and heals over time.",
  ["Nature's Majesty"] = "More crit.", ["Nature's Reach"] = "Longer range, more hit.", ["Heart of the Wild"] = "More Intellect; form bonuses.", ["Starlight Wrath"] = "Faster Wrath and Starfire.",
  ["Moonglow"] = "Cheaper spells.", ["Nature's Splendor"] = "Longer Moonfire, Rejuvenation and Insect Swarm.", ["Insect Swarm"] = "A nature damage over time.",
  ["Vengeance"] = "Bigger spell crits.", ["Nature's Grace"] = "A crit speeds up your next spell.", ["Overgrowth"] = "Roots hit more targets.", ["Eclipse"] = "Wrath speeds up Starfire.",
  ["Dreamstate"] = "Innervate on others helps you too.", ["Moonkin Form"] = "Balance form at 40.", ["Improved Entangling Roots"] = "Stronger Roots.",
  ["Moon and Stars"] = "Moonfire perk.", ["Improved Starfire"] = "Starfire can stun.", ["Naturalist"] = "Faster Healing Touch and 2% more damage.",
  ["Gift of Nature"] = "Stronger heals.", ["Bloom"] = "Heal perk.", ["Swiftmend"] = "Instant heal from a Rejuvenation.", ["Improved Rejuvenation"] = "Stronger Rejuvenation.",
  ["Tranquil Spirit"] = "Cheaper heals.", ["Nature's Swiftness"] = "Your next nature spell is instant.", ["Living Spirit"] = "More Spirit.",
  ["Improved Regrowth"] = "Regrowth crits more.", ["Wild Growth"] = "Heal the target's whole party.", ["Reflection"] = "Mana regen while casting.",
  ["Improved Tranquility"] = "Less threat from Tranquility.", ["Subtlety"] = "Less threat.",
}

local MAIN = {
  A("Moonfire", 4, "S", "Instant damage over time; the pull and the finisher on the move.", "Spell_Nature_StarFall"),
  S("Rejuvenation", 4, "S", "Heal over time on yourself after a fight.", "Spell_Nature_Rejuvenation"),
  A("Insect Swarm", "T", "A", "Talent at 25: another damage over time.", "Spell_Nature_InsectSwarm"),
  S("Faerie Fire", 18, "S", "Free and on every form's key 4: lower its armor, see it if it stealths.", "Spell_Nature_FaerieFire"),
  A("Wrath", 1, "S", "Q: your caster nuke.", "Spell_Nature_AbolishMagic"),
  A({ "Starfire", "Wrath" }, 20, "S", "E: the big slow nuke (opener).", "Spell_Arcane_StarFire"),
  S({ "Regrowth", "Healing Touch" }, 1, "S", "R: quick heal.", "Spell_Nature_ResistNature"),
  S("Healing Touch", 1, "A", "F: the big heal.", "Spell_Nature_HealingTouch"),
  S({ "Barkskin", "Nature's Grasp" }, 10, "S", "Z: 'it went wrong' (Barkskin at 44 is free in every form).", "Spell_Nature_StoneClawTotem"),
  S({ "Travel Form", "Cat Form" }, 20, "S", "X: move fast.", "Ability_Druid_TravelForm"),
  S("Entangling Roots", 8, "S", "C: root a mob in place (works indoors now).", "Spell_Nature_StrangleVines"),
  S({ "Cat Form", "Bear Form" }, 10, "S", "V: into your fighting form.", "Ability_Druid_CatForm"),
}
local CAT = {
  A("Rake", 24, "S", "In Cat Form, 1 is Rake (bleed).", "Ability_Druid_Disembowel"),
  A("Rip", 20, "S", "In Cat Form, 2 is Rip: the bleed finisher for mobs that will live.", "Ability_GhoulFrenzy"),
  A("Shred", 20, "A", "In Cat Form, 3 is Shred: from behind, your hardest builder.", "Spell_Shadow_VampiricAura"),
  S("Faerie Fire", 18, "S", "Faerie Fire (free in Cat Form).", "Spell_Nature_FaerieFire"),
  A("Claw", 20, "S", "In Cat Form, Q is Claw: your builder.", "Ability_Druid_Rake"),
  A({ "Ferocious Bite", "Rip" }, 20, "S", "In Cat Form, E is Ferocious Bite: your finisher (24).", "Ability_Druid_FerociousBite"),
  S("Cower", 28, "B", "In Cat Form, R is Cower: drop threat in a group.", "Ability_Druid_Cower"),
  A({ "Feral Charge (Cat)", "Feral Charge" }, "T", "A", "Talent at 20: leap to the mob.", "Ability_Hunter_Pet_Bear"),
  S({ "Barkskin", "Nature's Grasp" }, 10, "S", "Z: Barkskin works in Cat Form.", "Spell_Nature_StoneClawTotem"),
  S("Dash", 26, "S", "X: Dash.", "Ability_Druid_Dash"),
  nil,
  S("Prowl", 20, "S", "V: Prowl, the same key a rogue uses for Stealth.", "Ability_Ambush"),
}
local PROWL = BP.Bar(CAT, {
  [4] = S("Poised", 32, "A", "In Prowl, 4 is Poised: at full Energy before you open, the next ability costs less.", "Ability_Druid_SupriseAttack"),
  [5] = S({ "Ravage", "Claw" }, 20, "S", "In Prowl, Q opens with Ravage from behind (32).", "Ability_Druid_Ravage"),
  [6] = S({ "Pounce", "Rake" }, 24, "S", "In Prowl, E opens with Pounce: a stun (36).", "Ability_Druid_SupriseAttack"),
})
local BEAR = {
  A({ "Lacerate", "Maul" }, 10, "A", "In Bear Form, 1 is Lacerate (talent): a stacking bleed with lots of threat.", "Ability_Druid_Lacerate"),
  S("Demoralizing Roar", 10, "S", "In Bear Form, 2: mobs hit you less.", "Ability_Druid_DemoralizingRoar"),
  A("Primal Bite", "T", "S", "Talent at 40: Bear's big hit (replaces Mangle).", "Ability_Druid_Mangle2"),
  S("Faerie Fire", 18, "S", "Faerie Fire (free in Bear Form).", "Spell_Nature_FaerieFire"),
  A("Maul", 10, "S", "In Bear Form, Q is Maul.", "Ability_Druid_Maul"),
  A({ "Swipe", "Maul" }, 16, "S", "In Bear Form, E is Swipe (3 targets).", "INV_Misc_MonsterClaw_03"),
  S("Growl", 10, "S", "In Bear Form, R is Growl (taunt).", "Ability_Physical_Taunt"),
  A({ "Feral Charge", "Bash" }, 14, "S", "In Bear Form, F is Feral Charge: charge in and interrupt (talent at 20).", "Ability_Hunter_Pet_Bear"),
  S({ "Frenzied Regeneration", "Barkskin" }, 36, "S", "In Bear Form, Z: Rage into health.", "Ability_BullRush"),
  S("Enrage", 12, "A", "In Bear Form, X: Rage now (10 up front in Forever).", "Ability_Druid_Enrage"),
  A("Bash", 14, "S", "In Bear Form, C is Bash: your stun.", "Ability_Druid_Bash"),
  S("Challenging Roar", 28, "B", "In Bear Form, V: everything nearby attacks you.", "Ability_Druid_ChallangingRoar"),
}
local SHIFT = {
  S("Innervate", 40, "A", "Mana for you or a healer.", "Spell_Nature_Lightning"),
  nil,
  R("combat", "A", "Shift-3."),
  S({ "Abolish Poison", "Cure Poison" }, 14, "A", "Remove poison.", "Spell_Nature_NullifyPoison_02"),
  S("Remove Curse", 24, "A", "Remove a curse.", "Spell_Holy_RemoveCurse"),
  S("Hibernate", 18, "B", "Put a Beast or Dragonkin to sleep.", "Spell_Nature_Sleep"),
  S("Soothe Animal", 22, "B", "Shorter aggro range on a beast.", "Ability_Hunter_BeastSoothe"),
  S("Rebirth", 20, "B", "Bring a friend back in combat.", "Spell_Nature_Reincarnation"),
  S("Tranquility", 30, "B", "Big group heal.", "Spell_Nature_Tranquility"),
  S("Hurricane", 40, "B", "AoE on a pack (no cooldown in Forever).", "Spell_Nature_Cyclone"),
  S("Nature's Grasp", 10, "A", "Roots whatever hits you next (works in forms).", "Spell_Nature_NaturesWrath"),
  S("Thorns", 6, "B", "Hurts whatever hits you.", "Spell_Nature_Thorns"),
}
local ALT = {
  S({ "Dire Bear Form", "Bear Form" }, 10, "A", "Alt-1: Bear Form.", "Ability_Racial_BearForm"),
  S("Cat Form", 20, "A", "Alt-2: Cat Form (class quest at 20).", "Ability_Druid_CatForm"),
  S("Travel Form", 30, "B", "Alt-3: Travel Form.", "Ability_Druid_TravelForm"),
  S("Aquatic Form", 16, "B", "Alt-4: Aquatic Form.", "Ability_Druid_AquaticForm"),
  S({ "Gift of the Wild", "Mark of the Wild" }, 1, "B", "Alt-Q: Mark of the Wild.", "Spell_Nature_Regeneration"),
  S("Revive", 12, "B", "Alt-E: bring a friend back (out of combat, new in Forever).", "Spell_Nature_Reincarnation"),
  S("Teleport: Moonglade", 10, "B", "Alt-R: Moonglade.", "Spell_Arcane_TeleportMoonglade"),
  S("Track Humanoids", 32, "B", "Alt-F: humanoids on the minimap (Cat Form).", "Ability_Tracking"),
  R("utility", "B", "Alt-Z."),
  S("Omen of Clarity", 20, "B", "Alt-X: Omen of Clarity (trained at 20).", "Spell_Nature_CrystalBall"),
  BP.HEARTH, BP.MOUNT,
}
local ITEMS = BP.ItemBar({ [2] = BP.MANA_POT, [11] = BP.WATER })

local BEAR_NOFERAL = BP.Bar(BEAR, { [3] = false })   -- Primal Bite is a Feral talent
local function pages(moonkin)
  local bear = moonkin == false and BEAR or BEAR_NOFERAL
  if moonkin == false then moonkin = nil end
  return {
    { off = 1, label = "Cat", tab = "Cat", sub = "Cat Form", copy = false, bar = CAT },
    { off = 2, label = "Prowl", tab = "Prowl", sub = "Cat Form in Prowl", copy = false, bar = PROWL },
    { off = 3, label = "Bear", tab = "Bear", sub = "Bear Form", copy = false, bar = bear },
    moonkin and { off = 4, label = "Moonkin", tab = "Moon", sub = "Moonkin Form", bar = moonkin } or nil,
  }
end
local function plan(p, main, shift, alt, moonkin)
  p.bars = { main = BP.Bar(MAIN, main), shift = BP.Bar(SHIFT, shift), ctrl = ITEMS, alt = BP.Bar(ALT, alt) }
  p.pages = pages(moonkin)
  p.talentWhy = WHY
  return p
end

BP.PLANS.DRUID = { specs = {
  plan({
    id = "feral", tree = "Feral Combat", name = "Feral Druid", who = "leveling 1-60  ·  Cat for damage, Bear for big pulls  ·  the leveling spec",
    talents = BP.Order(MAX, {
      { "Feral Combat", "Furor", 4 }, { "Feral Combat", "Ferocity", 4 }, { "Feral Combat", "Feral Swiftness", 1 }, { "Feral Combat", "Feral Instinct", 1 },
      { "Feral Combat", "Sharpened Claws", 2 }, { "Feral Combat", "Feral Charge", 1 }, { "Feral Combat", "Savage Fury", 2 }, { "Feral Combat", "Blood Frenzy", 2 },
      { "Feral Combat", "Feral Instinct", 2 }, { "Feral Combat", "Predatory Strikes", 1 },
      { "Feral Combat", "Leader of the Pack", 1 }, { "Feral Combat", "Natural Instinct", 2 }, { "Feral Combat", "Predatory Strikes", 1 },
      { "Balance", "Genesis", 5 }, { "Balance", "Nature's Majesty", 1 },
      { "Feral Combat", "Feral Swiftness", 1 }, { "Feral Combat", "Natural Reaction", 1 }, { "Balance", "Nature's Majesty", 1 }, { "Balance", "Nature's Reach", 2 },
      { "Restoration", "Heart of the Wild", 5 },
      { "Feral Combat", "Natural Reaction", 4 }, { "Feral Combat", "Primal Bite", 1 }, { "Feral Combat", "Lacerate", 1 }, { "Feral Combat", "Ferocity", 1 },
      { "Feral Combat", "Thick Hide", 3 }, { "Feral Combat", "Predatory Strikes", 1 },
    }),
    notes = {
      "Cat: Rake (1), Claw (Q) to build, Ferocious Bite (E) or Rip (2) to finish. Prowl (V), then Ravage or Pounce. Bear for big pulls: Swipe (E), Maul (Q), Growl (R).",
      "Order from kami-labs (37/9/5). Cat Form comes from the class quest at 20; Lacerate is a talent here (method.gg, Warcraft Tavern).",
      "Prowl should swap your bar to page 2; if Ravage and Pounce don't show up in Prowl, type /dump C_ActionBar.GetBonusBarOffset() in Prowl and tell Claude the number.",
    },
  }, { [3] = S({ "Dire Bear Form", "Bear Form" }, 10, "A", "3: into Bear Form for a big pull (also on Alt-1).", "Ability_Racial_BearForm") }, nil, nil, false),
  plan({
    id = "balance", tree = "Balance", name = "Balance Druid", who = "caster  ·  damage over time and roots  ·  Moonkin Form at 40",
    talents = BP.Order(MAX, {
      { "Balance", "Starlight Wrath", 5 }, { "Balance", "Genesis", 5 }, { "Balance", "Nature's Splendor", 1 }, { "Balance", "Nature's Majesty", 2 },
      { "Balance", "Moonglow", 2 }, { "Balance", "Insect Swarm", 1 }, { "Balance", "Vengeance", 4 }, { "Balance", "Nature's Grace", 1 },
      { "Balance", "Overgrowth", 2 }, { "Balance", "Eclipse", 3 }, { "Balance", "Dreamstate", 4 }, { "Balance", "Moonkin Form", 1 },
      { "Balance", "Moonglow", 1 }, { "Balance", "Vengeance", 1 }, { "Balance", "Improved Entangling Roots", 3 }, { "Balance", "Nature's Reach", 2 },
      { "Balance", "Moon and Stars", 2 }, { "Balance", "Improved Starfire", 2 },
      { "Restoration", "Heart of the Wild", 5 }, { "Restoration", "Naturalist", 4 },
    }),
    notes = {
      "Moonfire (1) and Insect Swarm (3) on a pack, Starfire (E) to open, Wrath (Q) to fill. Overgrowth makes Roots (C) hold up to 3 mobs.",
      "No guide publishes a Balance order for the live tree; this one follows the tiers: Genesis, Insect Swarm (25), Nature's Grace (30), Eclipse, Moonkin Form (40).",
      "Moonkin Form (Alt-X) swaps your bar to page 4; your heals (R, F) don't work in it, so those keys become Hurricane and Insect Swarm there.",
    },
  }, nil, nil, { [10] = S({ "Moonkin Form", "Omen of Clarity" }, "T", "A", "Alt-X: Moonkin Form (talent at 40).", "Spell_Nature_ForceOfNature") },
     { [7] = S("Hurricane", 40, "A", "In Moonkin Form, R is Hurricane.", "Spell_Nature_Cyclone"),
       [8] = A("Insect Swarm", "T", "A", "In Moonkin Form, F is Insect Swarm.", "Spell_Nature_InsectSwarm") }),
  plan({
    id = "resto", tree = "Restoration", name = "Restoration Druid", who = "healer  ·  dual spec at 40  ·  Wild Growth at 40",
    talents = BP.Order(MAX, {
      { "Restoration", "Heart of the Wild", 5 }, { "Restoration", "Naturalist", 5 }, { "Restoration", "Gift of Nature", 4 }, { "Restoration", "Bloom", 1 },
      { "Restoration", "Swiftmend", 1 }, { "Restoration", "Improved Rejuvenation", 3 }, { "Restoration", "Tranquil Spirit", 1 },
      { "Restoration", "Nature's Swiftness", 1 }, { "Restoration", "Living Spirit", 3 }, { "Restoration", "Gift of Nature", 1 },
      { "Restoration", "Improved Regrowth", 5 }, { "Restoration", "Wild Growth", 1 },
      { "Restoration", "Reflection", 3 }, { "Restoration", "Tranquil Spirit", 4 }, { "Restoration", "Improved Tranquility", 2 }, { "Restoration", "Subtlety", 3 },
      { "Balance", "Starlight Wrath", 5 }, { "Balance", "Genesis", 3 },
    }),
    notes = {
      "Healing: Rejuvenation (2), Regrowth (R), Healing Touch (F), Swiftmend (3, talent at 25), Wild Growth (4, talent at 40).",
      "Guides advise leveling as Feral and healing with dual spec from 40. No guide publishes a Restoration order; this one takes Naturalist (2% more damage) early.",
    },
  }, { [3] = S({ "Swiftmend", "Entangling Roots" }, "T", "S", "Talent at 25: instant heal that uses up a Rejuvenation or Regrowth.", "INV_Relics_IdolofRejuvenation"),
       [4] = S({ "Wild Growth", "Faerie Fire" }, "T", "S", "Talent at 40: heal the target's whole party. Faerie Fire until then.", "Ability_Druid_Flourish") },
     { [2] = S("Nature's Swiftness", "T", "A", "Talent at 30: your next nature spell is instant.", "Spell_Nature_RavenForm"),
       [11] = S("Faerie Fire", 18, "B", "Faerie Fire.", "Spell_Nature_FaerieFire") }),
} }
