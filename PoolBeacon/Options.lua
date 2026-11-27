-- PoolBeacon: settings, the game's interact targeting, and /pools.
local PB = PoolBeacon

-- The game's interact targeting finds the pool in front of you (and a nameplate gives it a place on screen).
-- PoolBeacon switches it on only if it's off, and doesn't widen its range or arc: Forever Fishing and other
-- one-key fishing addons use the same targeting for your bobber. Everything changed is put back when you untick it.
function PB.ApplyInteract()
  if InCombatLockdown and InCombatLockdown() then PB.interactLater = true; return end
  local on = PB.DB().interact
  local ok, now = pcall(GetCVar, "SoftTargetInteract")
  if on then
    if ok and now == "0" then PB.CVar("SoftTargetInteract", "3", true) end
  else PB.CVar("SoftTargetInteract", nil, false) end
  PB.CVar("SoftTargetNameplateInteract", "1", on)
end

local TIERS = { junk = 1, common = 1, uncommon = 1, rare = 1, epic = 1, event = 1 }
local function help()
  PB.Say("/pools beacon | arrow | minimap | map | sound | banner  (each switches on/off)")
  PB.Say("/pools show <junk|common|uncommon|rare|epic>  hide pools below that everywhere (now: " .. PB.DB().minTier .. ")")
  PB.Say("/pools arrow <tier>  the arrow only leads to pools this rare or rarer (now: " .. PB.DB().arrowTier .. ")")
  PB.Say("/pools banner <tier>  banner and sound from this rarity up (now: " .. (PB.DB().toastTier or "uncommon") .. ")")
  PB.Say("/pools test   preview the beam, banner and arrow    /pools probe   what the game shows PoolBeacon right now")
  PB.Say("/pools colours  colours for a bright screen on/off    /pools forget  forget the spots on this map")
end

local TOGGLES = { beacon = "beam on the pool in front of you", arrow = "arrow to pools you spotted", minimap = "minimap pins",
  map = "world map pins", sound = "sounds", banner = "pool spotted banner" }
local KEY = { banner = "toast" }

function PB.Probe()
  local lines = {}
  local function add(k, v) lines[#lines + 1] = k .. ": " .. tostring(v) end
  local okE, ex = pcall(UnitExists, "softinteract")
  add("interact target", okE and ex or "?")
  if okE and ex then
    local _, n = pcall(UnitName, "softinteract"); local _, g = pcall(UnitGUID, "softinteract")
    add("  name", PB.Usable(n) and n or "hidden"); add("  guid", PB.Usable(g) and g or "hidden")
    local ok, p = pcall(C_NamePlate.GetNamePlateForUnit, "softinteract")
    add("  nameplate", ok and p and "yes" or "no")
  end
  for _, c in ipairs({ "SoftTargetInteract", "SoftTargetInteractRange", "SoftTargetInteractArc", "SoftTargetNameplateInteract", "SoftTargetIconGameObject", "rotateMinimap" }) do
    local ok, v = pcall(GetCVar, c); add(c, ok and v or "missing")
  end
  local fish
  if C_Minimap and C_Minimap.GetNumTrackingTypes then
    for i = 1, C_Minimap.GetNumTrackingTypes() or 0 do
      local ok, info = pcall(C_Minimap.GetTrackingInfo, i)
      if ok and type(info) == "table" and info.name and info.name:find("Fish") then fish = info.name .. (info.active and " (on)" or " (off)") end
    end
  end
  add("Find Fish", fish or "not in the tracking list")
  local mapID, x, y = PB.Here()
  add("map", mapID and string.format("%d  %.1f, %.1f", mapID, x * 100, y * 100) or "unknown here")
  add("map size", mapID and PB.MapSize(mapID) and string.format("%d x %d yd", PB.MapSize(mapID)[1], PB.MapSize(mapID)[2]) or "?")
  add("minimap radius", PB.MinimapRadius() and (math.floor(PB.MinimapRadius()) .. " yd") or "?")
  local n = 0; for _ in pairs(PB.Shared().spots) do n = n + 1 end
  add("spots remembered on this map", mapID and #PB.Spots(mapID) or 0)
  PB.DB().lastProbe = lines
  for _, l in ipairs(lines) do PB.Say(l) end
end

function PB.Test()
  local mapID, x, y = PB.Here()
  PB.detect.near = { name = "Stonescale Eel Swarm", info = PB.PoolInfo("Stonescale Eel Swarm"), t = PB.Now(), test = true }
  PB.BeaconUpdate()
  PB.Toast({ name = "Stonescale Eel Swarm", tier = "rare" }, "near")
  PB.Ping("rare")
  if mapID then
    local f = PB.Facing() or 0
    local e, n = PB.Ahead(f, 60, 40)
    local tx, ty = PB.Offset(mapID, x, y, e, n)
    local spot = { name = "Patch of Elemental Water", tier = "epic", x = tx, y = ty, t = PB.Now(), n = 1, test = true }
    PB.testSpot = spot
    table.insert(PB.Spots(mapID), spot)
  end
  C_Timer.After(8, function()
    if PB.detect.near and PB.detect.near.test then PB.detect.near = nil; PB.BeaconUpdate() end
    if PB.testSpot and mapID then
      local list = PB.Spots(mapID)
      for i, s in ipairs(list) do if s == PB.testSpot then table.remove(list, i) end end
      PB.testSpot = nil
    end
  end)
  PB.Say("test: a Rare beam and banner, and an Epic spot ahead-right for the arrow and minimap (gone in 8 s).")
end

SLASH_POOLBEACON1, SLASH_POOLBEACON2 = "/pools", "/poolbeacon"
SlashCmdList.POOLBEACON = function(msg)
  msg = (msg or ""):lower():match("^%s*(.-)%s*$")
  local db = PB.DB()
  local cmd, arg = msg:match("^(%S+)%s*(%S*)$")
  if msg == "" or msg == "help" then help(); return end
  if msg == "probe" then PB.Probe(); return end
  if msg == "test" then PB.Test(); return end
  if msg == "forget" then
    local mapID = PB.Here()
    if mapID then PB.Shared().spots[mapID] = {}; PB.MapRefresh(); PB.Say("forgot the spots on this map.") end
    return
  end
  if msg == "colours" or msg == "colors" then db.screenfix = not db.screenfix; PB.Say("colours for a bright screen " .. (db.screenfix and "on." or "off.")); PB.BeaconUpdate(); PB.MapRefresh(); return end
  if msg == "interact" then db.interact = not db.interact; PB.ApplyInteract(); PB.Say("switching on the game's interact targeting " .. (db.interact and "on." or "off (your settings are back).")); return end
  if cmd and TIERS[arg] then
    if cmd == "show" then db.minTier = arg elseif cmd == "arrow" then db.arrowTier = arg; db.arrow = true; db.arrowSnooze = nil
    elseif cmd == "banner" then db.toastTier = arg else help(); return end
    PB.Say(cmd .. ": from " .. arg .. " up."); PB.MapRefresh(); return
  end
  if TOGGLES[msg] then
    local k = KEY[msg] or msg
    db[k] = not db[k]
    if msg == "arrow" then db.arrowSnooze = nil end
    PB.Say(TOGGLES[msg] .. (db[k] and " on." or " off."))
    PB.BeaconUpdate(); PB.MapRefresh()
    return
  end
  help()
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN"); ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" then
    PB.ArrowRestore()
    local added = PB.MergeSeed()
    if added > 0 then PB.Say(added .. " pool spots from the shared list added to your maps (hollow pins).") end
    if not PB.DB().welcomed then PB.DB().welcomed = true; PB.Say("pools now get a beam, a pin and an arrow by rarity. Type /pools test to see it, /pools for options. Tip: switch on Find Fish on your minimap.") end
  elseif PB.interactLater then PB.interactLater = nil; PB.ApplyInteract() end
end)
