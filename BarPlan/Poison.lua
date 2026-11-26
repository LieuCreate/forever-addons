-- BarPlan: Poison.lua
-- One key per poison (Alt-Q Instant, Alt-E Deadly, Alt-R Crippling). Each is a small character macro BarPlan keeps up
-- to date out of combat: it uses your best poison of that kind and puts it on the weapon that needs it:
--   1. a weapon with no poison (main hand first), else
--   2. the weapon this poison went on last time (so it tops itself up and never covers your other poison), else
--   3. the weapon whose poison runs out first.
-- When a weapon already has a poison, the game asks "Replace?"; the macro answers yes for that popup only.
-- One key press = one poison on one weapon, the same as clicking the poison and then the weapon yourself.

local BP = BarPlan
local MARK = "#barplan:"   -- a line the game ignores; it lets BarPlan find its own macros again
BP.POISON_LABEL = { instant = "Instant", deadly = "Deadly", crippling = "Crippling" }
BP.poisonHand = {}   -- key -> 16 or 17, the weapon the macro targets right now
BP.poisonByMacro = {}  -- macro index -> key

local function db() return BP.DB() end
local function inCombat() return InCombatLockdown and InCombatLockdown() end

-- is there a weapon in the off hand (not a shield or held item)?
local function offHandWeapon()
  local id = GetInventoryItemID and GetInventoryItemID("player", 17)
  if not id then return false end
  local info = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
  if not info then return true end
  local _, _, _, _, _, classID = info(id)
  return classID == nil or classID == 2   -- 2 = weapon
end

function BP.PoisonHandFor(key)
  local ok, hasMH, mhExp, hasOH, ohExp = pcall(function()
    local a, b, _, _, e, f = GetWeaponEnchantInfo()
    return a, b, e, f
  end)
  if not ok then return 16 end
  local oh = offHandWeapon()
  if not hasMH then return 16 end
  if oh and not hasOH then return 17 end
  local last = (db().poisonLast or {})[key]
  if last == 17 and not oh then last = nil end
  if last then return last end
  if oh and (ohExp or 0) < (mhExp or 0) then return 17 end
  return 16
end

local function body(key, itemID, hand)
  return ("#showtooltip item:%d\n/use item:%d\n/use %d\n/click BarPlanPoison_%s\n%s%s"):format(itemID, itemID, hand, key, MARK, key)
end

local function findMacro(key)
  local total = (MAX_ACCOUNT_MACROS or 120) + (MAX_CHARACTER_MACROS or 18)
  for i = 1, total do
    local b = GetMacroBody and GetMacroBody(i)
    if b and b:find(MARK .. key, 1, true) then return i end
  end
end

-- Make or update the macro for one poison. Returns a plan entry for the slot ({ kind = "macro", ... }) or nil when
-- there's no room for a new macro (then the slot gets the plain item, as before).
function BP.PoisonMacro(key, itemID)
  if not CreateMacro or not GetMacroBody then return nil end
  local name = BP.ITEMS[key].name                    -- "Instant Poison": fixed, so the slot keeps pointing at it
  local hand = BP.PoisonHandFor(key)
  local want = body(key, itemID, hand)
  local idx = findMacro(key)
  if not idx then
    if inCombat() then return nil end
    local ok, new = pcall(CreateMacro, name, "INV_MISC_QUESTIONMARK", want, true)
    if not ok or not new then
      if not BP.toldMacroFull then BP.toldMacroFull = true; print("|cff4fd0c8BarPlan|r: no room for a character macro, so the poison keys stay plain items (click the weapon after).") end
      return nil
    end
    idx = new
  elseif GetMacroBody(idx) ~= want and not inCombat() then
    local ok, new = pcall(EditMacro, idx, name, nil, want)
    if ok and type(new) == "number" then idx = new end
  end
  BP.poisonHand[key] = hand
  BP.poisonByMacro[idx] = key
  return { kind = "macro", id = idx, name = name, poison = key, item = itemID }
end

-- the click button each macro presses after "/use 16|17": remembers the weapon, and says yes to "Replace?" only
local function accept()
  for i = 1, 4 do
    local p = _G["StaticPopup" .. i]
    if p and p:IsShown() and p.which == "REPLACE_ENCHANT" then
      if not pcall(StaticPopup_OnClick, p, 1) and p.button1 then pcall(p.button1.Click, p.button1) end
      return true
    end
  end
end
BP.PoisonAccept = accept
for key in pairs(BP.POISON_LABEL) do
  local b = CreateFrame("Button", "BarPlanPoison_" .. key, UIParent)
  b:Hide()
  b:SetScript("OnClick", function()
    local d = db(); d.poisonLast = d.poisonLast or {}
    d.poisonLast[key] = BP.poisonHand[key] or 16
    BP.poisonPending = GetTime and GetTime() or 0
    accept()
    C_Timer.After(4, function() BP.PoisonRefresh() end)   -- the poison takes 3 s to go on: then aim the next press
  end)
end
-- the "Replace?" popup can also appear a moment after the macro's last line: still yes, if it came from our key
if hooksecurefunc and StaticPopup_Show then
  hooksecurefunc("StaticPopup_Show", function(which)
    if which == "REPLACE_ENCHANT" and BP.poisonPending and GetTime() - BP.poisonPending < 1.5 then accept() end
  end)
end

-- re-aim every poison macro (out of combat): weapons changed, a poison was used up or is about to run out
function BP.PoisonRefresh()
  if inCombat() or not BP.Plan() then return end
  for key in pairs(BP.POISON_LABEL) do
    local id = BP.BestItem(key)
    if id and findMacro(key) then BP.PoisonMacro(key, id) end
  end
  if BP.HUDRefresh then BP.HUDRefresh() end
end

local ev = CreateFrame("Frame", "BarPlanPoisonEvents", UIParent)
for _, e in ipairs({ "UNIT_INVENTORY_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED" }) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function(self, event, unit)
  if event == "UNIT_INVENTORY_CHANGED" and unit ~= "player" then return end
  BP.PoisonRefresh()
end)
local t = 0
ev:SetScript("OnUpdate", function(self, dt)   -- poisons run out over time: look again every 20 s
  t = t + dt
  if t > 20 then t = 0; BP.PoisonRefresh() end
end)
