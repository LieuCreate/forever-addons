-- PoolBeacon core: the pool list, rarity colours, saved spots and the maths (no frames, so it can be tested alone).
PoolBeacon = PoolBeacon or {}
local PB = PoolBeacon
PB.VERSION = "0.2"

-- ---------------------------------------------------------------- rarity
-- Tiers use WoW's item-quality colours, so they read at a glance: grey, white, green, blue, purple, orange.
PB.TIERS = {
  { id = "junk",     name = "Junk",     rgb = { 0.62, 0.62, 0.62 }, rank = 1 },
  { id = "common",   name = "Common",   rgb = { 1.00, 1.00, 1.00 }, rank = 2 },
  { id = "uncommon", name = "Uncommon", rgb = { 0.12, 1.00, 0.00 }, rank = 3 },
  { id = "rare",     name = "Rare",     rgb = { 0.00, 0.44, 0.87 }, rank = 4, text = { 0.23, 0.63, 1.00 } },
  { id = "epic",     name = "Epic",     rgb = { 0.64, 0.21, 0.93 }, rank = 5, text = { 0.80, 0.55, 1.00 } },   -- lighter text: 7:1 on the dark plates
  { id = "event",    name = "Event",    rgb = { 1.00, 0.50, 0.00 }, rank = 6 },
}
PB.TIER = {}
for _, t in ipairs(PB.TIERS) do PB.TIER[t.id] = t end

-- Classic pools (warcraft.wiki.gg "Fishing Pool"), with what they're fished for. Forever may rename or add pools:
-- anything that looks like a pool but isn't listed is shown as Common and remembered under its own name.
PB.POOLS = {
  ["Floating Debris"]           = { tier = "junk",     catch = "junk and trunks" },
  ["Oily Blackmouth School"]    = { tier = "common",   catch = "Oily Blackmouth" },
  ["Sagefish School"]           = { tier = "common",   catch = "Raw Sagefish" },
  ["Firefin Snapper School"]    = { tier = "common",   catch = "Firefin Snapper" },
  ["Mixed Ocean School"]        = { tier = "common",   catch = "Firefin Snapper, mixed" },
  ["Greater Sagefish School"]   = { tier = "uncommon", catch = "Raw Greater Sagefish" },
  ["School of Deviate Fish"]    = { tier = "uncommon", catch = "Deviate Fish" },
  ["Schooner Wreckage"]         = { tier = "uncommon", catch = "Watertight Trunk" },
  ["Oil Spill"]                 = { tier = "uncommon", catch = "Firefin Snapper, oil" },
  ["Stonescale Eel Swarm"]      = { tier = "rare",     catch = "Stonescale Eel" },
  ["Waterlogged Wreckage"]      = { tier = "rare",     catch = "Iron Bound Trunk" },
  ["Floating Wreckage"]         = { tier = "rare",     catch = "Mithril Bound Trunk" },
  ["Bloodsail Wreckage"]        = { tier = "rare",     catch = "Mithril Bound Trunk" },
  ["Patch of Elemental Water"]  = { tier = "epic",     catch = "Elemental Water" },
  ["Muddy Churning Waters"]     = { tier = "epic",     catch = "Zulian Mudskunk" },
  ["School of Tastyfish"]       = { tier = "event",    catch = "Speckled Tastyfish" },
}

-- WoW: Forever can hide values from addons ("secret values"); never compare or do maths on them.
function PB.Usable(v)
  if v == nil then return false end
  if issecretvalue and issecretvalue(v) then return false end
  if canaccessvalue and not canaccessvalue(v) then return false end
  return true
end

-- Is this name a fishing pool? Returns the pool's info (tier, catch) or nil.
local SHAPES = { " School$", "^School of ", " Swarm$", " Wreckage$", "^Floating Debris$", "^Oil Spill$", "^Patch of ",
  " Churning Waters$", " Flotsam$", " Pool$" }
local NOT_POOLS = { ["Bloodsail Wreckage"] = false }   -- (all real pools; list kept for future exclusions)
function PB.PoolInfo(name)
  if type(name) ~= "string" or not PB.Usable(name) or name == "" then return nil end
  name = name:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):match("^%s*(.-)%s*$")
  local p = PB.POOLS[name]
  if p then return { name = name, tier = p.tier, catch = p.catch } end
  if NOT_POOLS[name] == false then return nil end
  for _, pat in ipairs(SHAPES) do
    if name:find(pat) then return { name = name, tier = "common", catch = "?", guessed = true } end
  end
  return nil
end

function PB.Tier(name) local i = PB.PoolInfo(name); return PB.TIER[i and i.tier or "common"] end

-- ---------------------------------------------------------------- colours on bright screens
-- On some screens every colour an addon sets shows about twice as bright (shown = 0.07 + 1.9 x set; measured for
-- QuickWheel 3.6). With the fix on, PoolBeacon sets its colours darker by that rule so they show as designed.
function PB.DB()
  PoolBeaconDB = PoolBeaconDB or {}
  local db = PoolBeaconDB
  if db.sound == nil then db.sound = true end
  if db.beacon == nil then db.beacon = true end
  if db.arrow == nil then db.arrow = true end
  if db.minimap == nil then db.minimap = true end
  if db.map == nil then db.map = true end
  if db.toast == nil then db.toast = true end
  if db.minTier == nil then db.minTier = "junk" end        -- hide tiers below this everywhere
  if db.arrowTier == nil then db.arrowTier = "uncommon" end -- the arrow only leads to pools this rare or rarer
  if db.screenfix == nil then db.screenfix = true end
  if db.interact == nil then db.interact = true end         -- let PoolBeacon switch on the game's interact targeting
  return db
end
function PB.Shared()
  PoolBeaconShared = PoolBeaconShared or {}
  PoolBeaconShared.spots = PoolBeaconShared.spots or {}   -- per map: list of spots (all characters share them)
  return PoolBeaconShared
end
local function dk(v) return math.max(0, math.min(1, (v - 0.07) / 1.9)) end
function PB.RGB(tier, forText)
  local t = type(tier) == "table" and tier or PB.TIER[tier] or PB.TIER.common
  local c = (forText and t.text) or t.rgb
  if PB.DB().screenfix then return dk(c[1]), dk(c[2]), dk(c[3]) end
  return c[1], c[2], c[3]
end
function PB.Hex(tier, forText)
  local r, g, b = PB.RGB(tier, forText)
  return string.format("|cff%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
end
function PB.Grey(v) if PB.DB().screenfix then return dk(v) end; return v end

-- ---------------------------------------------------------------- where things are
-- Map sizes in yards (cached per map), from the game's own world positions of the map's corners.
local SIZE = {}
function PB.MapSize(mapID)
  if SIZE[mapID] ~= nil then return SIZE[mapID] or nil end
  local ok, w, h = pcall(function()
    local _, a = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(0, 0))
    local _, b = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(1, 0))
    local _, c = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(0, 1))
    local ax, ay = a:GetXY(); local bx, by = b:GetXY(); local cx, cy = c:GetXY()
    return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2), math.sqrt((ax - cx) ^ 2 + (ay - cy) ^ 2)
  end)
  if ok and PB.Usable(w) and PB.Usable(h) and w > 1 and h > 1 then SIZE[mapID] = { w, h }; return SIZE[mapID] end
  SIZE[mapID] = false
end

-- Where you are: map, x, y (0..1), or nil (instances, loading screens, hidden values).
function PB.Here()
  if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return nil end
  local ok, mapID, x, y = pcall(function()
    local m = C_Map.GetBestMapForUnit("player")
    if not m then return nil end
    local p = C_Map.GetPlayerMapPosition(m, "player")
    if not p then return nil end
    local px, py = p:GetXY()
    return m, px, py
  end)
  if not ok or not mapID or not PB.Usable(x) or not PB.Usable(y) or (x == 0 and y == 0) then return nil end
  return mapID, x, y
end

function PB.Facing()
  local ok, f = pcall(function() return GetPlayerFacing and GetPlayerFacing() end)
  if ok and PB.Usable(f) and type(f) == "number" then return f end
end

-- Move a map point by yards east and north. Returns x, y (may fall outside 0..1 near a zone edge).
function PB.Offset(mapID, x, y, east, north)
  local s = PB.MapSize(mapID)
  if not s then return x, y end
  return x + east / s[1], y - north / s[2]
end

-- From (x1,y1) to (x2,y2) on a map: yards, and the bearing (radians, counter-clockwise from north, like facing).
function PB.Toward(mapID, x1, y1, x2, y2)
  local s = PB.MapSize(mapID)
  if not s then return nil end
  local east, north = (x2 - x1) * s[1], -(y2 - y1) * s[2]
  return math.sqrt(east * east + north * north), math.atan2(-east, north)
end

-- Forward/right of where you face, in yards east and north.
function PB.Ahead(facing, forward, right)
  forward, right = forward or 0, right or 0
  return -math.sin(facing) * forward + math.cos(facing) * right, math.cos(facing) * forward + math.sin(facing) * right
end

-- ---------------------------------------------------------------- remembered spots
-- A spot is where a pool of some kind was seen. Pools respawn elsewhere when fished out, so a spot is "fresh" for
-- a few minutes (likely still there) and otherwise means "a pool has been here before".
PB.FRESH = 10 * 60
PB.MERGE = 12          -- yards: a new sighting this close to a known spot updates that spot
function PB.Now() return (GetServerTime and GetServerTime()) or (time and time()) or 0 end

function PB.Spots(mapID)
  local all = PB.Shared().spots
  all[mapID] = all[mapID] or {}
  return all[mapID]
end

-- Remember a sighting. how: "near" (interact target), "hover" (mouse over it), "minimap" (its minimap dot),
-- "catch" (fished from it). Returns the spot, and true when this is news worth telling (new, or back after a while).
function PB.Remember(name, mapID, x, y, how)
  local info = PB.PoolInfo(name)
  if not info or not mapID or not x or not y then return nil end
  local list, now = PB.Spots(mapID), PB.Now()
  local best, bestD
  for _, s in ipairs(list) do
    local d = PB.Toward(mapID, x, y, s.x, s.y)
    if d and d <= PB.MERGE and (not bestD or d < bestD) then best, bestD = s, d end
  end
  local news
  if best then
    news = (now - (best.t or 0)) > PB.FRESH or best.name ~= info.name
    -- a sighting from close up is more exact than one from a hover or the minimap: move the spot toward it
    local w = (how == "near" or how == "catch") and 0.6 or 0.25
    best.x, best.y = best.x + (x - best.x) * w, best.y + (y - best.y) * w
    best.name, best.tier, best.t, best.n = info.name, info.tier, now, (best.n or 1) + 1
    best.kinds = best.kinds or {}; best.kinds[info.name] = (best.kinds[info.name] or 0) + 1
    return best, news
  end
  local s = { name = info.name, tier = info.tier, x = x, y = y, t = now, first = now, n = 1, how = how, kinds = { [info.name] = 1 } }
  list[#list + 1] = s
  return s, true
end

function PB.Fresh(s, now) return s and ((now or PB.Now()) - (s.t or 0)) <= PB.FRESH end
function PB.Rank(tier) local t = PB.TIER[tier]; return t and t.rank or 2 end
function PB.Shown(tier) return PB.Rank(tier) >= PB.Rank(PB.DB().minTier) end

-- The spot the arrow leads to: the one picked on the map if any, else the rarest fresh spot (nearest on a tie).
function PB.ArrowGoal(mapID, x, y)
  local db, now = PB.DB(), PB.Now()
  if db.goal and db.goal.map == mapID then
    for _, s in ipairs(PB.Spots(mapID)) do if s == db.goal.spot or (math.abs(s.x - db.goal.x) < 1e-6 and math.abs(s.y - db.goal.y) < 1e-6) then return s, true end end
  end
  local best, bestR, bestD
  for _, s in ipairs(PB.Spots(mapID)) do
    if PB.Fresh(s, now) and PB.Rank(s.tier) >= PB.Rank(db.arrowTier) and PB.Shown(s.tier) then
      local d = PB.Toward(mapID, x, y, s.x, s.y) or 1e9
      local r = PB.Rank(s.tier)
      if d > 8 and (not best or r > bestR or (r == bestR and d < bestD)) then best, bestR, bestD = s, r, d end
    end
  end
  return best, false
end

function PB.Ago(t)
  if not t or t == 0 then return "on the shared list" end
  local s = PB.Now() - t
  if s < 60 then return "just now" elseif s < 3600 then return math.floor(s / 60) .. " min ago" end
  if s < 86400 then return math.floor(s / 3600) .. " h ago" end
  return math.floor(s / 86400) .. " d ago"
end

function PB.Say(msg) print("|cff4fb3ffPoolBeacon|r: " .. msg) end

-- Game settings PoolBeacon changes are remembered and put back when you turn the option off.
function PB.CVar(name, want, on)
  local db = PB.DB(); db.prev = db.prev or {}
  local ok, now = pcall(GetCVar, name)
  if not ok or now == nil then return false end
  if on then
    if now ~= want then
      if db.prev[name] == nil then db.prev[name] = now end
      pcall(SetCVar, name, want)
    end
  elseif db.prev[name] ~= nil then
    pcall(SetCVar, name, db.prev[name]); db.prev[name] = nil
  end
  return true
end

-- ---------------------------------------------------------------- the shared spot list (Seed.lua)
-- Seed spots join your own as "a pool has been here before" (hollow pins), never as fresh sightings. Each list
-- version is merged once; spots you forget stay forgotten until the list itself changes.
function PB.MergeSeed()
  local seed = PoolBeaconSeed
  local shared = PB.Shared()
  if type(seed) ~= "table" or type(seed.spots) ~= "table" then return 0 end
  if (shared.seeded or 0) >= (seed.version or 0) then return 0 end
  local added = 0
  for mapID, list in pairs(seed.spots) do
    local mine = PB.Spots(mapID)
    for _, e in ipairs(list) do
      local name, x, y = e[1], e[2], e[3]
      local info = PB.PoolInfo(name)
      if info and type(x) == "number" and type(y) == "number" then
        local known
        for _, s in ipairs(mine) do
          local d = PB.Toward(mapID, x, y, s.x, s.y)
          if (d and d <= PB.MERGE) or (not d and math.abs(s.x - x) < 0.003 and math.abs(s.y - y) < 0.003) then known = s; break end
        end
        if known then known.shared = true
        else
          mine[#mine + 1] = { name = info.name, tier = info.tier, x = x, y = y, t = 0, first = 0, n = 0, how = "shared", shared = true, kinds = { [info.name] = 1 } }
          added = added + 1
        end
      end
    end
  end
  shared.seeded = seed.version
  return added
end
