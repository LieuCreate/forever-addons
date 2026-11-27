-- BarPlan: Camera.lua
-- Camera lock on a right-click tap. A quick right-click on open ground (press and let go within a quarter second,
-- with no NPC, mob or object under the mouse) locks the camera to the mouse: you steer by moving the mouse, no button
-- held. Tap right-click again to free the cursor. Holding right-click to drag the camera still works as always.
-- The lock lets go by itself while a window needs your cursor (loot, vendor, quest, map, bags, chat, menus...) and
-- comes back when it closes. Uses the game's own MouselookStart/MouselookStop (WoW: Forever has them since 1.60.1).

local BP = BarPlan
local TAP = 0.35        -- a tap: press and let go within this (was 0.25: normal clicks were sometimes slower)
local TAP_STILL = 0.5   -- ...or within this, as long as the view didn't turn (a slow click, not a drag)
local cam = CreateFrame("Frame", "BarPlanCamera", UIParent)
BP.cam = cam
cam.locked, cam.paused = false, false

local function on() return BP.DB().camLock ~= false end
local function looking() return IsMouselooking and IsMouselooking() end
local function start() if MouselookStart and not looking() then MouselookStart() end end
local function stop() if MouselookStop and looking() then MouselookStop() end end

-- what the mouse is over when the right button goes down
local function overWorld()
  local f
  if GetMouseFoci then local t = GetMouseFoci(); f = t and t[1] elseif GetMouseFocus then f = GetMouseFocus() end
  return f == nil or f == WorldFrame
end
-- A unit (NPC, mob, corpse) or a world object (herb, chest, mailbox) under the mouse: right-click acts on it.
-- World objects show up as the game's world-cursor tooltip. When you move off one, that tooltip fades out for a second
-- or so and still counts as shown; the game clears its info first (GameTooltip.lua: ClearHandlerInfo, then FadeOut),
-- so only a tooltip whose info is still the world cursor means "something is under the mouse right now".
-- (3.5 counted any shown tooltip, so a tap right after a kill or a loot was often ignored.)
local function worldTip()
  local tt = GameTooltip
  if not (tt and tt:IsShown() and tt.GetOwner and tt:GetOwner() == UIParent) then return false end
  if tt.GetPrimaryTooltipInfo then
    local ok, info = pcall(tt.GetPrimaryTooltipInfo, tt)
    if ok then return type(info) == "table" and info.getterName == "GetWorldCursor" end
  end
  return (tt.GetAlpha and tt:GetAlpha() or 1) > 0.95   -- older clients: a fading tooltip is see-through
end
local function overSomething()
  if UnitExists and UnitExists("mouseover") then return "a unit" end
  if worldTip() then return "an object" end
  return false
end
local function facing() local ok, f = pcall(GetPlayerFacing or function() end); if ok and type(f) == "number" then return f end end

-- windows that need the cursor: while any is open the lock waits
local NEEDS_CURSOR = { "GameMenuFrame", "WorldMapFrame", "CharacterFrame", "SpellBookFrame", "PlayerSpellsFrame", "TalentFrame", "PlayerTalentFrame",
  "QuestLogFrame", "QuestFrame", "GossipFrame", "MerchantFrame", "LootFrame", "TaxiFrame", "MailFrame", "OpenMailFrame", "BankFrame",
  "TradeFrame", "AuctionFrame", "ClassTrainerFrame", "FriendsFrame", "LFGParentFrame", "KeyBindingFrame", "SettingsPanel",
  "InterfaceOptionsFrame", "VideoOptionsFrame", "StaticPopup1", "BarPlanFrame", "ItemTextFrame", "TabardFrame", "GuildRegistrarFrame",
  "PetitionFrame", "MacroFrame", "AddonList", "HelpFrame", "TradeSkillFrame", "CraftFrame", "InspectFrame" }
local function cursorNeeded()
  for _, n in ipairs(NEEDS_CURSOR) do local f = _G[n]; if f and f.IsShown and f:IsShown() then return true end end
  for i = 1, 13 do local f = _G["ContainerFrame" .. i]; if f and f:IsShown() then return true end end
  local eb = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
  if eb and eb:IsShown() then return true end
  if SpellIsTargeting and SpellIsTargeting() then return true end   -- e.g. picking the weapon for a poison by hand
  if CursorHasItem and CursorHasItem() then return true end
  return false
end

function BP.CameraLock(want)
  cam.locked = want and true or false
  cam.paused = false
  if cam.locked then
    if cursorNeeded() then cam.paused = true else start() end
    if not BP.DB().camToldOnce then
      BP.DB().camToldOnce = true
      print("|cff4fd0c8BarPlan|r: camera locked to the mouse. Tap right-click again to free your cursor (/bp camera turns this off).")
    end
  else
    stop()
  end
  if BP.HUDHint then BP.HUDHint() end
end

local downAt, downOK, downFace
cam.why = "no tap yet"   -- why the last tap did or didn't lock: /bp camera why
local function why(msg) cam.why = msg; if BP.DB().camDebug then print("|cff4fd0c8BarPlan|r camera: " .. msg) end end
local function cursorWhy()   -- the name of the window that needs the cursor, for /bp camera why
  for _, n in ipairs(NEEDS_CURSOR) do local f = _G[n]; if f and f.IsShown and f:IsShown() then return n end end
  for i = 1, 13 do local f = _G["ContainerFrame" .. i]; if f and f:IsShown() then return "bag " .. i end end
  if SpellIsTargeting and SpellIsTargeting() then return "a spell waiting for a target" end
  if CursorHasItem and CursorHasItem() then return "an item on the cursor" end
  return "the chat box"
end
cam:RegisterEvent("GLOBAL_MOUSE_DOWN")
cam:RegisterEvent("GLOBAL_MOUSE_UP")
cam:RegisterEvent("PLAYER_DEAD")
cam:SetScript("OnEvent", function(self, event, button)
  if event == "PLAYER_DEAD" then if cam.locked then BP.CameraLock(false) end; return end
  if button ~= "RightButton" or not on() then return end
  if event == "GLOBAL_MOUSE_DOWN" then
    downAt, downFace = GetTime(), facing()
    if cam.locked then downOK = true; return end
    downOK = false
    local thing = overSomething()
    if not overWorld() then why("the mouse was over a window or button, not the world")
    elseif thing then why("there was " .. thing .. " under the mouse (right-click acts on it)")
    elseif cursorNeeded() then why(cursorWhy() .. " needed the cursor")
    else downOK = true end
    return
  end
  -- button up
  if not downAt then return end
  local held = GetTime() - downAt
  local f = facing()
  local turned = downFace and f and math.abs(((f - downFace + math.pi) % (2 * math.pi)) - math.pi) > 0.05
  local quick = held <= TAP or (held <= TAP_STILL and downFace ~= nil and f ~= nil and not turned)
  downAt = nil
  if downOK and not quick then why(string.format("held %.2f s%s: that's a camera drag, not a tap", held, turned and " and turned" or "")) end
  if quick and downOK then
    why(cam.locked and "tap: cursor freed" or "tap: camera locked")
    BP.CameraLock(not cam.locked)
    if cam.locked then C_Timer.After(0, start) end   -- after the game finishes its own right-button release
  elseif cam.locked and not cam.paused then
    C_Timer.After(0, start)                           -- a long drag ended: keep the lock
  end
end)

-- watch for windows that need the cursor (ten times a second; cheap)
local t = 0
cam:SetScript("OnUpdate", function(self, dt)
  t = t + dt
  if t < 0.1 then return end
  t = 0
  if not cam.locked then return end
  if cursorNeeded() then
    if not cam.paused then cam.paused = true; stop() end
  elseif cam.paused then
    cam.paused = false; start()
  elseif not looking() and not (IsMouseButtonDown and IsMouseButtonDown("RightButton")) then
    start()   -- something else ended mouselook (a cinematic, a loading screen): pick it back up
  end
end)

-- Keep your target when a click lands on the ground (the game's "Sticky Targeting", CVar deselectOnClick = 0).
-- Without it, any left click on terrain clears your target, and a rogue's combo points go with it; with the camera
-- locked to the mouse, clicks land on whatever is in the middle of the screen, often the ground.
-- Newer clients can ignore SetCVar for this one, so it also goes through the Settings system; your old value is
-- kept and put back if you untick the option.
local function cvar() return GetCVar and GetCVar("deselectOnClick") end
local function setDeselect(v)   -- v: "0" sticky, "1" clicking the ground clears the target
  if SetCVar then pcall(SetCVar, "deselectOnClick", v) end
  if cvar() ~= v and Settings and Settings.SetValue then pcall(Settings.SetValue, "deselectOnClick", v == "1") end
  return cvar() == v
end
-- Action Targeting ("SoftTargetEnemy"): with no target selected, your attacks go to the enemy you're facing, and that
-- soft target slides to the next mob when you turn, leaving your combo points behind. "SoftTargetMatchLocked" = 2
-- makes the mob you attack your real (locked) target, exactly like pressing Tab, so it stays until it dies or you pick
-- another. Your old value is kept and put back if you untick the option.
local function lockOnAttack(on)
  local db = BP.DB()
  local now = GetCVar and GetCVar("SoftTargetMatchLocked")
  if now == nil then   -- this client doesn't have it
    if on and not db.lockTold and GetCVar and GetCVar("SoftTargetEnemy") and GetCVar("SoftTargetEnemy") ~= "0" then
      db.lockTold = true
      print("|cff4fd0c8BarPlan|r: this game version can't lock the mob you attack automatically. Press Tab once to lock it, and your combo points stay on it.")
    end
    return
  end
  if on then
    if now ~= "2" then
      if db.lockPrev == nil then db.lockPrev = now end
      if SetCVar then pcall(SetCVar, "SoftTargetMatchLocked", "2") end
      if GetCVar("SoftTargetMatchLocked") ~= "2" and Settings and Settings.SetValue then pcall(Settings.SetValue, "SoftTargetMatchLocked", 2) end
    end
  elseif db.lockPrev ~= nil then
    if SetCVar then pcall(SetCVar, "SoftTargetMatchLocked", db.lockPrev) end
    db.lockPrev = nil
  end
end
BP.LockOnAttack = lockOnAttack

-- "Next mob after a kill": the game's own help says SoftTargetWithLocked = 2 means "always do soft targeting", and
-- SoftTargetForce = 1 "auto-sets target to match soft target" for enemies. With the default (1) the game stops picking a
-- new soft target while your locked target is a corpse, so nothing moves on. With 2, the mob you're attacking stays
-- matched (SoftTargetMatchLocked 2), and when it dies the next enemy becomes your target by itself.
local function remembered(name, want, prevKey, on)
  local db = BP.DB()
  local now = GetCVar and GetCVar(name)
  if now == nil then return end
  if on then
    if now ~= want then
      if db[prevKey] == nil then db[prevKey] = now end
      if SetCVar then pcall(SetCVar, name, want) end
      if GetCVar(name) ~= want and Settings and Settings.SetValue then pcall(Settings.SetValue, name, tonumber(want) or want) end
    end
  elseif db[prevKey] ~= nil then
    if SetCVar then pcall(SetCVar, name, db[prevKey]) end
    db[prevKey] = nil
  end
end
BP.RememberedCVar = remembered

function BP.ApplySticky()
  if InCombatLockdown and InCombatLockdown() then BP.stickyPending = true; return end
  BP.stickyPending = false
  local db = BP.DB()
  lockOnAttack(db.sticky ~= false)
  remembered("SoftTargetWithLocked", "2", "withLockedPrev", db.nextMob ~= false and db.sticky ~= false)
  local now = cvar()
  if now == nil then return end
  if db.sticky ~= false then
    if now ~= "0" then
      if db.stickyPrev == nil then db.stickyPrev = now end
      if not setDeselect("0") and not db.stickyTold then
        db.stickyTold = true
        print("|cff4fd0c8BarPlan|r: the game didn't let an addon switch on Sticky Targeting. Tick it yourself in Esc > Options > Controls, so clicking the ground keeps your target.")
      end
    end
  elseif db.stickyPrev ~= nil then
    setDeselect(db.stickyPrev); db.stickyPrev = nil
  end
end
local st = CreateFrame("Frame", "BarPlanSticky", UIParent)
st:RegisterEvent("PLAYER_LOGIN"); st:RegisterEvent("PLAYER_REGEN_ENABLED")
st:SetScript("OnEvent", function(self, event)
  if event == "PLAYER_LOGIN" or BP.stickyPending then BP.ApplySticky() end
end)

-- A read-only list of the game's targeting settings with the game's own help text, saved in BarPlan's settings file
-- (BarPlanDB.targetSettings), so the right one can be picked from what this game version really has.
local PROBE = { "SoftTargetEnemy", "SoftTargetFriend", "SoftTargetInteract", "SoftTargetForce", "SoftTargetMatchLocked",
  "SoftTargetWithLocked", "SoftTargetEnemyArc", "SoftTargetEnemyRange", "SoftTargetFriendArc", "SoftTargetFriendRange",
  "SoftTargetNameplateEnemy", "SoftTargetIconEnemy", "SoftTargetTooltipEnemy", "SoftTargetLowPriorityIcons", "SoftTargetInteractArc",
  "SoftTargetInteractRange", "SoftTargetLock", "SoftTargetAutoLock", "TargetPriorityCombatLock", "TargetPriorityAllowAnyOnScreen",
  "TargetPriorityHoldHighlightDelay", "TargetPriorityPvp", "TargetNearestUseNew", "TargetEnemyAttacker", "targetEnemyAttacker",
  "autoAcquire", "AutoAcquireTarget", "assistAttack", "autoSelfCast", "stopAutoAttackOnTargetChange", "deselectOnClick",
  "interactOnLeftClick", "autoInteract", "ActionButtonUseKeyDown", "enableMouseoverCast", "autoClearAFK" }
local function dumpTargetSettings()
  local out, api = {}, {}
  api.C_Console = C_Console and C_Console.GetAllCommands and true or false
  api.ConsoleGetAllCommands = ConsoleGetAllCommands and true or false
  api.C_CVar = C_CVar and C_CVar.GetCVarInfo and true or false
  local help = {}
  local all
  if C_Console and C_Console.GetAllCommands then local ok, t = pcall(C_Console.GetAllCommands); if ok then all = t end end
  if not all and ConsoleGetAllCommands then local ok, t = pcall(ConsoleGetAllCommands); if ok then all = t end end
  api.commands = type(all) == "table" and #all or -1
  if type(all) == "table" then for _, c in ipairs(all) do local n = c.command or c.name; if n then help[n:lower()] = c.help end end end
  for _, name in ipairs(PROBE) do
    local ok, val = pcall(GetCVar, name)
    local okd, def = pcall(function() return GetCVarDefault and GetCVarDefault(name) end)
    if ok and val ~= nil then
      out[#out + 1] = { name = name, value = val, default = okd and def or nil, help = help[name:lower()] }
    else
      out[#out + 1] = { name = name, missing = true }
    end
  end
  if type(all) == "table" then   -- anything else with "target" in its name this client has
    for _, c in ipairs(all) do local n = c.command or c.name
      if type(n) == "string" and n:lower():find("target") then
        local seen = false; for _, p in ipairs(PROBE) do if p:lower() == n:lower() then seen = true end end
        if not seen then local ok, val = pcall(GetCVar, n); out[#out + 1] = { name = n, value = ok and val or nil, help = c.help, extra = true } end
      end
    end
  end
  BP.DB().targetSettings = { when = date and date("%Y-%m-%d %H:%M") or "", api = api, list = out }
end
local dump = CreateFrame("Frame", "BarPlanTargetDump", UIParent)
dump:RegisterEvent("PLAYER_LOGIN")
dump:SetScript("OnEvent", function() pcall(dumpTargetSettings) end)
BP.DumpTargetSettings = dumpTargetSettings
