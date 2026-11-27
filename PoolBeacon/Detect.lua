-- PoolBeacon: noticing pools. The game doesn't let addons list the objects around you, so PoolBeacon listens to
-- everything that names a pool: the game's interact targeting (the pool in front of you, about 10 yards),
-- your mouse over a pool, your mouse over its dot on the minimap (with Find Fish on), and the catch when you fish one.
local PB = PoolBeacon
local D = {}
PB.detect = D
D.near = nil          -- { name, info, guid, t } the pool the interact targeting has picked right now
D.last = nil          -- the last pool named by any source (to name a catch)
PB.listeners = {}     -- functions(spot, news, how) called on every sighting
function PB.OnSighting(fn) PB.listeners[#PB.listeners + 1] = fn end

local function entryOf(guid)   -- "GameObject-0-1-2-3-<entry>-<spawn>"
  if type(guid) ~= "string" or not PB.Usable(guid) then return nil end
  local kind, entry = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)")
  return kind, tonumber(entry)
end
D.entryOf = entryOf
local BOBBER = 35591

function D.Sighting(name, how, east, north, guid)
  local info = PB.PoolInfo(name)
  if not info then return nil end
  D.last = { name = info.name, t = PB.Now(), how = how }
  if guid then
    local _, entry = entryOf(guid)
    if entry and entry ~= BOBBER then local db = PB.DB(); db.entries = db.entries or {}; db.entries[entry] = info.name end
  end
  local mapID, x, y = PB.Here()
  if not mapID then return nil end
  if east or north then x, y = PB.Offset(mapID, x, y, east or 0, north or 0) end
  local spot, news = PB.Remember(info.name, mapID, x, y, how)
  if spot then for _, fn in ipairs(PB.listeners) do pcall(fn, spot, news, how, mapID) end end
  return spot, news
end

-- 1. the interact target (polled: the change event isn't there on every client)
local function readSoft()
  if not (UnitExists and UnitExists("softinteract")) then return nil end
  local okN, name = pcall(UnitName, "softinteract")
  local okG, guid = pcall(UnitGUID, "softinteract")
  if not okN or not PB.Usable(name) then return nil end
  guid = okG and PB.Usable(guid) and guid or nil
  if guid then
    local kind, entry = entryOf(guid)
    if kind and kind ~= "GameObject" then return nil end
    if entry == BOBBER then return nil end
  end
  return name, guid
end
D.readSoft = readSoft

local NEAR_YARDS = 8   -- interact targeting picks things about this far in front of you
function D.PollSoft()
  local name, guid = readSoft()
  local info = name and PB.PoolInfo(name)
  local was = D.near
  if not info then
    if was then D.near = nil; if PB.BeaconUpdate then PB.BeaconUpdate() end end
    return
  end
  if not was or was.guid ~= guid or was.name ~= info.name then
    D.near = { name = info.name, info = info, guid = guid, t = PB.Now() }
    local f = PB.Facing()
    local e, n = 0, 0
    if f then e, n = PB.Ahead(f, NEAR_YARDS) end
    D.Sighting(info.name, "near", e, n, guid)
    if PB.BeaconUpdate then PB.BeaconUpdate() end
  end
end

-- 2. and 3. tooltips: over a pool in the world, or over pool dots on the minimap
local function lineText(tt, i)
  local fs = _G[(tt:GetName() or "GameTooltip") .. "TextLeft" .. i]
  if not fs then return nil end
  local ok, t = pcall(fs.GetText, fs)
  if ok and PB.Usable(t) then return t end
end

-- where the mouse is on the minimap, in yards east and north of you
function D.MinimapCursor()
  if not (Minimap and GetCursorPosition) then return nil end
  local r = PB.MinimapRadius and PB.MinimapRadius()
  if not r then return nil end
  local cx, cy = GetCursorPosition()
  local s = Minimap:GetEffectiveScale()
  local mx, my = Minimap:GetCenter()
  if not (cx and mx) then return nil end
  local right, up = cx / s - mx, cy / s - my
  local px = Minimap:GetWidth() / 2
  local ypp = r / px                       -- yards per pixel
  right, up = right * ypp, up * ypp
  if GetCVar and GetCVar("rotateMinimap") == "1" then
    local f = PB.Facing() or 0
    return right * math.cos(f) - up * math.sin(f), right * math.sin(f) + up * math.cos(f)
  end
  return right, up
end

local HOVER_YARDS = 20   -- a pool under the mouse is usually this far ahead (the game doesn't say how far)
function D.Tooltip(tt)
  if not tt or not tt.GetOwner then return end
  local owner = tt:GetOwner()
  local first = lineText(tt, 1)
  if not first then return end
  if owner == Minimap or (owner and owner.GetParent and owner:GetParent() == Minimap) then
    local e, n = D.MinimapCursor()
    for line in (first .. "\n"):gmatch("(.-)\n") do
      local name = line:gsub("|T.-|t", ""):match("^%s*(.-)%s*$")
      if PB.PoolInfo(name) then D.Sighting(name, "minimap", e, n) end
    end
    for i = 2, (tt.NumLines and tt:NumLines() or 1) do
      local t = lineText(tt, i)
      if t and PB.PoolInfo(t) then D.Sighting(t, "minimap", e, n) end
    end
    return
  end
  if owner == UIParent or owner == nil then
    if PB.PoolInfo(first) then
      local f = PB.Facing()
      local e, n = 0, 0
      if f then e, n = PB.Ahead(f, HOVER_YARDS) end
      D.Sighting(first, "hover", e, n)
    end
  end
end

-- 4. a catch from a pool: the loot window names its source
local CAST_YARDS = 17
function D.Loot()
  if not (IsFishingLoot and IsFishingLoot()) then return end
  local guid
  if GetLootSourceInfo then local ok, g = pcall(GetLootSourceInfo, 1); if ok and PB.Usable(g) then guid = g end end
  local kind, entry = entryOf(guid)
  if kind ~= "GameObject" or entry == BOBBER then return end   -- open water: no pool
  local db = PB.DB()
  local name = db.entries and entry and db.entries[entry]
  if not name and D.last and PB.Now() - D.last.t < 120 then name = D.last.name end
  if not name then return end
  local f = PB.Facing()
  local e, n = 0, 0
  if f then e, n = PB.Ahead(f, CAST_YARDS) end
  D.Sighting(name, "catch", e, n, guid)
end

local ev = CreateFrame("Frame", "PoolBeaconDetect", UIParent)
D.frame = ev
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("LOOT_OPENED")
pcall(ev.RegisterEvent, ev, "PLAYER_SOFT_INTERACT_CHANGED")
ev:SetScript("OnEvent", function(self, event)
  if event == "PLAYER_LOGIN" then
    PB.DB(); PB.Shared()
    if PB.ApplyInteract then PB.ApplyInteract() end
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and TooltipDataProcessor.AllTypes then
      TooltipDataProcessor.AddTooltipPostCall(TooltipDataProcessor.AllTypes, function(tt) if tt == GameTooltip then pcall(D.Tooltip, tt) end end)
    end
    if GameTooltip and GameTooltip.HookScript then GameTooltip:HookScript("OnShow", function(tt) pcall(D.Tooltip, tt) end) end
  elseif event == "LOOT_OPENED" then pcall(D.Loot)
  else pcall(D.PollSoft) end
end)
local acc = 0
ev:SetScript("OnUpdate", function(self, dt)
  acc = acc + dt
  if acc < 0.15 then return end
  acc = 0
  pcall(D.PollSoft)
end)
