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
    table.sort(uniq, function(a, b) return WF.KIND[a.kind].order < WF.KIND[b.kind].order end)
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

function WayfinderPinMixin:OnLoad()
  self:UseFrameLevelType("PIN_FRAME_LEVEL_AREA_POI")
  self:SetScalingLimits(1, 0.9, 1.4)   -- keep icons readable when you zoom out, not huge when you zoom in
  -- a dark round plate with a thin light ring, so icons read on any map colour
  self.plate = self:CreateTexture(nil, "BACKGROUND")
  self.plate:SetTexture(MEDIA .. "plate")
  self.plate:SetAllPoints(self)
  self.icons = {}
  for i = 1, 4 do
    local t = self:CreateTexture(nil, "ARTWORK")
    t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if t.SetMask then t:SetMask(MEDIA .. "circle") end
    self.icons[i] = t
  end
  self.ring = self:CreateTexture(nil, "OVERLAY")
  self.ring:SetTexture(MEDIA .. "ring")
  self.ring:SetAllPoints(self)
  self.count = self:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  self.count:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 3, -2)
  self.count:SetShadowOffset(1, -1)
  self.goal = self:CreateTexture(nil, "OVERLAY", nil, 2)   -- gold ring: this is your destination
  self.goal:SetTexture(MEDIA .. "ring")
  self.goal:SetVertexColor(1, 0.82, 0.25, 1)
  self.goal:SetPoint("CENTER", self, "CENTER", 0, 0)
  self.goal:Hide()
end

-- icons inside the pin: one fills it; two to four sit in a small grid
local LAYOUT = {
  [1] = { { 0, 0, 16 } },
  [2] = { { -5, 0, 11 }, { 5, 0, 11 } },
  [3] = { { -5, 4, 10 }, { 5, 4, 10 }, { 0, -5, 10 } },
  [4] = { { -5, 5, 10 }, { 5, 5, 10 }, { -5, -5, 10 }, { 5, -5, 10 } },
}
function WayfinderPinMixin:OnAcquired(group)
  self.group = group
  self:SetPosition(group.x, group.y)
  local n = math.min(#group.kinds, 4)
  local size = n == 1 and 22 or 26
  self:SetSize(size, size)
  self.goal:SetSize(size + 8, size + 8)
  local lay = LAYOUT[n]
  for i, t in ipairs(self.icons) do
    local p = group.kinds[i]
    if i <= n and p then
      t:SetTexture(p.icon)
      t:ClearAllPoints()
      t:SetPoint("CENTER", self, "CENTER", lay[i][1], lay[i][2])
      t:SetSize(lay[i][3], lay[i][3])
      t:Show()
    else
      t:Hide()
    end
  end
  self.count:SetText(#group.kinds > 4 and ("+" .. (#group.kinds - 4)) or "")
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
  local me = WF.PlayerPos(map:GetMapID())
  if not g or g.map ~= map:GetMapID() or not me then self.line:Hide(); self.shadow:Hide(); self.label:Hide(); self.labelbg:Hide(); return end
  local w, h = self:GetSize()
  for _, l in ipairs({ self.line, self.shadow }) do
    l:SetStartPoint("TOPLEFT", self, me.x * w, -me.y * h)
    l:SetEndPoint("TOPLEFT", self, g.x * w, -g.y * h)
    l:Show()
  end
  local yards = WF.Yards(map:GetMapID(), me.x, me.y, g.x, g.y)
  local who = g.group and g.group.kinds[1] and (g.group.kinds[1].name or WF.KIND[g.group.kinds[1].kind].label)
  self.label:SetText(yards and ((who and (who .. "   ") or "") .. WF.Direction(me.x, me.y, g.x, g.y) .. "  " .. yards .. " yd") or "")
  -- beside the destination, on the side away from you, so it never covers the pin or the line
  local right = g.x >= me.x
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
