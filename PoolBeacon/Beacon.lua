-- PoolBeacon: the beam on the pool in front of you, and the "pool spotted" banner with its sound.
local PB = PoolBeacon
local W8 = "Interface\\Buttons\\WHITE8X8"

-- ---------------------------------------------------------------- the beam
local b = CreateFrame("Frame", "PoolBeaconBeam", UIParent)
PB.beam = b
b:SetSize(80, 240); b:SetFrameStrata("BACKGROUND"); b:Hide()
-- three layers make a soft light: a wide faint haze, the coloured shaft, a thin white-hot core
b.haze = b:CreateTexture(nil, "BACKGROUND", nil, 0); b.haze:SetTexture(W8); b.haze:SetPoint("BOTTOM"); b.haze:SetPoint("TOP"); b.haze:SetWidth(70)
b.glow = b:CreateTexture(nil, "BACKGROUND", nil, 1); b.glow:SetTexture(W8); b.glow:SetPoint("BOTTOM"); b.glow:SetPoint("TOP"); b.glow:SetWidth(24)
b.core = b:CreateTexture(nil, "ARTWORK"); b.core:SetTexture(W8); b.core:SetPoint("BOTTOM"); b.core:SetPoint("TOP", b, "TOP", 0, -30); b.core:SetWidth(6)
b.gemEdge = b:CreateTexture(nil, "OVERLAY", nil, 1); b.gemEdge:SetTexture(W8); b.gemEdge:SetSize(26, 26); b.gemEdge:SetPoint("CENTER", b, "TOP", 0, 0)
b.gem = b:CreateTexture(nil, "OVERLAY", nil, 2); b.gem:SetTexture(W8); b.gem:SetSize(20, 20); b.gem:SetPoint("CENTER", b.gemEdge, "CENTER")
if b.gem.SetRotation then b.gem:SetRotation(math.pi / 4); b.gemEdge:SetRotation(math.pi / 4) end
b.plate = CreateFrame("Frame", nil, b); b.plate:SetPoint("BOTTOM", b.gemEdge, "TOP", 0, 10); b.plate:SetSize(260, 48)
b.plate.bg = b.plate:CreateTexture(nil, "BACKGROUND"); b.plate.bg:SetAllPoints(); b.plate.bg:SetTexture(W8)
b.plate.edge = {}
for i, p in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
  local t = b.plate:CreateTexture(nil, "BORDER"); t:SetTexture(W8); t:SetPoint(p[1]); t:SetPoint(p[2])
  if i <= 2 then t:SetHeight(1) else t:SetWidth(1) end
  b.plate.edge[i] = t
end
b.name = b.plate:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); b.name:SetPoint("TOP", b.plate, "TOP", 0, -6)
b.sub = b.plate:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.sub:SetPoint("TOP", b.name, "BOTTOM", 0, -3)

-- vertical fade (new clients take colour objects, old ones take numbers)
local function fade(t, r, g, bl, a1, a2)
  if t.SetGradient and CreateColor then
    if pcall(t.SetGradient, t, "VERTICAL", CreateColor(r, g, bl, a1), CreateColor(r, g, bl, a2)) then return end
  end
  if t.SetGradientAlpha then if pcall(t.SetGradientAlpha, t, "VERTICAL", r, g, bl, a1, r, g, bl, a2) then return end end
  t:SetVertexColor(r, g, bl, (a1 + a2) / 2)
end

function PB.BeaconPaint(info)
  local tier = PB.TIER[info.tier] or PB.TIER.common
  local r, g, bl = PB.RGB(tier)
  local tr, tg, tb = PB.RGB(tier, true)
  fade(b.haze, r, g, bl, 0.28, 0)
  fade(b.glow, r, g, bl, 0.85, 0.05)
  local w = PB.Grey(1)
  fade(b.core, w, w, w, 0.95, 0)
  b.gemEdge:SetVertexColor(w, w, w, 1)
  b.gem:SetVertexColor(r, g, bl, 1)
  b.plate.bg:SetVertexColor(PB.Grey(0.02), PB.Grey(0.03), PB.Grey(0.06), 0.80)
  for _, t in ipairs(b.plate.edge) do t:SetVertexColor(tr, tg, tb, 0.7) end
  b.name:SetText(info.name); b.name:SetTextColor(tr, tg, tb)
  b.sub:SetText(tier.name .. "  \194\183  " .. (info.catch or "?")); local gr = PB.Grey(0.85); b.sub:SetTextColor(gr, gr, gr)
  b.plate:SetWidth(math.max(160, (b.name:GetStringWidth() or 150) + 36))
end

-- Without a world position for the pool (no nameplate), the beam stands in the middle of the screen's lower half,
-- under where you are looking, so it still says "the pool in front of you".
local function anchor()
  b:ClearAllPoints()
  local plate
  if C_NamePlate and C_NamePlate.GetNamePlateForUnit then
    local ok, p = pcall(C_NamePlate.GetNamePlateForUnit, "softinteract")
    if ok and p and p.IsShown and p:IsShown() then plate = p end
  end
  if plate then b:SetPoint("BOTTOM", plate, "CENTER", 0, -10); b.pinned = true; b.plateFrame = plate
  else b:SetPoint("BOTTOM", UIParent, "CENTER", 0, -40); b.pinned = false; b.plateFrame = nil end
  PB.BeamFit()
end
-- A far pool's nameplate sits high on the screen: shorten the beam so its label stays under the banner's row.
local TOPROOM = 150   -- px kept free at the top of the screen (the banner lives there)
function PB.BeamFit()
  local base
  if b.plateFrame then local _, y = b.plateFrame:GetCenter(); base = y and (y - 10) else base = UIParent:GetHeight() / 2 - 40 end
  if not base then return end
  local label = 13 + 10 + 48                      -- gem half + gap + name plate
  local room = UIParent:GetHeight() - TOPROOM - base - label
  local h = math.max(60, math.min(240, room))
  if h ~= b.h then b:SetHeight(h) end
end

local pulse = 0
b:SetScript("OnUpdate", function(self, dt)
  pulse = pulse + dt
  local a = 0.75 + 0.25 * math.sin(pulse * 3)
  self.glow:SetAlpha(a)
  if not self.pinned then anchor() else PB.BeamFit() end
end)

function PB.BeaconUpdate()
  local near = PB.detect and PB.detect.near
  if not near or not PB.DB().beacon or not PB.Shown(near.info.tier) then b:Hide(); return end
  PB.BeaconPaint(near.info)
  anchor()
  b:Show()
end
-- the nameplate can appear a moment after the target does
local np = CreateFrame("Frame"); pcall(np.RegisterEvent, np, "NAME_PLATE_UNIT_ADDED"); pcall(np.RegisterEvent, np, "NAME_PLATE_UNIT_REMOVED")
np:SetScript("OnEvent", function(_, _, unit) if unit == "softinteract" and b:IsShown() then anchor() end end)

-- ---------------------------------------------------------------- the banner and sound
local t = CreateFrame("Frame", "PoolBeaconToast", UIParent)
PB.toast = t
t:SetSize(560, 40); t:SetPoint("TOP", UIParent, "TOP", 0, -64); t:SetFrameStrata("HIGH"); t:Hide()
-- a band that fades out at both ends rather than a hard box
t.bg = t:CreateTexture(nil, "BACKGROUND"); t.bg:SetPoint("TOPLEFT", 70, 0); t.bg:SetPoint("BOTTOMRIGHT", -70, 0); t.bg:SetTexture(W8)
t.bgL = t:CreateTexture(nil, "BACKGROUND"); t.bgL:SetPoint("TOPLEFT"); t.bgL:SetPoint("BOTTOMLEFT"); t.bgL:SetWidth(70); t.bgL:SetTexture(W8)
t.bgR = t:CreateTexture(nil, "BACKGROUND"); t.bgR:SetPoint("TOPRIGHT"); t.bgR:SetPoint("BOTTOMRIGHT"); t.bgR:SetWidth(70); t.bgR:SetTexture(W8)
t.gem = t:CreateTexture(nil, "ARTWORK"); t.gem:SetTexture(W8); t.gem:SetSize(14, 14); if t.gem.SetRotation then t.gem:SetRotation(math.pi / 4) end
t.text = t:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); t.text:SetPoint("CENTER", 10, 0)
t.gem:SetPoint("RIGHT", t.text, "LEFT", -10, 0)
t.sub = t:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); t.sub:SetPoint("TOP", t, "BOTTOM", 0, -2)

local SOUNDS = { uncommon = { "MAP_PING", 3175 }, rare = { "RAID_WARNING", 8959 }, epic = { "READY_CHECK", 8960 }, event = { "LEVELUP", 888 } }
function PB.Ping(tier)
  if not PB.DB().sound then return end
  local s = SOUNDS[tier]
  if not s then return end
  local id = (SOUNDKIT and SOUNDKIT[s[1]]) or s[2]
  pcall(PlaySound, id)
end

local HOW = { near = "in front of you", hover = "under your mouse", minimap = "on your minimap", catch = "you fished it" }
function PB.Toast(spot, how)
  local tier = PB.TIER[spot.tier] or PB.TIER.common
  local tr, tg, tb = PB.RGB(tier, true)
  local r, g, bl = PB.RGB(tier)
  local br, bg, bb = PB.Grey(0.02), PB.Grey(0.04), PB.Grey(0.10)
  t.bg:SetVertexColor(br, bg, bb, 0.82)
  local function side(tex, horiz1, horiz2)
    if tex.SetGradient and CreateColor and pcall(tex.SetGradient, tex, "HORIZONTAL", CreateColor(br, bg, bb, horiz1), CreateColor(br, bg, bb, horiz2)) then return end
    tex:SetVertexColor(br, bg, bb, 0.4)
  end
  side(t.bgL, 0, 0.82); side(t.bgR, 0.82, 0)
  t.gem:SetVertexColor(r, g, bl, 1)
  t.text:SetText(PB.Hex(tier, true) .. tier.name .. " pool:|r " .. spot.name)
  local gr = PB.Grey(0.8); t.sub:SetTextColor(gr, gr, gr)
  t.sub:SetText(HOW[how] or "")
  t:SetWidth(math.max(360, (t.text:GetStringWidth() or 300) + 180))
  t.left = 4
  t:SetAlpha(1); t:Show()
end
t:SetScript("OnUpdate", function(self, dt)
  self.left = (self.left or 0) - dt
  if self.left <= 0 then self:Hide() elseif self.left < 1 then self:SetAlpha(self.left) end
end)

-- tell about news: a new pool, or one back after a while (common and junk stay quiet unless you ask for them)
PB.OnSighting(function(spot, news, how)
  if not news or not PB.Shown(spot.tier) then return end
  local db = PB.DB()
  if PB.Rank(spot.tier) < PB.Rank(db.toastTier or "uncommon") then return end
  if db.toast then PB.Toast(spot, how) end
  PB.Ping(spot.tier)
end)
