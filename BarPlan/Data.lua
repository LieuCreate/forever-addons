-- BarPlan: Data.lua
-- The key system (from Bellular's "WoW Forever Feels SO Much Better With These Keybinds", Nov 2026) and the class plans.

BarPlan = BarPlan or {}
local BP = BarPlan

-- 12 easy keys around WASD, in action-slot order: slot 1 = "1" ... slot 12 = "V".
BP.KEYS = { "1", "2", "3", "4", "Q", "E", "R", "F", "Z", "X", "C", "V" }

-- Four bars on the same 12 keys: no modifier, Shift, Ctrl, Alt.
-- first = the bar's first action slot; cmd = the game's binding command for its buttons; ui = its Edit Mode name.
BP.BARS = {
  { id = "main",  mod = "",       label = "Keys",      sub = "Combat",            first = 1,  cmd = "ACTIONBUTTON",          ui = "Action Bar 1" },
  { id = "shift", mod = "SHIFT-", label = "Shift +",   sub = "Cooldowns & tricks", first = 61, cmd = "MULTIACTIONBAR1BUTTON", ui = "Action Bar 2" },
  { id = "ctrl",  mod = "CTRL-",  label = "Ctrl +",    sub = "Items",             first = 49, cmd = "MULTIACTIONBAR2BUTTON", ui = "Action Bar 3" },
  { id = "alt",   mod = "ALT-",   label = "Alt +",     sub = "Out of combat",     first = 25, cmd = "MULTIACTIONBAR3BUTTON", ui = "Action Bar 4" },
}
BP.STEALTH_FIRST = 73   -- a rogue's main bar while in Stealth (same 12 keys)

-- Extras from the video.
BP.MOUNT_KEY, BP.MOUNT_CMD = "SHIFT-SPACE", "MULTIACTIONBAR3BUTTON12"   -- Shift-Space presses the Alt bar's last button
BP.INTERACT_KEY, BP.INTERACT_CMD = "5", "INTERACTTARGET"               -- walk up to a node or NPC and press 5
-- Free keys on the right-hand side for the game commands our 12 keys push out (sit, sheathe, character sheet...).
BP.SPARE_KEYS = { "J", "K", "H", "Y", "U", "N", "]", "[", "'", ";" }
-- commands you hold or tap mid-fight get a free key next to the left hand instead of one on the far right
BP.NEAR_KEYS = { QUICKWHEEL_OPEN = { "T", "G", "`" }, QUICKWHEEL_REPEAT = { "G", "`" } }
-- a near key the wheel may take even when the game has a command on it: T is "Attack target" by default, which a
-- rogue rarely needs (every ability starts auto-attack). That command moves to a spare key like the others.
BP.TAKE_KEYS = { T = true }

-- Tiers (the video's "tier list" idea): S = the fastest keys, A = planned cooldowns, B = situational.
BP.TIER_TEXT = {
  S = "S tier: a fast key, because you press it all the time or need it instantly.",
  A = "A tier: a cooldown you plan around, so a Shift key is fine.",
  B = "B tier: situational, so it can sit a little further out.",
}

-- Items: the first one you own in each list is used (best first).
BP.ITEMS = {
  healpot = { name = "Healing Potion", icon = "INV_Potion_54", ids = { 13446, 3928, 1710, 929, 858, 118 } },
  bandage = { name = "Bandage", icon = "INV_Misc_Bandage_15", ids = { 14530, 14529, 8545, 8544, 6451, 6450, 3531, 3530, 2581, 1251 } },
  tea     = { name = "Thistle Tea", icon = "INV_Drink_Milk_05", ids = { 7676 } },
  swift   = { name = "Swiftness Potion", icon = "INV_Potion_95", ids = { 2459 } },
  freeact = { name = "Free Action Potion", icon = "INV_Potion_04", ids = { 5634 } },
  hstone  = { name = "Healthstone", icon = "INV_Stone_04", ids = { 9421, 5510, 5509, 5511, 5512 } },
  hearth  = { name = "Hearthstone", icon = "INV_Misc_Rune_01", ids = { 6948 } },
  manapot = { name = "Mana Potion", icon = "INV_Potion_76", ids = { 13444, 13443, 6149, 3827, 3385, 2455 } },
  water   = { name = "Water", icon = "INV_Drink_07", ids = { 8079, 8078, 8077, 3772, 2136, 2288, 5350, 8766, 1645, 1708, 1205, 1179, 159 } },
  mfood   = { name = "Conjured Food", icon = "INV_Misc_Food_73CinnamonRoll", ids = { 22895, 8076, 8075, 1487, 1114, 1113, 5349 } },
  managem = { name = "Mana Gem", icon = "INV_Misc_Gem_Stone_01", ids = { 8008, 8007, 5513, 5514 } },
  soulstone = { name = "Soulstone", icon = "Spell_Shadow_SoulGem", ids = { 16896, 16895, 16893, 5232 } },
  ankh    = { name = "Ankh", icon = "INV_Jewelry_Talisman_06", ids = { 17030 } },
  instant = { name = "Instant Poison", icon = "Ability_Poisons", ids = { 8928, 8927, 8926, 6950, 6949, 6947 }, poison = true },
  deadly  = { name = "Deadly Poison", icon = "Ability_Rogue_DualWeild", ids = { 20844, 8985, 8984, 2893, 2892 }, poison = true },
  crippling = { name = "Crippling Poison", icon = "Ability_PoisonSting", ids = { 3776, 3775 }, poison = true },
}

-- An entry: spell = name (or a list: the first one you know is used), lv = level you get it ("T" = talent),
-- tier, why = the reason for this key. item = a BP.ITEMS key. note = a slot you fill yourself (mount, food).
local function S(spell, lv, tier, why, icon) return { spell = spell, lv = lv, tier = tier, why = why, icon = icon } end
local function I(item, tier, why) return { item = item, tier = tier, why = why } end
local function N(label, tier, why, icon) return { note = label, tier = tier, why = why, icon = icon } end
-- A = an attack that needs a target: placed as a tiny macro that drops a dead target first ("next mob after a kill")
local function A(spell, lv, tier, why, icon) local e = S(spell, lv, tier, why, icon); e.atk = true; return e end
-- R = your race's ability ("combat" = the fight one, "utility" = the other one); see BP.RACIALS
-- M = a small macro BarPlan makes for you (body = its slash commands), e.g. /petattack
local function M(name, body, lv, tier, why, icon) return { macro = { name = name, body = body, icon = icon }, note = name, lv = lv, tier = tier, why = why, icon = icon } end
local function R(kind, tier, why) return { racial = kind, tier = tier, why = why } end
BP.S, BP.I, BP.N, BP.A, BP.R, BP.M = S, I, N, A, R, M
-- When(entry, "Daggers", "Ambush"): the key casts Ambush while a dagger is equipped and the entry's own spell otherwise.
-- It's one macro with the game's [equipped:...] check, so it follows a weapon swap at once, even in a fight.
-- a Stealth opener that tries Pick Pocket first (Attack.lua builds the macro; Setup option "pickFirst")
function BP.Pick(e) e.pick = true; return e end
function BP.When(e, cond, spell) e.when = e.when or {}; e.when[#e.when + 1] = { cond = cond, spell = spell }; return e end


-- ---------------------------------------------------------------- racials
-- R("combat") and R("utility") keys become your race's own ability. combat = the one for a fight, utility = the other.
-- The game's race token (UnitRace's second value); Skyborne is matched by faction.
BP.RACIALS = {
  Troll    = { combat = { spell = "Berserking", icon = "Racial_Troll_Berserk", why = "Troll racial: faster attacks and casts for 15 seconds. Line it up with your other cooldowns." },
               utility = { spell = "Rapid Regeneration", icon = "Spell_Nature_Regenerate", why = "Troll racial: a channel that heals you between pulls. Stand still; damage breaks it." } },
  Orc      = { combat = { spell = "Blood Fury", icon = "Racial_Orc_BerserkerStrength", why = "Orc racial: more attack and spell power for 15 seconds, every 2 minutes." },
               utility = { spell = "Shatter Curse", icon = "Spell_Shadow_RemoveCurse", why = "Orc racial: removes a Curse or Bane from you." } },
  Scourge  = { combat = { spell = "Will of the Forsaken", icon = "Spell_Shadow_RaiseDead", why = "Undead racial: breaks Fear, Charm and Sleep." },
               utility = { spell = "Cannibalize", icon = "Ability_Racial_Cannibalize", why = "Undead racial: eat a nearby corpse for health and mana between pulls." } },
  Tauren   = { combat = { spell = "War Stomp", icon = "Ability_WarStomp", why = "Tauren racial: a 2 second stun on everything around you (90 s cooldown)." },
               utility = { spell = "Cultivation", icon = "INV_Misc_Flower_01", why = "Tauren racial: grows extra herbs anyone can pick." } },
  Human    = { combat = { spell = "Will to Survive", icon = "Spell_Shadow_Charm", why = "Human racial: breaks a stun." },
               utility = { spell = "Perception", icon = "Spell_Nature_Sleep", why = "Human racial: see stealthed players and mobs for 20 seconds." } },
  Dwarf    = { combat = { spell = "Stoneform", icon = "Spell_Shadow_UnholyStrength", why = "Dwarf racial: removes bleeds, poison and disease and cuts physical damage for 8 seconds." },
               utility = { spell = "Find Treasure", icon = "Racial_Dwarf_FindTreasure", why = "Dwarf racial: treasure on the minimap." } },
  NightElf = { combat = { spell = "Elune's Light", icon = "Spell_Nature_StarFall", why = "Night Elf racial: 10% more critical strike chance for 15 seconds." },
               utility = { spell = "Shadowmeld", icon = "Ability_Ambush", why = "Night Elf racial: hide while standing still, to skip a patrol or drop out of a fight." } },
  Gnome    = { combat = { spell = "Escape Artist", icon = "Ability_Rogue_Trip", why = "Gnome racial: breaks roots and slows." },
               utility = { spell = "Eureka!", icon = "INV_Misc_Gear_01", why = "Gnome racial: Eureka! (if it is a button for you)." } },
  SkyHorde = { combat = { spell = "Walk on Air", icon = "Spell_Nature_Cyclone", why = "Skyborne racial: glide down safely for 10 seconds, so a fall or a cliff is a shortcut." },
               utility = { spell = "Skysight", icon = "Spell_Nature_Invisibilty", why = "Skyborne racial: run faster for a while; works while moving." } },
  SkyAlliance = { combat = { spell = "Walk on Air", icon = "Spell_Nature_Cyclone", why = "Skyborne racial: glide down safely for 10 seconds, so a fall or a cliff is a shortcut." },
               utility = { spell = "Read Ley Line", icon = "Spell_Arcane_ArcaneResilience", why = "Skyborne racial: big health and mana regen for 15 seconds, like a quick drink." } },
}
function BP.RaceKey(token)
  if BP.RACIALS[token] then return token end
  if token and token:lower():find("sky") or token and (token:find("Windshaper") or token:find("HighOrder")) then
    local fac = UnitFactionGroup and UnitFactionGroup("player")
    return fac == "Alliance" and "SkyAlliance" or "SkyHorde"
  end
  return token
end

-- ---------------------------------------------------------------- building plans
-- Bar(base, over): a copy of base with the keys in over changed (false = leave that key empty).
function BP.Bar(base, over)
  local t = {}
  for i = 1, 12 do t[i] = base and base[i] or nil end
  for i = 1, 12 do if over and over[i] ~= nil then t[i] = over[i] or nil end end
  return t
end
-- Tree maxima from "Name 3, Other Name 5, ..." lists, by talent name.
function BP.TreeMax(...)
  local max = {}
  for _, list in ipairs({ ... }) do
    for name, n in list:gmatch("%s*([^,]-)%s+(%d+)%s*,?") do max[name] = tonumber(n) end
  end
  return max
end
-- Order(max, { "Tree", "Talent", points }, ...): one point per level from 10, in this order.
function BP.Order(max, steps)
  local out, have, lvl = {}, {}, 10
  for _, st in ipairs(steps) do
    for _ = 1, st[3] do
      have[st[2]] = (have[st[2]] or 0) + 1
      out[#out + 1] = { lvl, st[1], st[2], have[st[2]], max[st[2]] or have[st[2]] }
      lvl = lvl + 1
    end
  end
  return out
end

-- Ctrl: items. Every class shares this bar; plans change a few keys.
function BP.ItemBar(over)
  return BP.Bar({
    I("healpot", "A", "Ctrl-1: your best healing potion."),
    nil,
    I("swift", "B", "Ctrl-3: Swiftness Potion, for running away or catching a runner."),
    I("freeact", "B", "Ctrl-4: Free Action Potion, against stuns and roots."),
    I("bandage", "A", "Ctrl-Q: your best bandage. Stop the mob first, then bandage."),
    I("hstone", "B", "Ctrl-E: a Healthstone, when a warlock gives you one."),
    N("Trinket 1", "A", "Ctrl-R: drag your first usable trinket here.", "INV_Jewelry_Talisman_04"),
    N("Trinket 2", "A", "Ctrl-F: drag your second usable trinket here.", "INV_Jewelry_Talisman_04"),
    N("Food", "B", "Ctrl-Z: drag your food here (eat between pulls).", "INV_Misc_Food_15"),
    nil, nil, nil,
  }, over)
end
BP.MANA_POT = I("manapot", "A", "Ctrl-2: your best mana potion.")
BP.WATER = I("water", "B", "Ctrl-X: your best water (drink between pulls).")
BP.HEARTH = I("hearth", "B", "Alt-C: Hearthstone, so you never open your bags to go home.")
BP.MOUNT = N("Mount", "A", "Shift-Space also presses this button. Drag your mount here (level 40).", "Ability_Mount_RidingHorse")

BP.PLANS = {}

-- Short names for the key display and the window (two lines of about 11 letters fit under an icon).
BP.SHORT = {
  ["Prayer of Shadow Protection"] = "Shadow Prot.", ["Prayer of Fortitude"] = "Fortitude", ["Power Word: Fortitude"] = "Fortitude",
  ["Power Word: Shield"] = "PW: Shield", ["Shadow Word: Pain"] = "SW: Pain", ["Shadow Word: Death"] = "SW: Death",
  ["Conjure Mana Ruby"] = "Mana Gem", ["Conjure Mana Citrine"] = "Mana Gem", ["Conjure Mana Jade"] = "Mana Gem", ["Conjure Mana Agate"] = "Mana Gem",
  ["Teleport: Orgrimmar"] = "Teleport", ["Teleport: Undercity"] = "Teleport", ["Teleport: Thunder Bluff"] = "Teleport", ["Teleport: Stormwind"] = "Teleport",
  ["Teleport: Ironforge"] = "Teleport", ["Teleport: Darnassus"] = "Teleport", ["Teleport: Dalaran"] = "Teleport", ["Teleport: Moonglade"] = "Moonglade",
  ["Portal: Orgrimmar"] = "Portal", ["Portal: Undercity"] = "Portal", ["Portal: Thunder Bluff"] = "Portal", ["Portal: Stormwind"] = "Portal",
  ["Portal: Ironforge"] = "Portal", ["Portal: Darnassus"] = "Portal",
  ["Create Healthstone"] = "Healthstone", ["Create Soulstone"] = "Soulstone", ["Create Spellstone"] = "Spellstone", ["Create Firestone"] = "Firestone",
  ["Frenzied Regeneration"] = "Frenzied Regen", ["Healing Stream Totem"] = "Healing Stream", ["Strength of Earth Totem"] = "Strength of Earth",
  ["Lesser Healing Wave"] = "Lesser H. Wave", ["Call of the Elements"] = "All Totems", ["Remove Lesser Curse"] = "Remove Curse",
  ["Curse of the Elements"] = "Elements", ["Curse of Weakness"] = "Weakness", ["Curse of Exhaustion"] = "Exhaustion", ["Curse of Tongues"] = "Tongues",
  ["Blessing of Protection"] = "Protection", ["Blessing of Sacrifice"] = "Sacrifice", ["Blessing of Freedom"] = "Freedom", ["Blessing of Might"] = "Might",
  ["Blessing of Kings"] = "Kings", ["Blessing of Wisdom"] = "Wisdom", ["Seal of the Crusader"] = "Crusader", ["Seal of Righteousness"] = "Righteous",
  ["Divine Intervention"] = "Divine Interv.", ["Aspect of the Cheetah"] = "Cheetah", ["Aspect of the Hawk"] = "Hawk", ["Aspect of the Monkey"] = "Monkey",
  ["Aspect of the Pack"] = "Pack", ["Aspect of the Wild"] = "Wild", ["Summon Voidwalker"] = "Voidwalker", ["Summon Imp"] = "Imp",
  ["Summon Succubus"] = "Succubus", ["Summon Incubus"] = "Incubus", ["Summon Felhunter"] = "Felhunter", ["Summon Felsteed"] = "Felsteed",
  ["Summon Dreadsteed"] = "Dreadsteed", ["Summon Warhorse"] = "Warhorse", ["Summon Charger"] = "Charger", ["Ritual of Summoning"] = "Summon",
  ["Gift of the Wild"] = "Gift of Wild", ["Mark of the Wild"] = "Mark of Wild", ["Will of the Forsaken"] = "Forsaken",
  ["Prayer of Spirit"] = "Spirit", ["Divine Spirit"] = "Spirit", ["Grace of Air Totem"] = "Grace of Air", ["Windfury Totem"] = "Windfury",
  ["Counterattack"] = "Counter", ["Premeditation"] = "Premed.", ["Concentration Aura"] = "Conc. Aura",
  ["Flametongue Weapon"] = "Flametongue", ["Windfury Weapon"] = "Windfury", ["Rockbiter Weapon"] = "Rockbiter", ["Frostbrand Weapon"] = "Frostbrand",
}
