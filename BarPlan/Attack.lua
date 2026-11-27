-- BarPlan: Attack.lua
-- "Next mob after a kill": the game keeps a dead mob as your target, and an addon can't change your target on its own.
-- So each attack key that needs a target is a tiny character macro:
--     /cleartarget [dead][help]     drop a dead (or friendly) target...
--     /cast Sinister Strike         ...so the attack goes to the mob you're facing, which then locks as your target
-- One key press = one attack, exactly as before; it only stops you swinging at a corpse.

local BP = BarPlan
local MARK = "#barplan:atk:"
-- plans mark attack keys with atk = true (the A() entries in Data.lua); this list is the rogue's from before 3.0
BP.TARGET_SPELLS = {}

-- "Pick Pocket first" (3.5): a Stealth opener key also tries Pick Pocket. If the mob has pockets, the first press picks
-- them (and opens too if the game allows both in one press); otherwise Pick Pocket fails at once and the opener goes.
-- Each press is still one press: nothing repeats or waits.
local PICK_LINE = "/cast [stealth] Pick Pocket"
local function picking(e) return e and e.pick and BP.DB().pickFirst ~= false end
BP.Picking = picking
local function body(spell, e)
  local lines = { "#showtooltip " .. spell }
  if BP.DB().nextMob ~= false then lines[#lines + 1] = "/cleartarget [dead][help]" end
  if picking(e) then lines[#lines + 1] = PICK_LINE end
  lines[#lines + 1] = "/cast " .. spell
  lines[#lines + 1] = MARK .. spell
  return table.concat(lines, "\n")
end
function BP.WKey(e)   -- the marker for a weapon macro: its spells, e.g. "Garrote|Ambush"
  local t = { type(e.spell) == "table" and e.spell[1] or e.spell }
  for _, w in ipairs(e.when) do t[#t + 1] = w.spell end
  return table.concat(t, "|")
end
local function findMacro(spell)
  local total = (MAX_ACCOUNT_MACROS or 120) + (MAX_CHARACTER_MACROS or 18)
  for i = 1, total do
    local b = GetMacroBody and GetMacroBody(i)
    if b and b:find(MARK .. spell, 1, true) then return i end
  end
end

-- A plan entry for the slot ({ kind = "macro" }), or nil to place the plain spell (option off, no room, in combat).
function BP.AttackMacro(spell, e)
  if not CreateMacro then return nil end
  if BP.DB().nextMob == false and not picking(e) then return nil end
  if not (e and (e.atk or picking(e))) and not BP.TARGET_SPELLS[spell] then return nil end
  local want = body(spell, e)
  local idx = findMacro(spell)
  if not idx then
    if InCombatLockdown and InCombatLockdown() then return nil end
    local ok, new = pcall(CreateMacro, spell, "INV_MISC_QUESTIONMARK", want, true)
    if not ok or not new then
      if not BP.toldAtkFull then BP.toldAtkFull = true; print("|cff4fd0c8BarPlan|r: no room for more character macros, so some attack keys stay plain spells.") end
      return nil
    end
    idx = new
  elseif GetMacroBody(idx) ~= want and not (InCombatLockdown and InCombatLockdown()) then
    pcall(EditMacro, idx, spell, nil, want)
  end
  return { kind = "macro", id = idx, name = spell, attack = spell }
end

-- A key that follows your weapon: "/cast [equipped:Daggers] Ambush; Garrote". Only spells you know go in the line
-- (it's rewritten out of combat when you learn more). base = the entry's own spell you know, or nil.
-- The game's [equipped:Daggers] is true for a dagger in EITHER hand. A sword with an off-hand dagger must not try Ambush,
-- so a main-hand weapon branch is left out of the line while only the off hand holds that type (rewritten out of combat
-- whenever your weapons change; in a fight the line already written decides).
local WEAPON_SUB = { Daggers = 15, Swords = 7, Axes = 0, Maces = 4, ["Fist Weapons"] = 13 }
local function handSub(slot)
  local id = GetInventoryItemID and GetInventoryItemID("player", slot)
  if not id then return nil end
  local info = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if not info then return nil end
  local ok, _, _, _, _, _, cls, sub = pcall(info, id)
  if ok and cls == 2 then return sub end
end
local function offHandOnly(cond)
  local want = WEAPON_SUB[cond]
  if not want then return false end   -- Shields and others live in one hand anyway
  return handSub(17) == want and handSub(16) ~= want
end
BP.OffHandOnly = offHandOnly

function BP.WeaponMacro(e, base, book)
  if not CreateMacro or not e.when then return nil end
  local parts, first, known = {}, nil, false
  for _, w in ipairs(e.when) do
    if book[w.spell] then
      known = true
      if not (base and offHandOnly(w.cond)) then parts[#parts + 1] = ("[equipped:%s] %s"):format(w.cond, w.spell); first = first or w.spell end
    end
  end
  if not known then return nil end   -- stays a macro while a branch is held back, so the slot never flips to a plain spell
  if base then parts[#parts + 1] = base end
  local key = BP.WKey(e)
  local cast = table.concat(parts, "; ")
  local lines = { picking(e) and ("#showtooltip " .. cast) or "#showtooltip" }   -- the icon shows the opener, not Pick Pocket
  if BP.DB().nextMob ~= false then lines[#lines + 1] = "/cleartarget [dead][help]" end
  if picking(e) then lines[#lines + 1] = PICK_LINE end
  lines[#lines + 1] = "/cast " .. cast
  lines[#lines + 1] = MARK .. key
  local want = table.concat(lines, "\n")
  local show = base or first
  local name = ("W:" .. show):sub(1, 16)   -- its own macro name, so it never shares one with an attack macro (bars find macros by name)
  local idx = findMacro(key)
  if not idx then
    if InCombatLockdown and InCombatLockdown() then return nil end
    local ok, new = pcall(CreateMacro, name, "INV_MISC_QUESTIONMARK", want, true)
    if not ok or not new then return nil end
    idx = new
  elseif GetMacroBody(idx) ~= want and not (InCombatLockdown and InCombatLockdown()) then
    pcall(EditMacro, idx, name, nil, want)
  end
  return { kind = "macro", id = idx, name = show, mname = name, weapon = key }
end

-- After a spec change: remove BarPlan's attack macros the new plan doesn't use (only ours, found by their marker line),
-- so the 18 character-macro slots stay free for the ones it does use.
function BP.PruneMacros()
  if not GetMacroBody or not DeleteMacro or (InCombatLockdown and InCombatLockdown()) then return end
  local keep = {}
  BP.EachSlot(function(_, _, _, e)
    if e and e.atk then for _, n in ipairs(type(e.spell) == "table" and e.spell or { e.spell }) do keep[n] = true end end
    if e and e.when then keep[BP.WKey(e)] = true end
  end)
  for i = (MAX_ACCOUNT_MACROS or 120) + (MAX_CHARACTER_MACROS or 18), 1, -1 do
    local b = GetMacroBody(i)
    local n = b and b:match(MARK .. "([^\n]+)")
    if n and not keep[n] and not BP.TARGET_SPELLS[n] then pcall(DeleteMacro, i) end
  end
end

-- Plan macros (M entries in the plans): a few things that only exist as slash commands, like sending your pet in.
-- Made once, kept up to date out of combat, found again by their marker line. One key press = one action.
local SMARK = "#barplan:mac:"
function BP.ScriptMacro(e)
  if not CreateMacro or not GetMacroBody then return nil end
  local m = e.macro
  local want = ("%s\n%s%s"):format(m.body, SMARK, m.name)
  local idx
  for i = 1, (MAX_ACCOUNT_MACROS or 120) + (MAX_CHARACTER_MACROS or 18) do
    local b = GetMacroBody(i)
    if b and b:find(SMARK .. m.name, 1, true) then idx = i; break end
  end
  if not idx then
    if InCombatLockdown and InCombatLockdown() then return nil end
    local ok, new = pcall(CreateMacro, m.name, m.icon or "INV_MISC_QUESTIONMARK", want, true)
    if not ok or not new then return nil end
    idx = new
  elseif GetMacroBody(idx) ~= want and not (InCombatLockdown and InCombatLockdown()) then
    pcall(EditMacro, idx, m.name, nil, want)
  end
  return { kind = "macro", id = idx, name = m.name }
end
