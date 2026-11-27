-- BarPlan: Rogue plans (Combat, Assassination, Subtlety). Sources: foreverchanges.pro (live client data), Icy Veins,
-- Method, Mobalytics and Warcraft Tavern rogue guides. Stealth swaps your main bar (page 1): the same keys do your openers.
local BP = BarPlan
local S, A, I, N, R = BP.S, BP.A, BP.I, BP.N, BP.R

local COMBAT = {
  id = "combat", tree = "Combat",
  name = "Combat Rogue",
  who = "leveling 1-60  ·  sword, axe or mace  ·  the leveling spec",
  bars = {
    main = {
      S("Slice and Dice", 10, "S", "Your other finisher. Beside Q, so builder then Slice and Dice is a short reach.", "Ability_Rogue_SliceDice"),
      A("Gouge", 6, "S", "Panic button: stops the mob so you can regain Energy, bandage or run.", "Ability_Gouge"),
      A("Riposte", "T", "S", "Talent at 20. Lights up after you parry; off the global cooldown, so tap it the moment it glows.", "Ability_Warrior_Challange"),
      A("Rupture", 20, "B", "Bleed finisher for long fights and elites. Rare while leveling, so it gets the far number key.", "Ability_Rogue_Rupture"),
      A("Sinister Strike", 1, "S", "Your main builder: the most-pressed key, so it gets Q.", "Spell_Shadow_RitualOfSacrifice"),
      A("Eviscerate", 1, "S", "Main finisher, right next to Q: build with Q, finish with E.", "Ability_Rogue_Eviscerate"),
      A("Shank", 24, "S", "Off-hand strike that gives Energy back. Use it on cooldown; R sits between your builder and finisher.", "Ability_Rogue_Shank"),
      A("Kick", 12, "S", "Interrupt. F is reachable without looking, so you can react to a cast bar instantly.", "Ability_Kick"),
      S("Evasion", 8, "S", "Rare but vital: when you are losing a fight. Z is easy to hit blind.", "Spell_Shadow_ShadowWard"),
      S("Sprint", 10, "S", "X is your 'move fast' key on every character (a mage's Blink, a shaman's Ghost Wolf).", "Ability_Rogue_Sprint"),
      A("Kidney Shot", 30, "S", "C is the stun key on every character. In Stealth the same key does Cheap Shot.", "Ability_Rogue_KidneyShot"),
      S("Stealth", 1, "S", "Every pull starts here. The key that puts you in Stealth also takes you out.", "Ability_Stealth"),
    },
    -- Stealth swaps your main bar: the same keys do your openers. Anything not listed here copies the main bar.
    stealth = {
      [1] = S("Sap", 10, "S", "In Stealth, 1 is Sap: take one mob out of the pull. Sap no longer breaks Stealth in Forever.", "Ability_Sap"),
      [2] = S("Pick Pocket", 4, "B", "In Stealth, 2 is Pick Pocket: free gold on humanoids before you open.", "INV_Misc_Bag_11"),
      [3] = S("Distract", 22, "B", "In Stealth, 3 is Distract: turn a mob around so you can get behind it.", "Ability_Rogue_Distract"),
      [5] = BP.Pick(BP.When(S({ "Garrote", "Sinister Strike" }, 14, "S", "In Stealth, Q opens and follows your weapon: Ambush with a dagger, Garrote with anything else (Sinister Strike until 14).", "Ability_Rogue_Garrote"), "Daggers", "Ambush")),
      [11] = BP.Pick(S("Cheap Shot", 26, "S", "In Stealth, C is your stun opener, the same stun key as Kidney Shot.", "Ability_CheapShot")),
    },
    shift = {
      S("Blade Flurry", "T", "A", "Talent at 31: your two-target cooldown. Plan it at the start of a multi-mob pull.", "Ability_Warrior_PunishingBlow"),
      S("Adrenaline Rush", "T", "A", "Talent at 44: double Energy. Pair it with Blade Flurry and Berserking.", "Spell_Shadow_ShadowWordDominate"),
      R("combat", "A", "Shift-3: line it up with Blade Flurry and Adrenaline Rush."),
      A("Expose Armor", 14, "B", "Situational finisher for long boss fights when no warrior is stacking Sunder Armor.", "Ability_Warrior_Riposte"),
      S("Feint", 16, "B", "Drops your threat in dungeons. Not needed while soloing.", "Ability_Rogue_Feint"),
      A("Backstab", 4, "B", "Shift-E: Backstab from behind when you hold a dagger (greyed out with other weapons).", "Ability_BackStab"),
      S("Distract", 22, "B", "Also out of Stealth, to pull a mob's attention away from a patrol path.", "Ability_Rogue_Distract"),
      S("Throw", 1, "B", "Ranged pull with a thrown weapon: pull one mob back to you instead of walking into a pack.", "Ability_Throw"),
      nil,
      nil,
      S("Blind", 34, "A", "Shift-C: your other crowd control, so C stays the 'stop that mob' key.", "Spell_Shadow_MindSteal"),
      S("Vanish", 22, "A", "Shift-V: V is Stealth, so Shift-V is 'disappear right now'.", "Ability_Vanish"),
    },
    ctrl = {
      I("healpot", "A", "Ctrl-1: your best healing potion, kept together with the others so you can see stock and cooldowns."),
      I("tea", "A", "Ctrl-2: Thistle Tea, 100 Energy back (rogue class quest)."),
      I("swift", "B", "Ctrl-3: Swiftness Potion, for running away or catching a runner."),
      I("freeact", "B", "Ctrl-4: Free Action Potion, against stuns and roots in dungeons and PvP."),
      I("bandage", "A", "Ctrl-Q: your best bandage. Gouge or Blind first, then bandage."),
      I("hstone", "B", "Ctrl-E: a Healthstone, when a warlock gives you one."),
      N("Trinket 1", "A", "Ctrl-R: drag your first usable trinket here.", "INV_Jewelry_Talisman_04"),
      N("Trinket 2", "A", "Ctrl-F: drag your second usable trinket here.", "INV_Jewelry_Talisman_04"),
      N("Food", "B", "Ctrl-Z: drag your food here (eat between pulls).", "INV_Misc_Food_15"),
      nil, nil, nil,
    },
    alt = {
      S("Pick Lock", 16, "B", "Alt-1: lockboxes and doors.", "Spell_Nature_MoonKey"),
      R("utility", "B", "Alt-2."),
      S("Disarm Trap", 30, "B", "Alt-3: dungeon traps.", "Spell_Shadow_GrimWard"),
      nil,
      I("instant", "B", "Alt-Q: Instant Poison. One press coats the weapon that needs it (main hand first); no clicking the weapon."),
      I("deadly", "B", "Alt-E: Deadly Poison. One press coats the weapon that needs it, usually your off-hand (Shank applies it too)."),
      I("crippling", "B", "Alt-R: Crippling Poison, when mobs keep running away at low health. One press, onto the weapon that needs it."),
      nil, nil, nil,
      I("hearth", "B", "Alt-C: Hearthstone, so you never open your bags to go home."),
      N("Mount", "A", "Shift-Space also presses this button. Drag your mount here (level 40).", "Ability_Mount_Raptor"),
    },
  },
  -- 36 Combat / 15 Assassination by 60. Rows need 5 points per row in that tree; the order below always meets that.
  talents = {
    { 10, "Combat", "Efficient Strikes", 1, 2 }, { 11, "Combat", "Efficient Strikes", 2, 2 },
    { 12, "Combat", "Coup de Grace", 1, 3 }, { 13, "Combat", "Coup de Grace", 2, 3 }, { 14, "Combat", "Coup de Grace", 3, 3 },
    { 15, "Combat", "Precision", 1, 3 }, { 16, "Combat", "Precision", 2, 3 }, { 17, "Combat", "Precision", 3, 3 },
    { 18, "Combat", "Deflection", 1, 3 }, { 19, "Combat", "Deflection", 2, 3 },
    { 20, "Combat", "Riposte", 1, 1 }, { 21, "Combat", "Deflection", 3, 3 },
    { 22, "Combat", "Endurance", 1, 2 }, { 23, "Combat", "Endurance", 2, 2 },
    { 24, "Combat", "Composure", 1, 2 }, { 25, "Combat", "Composure", 2, 2 },
    { 26, "Combat", "Aggression", 1, 3 }, { 27, "Combat", "Aggression", 2, 3 }, { 28, "Combat", "Aggression", 3, 3 },
    { 29, "Combat", "Weapon Expertise", 1, 2 }, { 30, "Combat", "Weapon Expertise", 2, 2 },
    { 31, "Combat", "Blade Flurry", 1, 1 },
    { 32, "Combat", "Hack and Slash", 1, 5 }, { 33, "Combat", "Hack and Slash", 2, 5 }, { 34, "Combat", "Hack and Slash", 3, 5 },
    { 35, "Combat", "Hack and Slash", 4, 5 }, { 36, "Combat", "Hack and Slash", 5, 5 },
    { 37, "Combat", "Dual Wield Specialization", 1, 2 }, { 38, "Combat", "Dual Wield Specialization", 2, 2 },
    { 39, "Combat", "Flash of Steel", 1, 5 }, { 40, "Combat", "Flash of Steel", 2, 5 }, { 41, "Combat", "Flash of Steel", 3, 5 },
    { 42, "Combat", "Flash of Steel", 4, 5 }, { 43, "Combat", "Flash of Steel", 5, 5 },
    { 44, "Combat", "Adrenaline Rush", 1, 1 }, { 45, "Combat", "Flawless Execution", 1, 1 },
    { 46, "Assassination", "Malice", 1, 5 }, { 47, "Assassination", "Malice", 2, 5 }, { 48, "Assassination", "Malice", 3, 5 },
    { 49, "Assassination", "Malice", 4, 5 }, { 50, "Assassination", "Malice", 5, 5 },
    { 51, "Assassination", "Remorseless Attacks", 1, 2 }, { 52, "Assassination", "Remorseless Attacks", 2, 2 },
    { 53, "Assassination", "Ruthlessness", 1, 3 }, { 54, "Assassination", "Ruthlessness", 2, 3 }, { 55, "Assassination", "Ruthlessness", 3, 3 },
    { 56, "Assassination", "Lethality", 1, 2 }, { 57, "Assassination", "Lethality", 2, 2 },
    { 58, "Assassination", "Vigor", 1, 2 }, { 59, "Assassination", "Vigor", 2, 2 },
    { 60, "Assassination", "Improved Slice and Dice", 1, 3 },
  },
  talentWhy = {
    ["Efficient Strikes"] = "Cheaper Sinister Strike: more strikes per fight from level 10.",
    ["Coup de Grace"] = "Eviscerate hits 21% harder: faster kills while leveling.",
    ["Precision"] = "Fewer misses; needed to reach row 3 for Riposte.",
    ["Deflection"] = "More parries, which means more Riposte.",
    ["Riposte"] = "The core leveling button: free damage and a 6 second disarm after a parry.",
    ["Endurance"] = "Sprint and Evasion come back 30% sooner.",
    ["Composure"] = "Poised makes your first ability 15 Energy cheaper when you open at full Energy.",
    ["Aggression"] = "Sinister Strike and Eviscerate 15% harder.",
    ["Weapon Expertise"] = "Fewer dodges and parries against your attacks.",
    ["Blade Flurry"] = "Hit a second mob with every swing: the best leveling cooldown.",
    ["Hack and Slash"] = "Bonus for your weapon type (swords, axes, maces, fists).",
    ["Dual Wield Specialization"] = "Off-hand hits harder, and Shank uses the off-hand.",
    ["Flash of Steel"] = "Shank gives more Energy and comes back sooner.",
    ["Adrenaline Rush"] = "Double Energy for 15 seconds.",
    ["Flawless Execution"] = "Eviscerate costs 15 less Energy.",
    ["Malice"] = "5% crit on everything, poisons too.",
    ["Remorseless Attacks"] = "A crit boost after every kill: good for chain-pulling.",
    ["Ruthlessness"] = "Finishers can hand you a free combo point.",
    ["Lethality"] = "Bigger crits.",
    ["Vigor"] = "10 more maximum Energy.",
    ["Improved Slice and Dice"] = "Slice and Dice lasts longer.",
  },
  notes = {
    "Legacy talent: Thrill of Adventure on your first character (health back after each kill); Talented if you have 5 points in Well Rested.",
    "Poisons: Instant Poison on your main hand, Deadly Poison on your off-hand (Shank applies poisons too).",
    "Beta testing stopped at level 30, so the plan past 30 follows Blizzard's announced talents. Check tooltips in game.",
  },
}

-- Poised (18, new in Forever): out of combat at full Energy only, so it sits on the Stealth bar as the pre-pull press.
COMBAT.bars.stealth[4] = S("Poised", 18, "A", "In Stealth, 4 is Poised: press it at full Energy before you open (next ability is cheaper).", "Ability_Rogue_FeignDeath")

local MAX = BP.TreeMax(
  "Improved Gouge 3, Remorseless Attacks 2, Malice 5, Ruthlessness 3, Improved Expose Armor 2, Improved Slice and Dice 3, Vigor 2, Blood Splatter 1, Lethality 2, Vile Poisons 5, Cold Blood 1, Improved Poisons 5, Relentless Strikes 5, Venom 1, Improved Kidney Shot 2, Seal Fate 3, Mutilate 1",
  "Coup de Grace 3, Efficient Strikes 2, Lightning Reflexes 5, Puncturing Wounds 3, Deflection 3, Precision 3, Improved Sprint 2, Endurance 2, Riposte 1, Composure 2, Improved Kick 2, Flawless Execution 1, Weapon Expertise 2, Aggression 3, Dual Wield Specialization 2, Blade Flurry 1, Hack and Slash 5, Flash of Steel 5, Adrenaline Rush 1",
  "Setup 3, Master of Deception 3, Opportunity 5, Dirty Deeds 2, Camouflage 3, Improved Ambush 3, Dirty Tricks 2, Initiative 3, Premeditation 1, Serrated Blades 3, Elusiveness 2, Ghostly Strike 1, Quick Getaway 2, Heightened Senses 2, Preparation 1, Hemorrhage 1, Boot Knife 5, Death Mark 1")
local WHY = setmetatable({
  ["Vile Poisons"] = "Stronger poisons.", ["Cold Blood"] = "Your next ability is a sure crit: use it on a 5-point Eviscerate.",
  ["Improved Poisons"] = "Poisons proc more often.", ["Relentless Strikes"] = "Finishers can give Energy back.", ["Venom"] = "Shank boosts your poisons.",
  ["Improved Kidney Shot"] = "Stunned targets take more damage.", ["Seal Fate"] = "Crits give an extra combo point.",
  ["Mutilate"] = "Your builder from 40 (two daggers): two combo points per press.", ["Blood Splatter"] = "Bleeds hit harder.",
  ["Puncturing Wounds"] = "Backstab and Mutilate crit more.", ["Improved Gouge"] = "Gouge lasts longer.",
  ["Opportunity"] = "Backstab, Ambush and Garrote hit harder.", ["Improved Ambush"] = "Ambush crits more.", ["Dirty Deeds"] = "Garrote from any angle; cheaper openers.",
  ["Premeditation"] = "Two free combo points (no Stealth needed in Forever).", ["Serrated Blades"] = "Ignore armor; stronger Rupture.",
  ["Initiative"] = "Openers can give an extra combo point.", ["Ghostly Strike"] = "A builder that also lets you Ambush or Garrote without Stealth for 7 s.",
  ["Elusiveness"] = "Vanish and Blind come back sooner.", ["Setup"] = "Combo points when you dodge.", ["Hemorrhage"] = "Your builder from 30.",
  ["Preparation"] = "Resets Evasion, Vanish and Sprint.", ["Heightened Senses"] = "Harder to see and hit.", ["Boot Knife"] = "Shank can give 2 combo points.",
  ["Death Mark"] = "Burst finisher at 40.", ["Master of Deception"] = "Harder to see in Stealth.", ["Camouflage"] = "Faster in Stealth.",
}, { __index = COMBAT.talentWhy })

local function rogue(over)
  local p = { bars = {}, pages = nil, talentWhy = WHY }
  for k, v in pairs(over) do p[k] = v end
  return p
end

local ASSN = rogue({
  id = "assn", tree = "Assassination", name = "Assassination Rogue", who = "two daggers  ·  poisons and crits  ·  Mutilate at 40",
  talents = BP.Order(MAX, {
    { "Assassination", "Malice", 5 }, { "Assassination", "Remorseless Attacks", 2 }, { "Assassination", "Ruthlessness", 3 },
    { "Assassination", "Lethality", 2 }, { "Assassination", "Vigor", 2 }, { "Assassination", "Improved Slice and Dice", 1 },
    { "Assassination", "Cold Blood", 1 }, { "Assassination", "Vile Poisons", 4 }, { "Assassination", "Relentless Strikes", 5 },
    { "Assassination", "Seal Fate", 3 }, { "Assassination", "Venom", 1 }, { "Assassination", "Improved Slice and Dice", 1 },
    { "Assassination", "Mutilate", 1 },
    { "Combat", "Efficient Strikes", 2 }, { "Combat", "Coup de Grace", 3 }, { "Combat", "Puncturing Wounds", 3 }, { "Combat", "Precision", 3 },
    { "Combat", "Endurance", 2 },
    { "Assassination", "Improved Slice and Dice", 1 }, { "Assassination", "Improved Kidney Shot", 2 }, { "Assassination", "Blood Splatter", 1 },
    { "Assassination", "Vile Poisons", 1 }, { "Assassination", "Improved Poisons", 2 },
  }),
  notes = {
    "Open from Stealth with Q (Ambush with a dagger, Garrote otherwise: it follows your weapon); build with Mutilate (40), Backstab from behind, else Sinister Strike; Eviscerate at 5 points.",
    "Shank (R) on cooldown: with Venom it boosts your poisons. Cold Blood (Shift-1) on a 5-point Eviscerate.",
    "No guide publishes a full 10-60 Assassination order for the live tree; this one follows Method's picks (Relentless Strikes, Ruthlessness, Seal Fate, Venom).",
  },
})
ASSN.bars.main = BP.Bar(COMBAT.bars.main, {
  [3] = A("Backstab", 4, "S", "From behind with a dagger: your hardest builder (after Gouge, or when a mob turns away).", "Ability_BackStab"),
  [5] = BP.When(A("Sinister Strike", 1, "S", "Q follows your weapon: Mutilate with daggers (40), Sinister Strike with anything else.", "Spell_Shadow_RitualOfSacrifice"), "Daggers", "Mutilate"),
})
ASSN.bars.stealth = BP.Bar(COMBAT.bars.stealth, {
  [6] = BP.Pick(S("Garrote", 14, "A", "In Stealth, E is Garrote: a bleed opener.", "Ability_Rogue_Garrote")),
})
ASSN.bars.shift = BP.Bar(COMBAT.bars.shift, {
  [1] = S("Cold Blood", "T", "A", "Talent at 25: your next ability is a sure crit. Use it on a 5-point Eviscerate.", "Spell_Ice_Lament"),
  [2] = false,
})
ASSN.bars.ctrl, ASSN.bars.alt = COMBAT.bars.ctrl, COMBAT.bars.alt

local SUB = rogue({
  id = "sub", tree = "Subtlety", name = "Subtlety Rogue", who = "Ambush openers  ·  Hemorrhage at 30  ·  Death Mark at 40",
  talents = BP.Order(MAX, {
    { "Subtlety", "Opportunity", 5 }, { "Subtlety", "Improved Ambush", 3 }, { "Subtlety", "Dirty Deeds", 2 }, { "Subtlety", "Premeditation", 1 },
    { "Subtlety", "Serrated Blades", 3 }, { "Subtlety", "Initiative", 1 }, { "Subtlety", "Ghostly Strike", 1 }, { "Subtlety", "Elusiveness", 2 },
    { "Subtlety", "Setup", 2 }, { "Subtlety", "Hemorrhage", 1 }, { "Subtlety", "Preparation", 1 }, { "Subtlety", "Heightened Senses", 2 },
    { "Subtlety", "Initiative", 1 }, { "Subtlety", "Boot Knife", 5 }, { "Subtlety", "Death Mark", 1 },
    { "Combat", "Efficient Strikes", 2 }, { "Combat", "Coup de Grace", 3 }, { "Combat", "Precision", 3 }, { "Combat", "Deflection", 2 },
    { "Combat", "Endurance", 2 },
    { "Subtlety", "Master of Deception", 3 }, { "Subtlety", "Setup", 1 }, { "Subtlety", "Initiative", 1 }, { "Subtlety", "Camouflage", 3 },
  }),
  notes = {
    "Open with Premeditation (no Stealth needed in Forever) and Ambush. Build with Hemorrhage (30), Ghostly Strike on cooldown, Backstab after a Gouge.",
    "Ghostly Strike lets Ambush or Garrote work without Stealth for 7 s: the Stealth-bar Q key, pressed from the normal bar, won't work, so Ambush also sits on Shift-E.",
    "Subtlety guides were written while beta stopped at 30; Boot Knife and Death Mark past 35 follow the live tree.",
  },
})
SUB.bars.main = BP.Bar(COMBAT.bars.main, {
  [3] = A("Ghostly Strike", "T", "S", "Talent at 25: a builder on cooldown; Ambush and Garrote work without Stealth for 7 s after it.", "Spell_Shadow_Curse"),
  [5] = A({ "Hemorrhage", "Sinister Strike" }, 1, "S", "Q: Sinister Strike until 30, then Hemorrhage.", "Spell_Shadow_LifeDrain"),
})
SUB.bars.stealth = BP.Bar(COMBAT.bars.stealth, {
  [6] = BP.Pick(S("Garrote", 14, "A", "In Stealth, E is Garrote.", "Ability_Rogue_Garrote")),
})
SUB.bars.shift = BP.Bar(COMBAT.bars.shift, {
  [1] = S("Premeditation", "T", "A", "Talent at 20: two free combo points, no Stealth needed.", "Spell_Shadow_Possession"),
  [2] = S("Death Mark", "T", "A", "Talent at 40: your burst finisher.", "Ability_Rogue_Rupture"),
  [4] = S("Preparation", "T", "A", "Talent at 30: resets Evasion, Vanish and Sprint.", "Spell_Shadow_AntiShadow"),
  [6] = A("Ambush", 18, "A", "Shift-E: Ambush right after Ghostly Strike (no Stealth needed for 7 s).", "Ability_Rogue_Ambush"),
  [9] = A("Backstab", 4, "A", "Shift-Z: Backstab from behind (after Gouge).", "Ability_BackStab"),
})
SUB.bars.ctrl, SUB.bars.alt = COMBAT.bars.ctrl, COMBAT.bars.alt

BP.PLANS.ROGUE = { specs = { COMBAT, ASSN, SUB } }
