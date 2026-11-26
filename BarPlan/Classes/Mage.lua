-- BarPlan: Mage plans (Frost, Arcane, Fire). Sources: foreverchanges.pro (live client data), Warcraft Tavern Mage leveling
-- (milestones), Blizzard's Mage deep dive. Forever: Frostfire Bolt at 40 for everyone, Missile Barrage (Arcane talent at 15)
-- makes your next Arcane Missiles free and fast for every spec, Ice Lance and Arcane Blast are talents.
local BP = BarPlan
local S, A, I, N, R = BP.S, BP.A, BP.I, BP.N, BP.R

local MAX = BP.TreeMax(
  "Wand Specialization 2, Improved Channeling 5, Arcane Resilience 3, Arcane Subtlety 2, Magic Absorption 2, Arcane Concentration 5, Missile Barrage 2, Arcane Geometry 2, Arcane Impact 3, Arcane Blast 1, Arcane Shielding 2, Improved Counterspell 2, Arcane Meditation 3, Arcane Wrath 1, Presence of Mind 1, Arcane Mind 5, Arcane Instability 3, Arcane Power 1",
  "Incineration 5, Accelerant 5, Ignite 5, Flame Throwing 2, Impact 3, Burning Soul 3, Improved Flamestrike 3, Pyroblast 1, Improved Fire Blast 2, Improved Scorch 3, Improved Fire Ward 2, Heating Up 1, Master of Elements 3, Critical Mass 3, Blast Wave 1, Fire Power 3, Combustion 1",
  "Frost Warding 2, Improved Frostbolt 5, Precision 3, Ice Shards 5, Frostbite 3, Improved Frost Nova 2, Permafrost 3, Frost Channeling 3, Improved Blizzard 3, Ice Lance 1, Arctic Reach 2, Ice Block 1, Shatter 3, Improved Cone of Cold 3, Cold Snap 1, Fingers of Frost 2, Winter's Chill 5, Ice Barrier 1")
local WHY = {
  ["Wand Specialization"] = "Stronger wand.", ["Improved Channeling"] = "Arcane Missiles and Arcane Blast get pushed back less.", ["Missile Barrage"] = "Your spells can make the next Arcane Missiles free and fast.",
  ["Arcane Concentration"] = "Free spells now and then.", ["Arcane Blast"] = "Arcane's spammable nuke (stacks up to 4).", ["Arcane Impact"] = "More Arcane crit.",
  ["Arcane Subtlety"] = "Less threat.", ["Arcane Wrath"] = "A nuke that grows with your mana.", ["Arcane Meditation"] = "Mana regen while casting.",
  ["Arcane Mind"] = "More Intellect.", ["Presence of Mind"] = "Your next spell is instant.", ["Arcane Instability"] = "More damage and crit.", ["Arcane Power"] = "30% more damage for 15 s.",
  ["Arcane Shielding"] = "Stronger Mana Shield.", ["Improved Counterspell"] = "Counterspell also silences.", ["Magic Absorption"] = "Resistances and mana back.",
  ["Arcane Geometry"] = "Longer Arcane range.", ["Arcane Resilience"] = "Armor from Intellect.",
  ["Accelerant"] = "Faster Fireball.", ["Ignite"] = "Fire crits burn.", ["Pyroblast"] = "Big opener.", ["Improved Fire Blast"] = "Fire Blast comes back sooner.",
  ["Burning Soul"] = "Less pushback.", ["Heating Up"] = "Crits make Pyroblast faster.", ["Master of Elements"] = "Mana back from crits.", ["Improved Scorch"] = "Scorch adds a Fire debuff.",
  ["Critical Mass"] = "More Fire crit.", ["Blast Wave"] = "Instant AoE knockback and slow.", ["Fire Power"] = "Fire hits harder.", ["Combustion"] = "Sure crits for a few spells.",
  ["Incineration"] = "More crit on fast spells.", ["Flame Throwing"] = "Longer Fire range.", ["Improved Flamestrike"] = "Flamestrike crits more.",
  ["Improved Frostbolt"] = "Faster Frostbolt.", ["Ice Shards"] = "Bigger Frost crits.", ["Frostbite"] = "Chills can freeze.", ["Ice Lance"] = "Instant hit, triple on Frozen targets (8 s cooldown).",
  ["Precision"] = "Fewer resists.", ["Ice Block"] = "Immune for 10 s.", ["Shatter"] = "Crit Frozen targets.", ["Permafrost"] = "Longer chills.", ["Cold Snap"] = "Resets your Frost cooldowns.",
  ["Fingers of Frost"] = "Chills can treat the target as Frozen.", ["Frost Channeling"] = "Cheaper Frost spells: the mana fix.", ["Winter's Chill"] = "Ice Lance stacks a damage debuff.",
  ["Ice Barrier"] = "A shield that hurts attackers.", ["Arctic Reach"] = "Longer Frost range.", ["Improved Frost Nova"] = "Frost Nova comes back sooner.", ["Improved Blizzard"] = "Blizzard slows.",
  ["Frost Warding"] = "Stronger armors and wards.", ["Improved Cone of Cold"] = "Stronger Cone of Cold.",
}

local MAIN = {
  S("Frost Nova", 10, "S", "Freeze everything around you, then step away (or Ice Lance them).", "Spell_Frost_FrostNova"),
  A("Fire Blast", 6, "S", "Instant hit on cooldown, and your finisher on the move.", "Spell_Fire_Fireball"),
  A("Arcane Missiles", 8, "S", "When Missile Barrage lights up: free and fast.", "Spell_Nature_StarFall"),
  S("Arcane Explosion", 14, "A", "Frost Nova a pack, then press this again and again.", "Spell_Nature_WispSplode"),
  A({ "Frostbolt", "Fireball" }, 1, "S", "Q: your main spell.", "Spell_Frost_FrostBolt02"),
  A({ "Ice Lance", "Fire Blast" }, "T", "S", "E: Ice Lance (talent at 20) on Frozen targets.", "Spell_Frost_FrostBlast"),
  A({ "Frostfire Bolt", "Fireball" }, 1, "S", "R: Frostfire Bolt at 40 (big hit, burn and slow); Fireball until then.", "Ability_Mage_FrostFireBolt"),
  S("Counterspell", 24, "S", "F is your interrupt.", "Spell_Frost_IceShock"),
  S({ "Ice Block", "Mana Shield" }, 20, "S", "Z: your 'it went wrong' key.", "Spell_Frost_Frost"),
  S("Blink", 20, "S", "X is your 'move fast' key.", "Spell_Arcane_Blink"),
  S("Polymorph", 8, "S", "C: take one mob out of the fight (sheep it).", "Spell_Nature_Polymorph"),
  S("Evocation", 20, "A", "V: refill your mana.", "Spell_Nature_Purge"),
}
local SHIFT = {
  nil, nil,
  R("combat", "A", "Shift-3."),
  S("Blizzard", 20, "B", "AoE in a group, from a distance.", "Spell_Frost_IceStorm"),
  S("Flamestrike", 16, "A", "Fire AoE on a pack (after Frost Nova).", "Spell_Fire_SelfDestruct"),
  S("Cone of Cold", 26, "A", "Slow and hit everything in front of you.", "Spell_Frost_Glacier"),
  S("Remove Lesser Curse", 18, "A", "Remove a Curse or Bane.", "Spell_Nature_RemoveCurse"),
  A("Scorch", 22, "B", "Fast Fire spell on the move.", "Spell_Fire_SoulBurn"),
  S("Mana Shield", 20, "A", "Mana soaks damage.", "Spell_Shadow_DetectLesserInvisibility"),
  S("Frost Ward", 22, "B", "Absorb Frost damage.", "Spell_Frost_FrostWard"),
  S("Fire Ward", 20, "B", "Absorb Fire damage.", "Spell_Fire_FireArmor"),
  S("Slow Fall", 12, "B", "Fall safely (needs a Light Feather).", "Spell_Magic_FeatherFall"),
}
local ALT = {
  S({ "Arcane Brilliance", "Arcane Intellect" }, 1, "B", "Alt-1: one hour of Intellect (Brilliance covers the raid).", "Spell_Holy_MagicalSentry"),
  R("utility", "B", "Alt-2."),
  S({ "Mage Armor", "Ice Armor", "Frost Armor" }, 1, "B", "Alt-3: your armor. Mage Armor (34) gives 50% mana regen while casting.", "Spell_MageArmor"),
  S("Amplify Magic", 18, "B", "Alt-4: bigger heals on you.", "Spell_Holy_FlashHeal"),
  S("Conjure Water", 4, "A", "Alt-Q: make water between pulls.", "INV_Drink_06"),
  S("Conjure Food", 6, "A", "Alt-E: make food.", "INV_Misc_Food_10"),
  S({ "Conjure Mana Ruby", "Conjure Mana Citrine", "Conjure Mana Jade", "Conjure Mana Agate" }, 28, "B", "Alt-R: make a mana gem.", "INV_Misc_Gem_Stone_01"),
  S({ "Teleport: Orgrimmar", "Teleport: Undercity", "Teleport: Thunder Bluff", "Teleport: Stormwind", "Teleport: Ironforge", "Teleport: Darnassus", "Teleport: Dalaran" }, 20, "B", "Alt-F: teleport to a city (drag another teleport here if you like).", "Spell_Arcane_TeleportOrgrimmar"),
  S({ "Portal: Orgrimmar", "Portal: Undercity", "Portal: Thunder Bluff", "Portal: Stormwind", "Portal: Ironforge", "Portal: Darnassus" }, 40, "B", "Alt-Z: a portal for your group.", "Spell_Arcane_PortalOrgrimmar"),
  S("Dampen Magic", 12, "B", "Alt-X: smaller magic hits (and heals) on you.", "Spell_Nature_AbolishMagic"),
  BP.HEARTH, BP.MOUNT,
}
local ITEMS = BP.ItemBar({ [2] = BP.MANA_POT, [9] = I("mfood", "B", "Ctrl-Z: your conjured food."), [11] = BP.WATER,
  [12] = I("managem", "A", "Ctrl-V: your mana gem.") })

local function plan(p, main, shift)
  p.bars = { main = BP.Bar(MAIN, main), shift = BP.Bar(SHIFT, shift), ctrl = ITEMS, alt = ALT }
  p.talentWhy = WHY
  return p
end

BP.PLANS.MAGE = { specs = {
  plan({
    id = "frost", tree = "Frost", name = "Frost Mage", who = "leveling 1-60  ·  the strongest leveling spec  ·  freeze and shatter",
    talents = BP.Order(MAX, {
      { "Arcane", "Wand Specialization", 2 }, { "Arcane", "Improved Channeling", 3 }, { "Arcane", "Missile Barrage", 2 },
      { "Frost", "Improved Frostbolt", 5 }, { "Frost", "Ice Shards", 5 }, { "Frost", "Ice Lance", 1 }, { "Frost", "Frostbite", 3 },
      { "Frost", "Precision", 1 }, { "Frost", "Ice Block", 1 }, { "Frost", "Shatter", 3 }, { "Frost", "Permafrost", 1 }, { "Frost", "Cold Snap", 1 },
      { "Frost", "Fingers of Frost", 2 }, { "Frost", "Frost Channeling", 3 }, { "Frost", "Winter's Chill", 5 }, { "Frost", "Ice Barrier", 1 },
      { "Frost", "Arctic Reach", 2 }, { "Frost", "Improved Frost Nova", 2 }, { "Frost", "Permafrost", 2 }, { "Frost", "Precision", 2 },
      { "Frost", "Improved Blizzard", 3 }, { "Frost", "Frost Warding", 1 },
    }),
    notes = {
      "Frostbolt (Q) is your spell; Ice Lance (E) on Frozen targets, Arcane Missiles (3) when Missile Barrage lights up. Frost Nova (1) then step back.",
      "Warcraft Tavern: 7 points in Arcane first for an early Missile Barrage, then Frost (Ice Lance, Shatter, Ice Block, Fingers of Frost, Winter's Chill).",
      "Low on mana? Frost Channeling is the fix; Evocation (V) and mana gems (Ctrl-V) between fights.",
    },
  }, nil, {
    [1] = S("Cold Snap", "T", "A", "Talent: resets Frost Nova, Ice Block and Cone of Cold (10 min).", "Spell_Frost_WizardMark"),
    [2] = S("Ice Barrier", "T", "A", "Talent at 40: a shield that hurts what hits you.", "Spell_Ice_Lament"),
  }),
  plan({
    id = "arcane", tree = "Arcane", name = "Arcane Mage", who = "open world solo  ·  Missile Barrage procs  ·  Arcane Power at 40",
    talents = BP.Order(MAX, {
      { "Arcane", "Wand Specialization", 2 }, { "Arcane", "Improved Channeling", 3 }, { "Arcane", "Missile Barrage", 2 },
      { "Arcane", "Arcane Concentration", 3 }, { "Arcane", "Arcane Blast", 1 }, { "Arcane", "Arcane Impact", 3 }, { "Arcane", "Arcane Subtlety", 1 },
      { "Arcane", "Arcane Wrath", 1 }, { "Arcane", "Arcane Meditation", 3 }, { "Arcane", "Improved Channeling", 1 }, { "Arcane", "Arcane Mind", 1 },
      { "Arcane", "Presence of Mind", 1 }, { "Arcane", "Arcane Mind", 3 }, { "Arcane", "Arcane Instability", 3 }, { "Arcane", "Arcane Mind", 1 },
      { "Arcane", "Arcane Concentration", 1 }, { "Arcane", "Arcane Power", 1 },
      { "Frost", "Precision", 3 }, { "Frost", "Improved Frostbolt", 2 },
      { "Arcane", "Arcane Concentration", 1 }, { "Arcane", "Arcane Shielding", 2 }, { "Arcane", "Improved Counterspell", 2 },
      { "Arcane", "Improved Channeling", 1 }, { "Arcane", "Arcane Subtlety", 1 }, { "Arcane", "Magic Absorption", 2 },
      { "Arcane", "Arcane Geometry", 2 }, { "Arcane", "Arcane Resilience", 3 }, { "Frost", "Improved Frostbolt", 1 },
    }),
    notes = {
      "Arcane Blast (Q, talent at 20) stacks up to 4 times, raising its mana cost: two or three, then Arcane Missiles (3) on a Missile Barrage proc.",
      "Warcraft Tavern: rush Missile Barrage (15), then Arcane Blast (20), Arcane Wrath (25), Arcane Mind (30), Arcane Instability (35), Arcane Power (40).",
    },
  }, { [5] = A({ "Arcane Blast", "Frostbolt", "Fireball" }, 1, "S", "Q: Arcane Blast (talent at 20); Frostbolt until then (it can proc Missile Barrage).", "Spell_Arcane_Blast"),
       [6] = A({ "Arcane Wrath", "Fire Blast" }, "T", "S", "E: Arcane Wrath (talent at 25), stronger the more mana you have.", "Spell_Arcane_StarFire") },
     { [1] = S("Presence of Mind", "T", "A", "Talent at 30: your next spell is instant.", "Spell_Nature_EnchantArmor"),
       [2] = S("Arcane Power", "T", "A", "Talent at 40: 30% more damage for 15 s.", "Spell_Nature_Lightning") }),
  plan({
    id = "fire", tree = "Fire", name = "Fire Mage", who = "big crits  ·  weakest early, strong late  ·  Combustion at 40",
    talents = BP.Order(MAX, {
      { "Fire", "Accelerant", 5 }, { "Fire", "Ignite", 5 }, { "Fire", "Pyroblast", 1 }, { "Fire", "Improved Fire Blast", 2 }, { "Fire", "Burning Soul", 2 },
      { "Fire", "Heating Up", 1 }, { "Fire", "Master of Elements", 3 }, { "Fire", "Improved Scorch", 1 }, { "Fire", "Critical Mass", 3 },
      { "Fire", "Blast Wave", 1 }, { "Fire", "Improved Scorch", 2 }, { "Fire", "Fire Power", 3 }, { "Fire", "Incineration", 1 }, { "Fire", "Combustion", 1 },
      { "Arcane", "Wand Specialization", 2 }, { "Arcane", "Improved Channeling", 3 }, { "Arcane", "Missile Barrage", 2 },
      { "Fire", "Incineration", 4 }, { "Fire", "Flame Throwing", 2 }, { "Fire", "Burning Soul", 1 }, { "Fire", "Improved Flamestrike", 3 },
      { "Frost", "Precision", 3 },
    }),
    notes = {
      "Pyroblast to open (E, talent at 20; faster with Heating Up), Fireball (Q), Fire Blast (2) on the move, Scorch when you need a fast cast.",
      "Warcraft Tavern: Ignite (15), Pyroblast (20), Heating Up, Improved Scorch and Master of Elements (25), Critical Mass (30); Missile Barrage later.",
    },
  }, { [5] = A("Fireball", 1, "S", "Q: Fireball, your main spell.", "Spell_Fire_FlameBolt"),
       [6] = A({ "Pyroblast", "Fire Blast" }, "T", "S", "E: Pyroblast (talent at 20) to open, or when Heating Up has stacked.", "Spell_Fire_Fireball02") },
     { [1] = S("Combustion", "T", "A", "Talent at 40: sure crits for your next Fire spells.", "Spell_Fire_SealOfFire"),
       [2] = S("Blast Wave", "T", "A", "Talent at 30: knock back and slow everything near you.", "Spell_Holy_Excorcism_02") }),
} }
