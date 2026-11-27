-- PoolBeacon: pins on the minimap. Filled diamond = a pool spotted in the last 10 minutes; hollow = a spot where a
-- pool has been before. The arrow's pool sits on the edge when it's further than the minimap shows.
local PB = PoolBeacon
local W8 = "Interface\\Buttons\\WHITE8X8"

-- minimap radius in yards for each zoom level (the sizes HereBeDragons uses; indoors is smaller)
local OUT = { [0] = 233.33, 200, 166.67, 133.33, 100, 66.67 }
local IN = { [0] = 150, 120, 90, 60, 40, 25 }
function PB.MinimapRadius()
  if not (Minimap and Minimap.GetZoom) then return nil end
  local z = Minimap:GetZoom() or 0
  local inside = IsIndoors and IsIndoors()
  return (inside and IN or OUT)[z] or 233.33
end

local layer = CreateFrame("Frame", "PoolBeaconMinimap", Minimap or UIParent)
PB.mm = layer
if Minimap then layer:SetAllPoints(Minimap) end
layer:SetFrameLevel(((Minimap and Minimap:GetFrameLevel()) or 1) + 5)
local pins = {}
local function pin(i)
  local p = pins[i]
  if p then return p end
  p = CreateFrame("Frame", nil, layer); p:SetSize(12, 12)
  p.edge = p:CreateTexture(nil, "ARTWORK", nil, 1); p.edge:SetTexture(W8); p.edge:SetSize(11, 11); p.edge:SetPoint("CENTER")
  p.fill = p:CreateTexture(nil, "ARTWORK", nil, 2); p.fill:SetTexture(W8); p.fill:SetSize(7, 7); p.fill:SetPoint("CENTER")
  if p.edge.SetRotation then p.edge:SetRotation(math.pi / 4); p.fill:SetRotation(math.pi / 4) end
  pins[i] = p
  return p
end
PB.mmPins = pins

function PB.MinimapUpdate()
  local db = PB.DB()
  local n = 0
  if db.minimap and Minimap and Minimap:IsShown() then
    local mapID, x, y = PB.Here()
    local r = PB.MinimapRadius()
    local f = PB.Facing() or 0
    local rot = GetCVar and GetCVar("rotateMinimap") == "1"
    if mapID and r then
      local s = PB.MapSize(mapID)
      local half = Minimap:GetWidth() / 2
      local now = PB.Now()
      local goal = PB.arrow and PB.arrow:IsShown() and PB.arrow.spot
      for _, spot in ipairs(PB.Spots(mapID)) do
        if PB.Shown(spot.tier) and s then
          local east, north = (spot.x - x) * s[1], -(spot.y - y) * s[2]
          if rot then east, north = east * math.cos(f) + north * math.sin(f), -east * math.sin(f) + north * math.cos(f) end
          local d = math.sqrt(east * east + north * north)
          local inside = d <= r * 0.97
          if inside or spot == goal then
            n = n + 1
            local p = pin(n)
            local k = (inside and 1 or (r * 0.97) / d) * half / r
            p:ClearAllPoints(); p:SetPoint("CENTER", layer, "CENTER", east * k, north * k)
            local tr, tg, tb = PB.RGB(spot.tier)
            local fresh = PB.Fresh(spot, now)
            p.edge:SetVertexColor(tr, tg, tb, 1)
            if fresh then p.fill:SetVertexColor(tr, tg, tb, 1) else local d0 = PB.Grey(0.05); p.fill:SetVertexColor(d0, d0, d0, 0.9) end
            p.spot, p.fresh, p.edgeOnly = spot, fresh, not inside
            p:Show()
          end
        end
      end
    end
  end
  for i = n + 1, #pins do pins[i]:Hide() end
end

local acc = 0
layer:SetScript("OnUpdate", function(_, dt)
  acc = acc + dt
  if acc < 0.2 then return end
  acc = 0
  pcall(PB.MinimapUpdate)
end)
