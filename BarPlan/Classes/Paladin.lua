-- BarPlan: Paladin plans (Retribution, Protection, Holy). Sources: foreverchanges.pro (live client data), Method (14 Nov
-- 2026) Ret order, Icy Veins Holy/Prot leveling, Warcraft Tavern. Paladins don't swap bars. Forever: Judgement no longer
-- uses up your Seal and is off the global cooldown, so Q (Judgement) and E (Holy Strike, new at 6) are pressed on cooldown.
local BP = BarPlan
local S, A, I, N, R = BP.S, BP.A, BP.I, BP.N, BP.R

local MAX = BP.TreeMax(
  "Spiritual Focus 5, Divine Strength 5, Healing Light 3, Reverence 2, Improved Seals 5, Purifying Power 2, Divine Favor 1, Illumination 5, Holy Conduit 2, Divine Precision 2, Infusion of Light 2, Oath of Light 1, Consecrated Ground 2, Holy Shock 1, Boundless Light 2, Holy Power 5, Light's Vigil 1",
  "Divine Intellect 5, Redoubt 5, Precision 3, Guardian's Favor 2, Sacred Duty 2, Templar's Bulwark 1, Improved Hammer of Justice 3, Shield Specialization 2, Toughness 5, Swift Judgement 1, Improved Righteous Fury 3, Anticipation 5, Stoicism 2, Holy Shield 1, Reckoning 5, Iron Creed 3, Shieldsworn 1",
  "Deflection 5, Benediction 5, Improved Judgement 2, Conviction 3, Sanctified Judgement 3, Vindication 3, Unyielding Faith 2, Seal of Command 1, Pursuit of Justice 2, Eye for an Eye 2, Sacred Arbiter 1, Two-Handed Weapon Specialization 3, Turn Evil 2, Repentance 1, Vengeance 3, Champion of the Light 5, Unsealed Wrath 1")

local WHY = {
  ["Benediction"] = "Cheaper Seals and Judgement: mana lasts longer.", ["Sanctified Judgement"] = "Mana back from Judgement.",
  ["Improved Judgement"] = "Judgement comes back sooner.", ["Pursuit of Justice"] = "8% run and mount speed: the best early talent.",
  ["Seal of Command"] = "The two-hander Seal.", ["Conviction"] = "More crit.", ["Sacred Arbiter"] = "Holy Strike hits harder and refreshes Judgements.",
  ["Two-Handed Weapon Specialization"] = "More damage with a two-hander.", ["Vengeance"] = "Hit harder after a crit.",
  ["Unyielding Faith"] = "Resist Fear.", ["Vindication"] = "Weakens what you hit.", ["Champion of the Light"] = "Retribution's big passive.",
  ["Unsealed Wrath"] = "Stores Seals for a bigger hit.", ["Eye for an Eye"] = "Crits against you hurt back.", ["Repentance"] = "A 6 second incapacitate.",
  ["Deflection"] = "More parries.", ["Divine Strength"] = "More Strength.", ["Improved Seals"] = "Stronger Seals.", ["Holy Conduit"] = "Cheaper Holy spells.",
  ["Divine Intellect"] = "More mana.", ["Precision"] = "Fewer misses.", ["Guardian's Favor"] = "Shorter Hammer of Justice and Blessing of Protection cooldowns.",
  ["Templar's Bulwark"] = "Absorb your health in damage for 8 seconds.", ["Shield Specialization"] = "Bigger blocks.", ["Toughness"] = "More armor.",
  ["Swift Judgement"] = "A second Judgement on its own cooldown.", ["Improved Righteous Fury"] = "More threat, less damage taken.",
  ["Anticipation"] = "More defense.", ["Holy Shield"] = "More blocks that hurt.", ["Reckoning"] = "Extra attacks after a crit on you.",
  ["Iron Creed"] = "Protection's big passive.", ["Stoicism"] = "Resist stuns.", ["Shieldsworn"] = "Holy Strike comes back 4 s sooner and triggers Holy Shield.",
  ["Improved Hammer of Justice"] = "Hammer of Justice comes back sooner.", ["Divine Favor"] = "A sure crit heal.", ["Illumination"] = "Mana back from crit heals.",
  ["Divine Precision"] = "More spell crit.", ["Oath of Light"] = "An hour-long buff on one ally.", ["Infusion of Light"] = "Crits make Holy Light faster.",
  ["Consecrated Ground"] = "Stronger Consecration.", ["Holy Shock"] = "Instant damage or heal (10 s).", ["Boundless Light"] = "Bigger heals.",
  ["Holy Power"] = "More Holy crit.", ["Light's Vigil"] = "Holy Shock heals the party.", ["Healing Light"] = "Bigger heals.", ["Reverence"] = "Mana back.",
}

local SHARED_SHIFT = {
  S("Blessing of Protection", 10, "A", "Physical immunity on a friend (or you).", "Spell_Holy_SealOfProtection"),
  nil,
  R("combat", "A", "Shift-3."),
  nil,
  S({ "Cleanse", "Purify" }, 8, "A", "Remove poison and disease (Cleanse at 42 also removes magic).", "Spell_Holy_Purify"),
  S("Turn Undead", 24, "B", "Undead run away.", "Spell_Holy_TurnUndead"),
  S("Seal of Justice", 22, "B", "Seal that stops a runner fleeing.", "Spell_Holy_SealOfWrath"),
  S("Holy Wrath", 50, "B", "Hit every Undead and Demon nearby.", "Spell_Holy_Excorcism"),
  S("Divine Intervention", 30, "B", "Save a friend from a wipe (uses a Symbol of Divinity).", "Spell_Nature_TimeStop"),
  S("Blessing of Sacrifice", 46, "B", "Take a friend's damage for them.", "Spell_Holy_SealOfSacrifice"),
  S("Seal of Light", 30, "B", "Seal that heals you as you hit.", "Spell_Holy_HealingAura"),
  S("Seal of Wisdom", 38, "B", "Seal that gives mana back as you hit.", "Spell_Holy_RighteousnessAura"),
}
local ALT = {
  S("Blessing of Might", 4, "B", "Alt-1: one hour of attack power.", "Spell_Holy_FistOfJustice"),
  S("Blessing of Kings", 20, "B", "Alt-2: one hour of 10% stats (now trained at 20).", "Spell_Magic_MageArmor"),
  S("Blessing of Wisdom", 14, "B", "Alt-3: one hour of mana regen.", "Spell_Holy_SealOfWisdom"),
  R("utility", "B", "Alt-4."),
  S("Retribution Aura", 16, "B", "Alt-Q: leveling aura (mobs that hit you take damage).", "Spell_Holy_AuraOfLight"),
  S("Devotion Aura", 1, "B", "Alt-E: armor aura.", "Spell_Holy_DevotionAura"),
  S("Concentration Aura", 22, "B", "Alt-R: casting aura.", "Spell_Holy_MindSooth"),
  S("Redemption", 12, "B", "Alt-F: bring a friend back to life.", "Spell_Holy_Resurrection"),
  S("Sense Undead", 1, "B", "Alt-Z: Undead on the minimap.", "Spell_Holy_SenseUndead"),
  S("Righteous Fury", 10, "B", "Alt-X: tanking threat (leave it off while soloing as Retribution).", "Spell_Holy_SealOfFury"),
  BP.HEARTH,
  S({ "Summon Charger", "Summon Warhorse" }, 40, "A", "Your class mount. Shift-Space presses it too.", "Spell_Nuetral_Mount"),
}
local ITEMS = BP.ItemBar({ [2] = BP.MANA_POT, [11] = BP.WATER })

local function with(over) return BP.Bar(SHARED_SHIFT, over) end

BP.PLANS.PALADIN = { specs = {
  {
    id = "ret", tree = "Retribution", name = "Retribution Paladin", who = "leveling 1-60  ·  two-handed weapon  ·  the leveling spec",
    bars = {
      main = {
        S({ "Seal of Command", "Seal of Righteousness" }, 1, "S", "Your Seal: Righteousness, then Command (talent) with a slow two-hander. Judgement no longer removes it.", "Ability_Warrior_InnerRage"),
        S("Seal of the Crusader", 6, "A", "Seal of the Crusader, Judge it for its debuff, then back to key 1.", "Spell_Holy_HolySmite"),
        S("Consecration", 20, "A", "When you have mana to spare (about twice the cost of Judgement and Holy Strike).", "Spell_Holy_InnerFire"),
        S("Exorcism", 20, "A", "Big hit on Undead and Demons.", "Spell_Holy_Excorcism_02"),
        A("Judgement", 4, "S", "Q: press it whenever it is ready; it is off the global cooldown and keeps your Seal.", "Spell_Holy_RighteousFury"),
        A("Holy Strike", 6, "S", "E: Holy Strike on cooldown (10 s).", "Spell_Holy_HolyBolt"),
        S({ "Flash of Light", "Holy Light" }, 1, "S", "R: quick heal on yourself between hits.", "Spell_Holy_FlashHeal"),
        A("Hammer of Wrath", 44, "S", "F: finish a mob under 20% health.", "Ability_ThunderClap"),
        S({ "Divine Shield", "Divine Protection" }, 6, "S", "Z: your bubble when a fight goes wrong.", "Spell_Holy_DivineIntervention"),
        S("Blessing of Freedom", 18, "A", "X: break roots and slows.", "Spell_Holy_SealOfValor"),
        A("Hammer of Justice", 8, "S", "C: your stun (also stops a cast). Stun first, then Judge with Seal of Command for double damage.", "Spell_Holy_SealOfMight"),
        S("Lay on Hands", 10, "A", "V: full heal, every 20 minutes in Forever.", "Spell_Holy_LayOnHands"),
      },
      shift = with({ [4] = S("Repentance", "T", "A", "Talent: 6 second incapacitate on a humanoid.", "Spell_Holy_PrayerOfHealing") }),
      ctrl = ITEMS, alt = ALT,
    },
    talents = BP.Order(MAX, {
      { "Retribution", "Benediction", 5 }, { "Retribution", "Sanctified Judgement", 3 }, { "Retribution", "Improved Judgement", 2 },
      { "Retribution", "Pursuit of Justice", 2 }, { "Retribution", "Seal of Command", 1 }, { "Retribution", "Conviction", 3 },
      { "Retribution", "Sacred Arbiter", 1 }, { "Retribution", "Two-Handed Weapon Specialization", 3 }, { "Retribution", "Vengeance", 3 },
      { "Retribution", "Unyielding Faith", 1 }, { "Retribution", "Vindication", 1 }, { "Retribution", "Champion of the Light", 5 },
      { "Retribution", "Unsealed Wrath", 1 },
      { "Holy", "Divine Strength", 5 }, { "Holy", "Improved Seals", 5 }, { "Holy", "Holy Conduit", 2 },
      { "Retribution", "Repentance", 1 }, { "Retribution", "Vindication", 2 }, { "Retribution", "Eye for an Eye", 2 }, { "Retribution", "Deflection", 3 },
    }),
    talentWhy = WHY,
    notes = {
      "Pull: Seal on, Judgement, Holy Strike, then keep both on cooldown. Consecration only with mana to spare. Exorcism on Undead and Demons.",
      "Order from Method (14 Nov 2026): Benediction, Sanctified Judgement, Improved Judgement, Pursuit of Justice, Seal of Command...",
      "Forever moved Consecration and Blessing of Kings to the trainer at 20; Blessings of Light, Salvation and Sanctuary are gone.",
    },
  },
  {
    id = "prot", tree = "Protection", name = "Protection Paladin", who = "big pulls and tanking  ·  one-hander and shield",
    bars = {
      main = {
        S({ "Seal of Fury", "Seal of Righteousness" }, 1, "S", "Seal of Fury (10) all the time: its Judgement taunts.", "Spell_Holy_SealOfFury"),
        S("Seal of Righteousness", 1, "A", "Swap to it when you don't need a taunt.", "Ability_Warrior_InnerRage"),
        S("Swift Judgement", "T", "S", "Talent at 25: a second Judgement on its own cooldown, for quick taunts.", "Spell_Holy_RighteousFury"),
        S("Holy Shield", "T", "S", "Talent at 30: more blocks, each one hurts the attacker.", "Spell_Holy_BlessingOfProtection"),
        A("Judgement", 4, "S", "Q: on cooldown. With Seal of Fury it taunts.", "Spell_Holy_RighteousFury"),
        A("Holy Strike", 6, "S", "E: on cooldown.", "Spell_Holy_HolyBolt"),
        S("Consecration", 20, "S", "R: in the middle of the pack, every time.", "Spell_Holy_InnerFire"),
        A("Hammer of Wrath", 44, "A", "F: finish a mob under 20%.", "Ability_ThunderClap"),
        S({ "Templar's Bulwark", "Divine Protection" }, 6, "S", "Z: Templar's Bulwark (talent) absorbs your health in damage.", "Spell_Holy_DivineProtection"),
        S("Blessing of Freedom", 18, "A", "X: break roots and slows.", "Spell_Holy_SealOfValor"),
        A("Hammer of Justice", 8, "S", "C: your stun and interrupt.", "Spell_Holy_SealOfMight"),
        S({ "Flash of Light", "Holy Light" }, 1, "A", "V: heal yourself.", "Spell_Holy_FlashHeal"),
      },
      shift = with({ [2] = S("Lay on Hands", 10, "A", "Full heal (20 min).", "Spell_Holy_LayOnHands"),
        [4] = S({ "Divine Shield", "Divine Protection" }, 6, "A", "Bubble (you deal less damage inside it).", "Spell_Holy_DivineIntervention") }),
      ctrl = ITEMS, alt = ALT,
    },
    talents = BP.Order(MAX, {
      { "Retribution", "Benediction", 5 }, { "Retribution", "Improved Judgement", 2 }, { "Retribution", "Conviction", 3 },
      { "Retribution", "Pursuit of Justice", 2 },
      { "Protection", "Divine Intellect", 5 }, { "Protection", "Precision", 3 }, { "Protection", "Guardian's Favor", 2 },
      { "Protection", "Templar's Bulwark", 1 }, { "Protection", "Shield Specialization", 2 }, { "Protection", "Toughness", 2 },
      { "Protection", "Swift Judgement", 1 }, { "Protection", "Improved Righteous Fury", 3 }, { "Protection", "Anticipation", 1 },
      { "Protection", "Holy Shield", 1 }, { "Protection", "Reckoning", 4 }, { "Protection", "Iron Creed", 3 }, { "Protection", "Stoicism", 2 },
      { "Protection", "Shieldsworn", 1 }, { "Protection", "Reckoning", 1 }, { "Protection", "Toughness", 3 },
      { "Protection", "Improved Hammer of Justice", 3 }, { "Protection", "Anticipation", 1 },
    }),
    talentWhy = WHY,
    notes = {
      "Keep Righteous Fury (Alt-X) and Seal of Fury on. Judgement, Consecration, Holy Strike, repeat; Swift Judgement for quick taunts.",
      "Early points go into Retribution (Pursuit of Justice) like the guides say; Protection from 22. No guide gives a level-by-level order.",
    },
  },
  {
    id = "holy", tree = "Holy", name = "Holy Paladin", who = "healer  ·  'Shockadin' leveling with Holy Shock  ·  dual spec at 40",
    bars = {
      main = {
        S("Holy Shock", "T", "S", "Talent at 30 (41 in this order): instant damage or heal, every 10 seconds.", "Spell_Holy_SearingLight"),
        S("Seal of Righteousness", 1, "S", "Your Seal while leveling.", "Ability_Warrior_InnerRage"),
        S("Consecration", 20, "A", "With spare mana, in the middle of the pack.", "Spell_Holy_InnerFire"),
        S("Light's Vigil", "T", "A", "Talent at 40: your next Holy Shock on the target also heals their party.", "Spell_Holy_HolyGuidance"),
        A("Judgement", 4, "S", "Q: on cooldown.", "Spell_Holy_RighteousFury"),
        A("Holy Strike", 6, "S", "E: on cooldown in melee.", "Spell_Holy_HolyBolt"),
        S({ "Flash of Light", "Holy Light" }, 1, "S", "R: your efficient heal.", "Spell_Holy_FlashHeal"),
        S("Holy Light", 1, "S", "F: your big heal.", "Spell_Holy_HolyBolt"),
        S({ "Divine Shield", "Divine Protection" }, 6, "S", "Z: your bubble.", "Spell_Holy_DivineIntervention"),
        S("Blessing of Freedom", 18, "A", "X: break roots and slows.", "Spell_Holy_SealOfValor"),
        A("Hammer of Justice", 8, "S", "C: your stun and interrupt.", "Spell_Holy_SealOfMight"),
        S("Lay on Hands", 10, "A", "V: full heal (20 min).", "Spell_Holy_LayOnHands"),
      },
      shift = with({ [2] = S("Divine Favor", "T", "A", "Talent at 20: your next heal is a sure crit.", "Spell_Holy_Heal"),
        [4] = S("Exorcism", 20, "A", "Big hit on Undead and Demons.", "Spell_Holy_Excorcism_02"),
        [9] = A("Hammer of Wrath", 44, "A", "Finish a mob under 20%.", "Ability_ThunderClap"),
        [11] = S("Oath of Light", "T", "B", "Talent at 25: an hour-long buff on one ally.", "Spell_Holy_PowerInfusion") }),
      ctrl = ITEMS, alt = ALT,
    },
    talents = BP.Order(MAX, {
      { "Retribution", "Benediction", 5 }, { "Retribution", "Improved Judgement", 2 }, { "Retribution", "Conviction", 1 },
      { "Retribution", "Sanctified Judgement", 2 }, { "Retribution", "Pursuit of Justice", 2 },
      { "Holy", "Divine Strength", 5 }, { "Holy", "Improved Seals", 5 }, { "Holy", "Holy Conduit", 2 }, { "Holy", "Divine Favor", 1 },
      { "Holy", "Illumination", 2 }, { "Holy", "Oath of Light", 1 }, { "Holy", "Infusion of Light", 2 }, { "Holy", "Divine Precision", 2 },
      { "Holy", "Holy Shock", 1 }, { "Holy", "Consecrated Ground", 2 }, { "Holy", "Boundless Light", 2 }, { "Holy", "Holy Power", 5 },
      { "Holy", "Light's Vigil", 1 },
      { "Retribution", "Sanctified Judgement", 1 }, { "Retribution", "Conviction", 2 }, { "Retribution", "Sacred Arbiter", 1 },
      { "Holy", "Healing Light", 3 }, { "Holy", "Reverence", 1 },
    }),
    talentWhy = WHY,
    notes = {
      "Leveling: pull with Holy Shock, Judgement, Consecration, Holy Strike (Warcraft Tavern). Healing: Flash of Light, Holy Light, Holy Shock.",
      "Icy Veins' Holy leveling takes the early Retribution talents first (Pursuit of Justice), then Holy; Holy Shock around 41, Light's Vigil 52.",
    },
  },
} }
