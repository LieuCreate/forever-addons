-- BarPlan: Core.lua
-- Logic: read your spellbook, place planned abilities on the right keys (out of combat only), and lay the
-- 12-key system on top of your own key bindings with override bindings (your saved bindings are never changed).

BarPlan = BarPlan or {}
local BP = BarPlan
BP.VERSION = "3.2"

local function say(msg) print("|cff4fd0c8BarPlan|r: " .. msg) end
BP.Say = say

-- ---------------------------------------------------------------- saved settings
local DEFAULTS = { auto = true, keys = true, interact = true, mount = true, announce = true, hud = true, hudLocked = false, hudKeyboard = true, camLock = true, sticky = true, nextMob = true, placed = {}, spec = {} }
function BP.DB()
  BarPlanDB = BarPlanDB or {}
  for k, v in pairs(DEFAULTS) do if BarPlanDB[k] == nil then BarPlanDB[k] = (type(v) == "table") and {} or v end end
  return BarPlanDB
end

-- ---------------------------------------------------------------- plans: one per spec
-- BP.PLANS[CLASS] is { specs = { plan, plan, ... } } (or a single plan). Each plan: id, name, tree, who, bars
-- {main, shift, ctrl, alt}, pages (bars the game swaps in for a stance, form or Stealth), talents, talentWhy, notes.
function BP.Specs(class)
  if not class then class = select(2, UnitClass("player")) end
  local set = BP.PLANS[class]
  if not set then return {} end
  return set.specs or { set }
end

function BP.PageFirst(off) return (5 + off) * 12 + 1 end   -- bonus bar 1 = slots 73-84, 2 = 85-96, 3 = 97-108, 4 = 109-120
function BP.PageFor(plan, off)
  for _, pg in ipairs(plan and plan.pages or {}) do if pg.off == off then return pg end end
end

BP.MAX_ATTACK_MACROS = 10   -- of the game's 18 character macros: the rest stay free for your own
local function race()
  if not UnitRace then return nil end
  local _, r = UnitRace("player")   -- not "UnitRace and UnitRace()": that keeps only the first value
  return r
end
-- racial entries become the spell your race has; the plan's own "why" says where the key sits
local function fixRacials(list, r)
  for i = 1, 12 do
    local e = list[i]
    if e and e.racial then
      local rk = BP.RaceKey(r)
      local rc = BP.RACIALS[rk] and BP.RACIALS[rk][e.racial]
      if rc then
        list[i] = { spell = rc.spell, lv = rc.lv or 1, tier = e.tier, icon = rc.icon, racial = e.racial,
          why = rc.why .. (e.why and (" " .. e.why) or "") }
      else list[i] = nil end   -- your race has nothing for this key
    end
  end
end
local function normalize(p)
  if not p._pages then
    p._pages = true
    -- attack macros only on the main bar and its pages: the 18 character-macro slots are shared with your own macros
    for id, b in pairs(p.bars) do
      if id ~= "main" and id ~= "stealth" then for i = 1, 12 do if b[i] and b[i].atk then b[i].atk = nil end end end
    end
    -- and at most BP.MAX_ATTACK_MACROS different ones per plan, the most-pressed keys first (Q, E, 1-4, R, F, Z X C V)
    local ORDER, used, n = { 5, 6, 1, 2, 3, 4, 7, 8, 9, 10, 11, 12 }, {}, 0
    local lists = { p.bars.main }
    if p.bars.stealth then lists[#lists + 1] = p.bars.stealth end
    for _, pg in ipairs(p.pages or {}) do lists[#lists + 1] = pg.bar end
    for _, b in ipairs(lists) do
      for _, i in ipairs(ORDER) do
        local e = b[i]
        if e and e.atk then
          local key = type(e.spell) == "table" and table.concat(e.spell, "/") or e.spell
          if not used[key] then
            if n >= BP.MAX_ATTACK_MACROS then e.atk = nil else used[key] = true; n = n + 1 end
          end
        end
      end
    end
    p.pages = p.pages or {}
    if p.bars.stealth then
      table.insert(p.pages, 1, { off = 1, label = "Stealth", sub = "Openers", bar = p.bars.stealth })
      p.bars.stealth = nil
    end
  end
  if not p._race then
    local r = race()   -- nil until the game tells us your race: racial keys wait until then
    if r then
      p._race = r
      for _, b in pairs(p.bars) do fixRacials(b, r) end
      for _, pg in ipairs(p.pages) do fixRacials(pg.bar, r) end
    end
  end
  return p
end
BP.Normalize = normalize

-- points spent per talent tree, by tree name
function BP.TreePoints()
  if not GetNumTalentTabs or not GetTalentInfo then return {} end
  local pts = {}
  pcall(function()
    for t = 1, GetNumTalentTabs() do
      local name
      local info = { GetTalentTabInfo(t) }
      for _, v in ipairs(info) do if type(v) == "string" then name = v; break end end
      local n = 0
      for i = 1, GetNumTalents(t) do local _, _, _, _, rank = GetTalentInfo(t, i); n = n + (rank or 0) end
      if name then pts[name] = n end
    end
  end)
  return pts
end

-- the spec you picked (/bp spec, or the Spec button), else the one your talents point to, else the first
function BP.Plan()
  local _, class = UnitClass("player")
  local specs = BP.Specs(class)
  if #specs == 0 then return nil, class end
  local want = (BP.DB().spec or {})[class]
  for _, s in ipairs(specs) do if s.id == want then return normalize(s), class end end
  if not BP.guess then
    local pts, best, most = BP.TreePoints(), nil, 0
    for _, s in ipairs(specs) do
      local n = s.tree and pts[s.tree] or 0
      if n > most then best, most = s, n end
    end
    BP.guess = best or specs[1]
  end
  return normalize(BP.guess), class
end

function BP.SetSpec(id)
  local _, class = UnitClass("player")
  for _, s in ipairs(BP.Specs(class)) do
    if s.id == id then
      BP.DB().spec[class] = id
      BP.guess = nil
      if BP.PruneMacros then BP.PruneMacros() end
      BP.Fill(false, true)
      if BP.HUDRefresh then BP.HUDRefresh() end
      return s
    end
  end
end

-- ---------------------------------------------------------------- spellbook (new and old API)
local function bankPlayer() return Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or "spell" end

-- name -> { index, id, icon }. Later entries win, so the highest rank is kept.
function BP.ScanBook()
  local book = {}
  if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines then
    local bank = bankPlayer()
    for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
      local li = C_SpellBook.GetSpellBookSkillLineInfo(line)
      if li then
        for i = li.itemIndexOffset + 1, li.itemIndexOffset + li.numSpellBookItems do
          local info = C_SpellBook.GetSpellBookItemInfo(i, bank)
          local isSpell = info and (not Enum or not Enum.SpellBookItemType or info.itemType == Enum.SpellBookItemType.Spell)
          if isSpell and info.name and not info.isPassive then
            book[info.name] = { index = i, id = info.spellID, icon = info.iconID }
          end
        end
      end
    end
  elseif GetNumSpellTabs then
    for t = 1, GetNumSpellTabs() do
      local _, _, offset, num = GetSpellTabInfo(t)
      for i = offset + 1, offset + num do
        local name = GetSpellBookItemName(i, "spell")
        local kind, id = GetSpellBookItemInfo(i, "spell")
        if name and kind == "SPELL" and not (IsPassiveSpell and IsPassiveSpell(i, "spell")) then
          book[name] = { index = i, id = id, icon = GetSpellBookItemTexture and GetSpellBookItemTexture(i, "spell") }
        end
      end
    end
  end
  BP.book = book
  return book
end

local function spellName(id)
  if not id then return nil end
  if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
  if GetSpellInfo then return (GetSpellInfo(id)) end
end

local function pickupBook(b)
  if C_SpellBook and C_SpellBook.PickupSpellBookItem then return C_SpellBook.PickupSpellBookItem(b.index, bankPlayer()) end
  if PickupSpellBookItem then return PickupSpellBookItem(b.index, "spell") end
  if C_Spell and C_Spell.PickupSpell then return C_Spell.PickupSpell(b.id) end
  return PickupSpell(b.id)
end

-- ---------------------------------------------------------------- items
local function itemCount(id)
  if C_Item and C_Item.GetItemCount then return C_Item.GetItemCount(id) or 0 end
  return GetItemCount and GetItemCount(id) or 0
end
local function pickupItem(id)
  if C_Item and C_Item.PickupItem then return C_Item.PickupItem(id) end
  return PickupItem(id)
end
local function bestItem(key)
  local set = BP.ITEMS[key]
  if not set then return nil end
  for _, id in ipairs(set.ids) do if itemCount(id) > 0 then return id end end
end
BP.BestItem = bestItem

-- ---------------------------------------------------------------- the plan, slot by slot
-- Walks every planned slot: fn(barId, i, slot, entry, key)
function BP.EachSlot(fn)
  local plan = BP.Plan()
  if not plan then return end
  for _, bar in ipairs(BP.BARS) do
    local list = plan.bars[bar.id] or {}
    for i = 1, 12 do fn(bar.id, i, bar.first + i - 1, list[i], bar.mod .. BP.KEYS[i]) end
  end
  -- pages: the main bar the game swaps in for a stance, form or Stealth. Keys a page leaves out copy the main bar
  -- (unless the page says copy = false, e.g. caster spells in Cat Form).
  for _, pg in ipairs(plan.pages or {}) do
    local first = BP.PageFirst(pg.off)
    for i = 1, 12 do
      local e = pg.bar[i]
      if e then fn("page" .. pg.off, i, first + i - 1, e, BP.KEYS[i], false, pg.label)
      elseif pg.copy ~= false and plan.bars.main[i] then fn("page" .. pg.off, i, first + i - 1, plan.bars.main[i], BP.KEYS[i], true, pg.label) end
    end
  end
end

local function names(e) return type(e.spell) == "table" and e.spell or { e.spell } end

-- What this entry should put on its slot right now: { kind = "spell"|"item", name=, id=, book= } or nil + reason.
function BP.Resolve(e)
  if not e then return nil, "free" end
  if e.spell then
    local book = BP.book or BP.ScanBook()
    for _, n in ipairs(names(e)) do
      local b = book[n]
      if b then
        local w = e.when and BP.WeaponMacro and BP.WeaponMacro(e, n, book)   -- a key that follows your weapon
        if w then w.icon = b.icon; return w end
        local m = BP.AttackMacro and BP.AttackMacro(n, e)   -- attack keys: a macro that drops a dead target first
        if m then m.icon = b.icon; return m end
        return { kind = "spell", name = n, id = b.id, book = b, icon = b.icon }
      end
    end
    local w = e.when and BP.WeaponMacro and BP.WeaponMacro(e, nil, book)   -- only the weapon's spell is known yet
    if w then return w end
    return nil, "locked"
  elseif e.macro then
    if type(e.lv) == "number" and UnitLevel and UnitLevel("player") < e.lv then return nil, "locked" end
    local m = BP.ScriptMacro and BP.ScriptMacro(e)
    if m then m.icon = e.icon; return m end
    return nil, "note"
  elseif e.item then
    local id = bestItem(e.item)
    if id and BP.ITEMS[e.item].poison and BP.PoisonMacro then
      local m = BP.PoisonMacro(e.item, id)   -- a one-press macro that puts it on the weapon that needs it
      if m then return m end
    end
    if id then return { kind = "item", id = id, name = BP.ITEMS[e.item].name } end
    return nil, "noitem"
  end
  return nil, "note"
end

-- The macro on a bar slot, as (macro index, name). WoW: Forever's GetActionInfo doesn't give a macro's index (it gives
-- what the macro casts), so the macro is found by the name the bar shows (26 Nov: every BarPlan macro read as "yours").
function BP.MacroOnSlot(slot, id)
  local name = GetActionText and GetActionText(slot)
  local idx = name and GetMacroIndexByName and GetMacroIndexByName(name)
  if idx and idx > 0 then return idx, name end
  if id and GetMacroInfo and GetMacroBody and GetMacroInfo(id) and not name then return id, (GetMacroInfo(id)) end
  return nil, name
end

-- What is on the slot now, as { kind, id, name }
function BP.Current(slot)
  if not HasAction or not HasAction(slot) then return nil end
  local kind, id = GetActionInfo(slot)
  if kind == "spell" then return { kind = "spell", id = id, name = spellName(id) } end
  if kind == "item" then return { kind = "item", id = id } end
  if kind == "macro" then local idx, name = BP.MacroOnSlot(slot, id); return { kind = "macro", id = idx or id, name = name } end
  return { kind = kind or "other", id = id }
end

local function same(cur, want)
  if not cur or not want or cur.kind ~= want.kind then return false end
  if cur.kind == "macro" and cur.name and cur.name == (want.mname or want.name) then return true end
  return cur.id == want.id
end
local function sameSpellLowerRank(cur, want)
  return cur and want and cur.kind == "spell" and want.kind == "spell" and cur.name == want.name and cur.id ~= want.id
end

-- Status of one slot: "ok", "place", "upgrade", "mine" (your own button is there), "locked", "noitem", "note", "free"
function BP.SlotState(slot, e)
  local want, why = BP.Resolve(e)
  if not want then return why end
  local cur = BP.Current(slot)
  if same(cur, want) then return "ok", want end
  if not cur then return "place", want end
  if sameSpellLowerRank(cur, want) then return "upgrade", want end
  local db = BP.DB()
  local ours = db.placed[slot]
  if ours and ((cur.kind == "spell" and cur.name == ours) or (cur.kind == "item" and cur.id == ours) or (cur.kind == "macro" and cur.name == ours)) then return "upgrade", want end
  if want.kind == "macro" and want.poison and cur.kind == "item" and BP.ITEMS[want.poison] then   -- the plain poison item BarPlan placed before 2.1
    for _, pid in ipairs(BP.ITEMS[want.poison].ids) do if cur.id == pid then return "upgrade", want end end
  end
  return "mine", want
end

-- ---------------------------------------------------------------- placing
BP.pending = false
local function describe(a)
  if not a then return "empty" end
  return (a.kind or "?") .. ":" .. tostring(a.name or a.id)
end
-- clear = empty the slot first (your own button goes back where it lives: spellbook, macro list, bags), then place
-- onto the empty slot, the same way a normal fill does.
local function place(slot, want, clear)
  if ClearCursor then ClearCursor() end
  if clear and HasAction(slot) and PickupAction then PickupAction(slot); if ClearCursor then ClearCursor() end end
  if want.kind == "spell" then pickupBook(want.book)
  elseif want.kind == "macro" then PickupMacro(want.id)
  else pickupItem(want.id) end
  PlaceAction(slot)
  if ClearCursor then ClearCursor() end
  local now = BP.Current(slot)
  if same(now, want) then
    BP.DB().placed[slot] = (want.kind == "macro" and (want.mname or want.name)) or (want.kind == "spell" and want.name) or want.id
    return true
  end
  return false, now
end

-- Fill the planned slots. force = also replace buttons you put there yourself.
-- Returns counts { placed, ok, locked, mine, failed }.
function BP.Fill(force, quiet)
  local res = { placed = 0, ok = 0, locked = 0, mine = 0, failed = 0, list = {}, failList = {} }
  if not BP.Plan() then return res end
  if InCombatLockdown() then BP.pending = true; if not quiet then say("filling your bars after this fight.") end; return res end
  BP.pending = false
  if not quiet then BP.blocked = false end   -- a button press always tries again (a block earlier in the session no longer sticks)
  BP.ScanBook()
  local diag = { when = date and date("%Y-%m-%d %H:%M") or "", force = force and true or false, blocked = BP.blocked and true or false, slots = {} }
  BP.EachSlot(function(bar, i, slot, e, key, copied, page)
    local st, want = BP.SlotState(slot, e)
    local where = page and (page .. " " .. key) or key
    if st == "ok" then res.ok = res.ok + 1
    elseif st == "place" or st == "upgrade" or (st == "mine" and force) then
      local before = describe(BP.Current(slot))
      local ok, now = false, nil
      if not BP.blocked then ok, now = place(slot, want, st == "mine" or st == "upgrade") end
      if ok then
        res.placed = res.placed + 1
        if not copied then res.list[#res.list + 1] = (want.name or "?") .. " on " .. where end
      else
        res.failed = res.failed + 1
        if not copied then res.failList[#res.failList + 1] = where end
      end
      if st == "mine" or not ok then
        diag.slots[#diag.slots + 1] = slot .. " " .. where .. " | " .. st .. " | was " .. before .. " | want " .. describe(want) .. " | now " .. describe(ok and BP.Current(slot) or now) .. (ok and " | ok" or " | FAILED")
      end
    elseif st == "mine" then res.mine = res.mine + 1
    elseif st == "locked" then res.locked = res.locked + 1 end
  end)
  if force or res.failed > 0 then BP.DB().lastFill = diag end   -- read from saved variables after a /reload when something goes wrong
  if res.placed > 0 and (BP.DB().announce or not quiet) then say("placed " .. table.concat(res.list, ", ") .. ".") end
  if res.failed > 0 and (not quiet or not BP.toldFail) then
    BP.toldFail = true
    local which = #res.failList > 0 and (" (" .. table.concat(res.failList, ", ", 1, math.min(#res.failList, 8)) .. (#res.failList > 8 and ", ..." or "") .. ")") or ""
    say("the game didn't let me place " .. res.failed .. " button(s)" .. which .. ". Open /bp and click a key to pick its ability up, then drop it on your bar.")
  elseif force and not quiet and res.placed == 0 then
    say("nothing to replace: every key already matches the plan.")
  end
  BP.last = res
  if BP.Refresh then BP.Refresh() end
  return res
end

-- ---------------------------------------------------------------- keys: override bindings on top of yours
BP.keyOwner = CreateFrame("Frame", "BarPlanKeyOwner", UIParent)
BP.keyOwner:Hide()
BP.moved = {}

function BP.KeyPlan()
  local t = {}
  for _, bar in ipairs(BP.BARS) do
    for i = 1, 12 do t[#t + 1] = { key = bar.mod .. BP.KEYS[i], cmd = bar.cmd .. i } end
  end
  local db = BP.DB()
  if db.mount then t[#t + 1] = { key = BP.MOUNT_KEY, cmd = BP.MOUNT_CMD } end
  if db.interact then t[#t + 1] = { key = BP.INTERACT_KEY, cmd = BP.INTERACT_CMD } end
  return t
end

local KEEP = { MOVEFORWARD = 1, MOVEBACKWARD = 1, STRAFELEFT = 1, STRAFERIGHT = 1, TURNLEFT = 1, TURNRIGHT = 1, JUMP = 1 }
function BP.ApplyKeys()
  if InCombatLockdown() then BP.keysPending = true; return false end
  BP.keysPending = false
  ClearOverrideBindings(BP.keyOwner)
  wipe(BP.moved)
  if not BP.DB().keys then return true end
  local plan = BP.KeyPlan()
  local taken = {}
  for _, p in ipairs(plan) do taken[p.key] = true end
  -- game commands our keys cover (sit on X, sheathe on Z, character sheet on C...) move to free keys on the right
  local spare = {}
  for _, k in ipairs(BP.SPARE_KEYS) do if (GetBindingAction(k) or "") == "" and not taken[k] then spare[#spare + 1] = k end end
  local used = {}
  for _, p in ipairs(plan) do
    local old = GetBindingAction(p.key) or ""
    if old ~= "" and old ~= p.cmd and not KEEP[old] and not old:find("^ACTIONBUTTON") and not old:find("^MULTIACTIONBAR")
       and not old:find("^ACTIONPAGE") and not old:find("^BONUSACTIONBUTTON") and not old:find("^SHAPESHIFTBUTTON") then
      local to
      for _, k in ipairs((BP.NEAR_KEYS or {})[old] or {}) do
        if not to and not taken[k] and not used[k] then
          local there = GetBindingAction(k) or ""
          if there == "" then to = k
          elseif (BP.TAKE_KEYS or {})[k] and not KEEP[there] then
            local s = table.remove(spare, 1)   -- e.g. "Attack target" leaves T for a spare key
            if s then used[s] = true; SetOverrideBinding(BP.keyOwner, false, s, there); BP.moved[#BP.moved + 1] = { cmd = there, from = k, to = s } end
            to = k
          end
        end
      end
      to = to or table.remove(spare, 1)
      if to then
        used[to] = true
        SetOverrideBinding(BP.keyOwner, false, to, old); BP.moved[#BP.moved + 1] = { cmd = old, from = p.key, to = to }
        if old == "QUICKWHEEL_OPEN" and BP.DB().toldWheel ~= to then   -- tell once where the wheel went
          BP.DB().toldWheel = to
          say("QuickWheel now opens on |cffffffff" .. to .. "|r (" .. p.key .. " is part of the 12-key system). Setup lists every key that moved.")
        end
      end
    end
    SetOverrideBinding(BP.keyOwner, false, p.key, p.cmd)
  end
  return true
end

function BP.RemoveKeys()
  if InCombatLockdown() then return false end
  ClearOverrideBindings(BP.keyOwner)
  wipe(BP.moved)
  return true
end

-- ---------------------------------------------------------------- talents
-- Talent ranks you have now, by name (nil if the game doesn't tell us).
function BP.TalentRanks()
  if not GetNumTalentTabs or not GetTalentInfo then return nil end
  local ranks = {}
  local ok = pcall(function()
    for t = 1, GetNumTalentTabs() do
      for i = 1, GetNumTalents(t) do
        local name, _, _, _, rank = GetTalentInfo(t, i)
        if name then ranks[name] = rank or 0 end
      end
    end
  end)
  return ok and ranks or nil
end

-- Index of the next talent step to take (or nil when the plan is done or unknown).
function BP.NextTalent()
  local plan = BP.Plan()
  local ranks = BP.TalentRanks()
  if not plan or not ranks then return nil end
  for i, s in ipairs(plan.talents) do
    if (ranks[s[3]] or 0) < s[4] then return i end
  end
end

-- ---------------------------------------------------------------- events
local ev = CreateFrame("Frame", "BarPlanEvents", UIParent)
local soon = false
local function later()
  if soon then return end
  soon = true
  C_Timer.After(0.5, function()
    soon = false
    BP.ScanBook()
    if BP.DB().auto then BP.Fill(false, true) elseif BP.Refresh then BP.Refresh() end
  end)
end
BP.Later = later
for _, e in ipairs({ "PLAYER_LOGIN", "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "LEARNED_SPELL_IN_SKILL_LINE", "PLAYER_LEVEL_UP",
  "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED", "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE",
  "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "PLAYER_EQUIPMENT_CHANGED" }) do
  pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(self, event, arg1, arg2)
  if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
    if arg1 == "BarPlan" then
      if tostring(arg2):find("PlaceAction") or tostring(arg2):find("Pickup") then BP.blocked = true end
      say("the game blocked " .. tostring(arg2) .. ". Please tell Claude this line.")
    end
    return
  end
  if event == "PLAYER_LOGIN" then
    BP.DB()
    if not BP.Plan() then return end
    BP.ApplyKeys()
    later()
    local db = BP.DB()
    if not db.welcomed then
      db.welcomed = true
      say("your " .. BP.Plan().name .. " plan is ready. Type |cffffffff/bp|r to see which key does what.")
    end
    return
  end
  if event == "PLAYER_REGEN_ENABLED" then
    if BP.keysPending then BP.ApplyKeys() end
    if BP.pending then later() end
    return
  end
  if event == "CHARACTER_POINTS_CHANGED" or event == "PLAYER_TALENT_UPDATE" then
    local before = BP.guess
    BP.guess = nil
    if before and BP.Plan() ~= before and not (BP.DB().spec or {})[select(2, UnitClass("player"))] then
      say("your talents now point to " .. BP.Plan().name .. ", so your keys follow it (/bp spec to choose).")
    end
    if BP.Refresh then BP.Refresh() end
  end
  later()
end)

SLASH_BARPLAN1, SLASH_BARPLAN2 = "/barplan", "/bp"
SlashCmdList.BARPLAN = function(msg)
  msg = (msg or ""):lower()
  if msg == "spec" or msg:match("^spec ") then
    local want = msg:match("^spec%s+(.+)$")
    local specs = BP.Specs()
    if want then
      for _, s in ipairs(specs) do
        if s.id == want or s.name:lower():find(want, 1, true) then BP.SetSpec(s.id); say("now using the " .. s.name .. " plan."); return end
      end
      if want == "auto" then BP.DB().spec[select(2, UnitClass("player"))] = nil; BP.guess = nil; BP.Fill(false, true); say("following your talents: " .. BP.Plan().name .. "."); return end
    end
    local t = {}
    for _, s in ipairs(specs) do t[#t + 1] = s.id end
    say("plans for your class: " .. table.concat(t, ", ") .. ". Type /bp spec <name>, or /bp spec auto to follow your talents. Now: " .. (BP.Plan() and BP.Plan().name or "none") .. ".")
  elseif msg == "fill" then BP.Fill(false)
  elseif msg == "keys off" then BP.DB().keys = false; BP.RemoveKeys(); say("your own key bindings are back.")
  elseif msg == "keys on" then BP.DB().keys = true; BP.ApplyKeys(); say("12-key system on.")
  elseif msg == "hud" then BP.DB().hud = not BP.DB().hud; BP.HUDShow(BP.DB().hud); say("key display " .. (BP.DB().hud and "on." or "off."))
  elseif msg == "nextmob" then
    BP.DB().nextMob = BP.DB().nextMob == false; BP.Fill(false, true); if BP.ApplySticky then BP.ApplySticky() end
    say("next mob after a kill " .. (BP.DB().nextMob and "on: your attack keys skip a dead target." or "off: plain spells on your keys."))
  elseif msg == "sticky" then
    BP.DB().sticky = BP.DB().sticky == false; BP.ApplySticky()
    say("keep my target " .. (BP.DB().sticky and "on: the mob you hit stays your target." or "off (your old settings are back)."))
  elseif msg == "camera why" then
    say("last right-click: " .. (BP.cam and BP.cam.why or "no tap yet") .. ".")
  elseif msg == "camera debug" then
    BP.DB().camDebug = not BP.DB().camDebug; say("camera tap notes in chat " .. (BP.DB().camDebug and "on." or "off."))
  elseif msg == "camera" then
    BP.DB().camLock = BP.DB().camLock == false
    if not BP.DB().camLock and BP.CameraLock then BP.CameraLock(false) end
    say("right-click tap to lock the camera " .. (BP.DB().camLock and "on." or "off."))
  elseif msg == "hud keyboard" or msg == "hud grid" or msg == "hud layout" then
    local db = BP.DB()
    if msg == "hud layout" then db.hudKeyboard = not db.hudKeyboard else db.hudKeyboard = (msg == "hud keyboard") end
    BP.HUDLayout(db.hudKeyboard and "keyboard" or "grid")
    if BP.Refresh then BP.Refresh() end
    say(db.hudKeyboard and "key display: laid out like your keyboard, W A S D in the middle." or "key display: compact grid.")
  elseif msg == "hud fade" then
    BP.DB().hudFade = BP.DB().hudFade == false; say("fading the key display when idle " .. (BP.DB().hudFade and "on." or "off."))
  elseif msg == "hud names" then
    BP.DB().hudNames = BP.DB().hudNames == false; BP.HUDRefresh()
    say("names on the keys " .. (BP.DB().hudNames and "on." or "off (icons only)."))
  elseif msg:match("^hud scale") then
    local n = tonumber(msg:match("([%d%.]+)$"))
    if n and n >= 0.5 and n <= 2 then BP.DB().hudScale = n; BP.hud:SetScale(n); say("key display size " .. n .. ".") else say("type /bp hud scale 0.8 (0.5 to 2).") end
  elseif BP.Toggle then BP.Toggle() end
end
