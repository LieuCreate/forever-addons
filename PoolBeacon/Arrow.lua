-- PoolBeacon: the arrow to a pool you spotted earlier (the rarest fresh one, or the one you click on the map).
local PB = PoolBeacon
local W8 = "Interface\\Buttons\\WHITE8X8"
local a = CreateFrame("Frame", "PoolBeaconArrow", UIParent)
PB.arrow = a
a:SetSize(200, 92); a:SetPoint("CENTER", UIParent, "CENTER", 0, -300); a:Hide()   -- low, clear of the water you fish in
a:SetMovable(true); a:EnableMouse(true); a:RegisterForDrag("LeftButton")
a:SetScript("OnDragStart", function(self) if IsShiftKeyDown() then self:StartMoving() end end)
a:SetScript("OnDragStop", function(self)
  self:StopMovingOrSizing()
  local p, _, rp, x, y = self:GetPoint(); PB.DB().arrowPos = { p, rp, x, y }
end)
a.bg = a:CreateTexture(nil, "BACKGROUND"); a.bg:SetAllPoints(); a.bg:SetTexture(W8)
a.icon = a:CreateTexture(nil, "ARTWORK"); a.icon:SetTexture("Interface\\Minimap\\MinimapArrow"); a.icon:SetSize(46, 46)
a.icon:SetPoint("TOP", a, "TOP", 0, -2)
a.name = a:CreateFontString(nil, "OVERLAY", "GameFontNormal"); a.name:SetPoint("TOP", a.icon, "BOTTOM", 0, -1)
a.sub = a:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); a.sub:SetPoint("TOP", a.name, "BOTTOM", 0, -2)
a:SetScript("OnMouseUp", function(self, button)
  if button == "RightButton" then PB.DB().goal = nil; PB.DB().arrowSnooze = PB.Now(); PB.Say("arrow hidden until a new pool turns up (/pools arrow to bring it back).") end
end)

function PB.ArrowRestore()
  local pos = PB.DB().arrowPos
  if pos then a:ClearAllPoints(); a:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) end
end

function PB.ArrowUpdate()
  local db = PB.DB()
  if not db.arrow then a:Hide(); return end
  local mapID, x, y = PB.Here()
  local f = PB.Facing()
  if not mapID or not f then a:Hide(); return end
  local spot, picked = PB.ArrowGoal(mapID, x, y)
  if spot and not picked and db.arrowSnooze and (spot.t or 0) <= db.arrowSnooze then spot = nil end
  -- the pool right in front of you already has its beam: no arrow to it
  local near = PB.detect and PB.detect.near
  if not spot then a:Hide(); return end
  local yards, bearing = PB.Toward(mapID, x, y, spot.x, spot.y)
  if not yards then a:Hide(); return end
  if near and near.name == spot.name and yards < 25 then a:Hide(); return end
  if yards < 6 and picked then db.goal = nil end
  local tier = PB.TIER[spot.tier] or PB.TIER.common
  local r, g, bl = PB.RGB(tier)
  local tr, tg, tb = PB.RGB(tier, true)
  a.bg:SetVertexColor(PB.Grey(0.02), PB.Grey(0.03), PB.Grey(0.06), 0.6)
  a.icon:SetVertexColor(r, g, bl, 1)
  if a.icon.SetRotation then a.icon:SetRotation(bearing - f) end
  a.name:SetText(spot.name .. (picked and "" or ""))
  a.name:SetTextColor(tr, tg, tb)
  local gr = PB.Grey(0.82); a.sub:SetTextColor(gr, gr, gr)
  local when = (spot.t or 0) == 0 and "shared spot" or ("seen " .. PB.Ago(spot.t))
  a.sub:SetText(math.floor(yards + 0.5) .. " yd  \194\183  " .. when .. (picked and "  \194\183  your pick" or ""))
  a:SetWidth(math.max(170, (a.name:GetStringWidth() or 150) + 30, (a.sub:GetStringWidth() or 150) + 24))
  a.spot = spot
  a:Show()
end

local acc = 0
local tick = CreateFrame("Frame", "PoolBeaconArrowTick", UIParent)
tick:SetScript("OnUpdate", function(_, dt)
  acc = acc + dt
  if acc < 0.1 then return end
  acc = 0
  pcall(PB.ArrowUpdate)
end)
