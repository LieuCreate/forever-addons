-- PoolBeacon: pins on the world map. Hover for what was seen there and when; click to have the arrow lead there;
-- Shift-right-click to forget a spot.
local PB = PoolBeacon
local W8 = "Interface\\Buttons\\WHITE8X8"

PoolBeaconPinMixin = CreateFromMixins(MapCanvasPinMixin)
function PoolBeaconPinMixin.SetPassThroughButtons() end
function PoolBeaconPinMixin:OnLoad()
  self:UseFrameLevelType("PIN_FRAME_LEVEL_AREA_POI")
  self:SetScalingLimits(1, 1.0, 1.4)
  self.edge = self:CreateTexture(nil, "ARTWORK", nil, 1); self.edge:SetTexture(W8); self.edge:SetSize(13, 13); self.edge:SetPoint("CENTER")
  self.fill = self:CreateTexture(nil, "ARTWORK", nil, 2); self.fill:SetTexture(W8); self.fill:SetSize(8, 8); self.fill:SetPoint("CENTER")
  self.ring = self:CreateTexture(nil, "ARTWORK", nil, 0); self.ring:SetTexture(W8); self.ring:SetSize(17, 17); self.ring:SetPoint("CENTER")
  if self.edge.SetRotation then self.edge:SetRotation(math.pi / 4); self.fill:SetRotation(math.pi / 4); self.ring:SetRotation(math.pi / 4) end
end
function PoolBeaconPinMixin:OnAcquired(spot)
  self.spot = spot
  self:SetPosition(spot.x, spot.y)
  local r, g, b = PB.RGB(spot.tier)
  self.edge:SetVertexColor(r, g, b, 1)
  if PB.Fresh(spot) then self.fill:SetVertexColor(r, g, b, 1) else local d = PB.Grey(0.05); self.fill:SetVertexColor(d, d, d, 0.9) end
  local k = PB.Grey(0); self.ring:SetVertexColor(k, k, k, 0.85)
  local goal = PB.arrow and PB.arrow.spot
  self:SetSize(goal == spot and 22 or 18, goal == spot and 22 or 18)
end
function PoolBeaconPinMixin:OnMouseEnter()
  local s = self.spot
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  local tier = PB.TIER[s.tier] or PB.TIER.common
  GameTooltip:AddLine(PB.Hex(tier, true) .. s.name .. "|r")
  local info = PB.PoolInfo(s.name)
  GameTooltip:AddLine(tier.name .. "  \194\183  " .. (info and info.catch or "?"), 0.85, 0.85, 0.85)
  if (s.t or 0) == 0 then GameTooltip:AddLine("A pool spot from the shared list (not seen by you yet)", 0.8, 0.8, 0.8, true)
  else GameTooltip:AddLine((PB.Fresh(s) and "Seen " or "Last seen ") .. PB.Ago(s.t) .. ((s.n or 1) > 1 and ("  \194\183  seen here " .. s.n .. " times") or ""), 0.8, 0.8, 0.8) end
  local kinds = {}
  for k, c in pairs(s.kinds or {}) do if k ~= s.name then kinds[#kinds + 1] = k end end
  if #kinds > 0 then table.sort(kinds); GameTooltip:AddLine("Also here before: " .. table.concat(kinds, ", "), 0.7, 0.7, 0.7, true) end
  GameTooltip:AddLine("Click: arrow leads here.  Shift-right-click: forget this spot.", 0.55, 0.75, 1, true)
  GameTooltip:Show()
end
function PoolBeaconPinMixin:OnMouseLeave() GameTooltip:Hide() end
function PoolBeaconPinMixin:OnClick(button)
  local map = self:GetMap()
  if button == "RightButton" and IsShiftKeyDown() then
    local list = PB.Spots(map:GetMapID())
    for i, s in ipairs(list) do if s == self.spot then table.remove(list, i); break end end
    PB.MapRefresh(); return
  end
  if button == "LeftButton" then
    PB.DB().goal = { map = map:GetMapID(), x = self.spot.x, y = self.spot.y }
    PB.DB().arrowSnooze = nil
    PB.Say("the arrow leads to " .. self.spot.name .. ".")
    PB.MapRefresh()
  end
end

local provider = CreateFromMixins(MapCanvasDataProviderMixin)
PB.mapProvider = provider
function provider:RemoveAllData() self:GetMap():RemoveAllPinsByTemplate("PoolBeaconPinTemplate") end
function provider:RefreshAllData()
  self:RemoveAllData()
  if not PB.DB().map then return end
  local map = self:GetMap()
  local mapID = map:GetMapID()
  for _, s in ipairs(PB.Spots(mapID)) do
    if PB.Shown(s.tier) then map:AcquirePin("PoolBeaconPinTemplate", s) end
  end
end
function provider:OnMapChanged() self:RefreshAllData() end

function PB.MapRefresh() if WorldMapFrame and WorldMapFrame:IsShown() then provider:RefreshAllData() end end
function PB.MapAttach()
  if PB.mapAttached or not WorldMapFrame or not WorldMapFrame.AddDataProvider then return end
  PB.mapAttached = true
  WorldMapFrame:AddDataProvider(provider)
end
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN"); ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(_, event, name)
  if event == "ADDON_LOADED" and name ~= "Blizzard_WorldMap" then return end
  PB.MapAttach()
end)
PB.OnSighting(function() PB.MapRefresh() end)
