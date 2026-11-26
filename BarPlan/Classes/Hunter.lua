-- BarPlan: Hunter plans (Beast Mastery, Marksmanship, Survival). Sources: foreverchanges.pro (live client data),
-- Mobalytics BM order (31/20/0), Warcraft Tavern, Blizzard's Hunter deep dive. Forever: Aimed Shot is trained at 20 and
-- shares a cooldown with Multi-Shot (keys 3 and 4 side by side); traps work in combat (30 s); ammo and quivers stay.
local BP = BarPlan
local S, A, I, N, R, M = BP.S, BP.A, BP.I, BP.N, BP.R, BP.M

local MAX = BP.TreeMax(
  "Deadly Aspects 5, Endurance Training 5, Focused Fire 2, Improved Aspect of the Monkey 3, Improved Revive Pet 2, Pathfinding 2, Bestial Swiftness 1, Unleashed Fury 5, Improved Mend Pet 2, Ferocity 5, Summon Hawk 1, Spirit Bond 2, Intimidation 1, Bestial Discipline 2, Frenzy 5, Bestial Wrath 1",
  "Hawk Eye 3, Improved Concussive Shot 5, Lethal Attacks 5, Improved Stings 3, Efficiency 5, Careful Aim 5, Rapid Killing 2, Improved Arcane Shot 5, Lone Wolf 1, Trueshot Aura 1, Mortal Shots 5, Rapid Recuperation 2, Barrage 3, Scatter Shot 1, Ranged Weapon Specialization 5, Sniper Shot 1",
  "Improved Tracking 5, Deflection 5, Entrapment 5, Savage Strikes 2, Survivalist 5, Improved Wing Clip 3, Clever Traps 2, Surefooted 3, Deterrence 1, Survival Tactics 2, Predator's Edge 5, Counterattack 1, Resourcefulness 2, Expose Prey 2, Survivalist's Discipline 2, Strider Kick 1, Lightning Reflexes 5, Lacerating Strikes 1")
local WHY = {
  ["Deadly Aspects"] = "Aspect of the Hawk can speed up your shots.", ["Focused Fire"] = "Your pet hits harder.", ["Improved Revive Pet"] = "Faster, cheaper Revive Pet.",
  ["Endurance Training"] = "Tougher pet.", ["Bestial Swiftness"] = "Faster pet (and needed for Intimidation).", ["Pathfinding"] = "Faster Aspect of the Cheetah.",
  ["Unleashed Fury"] = "Pet hits harder.", ["Ferocity"] = "Pet crits more.", ["Bestial Discipline"] = "Pet Focus comes faster.", ["Frenzy"] = "Pet attacks faster after a crit.",
  ["Intimidation"] = "Your pet stuns its target.", ["Bestial Wrath"] = "Pet +50% damage for 18 s.", ["Lethal Attacks"] = "More crit.", ["Careful Aim"] = "Attack power from Intellect.",
  ["Improved Stings"] = "Stronger stings.", ["Rapid Killing"] = "Rapid Fire comes back sooner.", ["Trueshot Aura"] = "Attack power for the party.", ["Mortal Shots"] = "Bigger ranged crits.",
  ["Efficiency"] = "Cheaper shots and stings.", ["Improved Arcane Shot"] = "Arcane Shot comes back sooner.", ["Scatter Shot"] = "4 s disorient.", ["Barrage"] = "Stronger Multi-Shot and Volley.",
  ["Ranged Weapon Specialization"] = "More ranged damage.", ["Sniper Shot"] = "Long-range big shot.", ["Deflection"] = "More parries.", ["Savage Strikes"] = "Stronger melee.",
  ["Survivalist"] = "More health.", ["Deterrence"] = "Dodge and parry more for 10 s.", ["Surefooted"] = "Fewer misses, resist slows.", ["Counterattack"] = "Strike back after a parry.",
  ["Predator's Edge"] = "More melee crit.", ["Strider Kick"] = "Hit and run faster for 3 s.", ["Resourcefulness"] = "Cheaper traps and melee.", ["Expose Prey"] = "Your target takes more damage.",
  ["Lightning Reflexes"] = "More Agility.", ["Lacerating Strikes"] = "Mongoose Bite also bleeds.", ["Entrapment"] = "Traps root.", ["Clever Traps"] = "Stronger traps.",
}

local PET_ATTACK = M("Pet Attack", "#showtooltip\n/cleartarget [dead][help]\n/petattack", 10, "S", "F sends your pet in. Press it first on every pull, then shoot.", "Ability_GhoulFrenzy")
local MAIN = {
  A("Serpent Sting", 4, "S", "On every mob that will live 15 seconds.", "Ability_Hunter_Quickshot"),
  S("Hunter's Mark", 6, "A", "Mark the mob first (not one that is about to die).", "Ability_Hunter_SniperShot"),
  A("Multi-Shot", 18, "S", "Two or more mobs. Shares a cooldown with Aimed Shot (key 4).", "Ability_UpgradeMoonGlaive"),
  A("Aimed Shot", 20, "S", "When you can stand still for 2 seconds. Shares a cooldown with Multi-Shot (key 3).", "INV_Spear_07"),
  A({ "Arcane Shot", "Auto Shot" }, 1, "S", "Q: Arcane Shot on cooldown, your main ranged button. Raptor Strike sits next to it on E.", "Ability_ImpalingBolt"),
  A("Raptor Strike", 1, "S", "E: when a mob reaches you, hit it here while the pet takes it back.", "Ability_MeleeDamage"),
  A("Mongoose Bite", 16, "A", "After you dodge: lights up, press it.", "Ability_Hunter_SwiftStrike"),
  PET_ATTACK,
  S({ "Feign Death", "Disengage" }, 20, "S", "Z: drop out of the fight (Feign Death at 30; Disengage until then).", "Ability_Rogue_FeignDeath"),
  S("Aspect of the Cheetah", 20, "S", "X is your 'move fast' key: Cheetah to travel, Hawk (Alt-1) to fight. A hit dazes you.", "Ability_Mount_JungleTiger"),
  S("Concussive Shot", 8, "S", "C: slow the mob so it never reaches you.", "Spell_Frost_Stun"),
  S("Mend Pet", 12, "S", "V: heal your pet. Use it early, not when the pet is nearly dead.", "Ability_Hunter_MendPet"),
}
local SHIFT = {
  S("Rapid Fire", 26, "A", "Faster shots (and melee) for 15 s. With your other cooldowns.", "Ability_Hunter_RunningShot"),
  nil,
  R("combat", "A", "Shift-3."),
  S("Volley", 40, "A", "Four or more mobs: rain arrows on them.", "Ability_Marksmanship"),
  S("Wing Clip", 12, "A", "Slow a mob in melee, then step back and shoot.", "Ability_Rogue_Trip"),
  S("Freezing Trap", 20, "A", "Freeze an add at your feet (30 s; usable in combat in Forever).", "Spell_Frost_ChainsOfIce"),
  S("Immolation Trap", 16, "A", "Fire trap at your feet: strong damage for little mana.", "Spell_Fire_FlameShock"),
  S("Frost Trap", 28, "B", "Slow everything nearby.", "Spell_Frost_FreezingBreath"),
  S("Disengage", 20, "A", "Shift-Z: drop threat so the pet keeps the mob.", "Ability_Rogue_Feint"),
  S("Explosive Trap", 34, "B", "Fire on a group.", "Spell_Fire_SelfDestruct"),
  S("Scare Beast", 14, "B", "A beast runs in fear.", "Ability_Druid_Cower"),
  S("Aspect of the Monkey", 4, "B", "Shift-V: dodge more when a mob is on you.", "Ability_Hunter_AspectOfTheMonkey"),
}
local ALT = {
  S("Aspect of the Hawk", 10, "S", "Alt-1: your fighting aspect. Switch back from Cheetah before a pull.", "Spell_Nature_RavenForm"),
  R("utility", "B", "Alt-2."),
  S("Aspect of the Pack", 40, "B", "Alt-3: Cheetah for the whole group.", "Ability_Mount_WhiteTiger"),
  S("Aspect of the Wild", 46, "B", "Alt-4: nature resistance for the group.", "Spell_Nature_ProtectionformNature"),
  S("Call Pet", 10, "A", "Alt-Q: call your pet.", "Ability_Hunter_BeastCall"),
  S("Revive Pet", 10, "A", "Alt-E: bring your pet back.", "Ability_Hunter_BeastSoothe"),
  S("Feed Pet", 10, "A", "Alt-R: keep your pet happy (out of combat; Feed Pet comes from the taming quest).", "Ability_Hunter_BeastTraining"),
  S("Dismiss Pet", 10, "B", "Alt-F: send your pet away (costs happiness).", "Spell_Nature_SpiritWolf"),
  S({ "Track Humanoids", "Track Beasts" }, 1, "B", "Alt-Z: tracking on the minimap.", "Ability_Tracking"),
  S("Flare", 32, "B", "Alt-X: reveal stealthed enemies in an area.", "Spell_Fire_Flare"),
  BP.HEARTH, BP.MOUNT,
}
local ITEMS = BP.ItemBar({ [2] = BP.MANA_POT, [10] = N("Pet food", "B", "Ctrl-X: drag your pet's food here (or use Feed Pet).", "INV_Misc_Food_14"), [11] = BP.WATER })

local function plan(p, main, shift, alt)
  p.bars = { main = BP.Bar(MAIN, main), shift = BP.Bar(SHIFT, shift), ctrl = ITEMS, alt = BP.Bar(ALT, alt) }
  p.talentWhy = WHY
  return p
end

BP.PLANS.HUNTER = { specs = {
  plan({
    id = "bm", tree = "Beast Mastery", name = "Beast Mastery Hunter", who = "leveling 1-60  ·  your pet tanks  ·  the smoothest leveling spec",
    talents = BP.Order(MAX, {
      { "Beast Mastery", "Deadly Aspects", 5 }, { "Beast Mastery", "Focused Fire", 2 }, { "Beast Mastery", "Improved Revive Pet", 2 },
      { "Beast Mastery", "Endurance Training", 1 }, { "Beast Mastery", "Bestial Swiftness", 1 }, { "Beast Mastery", "Pathfinding", 2 },
      { "Beast Mastery", "Unleashed Fury", 5 }, { "Beast Mastery", "Ferocity", 2 }, { "Beast Mastery", "Bestial Discipline", 2 },
      { "Beast Mastery", "Ferocity", 3 }, { "Beast Mastery", "Frenzy", 4 }, { "Beast Mastery", "Intimidation", 1 }, { "Beast Mastery", "Bestial Wrath", 1 },
      { "Marksmanship", "Lethal Attacks", 5 }, { "Marksmanship", "Careful Aim", 5 }, { "Marksmanship", "Improved Stings", 3 },
      { "Marksmanship", "Rapid Killing", 2 }, { "Marksmanship", "Trueshot Aura", 1 }, { "Marksmanship", "Mortal Shots", 4 },
    }),
    notes = {
      "Pull: Hunter's Mark (2), pet in (F), Serpent Sting (1), Arcane Shot (Q) on cooldown; Multi-Shot (3) on two or more.",
      "Order from Mobalytics (31/20/0). Summon Hawk is skipped: it shares Arcane Shot's cooldown and Arcane Shot is stronger since 3 Nov.",
      "Keep arrows in your quiver: ammo still exists in Forever.",
    },
  }, nil, { [2] = S("Bestial Wrath", "T", "A", "Talent at 40: pet +50% damage for 18 s.", "Ability_Druid_FerociousBite"),
    [11] = S({ "Intimidation", "Scare Beast" }, "T", "A", "Talent at 30: your pet stuns its target.", "Ability_Devour") }),
  plan({
    id = "mm", tree = "Marksmanship", name = "Marksmanship Hunter", who = "ranged damage  ·  Sniper Shot at 40",
    talents = BP.Order(MAX, {
      { "Marksmanship", "Lethal Attacks", 5 }, { "Marksmanship", "Efficiency", 5 }, { "Marksmanship", "Rapid Killing", 2 },
      { "Marksmanship", "Careful Aim", 3 }, { "Marksmanship", "Trueshot Aura", 1 }, { "Marksmanship", "Improved Arcane Shot", 4 },
      { "Marksmanship", "Scatter Shot", 1 }, { "Marksmanship", "Barrage", 3 }, { "Marksmanship", "Careful Aim", 2 },
      { "Marksmanship", "Ranged Weapon Specialization", 4 }, { "Marksmanship", "Sniper Shot", 1 },
      { "Beast Mastery", "Deadly Aspects", 5 }, { "Beast Mastery", "Focused Fire", 2 }, { "Beast Mastery", "Endurance Training", 3 },
      { "Beast Mastery", "Pathfinding", 2 }, { "Beast Mastery", "Bestial Swiftness", 1 },
      { "Marksmanship", "Mortal Shots", 5 }, { "Marksmanship", "Ranged Weapon Specialization", 1 }, { "Marksmanship", "Improved Arcane Shot", 1 },
    }),
    notes = {
      "Same pull as Beast Mastery, plus Sniper Shot (R) on cooldown from 40 and Trueshot Aura (Alt-4) kept up.",
      "No guide publishes a full Marksmanship order for the live tree; this one takes Lethal Attacks, Efficiency and Careful Aim first. Lone Wolf is skipped (your pet levels with you).",
      "Icy Veins warns Sniper Shot may lose damage in PvE: if it feels slow, keep Mongoose Bite on R instead (it moved to Shift-2).",
    },
  }, { [7] = A({ "Sniper Shot", "Mongoose Bite" }, 16, "S", "R: Sniper Shot (talent at 40) on cooldown; Mongoose Bite until then.", "Ability_Hunter_SniperShot"),
       [11] = S({ "Scatter Shot", "Concussive Shot" }, 8, "S", "C: Scatter Shot (talent at 30) disorients; Concussive Shot until then.", "Ability_GolemStormBolt") },
     { [2] = A("Mongoose Bite", 16, "A", "After you dodge.", "Ability_Hunter_SwiftStrike"),
       [11] = S("Concussive Shot", 8, "A", "Slow the mob.", "Spell_Frost_Stun") },
     { [4] = S({ "Trueshot Aura", "Aspect of the Wild" }, "T", "B", "Alt-4: Trueshot Aura (talent at 25), keep it on.", "Ability_TrueShot") }),
  plan({
    id = "sv", tree = "Survival", name = "Survival Hunter", who = "melee weaving  ·  traps  ·  Strider Kick at 30",
    talents = BP.Order(MAX, {
      { "Survival", "Deflection", 5 }, { "Survival", "Savage Strikes", 2 }, { "Survival", "Survivalist", 3 }, { "Survival", "Deterrence", 1 },
      { "Survival", "Surefooted", 3 }, { "Survival", "Survivalist", 1 }, { "Survival", "Counterattack", 1 }, { "Survival", "Predator's Edge", 4 },
      { "Survival", "Strider Kick", 1 }, { "Survival", "Resourcefulness", 2 }, { "Survival", "Expose Prey", 2 }, { "Survival", "Lightning Reflexes", 5 },
      { "Survival", "Lacerating Strikes", 1 },
      { "Beast Mastery", "Deadly Aspects", 5 }, { "Beast Mastery", "Focused Fire", 2 }, { "Beast Mastery", "Endurance Training", 3 },
      { "Beast Mastery", "Bestial Swiftness", 1 }, { "Beast Mastery", "Pathfinding", 2 },
      { "Survival", "Predator's Edge", 1 }, { "Survival", "Survivalist", 1 }, { "Survival", "Entrapment", 3 }, { "Survival", "Clever Traps", 2 },
    }),
    notes = {
      "Shoot to open, then fight in melee: Raptor Strike (E), Immolation Trap (Shift-R), Mongoose Bite (R), Strider Kick (4, talent at 30); kite back out.",
      "No guide publishes a Survival order for the live tree; this one goes Deterrence (20), Counterattack (25), Strider Kick (30), Lacerating Strikes (40).",
    },
  }, { [4] = S({ "Strider Kick", "Aimed Shot" }, 20, "S", "4: Strider Kick (talent at 30): hit and run faster; Aimed Shot until then.", "Ability_Hunter_Pathfinding") },
     { [2] = S("Lacerate", 30, "A", "A bleed (new in Forever at 30).", "Ability_Hunter_Pet_Raptor"),
       [4] = A("Aimed Shot", 20, "A", "When you can stand still for 2 seconds.", "INV_Spear_07"),
       [12] = S({ "Counterattack", "Aspect of the Monkey" }, "T", "A", "Talent at 25: strike back after a parry.", "Ability_Warrior_Challange") }),
} }
