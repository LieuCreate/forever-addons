-- BarPlan: HUD.lua
-- An on-screen view of your 12 keys: a tight grid of the system's three groups (1 2 3 4 / Q E R F / Z X C V), or,
-- with /bp hud keyboard, laid out like they sit around WASD. Each key shows what it does right now
-- (icon, with its name underneath), switches to the Shift, Ctrl or Alt layer while you hold that key, follows the
-- Stealth bar, shows cooldowns, range and energy, lights a key up when you press it, and names the last thing you
-- pressed. Keys you haven't learned yet show the plan's ability faintly with the level it comes at.
-- Display only (no secure frames), so it works in combat.

local BP = BarPlan
local CAP, ICON = 36, 30                 -- the key, and its icon
local STEP, ROW = 52, 58                  -- column pitch (the width a name may use; set per layout) and row pitch
local HEAD, FOOT = 22, 26
local MEDIA = "Interface\\AddOns\\BarPlan\\Media\\"
-- Two layouts. grid (default): the three groups of the 12-key system in rows, nothing wasted. keyboard: where each
-- key really sits around W A S D (shown faint), with combo points in the free corner.
local LAYOUTS = {
  grid = { cols = 4, rows = 3, comboHead = true, step = 52,   -- room for two 10-letter names side by side in the game's wide font
    pos = { ["1"] = { 0, 0 }, ["2"] = { 1, 0 }, ["3"] = { 2, 0 }, ["4"] = { 3, 0 }, Q = { 0, 1 }, E = { 1, 1 }, R = { 2, 1 }, F = { 3, 1 },
      Z = { 0, 2 }, X = { 1, 2 }, C = { 2, 2 }, V = { 3, 2 } }, ghost = {} },
  keyboard = { cols = 5.25, rows = 4, step = 48,
    pos = { ["1"] = { 0, 0 }, ["2"] = { 1, 0 }, ["3"] = { 2, 0 }, ["4"] = { 3, 0 }, Q = { 0.5, 1 }, E = { 2.5, 1 }, R = { 3.5, 1 }, F = { 3.75, 2 },
      Z = { 1.25, 3 }, X = { 2.25, 3 }, C = { 3.25, 3 }, V = { 4.25, 3 } },
    ghost = { W = { 1.5, 1 }, A = { 0.75, 2 }, S = { 1.75, 2 }, D = { 2.75, 2 } } },
}
local PIPS = 50      -- room for the combo pips (and a margin) at the right end of the tab bar (grid layout)
local LAYERS = { { id = "main", tag = "Keys", mod = "" }, { id = "shift", tag = "Shift", mod = "Shift-" }, { id = "ctrl", tag = "Ctrl", mod = "Ctrl-" }, { id = "alt", tag = "Alt", mod = "Alt-" } }
-- Names are written out in full at one size (8.5 px), wrapping onto a second line when needed. Only names with a
-- word too long for the column are changed.
local SHORT = { ["Rapid Regeneration"] = "Rapid Regen", ["Minor Healing Potion"] = "Healing Potion", ["Hearthstone"] = "Hearth" }
local function short(n)
  if not n or n == "" then return "" end
  return SHORT[n] or (BP.SHORT and BP.SHORT[n]) or n
end
local FONTFILE = GameFontHighlightSmall and GameFontHighlightSmall.GetFont and GameFontHighlightSmall:GetFont()
local function setName(b, n)
  n = short(n)
  b.nm:SetText(n)
  if FONTFILE then b.nm:SetFont(FONTFILE, 8.5, "") end   -- 8.5 px leaves a gap between two 10-letter neighbours
  if b.nm.SetWordWrap then b.nm:SetWordWrap(true) end
  if b.nm.SetMaxLines then b.nm:SetMaxLines(2) end
end
BP.HUDShort = short

local hud = CreateFrame("Frame", "BarPlanHUD", UIParent)
hud:SetSize(204, 260)   -- set properly by applyLayout
hud:SetFrameStrata("LOW")
hud:SetClampedToScreen(true)
hud:SetMovable(true)
hud:Hide()
BP.hud = hud
-- a dark backing so labels read over a bright path or snow (set dark: the player's screen lifts dark colours)
hud.bg = hud:CreateTexture(nil, "BACKGROUND", nil, -8); hud.bg:SetAllPoints(hud); hud.bg:SetColorTexture(0.01, 0.012, 0.016, 0.66)
local function edge(parent, a, b, horiz, c, layer, thick)
  local t = parent:CreateTexture(nil, layer or "BORDER"); t:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
  t:SetPoint(a, parent, a, 0, 0); t:SetPoint(b, parent, b, 0, 0)
  if horiz then t:SetHeight(thick or 1) else t:SetWidth(thick or 1) end
  return t
end
local function frame4(parent, c, layer, thick)   -- four edges, returned so they can fade together
  return { edge(parent, "TOPLEFT", "TOPRIGHT", true, c, layer, thick), edge(parent, "BOTTOMLEFT", "BOTTOMRIGHT", true, c, layer, thick),
    edge(parent, "TOPLEFT", "BOTTOMLEFT", false, c, layer, thick), edge(parent, "TOPRIGHT", "BOTTOMRIGHT", false, c, layer, thick) }
end
frame4(hud, { 0.52, 0.40, 0.22, 0.85 })

-- header: drag to move; one tab per layer, the one you're looking at is filled bronze
local grip = CreateFrame("Frame", "BarPlanHUDGrip", hud)
grip:SetPoint("TOPLEFT", hud, "TOPLEFT", 0, 0)
grip:SetPoint("TOPRIGHT", hud, "TOPRIGHT", 0, 0)
grip:SetHeight(HEAD)
grip:EnableMouse(true)
grip:RegisterForDrag("LeftButton")
grip:SetScript("OnDragStart", function() if not BP.DB().hudLocked then hud:StartMoving() end end)
grip:SetScript("OnDragStop", function()
  hud:StopMovingOrSizing()
  local p, _, rp, x, y = hud:GetPoint()
  BP.DB().hudPos = { p, rp, x, y }
end)
edge(grip, "BOTTOMLEFT", "BOTTOMRIGHT", true, { 0.52, 0.40, 0.22, 0.45 })
hud.tabs = {}
for n, L in ipairs(LAYERS) do
  local fill = grip:CreateTexture(nil, "ARTWORK")
  fill:SetTexture(MEDIA .. "pill"); fill:SetVertexColor(0.56, 0.41, 0.17, 1)   -- the active tab: a bevelled gold-bronze pill (its own wide texture, so the ends stay round)
  local t = grip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  t:SetPoint("CENTER", fill, "CENTER", 0, 0)
  if FONTFILE then t:SetFont(FONTFILE, 9, "") end
  t:SetText(L.tag)
  hud.tabs[L.id] = { fill = fill, text = t, rim = fill }
end
hud.tags = {}
for _, L in ipairs(LAYERS) do hud.tags[L.id] = hud.tabs[L.id].text end

local TOP = HEAD + 4
local function cell(col, row) return 6 + col * STEP + (STEP - CAP) / 2, -TOP - row * ROW end
local LAYOUT
local FONT = GameFontHighlightSmall and GameFontHighlightSmall.GetFont and GameFontHighlightSmall:GetFont()

local function tooltip(self)
  if not self.slot then return end
  GameTooltip:SetOwner(self, "ANCHOR_TOP")
  if HasAction(self.slot) then
    if not pcall(GameTooltip.SetAction, GameTooltip, self.slot) then GameTooltip:SetText(self.full or "") end
    if self.mine and self.planName then GameTooltip:AddLine("Your own button. The plan has " .. self.planName .. " here (/bp).", 1, 0.6, 0.2, true) end
  elseif self.planName then
    GameTooltip:SetText(self.planName)
    GameTooltip:AddLine(self.planWhen or "", 0.8, 0.8, 0.8, true)
  else return end
  GameTooltip:Show()
end

hud.caps = {}
for i, key in ipairs(BP.KEYS) do
  local b = CreateFrame("Frame", "BarPlanHUDKey" .. i, hud)
  b:SetSize(CAP, CAP)
  b.plate = b:CreateTexture(nil, "BACKGROUND"); b.plate:SetAllPoints(b); b.plate:SetTexture(MEDIA .. "keycap")
  b.plate:SetVertexColor(0.17, 0.18, 0.22, 0.95)
  b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetSize(ICON, ICON); b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
  b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  b.cd = CreateFrame("Cooldown", "BarPlanHUDKey" .. i .. "Cooldown", b, "CooldownFrameTemplate")
  b.cd:SetAllPoints(b.icon)
  if b.cd.SetHideCountdownNumbers then b.cd:SetHideCountdownNumbers(false) end
  if b.cd.SetDrawEdge then b.cd:SetDrawEdge(true) end
  if b.cd.SetCountdownFont then pcall(b.cd.SetCountdownFont, b.cd, "NumberFontNormalSmall") end   -- a smaller outlined number that clears the key letter   -- the bright moving edge makes a cooldown read even on dark icons
  -- labels above the cooldown sweep: the key in the corner (outlined, like the game's own bars), the press glow,
  -- the trace left on the last key pressed, and an orange dot when the button is your own rather than the plan's
  b.over = CreateFrame("Frame", "BarPlanHUDKey" .. i .. "Labels", b)
  b.over:SetAllPoints(b)
  local lvl = b.cd.GetFrameLevel and b.cd:GetFrameLevel()
  if type(lvl) == "number" then b.over:SetFrameLevel(lvl + 2) end
  b.keybg = b.over:CreateTexture(nil, "ARTWORK"); b.keybg:SetColorTexture(0, 0, 0, 0.62); b.keybg:SetSize(12, 12); b.keybg:SetPoint("TOPRIGHT", b.icon, "TOPRIGHT", 0, 0)
  b.key = b.over:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.key:SetPoint("CENTER", b.keybg, "CENTER", 0, 0); b.key:SetText(key)
  if FONT then b.key:SetFont(FONT, 10, "OUTLINE") end
  b.lv = b.over:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.lv:SetPoint("CENTER", b.icon, "CENTER", 0, -2)
  b.mineDot = b.over:CreateTexture(nil, "OVERLAY"); b.mineDot:SetColorTexture(1, 0.55, 0.12, 1); b.mineDot:SetSize(6, 6); b.mineDot:SetPoint("BOTTOMLEFT", b.icon, "BOTTOMLEFT", 2, 2)
  b.glow = b.over:CreateTexture(nil, "OVERLAY", nil, 2); b.glow:SetPoint("TOPLEFT", b, "TOPLEFT", -6, 6); b.glow:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 6, -6)
  b.glow:SetTexture(MEDIA .. "keyglow"); b.glow:SetVertexColor(1, 0.82, 0.25, 1); b.glow:SetAlpha(0)
  b.edge = frame4(b.over, { 1, 1, 1, 1 }, "ARTWORK", 2)   -- a coloured rim for "too far" (red) and "low energy" (blue)
  for _, t in ipairs(b.edge) do t:Hide() end
  b.trace = frame4(b.over, { 1, 0.82, 0.25, 1 }, "OVERLAY", 2)
  for _, t in ipairs(b.trace) do t:SetAlpha(0) end
  -- the name sits under the key, on the panel, so it never covers the icon
  b.nm = hud:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.nm:SetPoint("TOP", b, "BOTTOM", 0, -2); b.nm:SetJustifyH("CENTER")
  b:EnableMouse(true)
  b:SetScript("OnEnter", tooltip)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  b.i = i
  hud.caps[i] = b
end
hud.ghosts = {}
for _, key in ipairs({ "W", "A", "S", "D" }) do   -- W A S D (keyboard layout): just faint letters, enough to find your place
  local g = CreateFrame("Frame", "BarPlanHUDMove" .. key, hud)
  g:SetSize(CAP, CAP)
  g.key = g:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); g.key:SetPoint("CENTER", g, "CENTER", 0, 0); g.key:SetText(key)
  g.key:SetTextColor(0.72, 0.74, 0.80)
  hud.ghosts[key] = g
end

-- combo points (rogues): why a finisher is grey, at a glance. A strip under the tabs (grid), or the free corner
-- right of key 4 (keyboard).
local combo = CreateFrame("Frame", "BarPlanHUDCombo", hud)
combo.label = combo:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
if FONTFILE then combo.label:SetFont(FONTFILE, 9, "") end
combo.label:SetText("Combo"); combo.label:SetTextColor(0.95, 0.80, 0.46)
combo.pips = {}
for k = 1, 5 do combo.pips[k] = combo:CreateTexture(nil, "ARTWORK") end
combo:EnableMouse(true)
combo:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Combo points"); GameTooltip:AddLine("Finishers (Eviscerate, Ferocious Bite, Rip...) need at least one.", 0.8, 0.8, 0.8, true); GameTooltip:Show() end)
combo:SetScript("OnLeave", function() GameTooltip:Hide() end)
local function comboUpdate()
  if not UnitClass then combo:Hide(); return end
  local _, cls = UnitClass("player")   -- not "UnitClass and UnitClass(...)": that keeps only the first value
  local off = 0
  if cls == "DRUID" then   -- combo points only matter in Cat Form (pages 1 and 2)
    local get = (C_ActionBar and C_ActionBar.GetBonusBarOffset) or GetBonusBarOffset
    local okO, o = pcall(get or function() return 0 end); off = okO and type(o) == "number" and o or 0
  end
  if cls ~= "ROGUE" and not (cls == "DRUID" and (off == 1 or off == 2)) then combo:Hide(); return end
  local ok = pcall(function()
    local n = UnitPower("player", (Enum and Enum.PowerType and Enum.PowerType.ComboPoints) or 4)
    if n == nil and GetComboPoints then n = GetComboPoints("player", "target") end
    for k = 1, 5 do
      if k <= (n or 0) then combo.pips[k]:SetColorTexture(1, 0.42, 0.12, 1) else combo.pips[k]:SetColorTexture(0.22, 0.22, 0.25, 1) end
    end
  end)
  combo:SetShown(ok)   -- a secret value in combat: hide the row rather than guess
end
hud.combo = combo

-- footer: what you last pressed ("Shift-3  Berserking"), or a hint while nothing has been pressed
local foot = CreateFrame("Frame", "BarPlanHUDFoot", hud)
foot:SetPoint("BOTTOMLEFT", hud, "BOTTOMLEFT", 0, 0); foot:SetPoint("BOTTOMRIGHT", hud, "BOTTOMRIGHT", 0, 0); foot:SetHeight(FOOT)
edge(foot, "TOPLEFT", "TOPRIGHT", true, { 0.52, 0.40, 0.22, 0.45 })
foot.icon = foot:CreateTexture(nil, "ARTWORK"); foot.icon:SetSize(18, 18); foot.icon:SetPoint("LEFT", foot, "LEFT", 8, 0); foot.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
foot.keybg = foot:CreateTexture(nil, "ARTWORK"); foot.keybg:SetTexture(MEDIA .. "pill"); foot.keybg:SetVertexColor(0.24, 0.25, 0.30, 1); foot.keybg:SetHeight(16); foot.keybg:SetPoint("LEFT", foot.icon, "RIGHT", 6, 0)   -- a small keycap, like the keys
foot.key = foot:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); foot.key:SetPoint("CENTER", foot.keybg, "CENTER", 0, 0)
foot.name = foot:CreateFontString(nil, "OVERLAY", "GameFontNormal"); foot.name:SetPoint("LEFT", foot.keybg, "RIGHT", 7, 0); foot.name:SetJustifyH("LEFT")
foot.hint = foot:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); foot.hint:SetPoint("CENTER", foot, "CENTER", 0, 0)
foot.hint:SetTextColor(0.80, 0.82, 0.86); foot.hint:SetJustifyH("CENTER")
if FONTFILE then foot.hint:SetFont(FONTFILE, 9, "") end
hud.foot = foot
local HINT = "Hold Shift, Ctrl or Alt for more keys"
local function swatch(r, g, b) return ("|TInterface\\Buttons\\WHITE8X8:8:8:0:0:8:8:0:8:0:8:%d:%d:%d|t"):format(r, g, b) end
local LEGEND = swatch(255, 60, 60) .. " too far     " .. swatch(92, 132, 255) .. " low energy\n" .. swatch(120, 120, 124) .. " not now     " ..
  "|TInterface\\Icons\\INV_Misc_PocketWatch_01:10:10|t cooling down"
local CAMHINT = "|cff7fd4ffCamera locked|r to the mouse:\ntap right-click to free the cursor"
local DOT = "|cffff8c1fOrange dot|r: your own button,\nnot the plan (type /bp)"

-- place everything for a layout ("grid" or "keyboard"); runs at load and again at login with your saved choice
local function applyLayout(kind)
  local L = LAYOUTS[kind] or LAYOUTS.grid
  LAYOUT = kind
  STEP = L.step
  local w = 6 + L.cols * STEP + 6
  TOP = HEAD + 4
  hud:SetSize(w, TOP + (L.rows - 1) * ROW + CAP + 22 + 3 + FOOT)
  local tabw = (w - 12 - (L.comboHead and PIPS or 0)) / 4
  hud.tabw = tabw
  for n, Lr in ipairs(LAYERS) do
    local f = hud.tabs[Lr.id].fill
    f:ClearAllPoints(); f:SetSize(tabw - 6, HEAD - 8); f:SetPoint("CENTER", grip, "LEFT", 6 + (n - 0.5) * tabw, 0)
  end
  for i, key in ipairs(BP.KEYS) do
    local p = L.pos[key]; local b = hud.caps[i]
    b:ClearAllPoints(); b:SetPoint("TOPLEFT", hud, "TOPLEFT", cell(p[1], p[2])); b.nm:SetWidth(STEP - 4)   -- 4 px clear between neighbours' names
  end
  for key, g in pairs(hud.ghosts) do
    local p = L.ghost[key]
    if p then g:ClearAllPoints(); g:SetPoint("TOPLEFT", hud, "TOPLEFT", cell(p[1], p[2])); g:Show() else g:Hide() end
  end
  combo:ClearAllPoints(); combo.label:ClearAllPoints()
  if L.comboHead then   -- five pips at the right end of the tab bar; hover for the words
    combo:SetSize(43, HEAD - 6); combo:SetPoint("RIGHT", grip, "RIGHT", -9, 0)
    combo.label:Hide()
    for k, t in ipairs(combo.pips) do t:ClearAllPoints(); t:SetSize(7, 7); t:SetPoint("LEFT", combo, "LEFT", (k - 1) * 9, 0) end
  else
    combo.label:Show()
    combo:SetSize(STEP * 1.25 - 4, CAP); combo:SetPoint("TOPLEFT", hud, "TOPLEFT", 6 + 4 * STEP + 2, -TOP)
    combo.label:SetPoint("TOP", combo, "BOTTOM", 0, -2)
    for k, t in ipairs(combo.pips) do t:ClearAllPoints(); t:SetSize(8, 8); t:SetPoint("TOPLEFT", combo, "TOPLEFT", (STEP * 1.25 - 4 - 48) / 2 + (k - 1) * 10, -(CAP - 8) / 2) end
  end
  foot.hint:SetWidth(w - 8)
end
BP.HUDLayout = function(kind) applyLayout(kind); if BP.HUDRefresh then BP.HUDRefresh() end end
applyLayout("grid")
local HOLD, FADE = 1.6, 0.6
local lastCap
local flashing = {}
local function footShow(alpha)
  local on = alpha > 0
  foot.icon:SetShown(on); foot.keybg:SetShown(on); foot.key:SetShown(on); foot.name:SetShown(on); foot.hint:SetShown(not on)
  foot.icon:SetAlpha(alpha); foot.keybg:SetAlpha(alpha); foot.key:SetAlpha(alpha); foot.name:SetAlpha(alpha)
  if lastCap then
    for _, t in ipairs(lastCap.trace) do t:SetAlpha(on and 0.85 * alpha or 0) end
    if not flashing[lastCap] then lastCap.glow:SetAlpha(on and 0.4 * alpha or 0) end
  end
  if not on then lastCap = nil end
end
footShow(0)

-- ---------------------------------------------------------------- which layer, which slots
local function layerNow()
  if IsAltKeyDown and IsAltKeyDown() then return 4 end
  if IsControlKeyDown and IsControlKeyDown() then return 3 end
  if IsShiftKeyDown and IsShiftKeyDown() then return 2 end
  return 1
end
local function mainFirst()   -- Stealth, stances and forms page the main bar: bonus bar 1 = slots 73-84, 2 = 85-96...
  local get = (C_ActionBar and C_ActionBar.GetBonusBarOffset) or GetBonusBarOffset
  local ok, off = pcall(get or function() return 0 end)
  if ok and type(off) == "number" and off > 0 then return BP.PageFirst(off), off end
  return 1, nil
end
local function slotFor(layer, i)
  if layer == 1 then local first = mainFirst(); return first + i - 1 end
  return BP.BARS[layer].first + i - 1
end
local function planEntry(layer, i, stealthed)
  local plan = BP.Plan()
  if not plan then return nil end
  if layer == 1 and stealthed then
    local pg = BP.PageFor(plan, stealthed)
    if not pg then return nil end
    return pg.bar[i] or (pg.copy ~= false and plan.bars.main[i]) or nil
  end
  local list = plan.bars[LAYERS[layer].id]
  return list and list[i]
end

-- returns the name, and the poison key when it's one of BarPlan's poison macros
local function actionName(slot)
  local ok, n, key = pcall(function()
    local kind, id = GetActionInfo(slot)
    if kind == "macro" then id = BP.MacroOnSlot(slot, id) or id end   -- Forever: find the macro by its name
    if kind == "spell" then return (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)) or (GetSpellInfo and GetSpellInfo(id)) end
    if kind == "item" then return (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or (GetItemInfo and GetItemInfo(id)) end
    if kind == "macro" and BP.poisonByMacro and BP.poisonByMacro[id] then local k = BP.poisonByMacro[id]; return BP.ITEMS[k].name, k end
    if kind == "macro" then   -- the spell it casts right now (a weapon key says Ambush with a dagger, Garrote without)
      local sid = GetMacroSpell and GetMacroSpell(id)
      local sn = sid and ((C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(sid)) or (GetSpellInfo and GetSpellInfo(sid)))
      if sn == "Pick Pocket" then   -- an opener key that picks first: name the opener
        local b = GetMacroBody and GetMacroBody(id) or ""
        local last = b:match(".*\n/cast ([^\n]+)")
        if last then sn = (SecureCmdOptionParse and SecureCmdOptionParse(last)) or last:match("([^;%]]+)$"):gsub("^%s+", "") end
      end
      return sn or (GetMacroInfo and (GetMacroInfo(id))) or (GetActionText and GetActionText(slot))
    end
    return GetActionText and GetActionText(slot)
  end)
  if not ok then return nil end
  return n, key
end
local HAND = { [16] = "main", [17] = "off" }

-- Cooldowns, usability and range may be secret values in combat on the 12.0-based client: pass them straight to the
-- game's own widgets and never test them in Lua; if a call errors, show the key plain.
local function setCooldown(b, slot)
  b.cdEnd = nil
  local ok = pcall(function()
    local start, dur = GetActionCooldown(slot)
    b.cd:SetCooldown(start or 0, dur or 0)
    if dur and dur > 1.6 then b.cdEnd = start + dur end   -- a real cooldown, not the global one (errors when secret: then no dimming)
  end)
  if not ok then b.cd:Hide() end
end
-- the four states, each its own look (the same colours as the game's own bars)
-- a light tint keeps the icon art readable; the coloured rim carries the state
local LOOK = {
  ready    = { 1, 1, 1, 1, false, { 1, 1, 1 } },
  cooldown = { 0.50, 0.50, 0.50, 1, false, { 1, 1, 1 } },       -- half as bright under the game's sweep and number (still in colour: grey keys are the ones that lose it)
  range    = { 1, 0.72, 0.72, 1, false, { 1, 1, 1 }, { 1, 0.22, 0.22 } },     -- red: too far away (the rim says it; the art stays readable)
  energy   = { 0.74, 0.80, 1, 1, false, { 1, 1, 1 }, { 0.36, 0.52, 1 } },     -- blue: not enough energy yet
  unusable = { 0.30, 0.30, 0.30, 0.60, true, { 0.70, 0.70, 0.70 }, { 0.62, 0.62, 0.66 } },  -- grey: can't use it now (no colour, very dark, light grey frame)
}
local function stateOf(slot)
  local ok, st = pcall(function()
    local usable, noPower = IsUsableAction(slot)
    if not usable then return noPower and "energy" or "unusable" end
    if IsActionInRange and IsActionInRange(slot) == false then return "range" end
    return "ready"
  end)
  return ok and st or "ready"
end
local function setState(b, slot)
  local s = stateOf(slot)
  if b.cdEnd and GetTime() < b.cdEnd then s = "cooldown" elseif b.cdEnd then b.cdEnd = nil end
  local L = LOOK[s]
  b.state = s
  b.icon:SetVertexColor(L[1], L[2], L[3]); b.icon:SetAlpha(L[4]); b.icon:SetDesaturated(L[5])
  b.key:SetTextColor(L[6][1], L[6][2], L[6][3])
  for _, t in ipairs(b.edge) do
    if L[7] then t:SetColorTexture(L[7][1], L[7][2], L[7][3], 1); t:Show() else t:Hide() end
  end
end

function BP.HUDRefresh()
  if not hud:IsShown() then return end
  local layer = hud.forced or layerNow()
  hud.layer = layer
  local _, stealthed = mainFirst()
  for n, L in ipairs(LAYERS) do
    local tab = hud.tabs[L.id]
    tab.fill:SetShown(n == layer); tab.rim:SetShown(n == layer)
    if n == layer then tab.text:SetTextColor(1, 0.92, 0.70) else tab.text:SetTextColor(0.80, 0.82, 0.86) end
  end
  local pg = stealthed and BP.PageFor(BP.Plan(), stealthed)
  hud.tabs.main.text:SetText(pg and (pg.tab or pg.label) or (stealthed and "Form") or "Keys")
  for _, L in ipairs(LAYERS) do   -- the active tab's pill fits its word ("Stealth" is wider than a tab slot)
    local tab = hud.tabs[L.id]
    tab.fill:SetWidth(math.max(hud.tabw - 6, (tab.text:GetStringWidth() or 0) + 12))
  end
  local names, anyMine = BP.DB().hudNames ~= false, false
  for i, b in ipairs(hud.caps) do
    local slot = slotFor(layer, i)
    b.slot = slot
    local e = planEntry(layer, i, stealthed)
    b.planName = e and (e.spell and (type(e.spell) == "table" and e.spell[1] or e.spell) or (e.item and BP.ITEMS[e.item] and BP.ITEMS[e.item].name) or e.note) or nil
    local tex = HasAction(slot) and GetActionTexture(slot) or nil
    b.key:SetText(BP.KEYS[i]); b.lv:Hide(); b.mineDot:Hide(); b.mine = nil
    if tex then
      b.icon:SetTexture(tex); b.icon:Show()
      local n, pkey = actionName(slot)
      b.full = n or ""
      if pkey then   -- a poison key says where the next press goes: "Instant: main"
        local hand = HAND[BP.poisonHand[pkey] or 16]
        b.full = b.full .. " (" .. hand .. " hand)"
        setName(b, BP.POISON_LABEL[pkey] .. ": " .. hand)
      else
        setName(b, b.full)
      end
      b.nm:SetTextColor(0.92, 0.92, 0.92); b.nm:SetShown(names and b.full ~= "")
      b.plate:SetVertexColor(0.17, 0.18, 0.22, 0.95)
      local st = e and BP.SlotState(slot, e)
      if st == "mine" then b.mine = true; b.mineDot:Show(); anyMine = true end
      setCooldown(b, slot); setState(b, slot)
    elseif e and (e.spell or e.note or e.item) then
      -- not learned (or not in your bags) yet: the plan's ability, faint, with when it arrives
      b.full = nil; b.cd:Hide(); b.state = "planned"
      b.icon:SetTexture("Interface\\Icons\\" .. (e.icon or (e.item and BP.ITEMS[e.item] and BP.ITEMS[e.item].icon) or "INV_Misc_QuestionMark"))
      b.icon:Show(); b.icon:SetDesaturated(true); b.icon:SetVertexColor(1, 1, 1); b.icon:SetAlpha(0.28)
      local when = e.spell and (e.lv == "T" and "Talent" or ("Lv " .. tostring(e.lv or "?"))) or (e.item and "Buy" or "Drag")
      b.planWhen = e.spell and (e.lv == "T" and "Comes from a talent." or ("You learn it at level " .. tostring(e.lv) .. ".")) or (e.why or "")
      b.lv:SetText(when); b.lv:SetTextColor(0.90, 0.86, 0.74); b.lv:Show()
      setName(b, b.planName); b.nm:SetTextColor(0.78, 0.78, 0.80); b.nm:SetShown(names)
      for _, t in ipairs(b.edge) do t:Hide() end
      b.key:SetTextColor(0.66, 0.66, 0.66)
      b.plate:SetVertexColor(0.09, 0.095, 0.11, 0.95)
    else
      b.icon:Hide(); b.cd:Hide(); b.full = nil; b.state = "empty"
      b.nm:SetText("free"); b.nm:SetTextColor(0.72, 0.72, 0.74); b.nm:SetShown(names)   -- the plan leaves this key free on purpose
      for _, t in ipairs(b.edge) do t:Hide() end
      b.key:SetTextColor(0.62, 0.62, 0.62)
      b.plate:SetVertexColor(0.30, 0.32, 0.36, 0.16)   -- a key the plan leaves free: a faint outline, not a black slab
    end
  end
  hud.anyMine = anyMine
  comboUpdate()
  BP.HUDHint()
end
-- the footer line while nothing was just pressed: in a fight, what the colours mean; otherwise the orange dot if any
-- key has one, else how to see the other layers
-- In a fight it takes turns (every 4 s) between the colours and the orange dot, so neither goes unexplained.
local hintN, hintT = 1, 0
function BP.HUDHint()
  local fight = hud.fight or (InCombatLockdown and InCombatLockdown())
  local list = fight and { LEGEND, hud.anyMine and DOT or nil } or { hud.anyMine and DOT or HINT }
  if BP.cam and BP.cam.locked then table.insert(list, 1, CAMHINT) end
  if hintN > #list then hintN = 1 end
  foot.hint:SetText(list[hintN])
  hud.hints = #list
end

-- a pressed key lights up (full for a moment, then fades), keeps a gold outline, and the footer names it
local footT
local GLOW_FULL, GLOW_END = 0.15, 0.6
local IDLE, FADED = 6, 0.45
local function flash(layer, i)
  if layer ~= (hud.layer or 1) then hud.forced = layer; BP.HUDRefresh(); hud.forced = nil end
  local b = hud.caps[i]
  if not b then return end
  b.glow:SetAlpha(1)
  flashing[b] = 0
  hud.idleT = 0
  if b.slot and b.full then
    if lastCap and lastCap ~= b then
      for _, t in ipairs(lastCap.trace) do t:SetAlpha(0) end
      if not flashing[lastCap] then lastCap.glow:SetAlpha(0) end
    end
    lastCap = b
    foot.icon:SetTexture(GetActionTexture(b.slot))
    foot.key:SetText(LAYERS[layer].mod .. BP.KEYS[i])
    foot.keybg:SetWidth(foot.key:GetStringWidth() + 10)
    foot.name:SetText(b.full ~= "" and b.full or "?")
    footT = 0; footShow(1)
  end
end
local tick = 0
hud:SetScript("OnUpdate", function(self, dt)
  for b, t in pairs(flashing) do
    t = t + dt
    local rest = (b == lastCap and footT) and 0.4 or 0   -- the last key keeps a soft glow while the footer names it
    if t >= GLOW_END then b.glow:SetAlpha(rest); flashing[b] = nil
    else b.glow:SetAlpha(math.max(rest, t <= GLOW_FULL and 1 or 1 - (t - GLOW_FULL) / (GLOW_END - GLOW_FULL))); flashing[b] = t end
  end
  if footT then
    footT = footT + dt
    if footT >= HOLD + FADE then footT = nil; footShow(0)
    elseif footT > HOLD then footShow(1 - (footT - HOLD) / FADE) end
  end
  tick = tick + dt
  if tick > 0.2 then   -- range, energy and combo points change as you move and fight: re-check five times a second
    tick = 0
    for _, b in ipairs(hud.caps) do if b.full then setState(b, b.slot) end end
    comboUpdate()
  end
  -- out of a fight and with nothing pressed for a while, the panel fades back so it hides less of the world
  hud.idleT = (hud.idleT or 0) + dt
  local busy = hud.fight or footT or (hud.layer or 1) > 1
  if busy then hud.idleT = 0 end
  local want = (BP.DB().hudFade ~= false and hud.idleT > IDLE) and FADED or 1
  local a = hud.alpha or 1
  if a ~= want then a = want < a and math.max(want, a - dt * 1.5) or math.min(want, a + dt * 6); hud.alpha = a; hud:SetAlpha(a) end
  if not footT and (hud.hints or 1) > 1 then
    hintT = hintT + dt
    if hintT > 4 then hintT = 0; hintN = hintN + 1; BP.HUDHint() end
  end
end)
BP.HUDFlash = flash

-- The game's own binding handlers run when you press a bar key: listen after them (never instead of them).
local BAR_LAYER = { MultiBarBottomLeft = 2, MultiBarBottomRight = 3, MultiBarRight = 4 }
if hooksecurefunc then
  if ActionButtonDown then hooksecurefunc("ActionButtonDown", function(id) if hud:IsShown() then flash(1, id) end end) end
  if MultiActionButtonDown then
    hooksecurefunc("MultiActionButtonDown", function(bar, id) local l = BAR_LAYER[bar]; if l and hud:IsShown() then flash(l, id) end end)
  end
end

local ev = CreateFrame("Frame", "BarPlanHUDEvents", UIParent)
for _, e in ipairs({ "PLAYER_LOGIN", "MODIFIER_STATE_CHANGED", "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_UPDATE_COOLDOWN", "ACTIONBAR_UPDATE_USABLE",
  "SPELL_UPDATE_COOLDOWN", "PLAYER_EQUIPMENT_CHANGED", "UPDATE_MACROS", "UNIT_INVENTORY_CHANGED", "UPDATE_BONUS_ACTIONBAR", "UPDATE_SHAPESHIFT_FORM", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
  "PLAYER_TARGET_CHANGED", "GET_ITEM_INFO_RECEIVED", "SPELLS_CHANGED" }) do
  pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(self, event)
  if event == "PLAYER_LOGIN" then
    local db = BP.DB()
    if db.hud == nil then db.hud = true end
    hud:ClearAllPoints()
    local p = db.hudPos
    if p then hud:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else hud:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 190) end
    if db.hudLayout == "grid" and db.hudLayoutMoved == nil then db.hudKeyboard = false end   -- kept from 2.0: someone who chose the grid keeps it
    db.hudLayoutMoved = true
    applyLayout(db.hudKeyboard ~= false and "keyboard" or "grid")
    hud:SetScale(db.hudScale or 1)
    BP.HUDShow(db.hud)
    return
  end
  if event == "PLAYER_REGEN_DISABLED" then hud.fight = true elseif event == "PLAYER_REGEN_ENABLED" then hud.fight = false end
  if event == "MODIFIER_STATE_CHANGED" or event == "PLAYER_REGEN_DISABLED" then hud.idleT = 0; hud.alpha = 1; hud:SetAlpha(1) end
  BP.HUDRefresh()
  -- after a weapon swap the game settles which spell a macro casts a moment later: look again then
  if event == "PLAYER_EQUIPMENT_CHANGED" or event == "UPDATE_MACROS" then C_Timer.After(0.3, BP.HUDRefresh); C_Timer.After(1, BP.HUDRefresh) end
end)

function BP.HUDShow(on)
  if on and BP.Plan() then hud:Show(); BP.HUDRefresh() else hud:Hide() end
end
