-- Wayfinder: Panel.lua
-- A "Places" button in the map's top-right corner; it opens a small list where each kind of place is switched on or off.

local WF = Wayfinder
local C = { bg = { 0.06, 0.06, 0.08, 0.92 }, edge = { 0.42, 0.36, 0.24, 1 }, gold = { 1, 0.82, 0.25, 1 }, text = { 0.92, 0.92, 0.9, 1 }, dim = { 0.62, 0.63, 0.66, 1 } }

local function tex(parent, layer, c)
  local t = parent:CreateTexture(nil, layer)
  t:SetColorTexture(c[1], c[2], c[3], c[4])
  return t
end
local function edges(f, c)
  for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT", 0, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", 0, 1 }, { "TOPLEFT", "BOTTOMLEFT", 1, 0 }, { "TOPRIGHT", "BOTTOMRIGHT", 1, 0 } }) do
    local t = tex(f, "BORDER", c)
    t:SetPoint(side[1], f, side[1], 0, 0); t:SetPoint(side[2], f, side[2], 0, 0)
    if side[3] == 0 then t:SetHeight(1) else t:SetWidth(1) end
  end
end

local ROW = 22
local panel, button

local function build()
  if panel or not WorldMapFrame then return end
  local host = WorldMapFrame.ScrollContainer or WorldMapFrame
  button = CreateFrame("Button", "WayfinderPlacesButton", host)
  button:SetSize(86, 24)
  button:SetPoint("TOPRIGHT", host, "TOPRIGHT", -8, -8)
  button:SetFrameStrata("HIGH")
  button.bg = tex(button, "BACKGROUND", C.bg); button.bg:SetAllPoints(button)
  edges(button, C.edge)
  button.icon = button:CreateTexture(nil, "ARTWORK"); button.icon:SetSize(16, 16); button.icon:SetPoint("LEFT", button, "LEFT", 6, 0)
  button.icon:SetTexture("Interface\\Icons\\INV_Misc_Map_01"); button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  button.label = button:CreateFontString(nil, "OVERLAY", "GameFontNormal"); button.label:SetPoint("LEFT", button.icon, "RIGHT", 6, 0)
  button.label:SetText("Places")
  button.hl = button:CreateTexture(nil, "HIGHLIGHT"); button.hl:SetColorTexture(1, 1, 1, 0.08); button.hl:SetAllPoints(button)

  panel = CreateFrame("Frame", "WayfinderPanel", host)
  panel:SetFrameStrata("HIGH")
  panel:SetPoint("TOPRIGHT", button, "BOTTOMRIGHT", 0, -4)
  panel:SetSize(210, 16 + (#WF.KINDS + 1) * ROW + 6 + 52)
  panel.bg = tex(panel, "BACKGROUND", C.bg); panel.bg:SetAllPoints(panel)
  edges(panel, C.edge)
  panel:EnableMouse(true)
  panel:Hide()
  panel.rows = {}
  for i, k in ipairs(WF.KINDS) do
    local r = CreateFrame("Button", "WayfinderRow" .. i, panel)
    r:SetSize(194, ROW)
    r:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -8 - (i - 1) * ROW)
    r.box = tex(r, "ARTWORK", { 0.16, 0.16, 0.19, 1 }); r.box:SetSize(14, 14); r.box:SetPoint("LEFT", r, "LEFT", 2, 0)
    r.tick = tex(r, "OVERLAY", C.gold); r.tick:SetSize(8, 8); r.tick:SetPoint("CENTER", r.box, "CENTER", 0, 0)
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(16, 16); r.icon:SetPoint("LEFT", r.box, "RIGHT", 8, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local _, classToken = UnitClass("player")
    r.icon:SetTexture(k.icon or ("Interface\\Icons\\" .. (WF.CLASS_ICON[classToken] or "INV_Misc_Book_11")))
    r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); r.text:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
    r.text:SetText(k.label)
    r.hl = r:CreateTexture(nil, "HIGHLIGHT"); r.hl:SetColorTexture(1, 1, 1, 0.06); r.hl:SetAllPoints(r)
    r:SetScript("OnClick", function()
      local db = WF.DB()
      db.show[k.id] = not db.show[k.id]
      WF.PanelRefresh(); WF.Refresh()
    end)
    r:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:SetText(k.label, 1, 0.82, 0); GameTooltip:AddLine(k.why, 1, 1, 1, true); GameTooltip:Show() end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r.kind = k
    panel.rows[i] = r
  end
  -- below a thin divider: the sharper map art (not a kind of place, so it sits apart)
  local div = tex(panel, "ARTWORK", { C.edge[1], C.edge[2], C.edge[3], 0.6 })
  div:SetHeight(1); div:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, -8 - #WF.KINDS * ROW - 3); div:SetPoint("RIGHT", panel, "RIGHT", -10, 0)
  local r = CreateFrame("Button", "WayfinderRowSharp", panel)
  r:SetSize(194, ROW)
  r:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -8 - #WF.KINDS * ROW - 6)
  r.box = tex(r, "ARTWORK", { 0.16, 0.16, 0.19, 1 }); r.box:SetSize(14, 14); r.box:SetPoint("LEFT", r, "LEFT", 2, 0)
  r.tick = tex(r, "OVERLAY", C.gold); r.tick:SetSize(8, 8); r.tick:SetPoint("CENTER", r.box, "CENTER", 0, 0)
  r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(16, 16); r.icon:SetPoint("LEFT", r.box, "RIGHT", 8, 0)
  r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92); r.icon:SetTexture("Interface\\Icons\\INV_Misc_Spyglass_03")
  r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); r.text:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
  r.text:SetText("Sharper map art")
  r.hl = r:CreateTexture(nil, "HIGHLIGHT"); r.hl:SetColorTexture(1, 1, 1, 0.06); r.hl:SetAllPoints(r)
  r:SetScript("OnClick", function() local db = WF.DB(); db.sharp = not db.sharp; WF.PanelRefresh(); WF.Refresh() end)
  r:SetScript("OnEnter", function(self)
    local n = 0; for _ in pairs(WF.ART or {}) do n = n + 1 end
    GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:SetText("Sharper map art", 1, 0.82, 0)
    GameTooltip:AddLine(n > 0 and (n .. (n == 1 and " map has" or " maps have") .. " a sharper picture, made on your PC from your own game files.") or "No sharper maps made yet.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  r:SetScript("OnLeave", function() GameTooltip:Hide() end)
  panel.sharp = r
  panel.note = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  panel.note:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, -12 - (#WF.KINDS + 1) * ROW - 6)
  panel.note:SetWidth(190); panel.note:SetJustifyH("LEFT")
  panel.note:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
  button:SetScript("OnClick", function() panel:SetShown(not panel:IsShown()); WF.PanelRefresh() end)
end

function WF.PanelRefresh()
  build()
  if not panel then return end
  local db = WF.DB()
  for _, r in ipairs(panel.rows) do
    local on = db.show[r.kind.id]
    r.tick:SetShown(on)
    r.text:SetTextColor(on and C.text[1] or C.dim[1], on and C.text[2] or C.dim[2], on and C.text[3] or C.dim[3])
    r.icon:SetDesaturated(not on); r.icon:SetAlpha(on and 1 or 0.55)
  end
  local on = db.sharp ~= false and next(WF.ART or {}) ~= nil
  local sr = panel.sharp
  sr.tick:SetShown(db.sharp ~= false)
  sr.text:SetTextColor(on and C.text[1] or C.dim[1], on and C.text[2] or C.dim[2], on and C.text[3] or C.dim[3])
  sr.icon:SetDesaturated(not on); sr.icon:SetAlpha(on and 1 or 0.55)
  if WF.noData then panel.note:SetText("No place list: Wayfinder reads it from QuestieDB, which comes with Questie.")
  elseif not WF.ready then panel.note:SetText("Reading places...")
  else panel.note:SetText("Click a place on the map to draw a line to it. Places close together share one icon.") end
end

-- built by WF.Attach once the world map exists
