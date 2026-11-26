-- Wayfinder: Map.lua
-- Pins on the world map (a MapCanvas data provider, the way Blizzard's own map icons work), grouped when they stand
-- close together, plus a destination: click a pin to draw a line from you to it, with the distance in yards.

local WF = Wayfinder
local MEDIA = "Interface\\AddOns\\Wayfinder\\Media\\"

-- ---------------------------------------------------------------- saved settings
local DEFAULTS = { show = {}, scale = 1, grouped = true, sharp = true }
function WF.DB()
  WayfinderDB = WayfinderDB or {}
  local db = WayfinderDB
  for k, v in pairs(DEFAULTS) do if db[k] == nil then db[k] = (type(v) == "table") and {} or v end end
  for _, k in ipairs(WF.KINDS) do if db.show[k.id] == nil then db.show[k.id] = k.on end end
  return db
end

-- ---------------------------------------------------------------- grouping
-- Places closer than `radius` canvas pixels (w x h canvas) join one group; a group's pin sits at their middle.
function WF.Group(list, radius, w, h)
  w, h = w or 1, h or 1
  local groups = {}
  for _, p in ipairs(list) do
    local best, bestD
    for _, g in ipairs(groups) do
      local dx, dy = (g.x - p.x) * w, (g.y - p.y) * h
      local d = dx * dx + dy * dy
      if d <= radius * radius and (not bestD or d < bestD) then best, bestD = g, d end
    end
    if best then
      best.items[#best.items + 1] = p
      local n = #best.items
      best.x = best.x + (p.x - best.x) / n
      best.y = best.y + (p.y - best.y) / n
    else
      groups[#groups + 1] = { x = p.x, y = p.y, items = { p } }
    end
  end
  -- one entry per kind inside a group (three mailboxes in a town are one "mailbox"), most useful kinds first
  for _, g in ipairs(groups) do
    local seen, uniq = {}, {}
    for _, p in ipairs(g.items) do
      local key = p.kind .. "|" .. (p.kind == "prof" and (p.sub or "") or "")
      if not seen[key] then seen[key] = true; uniq[#uniq + 1] = p end
    end
    table.sort(uniq, function(a, b) return WF.KIND[a.kind].prio < WF.KIND[b.kind].prio end)
    g.kinds = uniq
  end
  return groups
end

-- ---------------------------------------------------------------- the pin
WayfinderPinMixin = CreateFromMixins(MapCanvasPinMixin)
-- The map calls SetPassThroughButtons on every pin it hands out, and in combat the game blocks that call for an
-- addon's pins (ADDON_ACTION_BLOCKED when you zoom the map in a fight). Our pins handle both buttons themselves
-- (left: set a destination, right: clear it) and the other two pins don't take the mouse, so there is nothing to
-- pass through: a no-op keeps the protected call from ever happening. (HandyNotes and TomTom do the same.)
function WF.NoPassThrough() end
WayfinderPinMixin.SetPassThroughButtons = WF.NoPassThrough

-- v6: the game's own minimap tracking icons (drawn to read at 16-24 px), no dark plate. A soft dark halo lifts
-- them off bright map art; painted icons (profession trainers) get a round crop and a thin dark ring instead.
-- A group shows its first kind big, and a small "+N" badge for the others (hover lists them all).
local SIZE, PAINTED, MINOR = 21, 17, 17   -- v9: 24 looked big next to Questie's icons in game; v10: everyday services smaller
WF.MINOR = { mail = true, repair = true }
function WayfinderPinMixin:OnLoad()
  self:UseFrameLevelType("PIN_FRAME_LEVEL_AREA_POI")
  self:SetScalingLimits(1, 0.9, 1.4)   -- keep icons readable when you zoom out, not huge when you zoom in
  self.halo = self:CreateTexture(nil, "BACKGROUND")
  self.halo:SetTexture(MEDIA .. "glow")
  self.halo:SetVertexColor(0, 0, 0, 0.4)   -- v9: 0.75 read as dark smudges in game
  self.halo:SetPoint("CENTER", self, "CENTER", 0, 0)
  self.outline = self:CreateTexture(nil, "BORDER")           -- the same icon in black, 2 px bigger: a crisp outline
  self.outline:SetPoint("CENTER", self, "CENTER", 0, 0)
  self.outline:SetVertexColor(0, 0, 0, 0.85)
  self.icon = self:CreateTexture(nil, "ARTWORK")             -- native icons, as drawn
  self.icon:SetPoint("CENTER", self, "CENTER", 0, 0)
  self.picon = self:CreateTexture(nil, "ARTWORK")            -- painted icons, cropped round (a mask can't be taken off)
  self.picon:SetPoint("CENTER", self, "CENTER", 0, 0)
  self.picon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  if self.picon.SetMask then self.picon:SetMask(MEDIA .. "circle") end
  self.picon:SetSize(PAINTED, PAINTED)
  self.ring = self:CreateTexture(nil, "OVERLAY")
  self.ring:SetTexture(MEDIA .. "ring")
  self.ring:SetVertexColor(0.12, 0.09, 0.05, 1)
  self.ring:SetPoint("CENTER", self, "CENTER", 0, 0)
  self.badge = self:CreateTexture(nil, "OVERLAY", nil, 1)
  self.badge:SetTexture(MEDIA .. "circle")
  self.badge:SetVertexColor(0.08, 0.07, 0.06, 0.92)
  self.badge:SetSize(15, 15)
  self.badge:SetPoint("CENTER", self, "CENTER", 10, -9)
  self.count = self:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  self.count:SetPoint("CENTER", self.badge, "CENTER", 0, 0)
  self.goal = self:CreateTexture(nil, "OVERLAY", nil, 2)   -- gold ring: this is your destination
  self.goal:SetTexture(MEDIA .. "ring")
  self.goal:SetVertexColor(1, 0.82, 0.25, 1)
  self.goal:SetPoint("CENTER", self, "CENTER", 0, 0)
  self.goal:Hide()
end

function WayfinderPinMixin:OnAcquired(group)
  self.group = group
  self:SetPosition(group.x, group.y)
  self:SetSize(SIZE, SIZE)
  local p = group.kinds[1]
  local native = p and WF.IsNativeIcon(p.icon)
  local size = WF.MINOR[p and p.kind] and MINOR or SIZE
  if native then
    self.icon:SetTexture(p.icon); self.icon:SetSize(size, size); self.icon:Show()
    self.outline:SetTexture(p.icon); self.outline:SetSize(size + 3, size + 3); self.outline:Show()
    self.picon:Hide(); self.ring:Hide()
  else   -- a painted spell/trade icon: cropped round, with a thin dark ring
    self.picon:SetTexture(p and p.icon); self.picon:Show()
    self.ring:SetSize(PAINTED + 3, PAINTED + 3); self.ring:Show()
    self.icon:Hide(); self.outline:Hide()
  end
  self.halo:SetSize(size + 8, size + 8)
  local extra = #group.kinds - 1
  self.badge:SetShown(extra > 0)
  self.count:SetText(extra > 0 and ("+" .. extra) or "")
  self.goal:SetSize(SIZE + 10, SIZE + 10)
  self:SetGoal(WF.goal and WF.goal.group and WF.SameGroup(WF.goal.group, group))
  self:Show()
end

function WayfinderPinMixin:SetGoal(on) self.goal:SetShown(on and true or false) end

local function line(p)
  local k = WF.KIND[p.kind]
  local what = p.kind == "prof" and (p.sub or k.label) or (p.kind == "class" and (p.sub or k.label)) or k.label
  return what, p.name
end
function WayfinderPinMixin:OnMouseEnter()
  local tip = GameTooltip
  tip:SetOwner(self, "ANCHOR_RIGHT")
  local g = self.group
  if #g.kinds == 1 then
    local what, name = line(g.kinds[1])
    tip:SetText(what, 1, 0.82, 0)
    if name then tip:AddLine(name, 1, 1, 1) end
  else
    tip:SetText(#g.kinds .. " places here", 1, 0.82, 0)
    for _, p in ipairs(g.kinds) do
      local what, name = line(p)
      tip:AddDoubleLine(what, name or "", 1, 1, 1, 0.75, 0.75, 0.75)
    end
  end
  tip:AddLine(string.format("%.1f, %.1f", g.x * 100, g.y * 100), 0.6, 0.6, 0.6)
  tip:AddLine(WF.goal and WF.goal.group and WF.SameGroup(WF.goal.group, g) and "Click: clear the line" or "Click: draw a line from you to here", 0.45, 0.8, 1)
  tip:Show()
end
function WayfinderPinMixin:OnMouseLeave() GameTooltip:Hide() end
function WayfinderPinMixin:OnClick(button)
  local map = self:GetMap()
  if WF.goal and WF.goal.group and WF.SameGroup(WF.goal.group, self.group) or button == "RightButton" then
    WF.SetGoal(nil)
  else
    WF.SetGoal({ map = map:GetMapID(), x = self.group.x, y = self.group.y, group = self.group })
  end
end

function WF.SameGroup(a, b) return a and b and math.abs(a.x - b.x) < 1e-6 and math.abs(a.y - b.y) < 1e-6 end

-- ---------------------------------------------------------------- the route (line from you to your destination)
WayfinderRoutePinMixin = CreateFromMixins(MapCanvasPinMixin)
WayfinderRoutePinMixin.SetPassThroughButtons = WF.NoPassThrough
function WayfinderRoutePinMixin:OnLoad()
  self:UseFrameLevelType("PIN_FRAME_LEVEL_AREA_POI")
  self.line = self:CreateLine(nil, "ARTWORK")
  self.line:SetThickness(3)
  self.line:SetColorTexture(1, 0.82, 0.25, 0.9)
  self.shadow = self:CreateLine(nil, "BACKGROUND")
  self.shadow:SetThickness(6)
  self.shadow:SetColorTexture(0, 0, 0, 0.55)
  self.label = self:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  self.labelbg = self:CreateTexture(nil, "BORDER")
  self.labelbg:SetColorTexture(0, 0, 0, 0.7)
  self.labelbg:SetPoint("TOPLEFT", self.label, "TOPLEFT", -4, 2)
  self.labelbg:SetPoint("BOTTOMRIGHT", self.label, "BOTTOMRIGHT", 4, -2)
end
function WayfinderRoutePinMixin:OnAcquired()
  -- a pin the size of the whole map canvas, centred on it: the line is drawn in canvas space, so it zooms with the map
  if self.SetIgnoreGlobalPinScale then self:SetIgnoreGlobalPinScale(true) end
  local w, h = self:GetMap():GetCanvas():GetSize()
  self:SetSize(w, h)
  self:SetPosition(0.5, 0.5)
  self:Show()
  self:Update()
end
function WayfinderRoutePinMixin:Update()
  local map = self:GetMap()
  local g = WF.goal
  local mapID = map:GetMapID()
  local me = g and g.map == mapID and (WF.PlayerPos(mapID) or WF.PlayerPosVia(mapID))
  if not me then self.line:Hide(); self.shadow:Hide(); self.label:Hide(); self.labelbg:Hide(); return end
  local w, h = self:GetSize()
  -- v10: you may be off this map (in the next zone): the line then starts where the way to you leaves the map
  local sx, sy = me.x, me.y
  local off = sx < 0 or sx > 1 or sy < 0 or sy > 1
  if off then sx, sy = WF.ClipToMap(g.x, g.y, me.x, me.y) end
  for _, l in ipairs({ self.line, self.shadow }) do
    l:SetStartPoint("TOPLEFT", self, sx * w, -sy * h)
    l:SetEndPoint("TOPLEFT", self, g.x * w, -g.y * h)
    l:Show()
  end
  local yards = WF.Yards(mapID, me.x, me.y, g.x, g.y)
  local who = g.group and g.group.kinds[1] and (g.group.kinds[1].name or WF.KIND[g.group.kinds[1].kind].label)
  local eta = yards and WF.Eta(yards)
  local yd = yards and (yards >= 1000 and string.format("%.1fk yd", yards / 1000) or (yards .. " yd"))
  self.label:SetText(yards and ((who and (who .. "   ") or "") .. WF.Direction(me.x, me.y, g.x, g.y) .. "  " .. yd .. (eta and ("  ·  " .. eta) or "")) or "")
  -- beside the destination, on the side away from you, so it never covers the pin or the line
  local right = g.x >= sx
  self.label:ClearAllPoints()
  self.label:SetPoint(right and "LEFT" or "RIGHT", self, "TOPLEFT", g.x * w + (right and 20 or -20), -g.y * h)
  self.label:SetShown(yards ~= nil); self.labelbg:SetShown(yards ~= nil)
end

-- where you are on a map (nil when you aren't on it)
function WF.PlayerPos(mapID)
  if not C_Map or not C_Map.GetPlayerMapPosition then return nil end
  local ok, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
  if not ok or not pos then return nil end
  local x, y = pos:GetXY()
  if not x or (x == 0 and y == 0) then return nil end
  return { x = x, y = y }
end
-- where you are in this map's coordinates when you're in a neighbouring zone (outside 0..1), through world
-- coordinates; nil on another continent
function WF.PlayerPosVia(mapID)
  if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetWorldPosFromMapPos and C_Map.GetMapPosFromWorldPos) then return nil end
  local ok, res = pcall(function()
    local here = C_Map.GetBestMapForUnit("player")
    local p = here and C_Map.GetPlayerMapPosition(here, "player")
    if not p then return nil end
    local cont, world = C_Map.GetWorldPosFromMapPos(here, p)
    if not cont or not world then return nil end
    local _, pos = C_Map.GetMapPosFromWorldPos(cont, world, mapID)
    if not pos then return nil end
    local x, y = pos:GetXY()
    return { x = x, y = y, via = here }
  end)
  if ok and res and res.x and not (issecretvalue and issecretvalue(res.x)) then return res end
end
-- the point where the straight way from (gx, gy) inside the map to (px, py) outside it crosses the map's edge
function WF.ClipToMap(gx, gy, px, py)
  local t = 1
  local dx, dy = px - gx, py - gy
  if dx > 0 then t = math.min(t, (1 - gx) / dx) elseif dx < 0 then t = math.min(t, -gx / dx) end
  if dy > 0 then t = math.min(t, (1 - gy) / dy) elseif dy < 0 then t = math.min(t, -gy / dy) end
  return gx + dx * t, gy + dy * t
end
-- yards between two points on a map (nil if the game can't tell)
function WF.Yards(mapID, x1, y1, x2, y2)
  if not C_Map or not C_Map.GetWorldPosFromMapPos or not CreateVector2D then return nil end
  local ok, d = pcall(function()
    local _, a = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(x1, y1))
    local _, b = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(x2, y2))
    local ax, ay = a:GetXY(); local bx, by = b:GetXY()
    return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2)
  end)
  if ok and d then return math.floor(d + 0.5) end
end
-- about how long it takes to get there: your speed right now if you're moving, else running speed
-- (mounted: a 60% mount). Never in combat-hidden ("secret") values.
local RUN, MOUNT = 7, 11.2
function WF.Eta(yards)
  local speed = RUN
  local ok, cur = pcall(function() return GetUnitSpeed and GetUnitSpeed("player") end)
  if ok and type(cur) == "number" and not (issecretvalue and issecretvalue(cur)) and cur > 1 then speed = cur
  elseif IsMounted and IsMounted() then speed = MOUNT end
  local s = yards / speed
  if s < 10 then return "here soon" elseif s < 90 then return "~" .. (math.floor(s / 5 + 0.5) * 5) .. " s" end
  return "~" .. math.floor(s / 60 + 0.5) .. " min"
end

local DIRS = { "E", "NE", "N", "NW", "W", "SW", "S", "SE" }
function WF.Direction(x1, y1, x2, y2)
  local a = math.atan2(-(y2 - y1), x2 - x1)   -- map y grows downwards
  local i = math.floor((a / (2 * math.pi) * 8) + 0.5) % 8
  return DIRS[i + 1]
end

-- ---------------------------------------------------------------- the data provider
local provider = CreateFromMixins(MapCanvasDataProviderMixin)
WF.provider = provider

function provider:RemoveAllData()
  local map = self:GetMap()
  map:RemoveAllPinsByTemplate("WayfinderPinTemplate")
  map:RemoveAllPinsByTemplate("WayfinderRoutePinTemplate")
  map:RemoveAllPinsByTemplate("WayfinderArtPinTemplate")
  self.route, self.art = nil, nil
end

function provider:RefreshAllData()
  self:RemoveAllData()
  local map = self:GetMap()
  local mapID = map:GetMapID()
  if not mapID then return end
  local art = WF.ArtFor(mapID)
  if art then self.art = map:AcquirePin("WayfinderArtPinTemplate", mapID, art) end
  local info = C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
  -- zones and cities only: continents and the world would be a carpet of icons
  if info and info.mapType and Enum and Enum.UIMapType and info.mapType < Enum.UIMapType.Zone then return end
  local list = WF.PlacesOn(mapID)
  local db = WF.DB()
  local scale = (map.GetCanvasScale and map:GetCanvasScale()) or 1
  local w, h = map:GetCanvas():GetSize()
  local radius = db.grouped and (WF.CLUSTER_PX / math.max(scale, 0.25)) or 0   -- pins keep their size on screen as you zoom
  self.groups = WF.Group(list, radius, w, h)
  for _, g in ipairs(self.groups) do map:AcquirePin("WayfinderPinTemplate", g) end
  self.route = map:AcquirePin("WayfinderRoutePinTemplate")
end

function provider:OnCanvasScaleChanged() self:RefreshAllData() end
function provider:OnMapChanged() self:RefreshAllData() end

function WF.Refresh() if WorldMapFrame and WorldMapFrame:IsShown() then provider:RefreshAllData() end end

function WF.SetGoal(goal)
  WF.goal = goal
  if WorldMapFrame then
    for pin in WorldMapFrame:EnumeratePinsByTemplate("WayfinderPinTemplate") do
      pin:SetGoal(goal and goal.group and WF.SameGroup(goal.group, pin.group))
    end
  end
  if provider.route then provider.route:Update() end
end

-- keep the line on you while the map is open (5 times a second)
local tick = CreateFrame("Frame")
local acc = 0
tick:SetScript("OnUpdate", function(_, dt)
  acc = acc + dt
  if acc < 0.2 then return end
  acc = 0
  if WF.goal and provider.route and WorldMapFrame and WorldMapFrame:IsShown() then provider.route:Update() end
end)

-- ---------------------------------------------------------------- start up
-- the world map can load after us (Blizzard_WorldMap): join it whenever it's there
function WF.Attach()
  if WF.attached or not WorldMapFrame or not WorldMapFrame.AddDataProvider then return false end
  WF.attached = true
  if WF.AddArtLevel then WF.AddArtLevel(WorldMapFrame) end
  WorldMapFrame:AddDataProvider(provider)
  if WF.PanelRefresh then WF.PanelRefresh() end
  return true
end
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(_, event, name)
  if event == "ADDON_LOADED" then if name == "Blizzard_WorldMap" then WF.Attach() end; return end
  WF.DB()
  WF.Attach()
  pcall(WF.DumpArt)   -- which picture files the maps use (read-only), for the sharper map art
  -- read the place list a moment after login, a slice per frame
  C_Timer.After(2, function()
    local started = WF.BuildPlaces(function(ok, n)
      if ok then WF.Refresh(); if WF.PanelRefresh then WF.PanelRefresh() end end
    end)
    if not started then WF.Say("QuestieDB isn't loaded, so there are no places to show. Wayfinder reads its places from QuestieDB (it comes with Questie).") end
  end)
end)

SLASH_WAYFINDER1, SLASH_WAYFINDER2 = "/wayfinder", "/wf"
SlashCmdList.WAYFINDER = function(msg)
  msg = (msg or ""):lower()
  if msg == "clear" then WF.SetGoal(nil); WF.Say("line cleared.")
  elseif msg == "art" then local n = WF.DumpArt(); WF.Say(n .. " maps written down. /reload to save them.")
  elseif msg == "sharp" then local db = WF.DB(); db.sharp = not db.sharp; WF.Refresh(); if WF.PanelRefresh then WF.PanelRefresh() end
    WF.Say("sharper map art " .. (db.sharp and "on." or "off.") .. ((next(WF.ART or {}) == nil) and " (none made yet)" or ""))
  elseif msg == "group" then local db = WF.DB(); db.grouped = not db.grouped; WF.Refresh(); WF.Say("grouping " .. (db.grouped and "on." or "off."))
  elseif msg == "rebuild" then WF.BuildPlaces(function(ok, n) WF.Refresh(); WF.Say(ok and (n .. " places read.") or "couldn't read places.") end)
  else
    local n = 0; for _, l in pairs(WF.places) do n = n + #l end
    WF.Say(string.format("%d places on %s maps. Open the map and use the Places button to choose what shows. /wf clear removes the line, /wf group switches grouping, /wf sharp switches the sharper map art.", n, (function() local c = 0; for _ in pairs(WF.places) do c = c + 1 end; return c end)()))
  end
end
