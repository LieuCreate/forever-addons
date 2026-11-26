-- BarPlan: Priest plans (Shadow, Discipline, Holy). Sources: foreverchanges.pro (live client data), Mobalytics and Icy
-- Veins Shadow/Discipline leveling, Warcraft Tavern, Method. Forever: Fear Ward and Devouring Plague are trained by every
-- race at 20, Shadow Word: Death at 32, Lightwell at 40. Shadowform blocks heals only (Smite and Holy Fire still work).
-- Each race has two Priest spells (10 and 20): they sit on Shift-4 and Shift-V whatever your race.
local BP = BarPlan
local S, A, I, N, R = BP.S, BP.A, BP.I, BP.N, BP.R

local MAX = BP.TreeMax(
  "Power in Light 5, Wand Specialization 2, Twin Disciplines 5, Silent Resolve 3, Holy Precision 3, Mental Strength 5, Martyrdom 2, Mental Agility 3, Inner Focus 1, Improved Power Word: Shield 3, Meditation 3, Improved Inner Fire 3, Improved Mana Burn 2, Soul Warding 1, Penance 1, Renewed Hope 5, Divine Aegis 3, Power Infusion 1",
  "Twilight Focus 3, Improved Renew 3, Holy Specialization 5, Spell Warding 5, Divine Fury 5, Holy Nova 1, Blessed Recovery 3, Inspiration 3, Holy Reach 2, Improved Healing 3, Searing Light 2, Holy Binding 1, Litany of Light 2, Spirit of Redemption 1, Spiritual Guidance 5, Spiritual Healing 3, Prayer of Mending 1",
  "Shadow Focus 5, Blackout 5, Spirit Tap 5, Improved Mind Blast 5, Improved Shadow Word: Pain 2, Shadow Reach 2, Improved Psychic Scream 2, Mind Flay 1, Improved Mind Flay 2, Dark Inspiration 5, Vampiric Embrace 1, Shadow Weaving 3, Silence 1, Devouring Contagion 2, Early Demise 2, Darkness 5, Shadowform 1")
local WHY = {
  ["Wand Specialization"] = "Stronger wand: most of your early damage.", ["Spirit Tap"] = "Big regen after each kill.", ["Improved Shadow Word: Pain"] = "Longer Shadow Word: Pain.",
  ["Shadow Reach"] = "Longer Shadow range.", ["Shadow Focus"] = "Fewer resists.", ["Mind Flay"] = "Your Shadow filler, and a slow.", ["Improved Mind Blast"] = "Mind Blast comes back sooner.",
  ["Vampiric Embrace"] = "Heal yourself from your Shadow damage.", ["Shadow Weaving"] = "Shadow hits harder.", ["Silence"] = "Your interrupt.", ["Devouring Contagion"] = "Devouring Plague perk.",
  ["Dark Inspiration"] = "Shadow perk.", ["Darkness"] = "Shadow spells hit harder.", ["Shadowform"] = "Shadow's form at 40.", ["Early Demise"] = "Shadow perk.", ["Improved Mind Flay"] = "Stronger Mind Flay.",
  ["Twin Disciplines"] = "Stronger shields and damage.", ["Mental Strength"] = "More Intellect.", ["Silent Resolve"] = "Less threat.", ["Improved Power Word: Shield"] = "Stronger shield.",
  ["Inner Focus"] = "A free, crit-ready spell.", ["Meditation"] = "Mana regen while casting.", ["Soul Warding"] = "Shield perk.", ["Improved Inner Fire"] = "Stronger Inner Fire.",
  ["Penance"] = "Channel: damage an enemy or heal a friend.", ["Renewed Hope"] = "Shield perk.", ["Divine Aegis"] = "Crit heals leave a shield.", ["Mental Agility"] = "Cheaper instants.",
  ["Power Infusion"] = "A haste cooldown.", ["Martyrdom"] = "Keep casting when hit.", ["Holy Specialization"] = "More Holy crit.", ["Divine Fury"] = "Faster Smite and heals.",
  ["Holy Nova"] = "Instant AoE damage and heal.", ["Improved Renew"] = "Stronger Renew.", ["Inspiration"] = "Crit heals add armor.", ["Searing Light"] = "Stronger Smite and Holy Fire.",
  ["Improved Healing"] = "Cheaper heals.", ["Spirit of Redemption"] = "Keep healing after death.", ["Spiritual Guidance"] = "Spirit into spell power.", ["Spiritual Healing"] = "Stronger heals.",
  ["Litany of Light"] = "Holy perk.", ["Prayer of Mending"] = "A bouncing heal.",
}

local RACE10 = { "Desperate Prayer", "Starshards", "Hex of Weakness", "Touch of Weakness", "Divine Grace", "Confounding Flash" }
local RACE20 = { "Elune's Grace", "Shadowguard", "Dark Sacrifice", "Feedback", "Chastise", "Contingency Plan" }
local MAIN = {
  A("Shadow Word: Pain", 4, "S", "On every mob.", "Spell_Shadow_ShadowWordPain"),
  S("Power Word: Shield", 6, "S", "Shield yourself before the mob reaches you.", "Spell_Holy_PowerWordShield"),
  S("Renew", 8, "S", "Heal over time.", "Spell_Holy_Renew"),
  A({ "Devouring Plague", "Holy Fire" }, 20, "A", "Devouring Plague (trained at 20 by every race).", "Spell_Shadow_BlackPlague"),
  A({ "Mind Flay", "Smite" }, 1, "S", "Q: Smite early, Mind Flay (talent at 20) once you have it.", "Spell_Shadow_SiphonMana"),
  A("Mind Blast", 10, "S", "E: Mind Blast on cooldown.", "Spell_Shadow_UnholyFrenzy"),
  S({ "Flash Heal", "Lesser Heal" }, 1, "S", "R: quick heal.", "Spell_Holy_FlashHeal"),
  S("Silence", "T", "S", "F: Silence (Shadow talent at 30) is your interrupt.", "Spell_Shadow_ImpPhaseShift"),
  A("Shadow Word: Death", 32, "S", "Z: finish a mob (it hurts you if the mob lives).", "Spell_Shadow_DemonicFortitude"),
  S("Fade", 8, "S", "X: drop threat and walk away.", "Spell_Magic_LesserInvisibilty"),
  S("Psychic Scream", 14, "S", "C: everything near you runs in fear.", "Spell_Shadow_PsychicScream"),
  A("Shoot", 1, "S", "V: your wand. Most of your early damage; it saves mana.", "Ability_ShootWand"),
}
local SHIFT = {
  nil, nil,
  R("combat", "A", "Shift-3."),
  S(RACE10, 10, "A", "Your race's Priest spell from level 10.", "Spell_Holy_Restoration"),
  S("Dispel Magic", 18, "A", "Remove magic.", "Spell_Holy_DispelMagic"),
  S({ "Abolish Disease", "Cure Disease" }, 14, "A", "Remove disease (works in Shadowform).", "Spell_Nature_NullifyDisease"),
  S({ "Greater Heal", "Heal", "Lesser Heal" }, 16, "A", "A bigger heal.", "Spell_Holy_GreaterHeal"),
  S("Mana Burn", 24, "B", "Burn a caster's mana.", "Spell_Shadow_ManaBurn"),
  S("Fear Ward", 20, "A", "Fear immunity on a friend (works in Shadowform).", "Spell_Holy_Excorcism"),
  S("Shackle Undead", 20, "B", "Hold an Undead in place.", "Spell_Nature_Slow"),
  S("Mind Control", 30, "B", "Take control of a humanoid.", "Spell_Shadow_ShadowWordDominate"),
  S(RACE20, 20, "A", "Your race's Priest spell from level 20.", "Spell_Holy_ElunesGrace"),
}
local ALT = {
  S({ "Prayer of Fortitude", "Power Word: Fortitude" }, 1, "B", "Alt-1: Stamina (one hour in Forever).", "Spell_Holy_WordFortitude"),
  R("utility", "B", "Alt-2."),
  S("Inner Fire", 12, "B", "Alt-3: armor and power. Keep it on.", "Spell_Holy_InnerFire"),
  S({ "Prayer of Spirit", "Divine Spirit" }, 30, "B", "Alt-4: Spirit (trained at 30 now).", "Spell_Holy_DivineSpirit"),
  S({ "Prayer of Shadow Protection", "Shadow Protection" }, 30, "B", "Alt-Q: Shadow resistance.", "Spell_Shadow_AntiShadow"),
  S("Resurrection", 10, "B", "Alt-E: bring a friend back (works in Shadowform).", "Spell_Holy_Resurrection"),
  S("Prayer of Healing", 30, "B", "Alt-R: heal the target's party.", "Spell_Holy_PrayerOfHealing02"),
  S("Lightwell", 40, "B", "Alt-F: Lightwell (trained at 40).", "Spell_Holy_SummonLightwell"),
  S("Levitate", 34, "B", "Alt-Z: Levitate.", "Spell_Holy_LayOnHands"),
  S({ "Shadowform", "Mind Vision" }, 22, "B", "Alt-X: Shadowform (talent at 40).", "Spell_Shadow_Shadowform"),
  BP.HEARTH, BP.MOUNT,
}
local ITEMS = BP.ItemBar({ [2] = BP.MANA_POT, [11] = BP.WATER })

local function plan(p, main, shift, alt)
  p.bars = { main = BP.Bar(MAIN, main), shift = BP.Bar(SHIFT, shift), ctrl = ITEMS, alt = BP.Bar(ALT, alt) }
  p.talentWhy = WHY
  return p
end

BP.PLANS.PRIEST = { specs = {
  plan({
    id = "shadow", tree = "Shadow Magic", name = "Shadow Priest", who = "leveling 1-60  ·  wand early, Mind Flay at 20  ·  Shadowform after 40",
    talents = BP.Order(MAX, {
      { "Discipline", "Wand Specialization", 2 }, { "Shadow Magic", "Spirit Tap", 5 }, { "Shadow Magic", "Improved Shadow Word: Pain", 2 },
      { "Shadow Magic", "Shadow Reach", 2 }, { "Shadow Magic", "Shadow Focus", 1 }, { "Shadow Magic", "Mind Flay", 1 },
      { "Shadow Magic", "Improved Mind Blast", 4 }, { "Shadow Magic", "Vampiric Embrace", 1 }, { "Shadow Magic", "Shadow Weaving", 3 },
      { "Shadow Magic", "Improved Mind Blast", 1 }, { "Shadow Magic", "Silence", 1 }, { "Shadow Magic", "Devouring Contagion", 2 },
      { "Shadow Magic", "Dark Inspiration", 2 }, { "Shadow Magic", "Darkness", 5 }, { "Shadow Magic", "Shadowform", 1 },
      { "Shadow Magic", "Early Demise", 2 }, { "Shadow Magic", "Improved Mind Flay", 2 }, { "Shadow Magic", "Shadow Focus", 4 },
      { "Discipline", "Twin Disciplines", 5 }, { "Discipline", "Mental Strength", 5 },
    }),
    notes = {
      "Shield (2), Shadow Word: Pain (1), Mind Blast (E), Mind Flay (Q) or wand (V) to finish. Spirit Tap refills you after each kill.",
      "Start from Mobalytics/Icy Veins (Wand Specialization, Spirit Tap, Improved Shadow Word: Pain, Shadow Reach); the rest follows the live tree. Shadowform at 42 because of the 2 wand points.",
    },
  }, nil, { [1] = S("Vampiric Embrace", "T", "A", "Talent at 25: heal yourself from your Shadow damage.", "Spell_Shadow_UnsummonBuilding") }),
  plan({
    id = "disc", tree = "Discipline", name = "Discipline Priest", who = "shields and wand  ·  Penance at 30  ·  heals dungeons well",
    talents = BP.Order(MAX, {
      { "Discipline", "Wand Specialization", 2 }, { "Discipline", "Twin Disciplines", 3 }, { "Discipline", "Mental Strength", 3 }, { "Discipline", "Silent Resolve", 2 },
      { "Discipline", "Improved Power Word: Shield", 3 }, { "Discipline", "Inner Focus", 1 }, { "Discipline", "Meditation", 1 }, { "Discipline", "Soul Warding", 1 },
      { "Discipline", "Meditation", 2 }, { "Discipline", "Improved Inner Fire", 2 }, { "Discipline", "Penance", 1 }, { "Discipline", "Renewed Hope", 4 },
      { "Discipline", "Divine Aegis", 3 }, { "Discipline", "Mental Agility", 2 }, { "Discipline", "Power Infusion", 1 },
      { "Shadow Magic", "Spirit Tap", 5 }, { "Shadow Magic", "Improved Shadow Word: Pain", 2 }, { "Shadow Magic", "Shadow Reach", 2 },
      { "Shadow Magic", "Improved Mind Blast", 4 },
      { "Discipline", "Renewed Hope", 1 }, { "Discipline", "Twin Disciplines", 2 }, { "Discipline", "Mental Strength", 2 }, { "Discipline", "Martyrdom", 2 },
    }),
    notes = {
      "Shield, Shadow Word: Pain, Penance (F, talent at 30), Smite or wand. Icy Veins milestones: Penance 30, Renewed Hope 31, Divine Aegis 35, Power Infusion 40.",
      "Icy Veins also suggests leveling with Spirit Tap and respeccing at 35; this plan goes Discipline from the start and takes Spirit Tap after 40.",
    },
  }, { [4] = A({ "Holy Fire", "Smite" }, 20, "A", "4: Holy Fire.", "Spell_Holy_SearingLight"),
       [5] = A("Smite", 1, "S", "Q: Smite.", "Spell_Holy_HolySmite"),
       [8] = A({ "Penance", "Holy Fire" }, "T", "S", "F: Penance (talent at 30): channel on an enemy or a friend.", "Spell_Holy_Penance") },
     { [1] = S("Inner Focus", "T", "A", "Talent at 20: your next spell is free and more likely to crit.", "Spell_Frost_WindWalkOn"),
       [2] = S("Power Infusion", "T", "A", "Talent at 40: a haste cooldown.", "Spell_Holy_PowerInfusion") }),
  plan({
    id = "holy", tree = "Holy", name = "Holy Priest", who = "healer  ·  dungeon leveling  ·  Prayer of Mending at 40",
    talents = BP.Order(MAX, {
      { "Holy", "Holy Specialization", 5 }, { "Holy", "Divine Fury", 5 }, { "Holy", "Holy Nova", 1 }, { "Holy", "Improved Renew", 3 },
      { "Holy", "Inspiration", 1 }, { "Holy", "Searing Light", 2 }, { "Holy", "Improved Healing", 3 }, { "Holy", "Spirit of Redemption", 1 },
      { "Holy", "Spiritual Guidance", 5 }, { "Holy", "Spiritual Healing", 3 }, { "Holy", "Litany of Light", 1 }, { "Holy", "Prayer of Mending", 1 },
      { "Discipline", "Wand Specialization", 2 }, { "Discipline", "Twin Disciplines", 5 }, { "Discipline", "Mental Strength", 3 },
      { "Discipline", "Inner Focus", 1 }, { "Discipline", "Improved Power Word: Shield", 3 }, { "Discipline", "Meditation", 3 },
      { "Holy", "Inspiration", 2 }, { "Holy", "Litany of Light", 1 },
    }),
    notes = {
      "Warcraft Tavern advises against Holy for solo leveling (slow kills); it shines in dungeons. Same pull as Discipline without Penance.",
      "No guide publishes a Holy order for the live tree; this one takes Holy Nova (20), Spirit of Redemption (30) and Prayer of Mending (40).",
    },
  }, { [4] = S({ "Holy Nova", "Holy Fire" }, "T", "A", "4: Holy Nova (talent at 20): instant AoE damage and heal.", "Spell_Holy_HolyNova"),
       [5] = A("Smite", 1, "S", "Q: Smite.", "Spell_Holy_HolySmite"),
       [6] = A({ "Holy Fire", "Mind Blast" }, 10, "S", "E: Holy Fire (20) to open.", "Spell_Holy_SearingLight"),
       [8] = S({ "Prayer of Mending", "Heal", "Lesser Heal" }, 1, "S", "F: Prayer of Mending (talent at 40), a bouncing heal.", "Spell_Holy_PrayerOfMendingtga") },
     { [1] = S("Inner Focus", "T", "B", "Inner Focus (Discipline talent).", "Spell_Frost_WindWalkOn") }),
} }
