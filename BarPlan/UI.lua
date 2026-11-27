-- BarPlan: UI.lua
-- The window: your four bars laid out as keys (what each key does, what's coming and why), the talent plan, setup.
-- Plain frames only (no secure templates), so it opens in combat too.

local BP = BarPlan
local W, H = 896, 520
local CELL_W, CELL_H, GAP, LEFT = 58, 64, 5, 128
local ROW_H, TOP = 74, -94

local C = {
  -- fills are set dark: the player's screen shows them at about 0.07 + 1.9 x the set value (QuickWheel, 24 Nov)
  bg = { 0.012, 0.014, 0.02, 0.97 }, panel = { 0.035, 0.04, 0.05, 1 }, cell = { 0.055, 0.06, 0.075, 1 }, free = { 0.025, 0.028, 0.035, 1 },
  edge = { 0.52, 0.40, 0.22, 1 }, gold = { 1, 0.82, 0.2, 1 }, text = { 0.92, 0.92, 0.94, 1 }, dim = { 0.70, 0.71, 0.75, 1 },
  S = { 1, 0.80, 0.18, 1 }, A = { 0.78, 0.80, 0.86, 1 }, B = { 0.78, 0.52, 0.28, 1 }, mine = { 1, 0.62, 0.25, 1 },
  trees = { { 0.95, 0.60, 0.45, 1 }, { 0.55, 0.88, 0.55, 1 }, { 0.55, 0.75, 1, 1 } },
  ready = { 0.35, 0.85, 0.40, 1 }, later = { 0.80, 0.80, 0.84, 1 }, need = { 0.62, 0.78, 1, 1 },
}
-- what each key's state means, in words a new player reads (tag on the icon, legend at the bottom)
local TAG = { noitem = "none", note = "drag in", place = "ready", upgrade = "ready" }   -- your own button: the orange outline says it
local SHORT = {
  ["Eviscerate"] = "Evisc.", ["Berserking"] = "Berserk", ["Instant Poison"] = "Instant", ["Deadly Poison"] = "Deadly", ["Crippling Poison"] = "Crippling",
  ["Blade Flurry"] = "Flurry", ["Disarm Trap"] = "Disarm", ["Healthstone"] = "H.stone", ["Free Action Potion"] = "Free Act.",
  ["Slice and Dice"] = "Slice", ["Sinister Strike"] = "Sinister", ["Kidney Shot"] = "Kidney", ["Pick Pocket"] = "Pick Pocket",
  ["Adrenaline Rush"] = "Adren.", ["Expose Armor"] = "Expose", ["Healing Potion"] = "Potion",
  ["Swiftness Potion"] = "Swift", ["Rapid Regeneration"] = "Regen",
  ["Hearthstone"] = "Hearth", ["Thistle Tea"] = "Tea", ["Cheap Shot"] = "Cheap Shot",
}

local function tex(parent, layer, c)
  local t = parent:CreateTexture(nil, layer or "BACKGROUND")
  t:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
  return t
end
local function text(parent, tmpl, c, size)
  local s = parent:CreateFontString(nil, "OVERLAY", tmpl or "GameFontHighlight")
  if c then s:SetTextColor(c[1], c[2], c[3], c[4] or 1) end
  return s
end
local function edges(f, c, inset)
  local t = tex(f, "BORDER", c); t:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0); t:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0); t:SetHeight(1)
  local b = tex(f, "BORDER", c); b:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0); b:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0); b:SetHeight(1)
  local l = tex(f, "BORDER", c); l:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0); l:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0); l:SetWidth(1)
  local r = tex(f, "BORDER", c); r:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0); r:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0); r:SetWidth(1)
  return { t, b, l, r }
end
local FRIENDLY = { ATTACKTARGET = "Attack target", TARGETLASTHOSTILE = "Target last enemy", QUICKWHEEL_OPEN = "QuickWheel (hold for the wheel)", QUICKWHEEL_REPEAT = "QuickWheel repeat line", SITORSTAND = "Sit / stand", TOGGLESHEATH = "Sheathe weapon", TOGGLECHARACTER0 = "Character sheet", REPLY = "Reply to a whisper",
  TOGGLEUI = "Hide the interface", ASSISTTARGET = "Assist target", TOGGLEAUTORUN = "Auto-run", TOGGLEWORLDMAP = "World map", NAMEPLATES = "Enemy nameplates",
  TOGGLEBACKPACK = "Backpack", TOGGLEFRIENDSTAB = "Friends list", TOGGLESPELLBOOK = "Spellbook", TARGETNEARESTENEMY = "Target nearest enemy" }
local function friendly(cmd)
  if FRIENDLY[cmd] then return FRIENDLY[cmd] end
  local t = GetBindingText and GetBindingText(cmd, "BINDING_NAME_")
  if t and t ~= cmd and t ~= "" then return t end
  return (cmd:lower():gsub("^%l", string.upper))
end
local function iconPath(name) if not name then return nil end; if type(name) == "number" then return name end; return "Interface\\Icons\\" .. name end

-- a flat button: dark fill, bronze edge, gold when primary
local function flatButton(parent, label, w, primary)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, 26)
  b.fill = tex(b, "BACKGROUND", primary and { 0.36, 0.27, 0.06, 1 } or { 0.15, 0.15, 0.18, 1 }); b.fill:SetAllPoints(b)
  b.edges = edges(b, primary and C.gold or C.edge)
  b.label = text(b, "GameFontHighlight", primary and { 1, 0.9, 0.55, 1 } or C.text); b.label:SetPoint("CENTER", b, "CENTER", 0, 0); b.label:SetText(label)
  b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetColorTexture(1, 1, 1, 0.08); b.hl:SetAllPoints(b)
  function b:SetLabel(s) self.label:SetText(s) end
  function b:SetPrimary(on)   -- one gold button at a time
    self.fill:SetColorTexture(on and 0.36 or 0.15, on and 0.27 or 0.15, on and 0.06 or 0.18, 1)
    for _, e in ipairs(self.edges) do local c = on and C.gold or C.edge; e:SetColorTexture(c[1], c[2], c[3], 1) end
    if on then self.label:SetTextColor(1, 0.9, 0.55) else self.label:SetTextColor(C.text[1], C.text[2], C.text[3]) end
  end
  return b
end

-- ---------------------------------------------------------------- window
local f = CreateFrame("Frame", "BarPlanFrame", UIParent)
f:SetSize(W, H)
f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
f:SetFrameStrata("DIALOG")
f:EnableMouse(true)
f:SetMovable(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart", f.StartMoving)
f:SetScript("OnDragStop", f.StopMovingOrSizing)
f:SetClampedToScreen(true)
f:Hide()
tinsert(UISpecialFrames, "BarPlanFrame")
f.bg = tex(f, "BACKGROUND", C.bg); f.bg:SetAllPoints(f)
edges(f, C.edge)

f.title = text(f, "GameFontNormalLarge", C.gold); f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -14); f.title:SetText("BarPlan")
f.subtitle = text(f, "GameFontHighlightSmall", C.dim); f.subtitle:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -4); f.subtitle:SetWidth(500); f.subtitle:SetJustifyH("LEFT"); f.subtitle:SetWordWrap(false)
f.close = CreateFrame("Button", "BarPlanClose", f, "UIPanelCloseButton"); f.close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)

-- spec picker: one button per plan for your class, next to the title. The gold one is in use.
f.specs = {}
local function shortName(p) return (p.name:gsub("%s+%a+$", "")) end   -- "Arms Warrior" -> "Arms"
for i = 1, 3 do
  local b = flatButton(f, "", 96)
  b:SetHeight(20)
  b:SetPoint("TOPLEFT", f, "TOPLEFT", 104 + (i - 1) * 102, -9)
  b:SetScript("OnClick", function(self)
    if not self.id then return end
    if InCombatLockdown and InCombatLockdown() then BP.Say("change plans after this fight."); return end
    local s = BP.SetSpec(self.id)
    if s then BP.Say("now using the " .. s.name .. " plan.") end
    BP.Refresh()
  end)
  b:Hide()
  f.specs[i] = b
end
function BP.PaintSpecs()
  local specs, cur = BP.Specs(), BP.Plan()
  for i, b in ipairs(f.specs) do
    local p = specs[i]
    b.id = p and p.id
    if p then b:SetLabel(shortName(p)); b:SetPrimary(p == cur); b:Show() else b:Hide() end
  end
end

-- tabs
f.tabs, f.pages = {}, {}
local function selectTab(id)
  f.tab = id
  for k, t in pairs(f.tabs) do
    local on = k == id
    t.label:SetTextColor(on and C.gold[1] or C.dim[1], on and C.gold[2] or C.dim[2], on and C.gold[3] or C.dim[3])
    t.line:SetShown(on)
    f.pages[k]:SetShown(on)
  end
  if BP.Refresh then BP.Refresh() end
end
for n, def in ipairs({ { "keys", "Keys" }, { "talents", "Talents" }, { "setup", "Setup" } }) do
  local t = CreateFrame("Button", "BarPlanTab" .. n, f)
  t:SetSize(84, 24)
  t:SetPoint("TOPRIGHT", f, "TOPRIGHT", -40 - (3 - n) * 88, -14)
  t.label = text(t, "GameFontHighlight", C.dim); t.label:SetPoint("CENTER", t, "CENTER", 0, 0); t.label:SetText(def[2])
  t.line = tex(t, "ARTWORK", C.gold); t.line:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT", 8, 0); t.line:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", -8, 0); t.line:SetHeight(2)
  t:SetScript("OnClick", function() selectTab(def[1]) end)
  f.tabs[def[1]] = t
  local p = CreateFrame("Frame", nil, f); p:SetAllPoints(f); f.pages[def[1]] = p
end
f.rule = tex(f, "BORDER", { 0.30, 0.24, 0.14, 1 }); f.rule:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -56); f.rule:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -56); f.rule:SetHeight(1)

-- ---------------------------------------------------------------- Keys page
local keys = f.pages.keys
keys.rows, keys.cells = {}, {}
local ROWS = { "main", "shift", "ctrl", "alt" }
for r, barId in ipairs(ROWS) do
  local y = TOP - (r - 1) * ROW_H
  local lab = text(keys, "GameFontHighlight", C.text); lab:SetPoint("TOPLEFT", keys, "TOPLEFT", 16, y - 20)
  local sub = text(keys, "GameFontHighlightSmall", C.dim); sub:SetPoint("TOPLEFT", lab, "BOTTOMLEFT", 0, -3)
  local ui = text(keys, "GameFontHighlightSmall", { 0.58, 0.60, 0.66, 1 }); ui:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -3)
  keys.rows[r] = { label = lab, sub = sub, ui = ui, bar = barId }
  for i = 1, 12 do
    local c = CreateFrame("Button", "BarPlanCell" .. r .. "_" .. i, keys)
    c:SetSize(CELL_W, CELL_H)
    c:SetPoint("TOPLEFT", keys, "TOPLEFT", LEFT + (i - 1) * (CELL_W + GAP), y)
    c.bg = tex(c, "BACKGROUND", C.cell); c.bg:SetAllPoints(c)
    c.edge = edges(c, C.mine)
    c.icon = c:CreateTexture(nil, "ARTWORK"); c.icon:SetSize(30, 30); c.icon:SetPoint("TOP", c, "TOP", 0, -6)
    c.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    c.keybg = tex(c, "OVERLAY", { 0, 0, 0, 0.88 }); c.keybg:SetSize(18, 14); c.keybg:SetPoint("TOPLEFT", c, "TOPLEFT", 2, -4)
    c.key = text(c, "GameFontHighlightSmall", { 1, 1, 1, 1 }); c.key:SetPoint("CENTER", c.keybg, "CENTER", 0, 0)
    c.lvbg = tex(c, "ARTWORK", { 0, 0, 0, 0.82 }); c.lvbg:SetSize(40, 13); c.lvbg:SetPoint("BOTTOM", c.icon, "BOTTOM", 0, -4); c.lvbg:SetDrawLayer("ARTWORK", 2)
    c.lv = text(c, "GameFontHighlightSmall", { 1, 0.86, 0.45, 1 }); c.lv:SetPoint("CENTER", c.lvbg, "CENTER", 0, 0)
    c.nm = text(c, "GameFontHighlightSmall", C.text); c.nm:SetPoint("TOP", c.icon, "BOTTOM", 0, -5); c.nm:SetWidth(CELL_W - 4)
    do local ff = GameFontHighlightSmall and GameFontHighlightSmall.GetFont and GameFontHighlightSmall:GetFont(); if ff then c.nm:SetFont(ff, 9, "") end end
    c.nm:SetWordWrap(true); if c.nm.SetMaxLines then c.nm:SetMaxLines(2) end   -- "Mortal Strike" on two lines, not "Mortal St"
    c.hl = c:CreateTexture(nil, "HIGHLIGHT"); c.hl:SetColorTexture(1, 1, 1, 0.07); c.hl:SetAllPoints(c)
    c.row, c.i = r, i
    c:SetScript("OnEnter", function(self) BP.ShowInfo(self) end)
    c:SetScript("OnLeave", function() BP.ShowInfo(nil) end)
    c:SetScript("OnClick", function(self) BP.PickUp(self) end)
    keys.cells[#keys.cells + 1] = c
  end
end

-- the strip above the grid: which main bar you are looking at (stances, forms and Stealth swap it), or a one-line intro
keys.intro = text(keys, "GameFontHighlightSmall", C.dim); keys.intro:SetPoint("TOPLEFT", keys, "TOPLEFT", 16, -68)
keys.views = {}
for v = 1, 5 do   -- "Normal" plus up to four pages (Druid forms)
  local b = flatButton(keys, "", 92); b:SetHeight(20)
  b:SetPoint("TOPLEFT", keys, "TOPLEFT", 128 + (v - 1) * 98, -64)
  b:SetScript("OnClick", function() f.page = v - 1; BP.Refresh() end)
  b:Hide(); keys.views[v] = b
end

keys.infobg = tex(keys, "BACKGROUND", C.panel); keys.infobg:SetPoint("TOPLEFT", keys, "TOPLEFT", 12, -390); keys.infobg:SetPoint("TOPRIGHT", keys, "TOPRIGHT", -12, -390); keys.infobg:SetHeight(48)
keys.infokey = text(keys, "GameFontNormal", C.gold); keys.infokey:SetPoint("TOPLEFT", keys.infobg, "TOPLEFT", 10, -7)
keys.info = text(keys, "GameFontHighlightSmall", C.text); keys.info:SetPoint("TOPLEFT", keys.infokey, "BOTTOMLEFT", 0, -5)
keys.info:SetPoint("RIGHT", keys.infobg, "RIGHT", -10, 0); keys.info:SetJustifyH("LEFT")

-- legend with counts: each swatch looks like the keys it counts
keys.legend = {}
-- swatch: fill = what the icon looks like, edge = the key's outline (none for most keys)
local LEGEND = { { "ok", { 0.85, 0.85, 0.88, 1 }, nil, "on their keys" }, { "ready", C.cell, C.ready, "ready to place" },
  { "mine", C.cell, C.mine, "hold your own button" }, { "later", { 0.30, 0.30, 0.33, 1 }, nil, "unlock later" },
  { "noitem", C.need, nil, "none in your bags" }, { "note", C.cell, { 0.92, 0.92, 0.94, 1 }, "you drag in yourself" },
  { "free", C.free, { 0.30, 0.30, 0.33, 1 }, "free for anything" } }
for n, def in ipairs(LEGEND) do
  local sw = CreateFrame("Frame", nil, keys); sw:SetSize(12, 12)
  sw.bg = tex(sw, "BACKGROUND", def[2]); sw.bg:SetAllPoints(sw); if def[3] then sw.e = edges(sw, def[3]) end
  local t = text(keys, "GameFontHighlightSmall", C.text); t:SetPoint("LEFT", sw, "RIGHT", 5, 0)
  keys.legend[n] = { id = def[1], sw = sw, t = t, words = def[4] }
end
local function layoutLegend()
  local x = 16
  for _, l in ipairs(keys.legend) do
    if l.sw:IsShown() then
      l.sw:ClearAllPoints(); l.sw:SetPoint("TOPLEFT", keys, "TOPLEFT", x, -452)
      x = x + 12 + 5 + (l.t:GetStringWidth() or 60) + 16
    end
  end
end

keys.fill = flatButton(keys, "Place new abilities", 170, true); keys.fill:SetPoint("BOTTOMRIGHT", keys, "BOTTOMRIGHT", -14, 12)
keys.fill:SetScript("OnClick", function() BP.Fill(false) end)
keys.force = flatButton(keys, "Replace my buttons", 190); keys.force:SetPoint("RIGHT", keys.fill, "LEFT", -8, 0)
keys.force:SetScript("OnClick", function() BP.Fill(true) end)
local function buttonTip(b, head, body)
  b:SetScript("OnEnter", function(self)
    if not GameTooltip or not GameTooltip.SetOwner then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(head); GameTooltip:AddLine(body, 0.85, 0.85, 0.85, true); GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() if GameTooltip and GameTooltip.Hide then GameTooltip:Hide() end end)
end
buttonTip(keys.fill, "Place new abilities", "Puts every ability you've learned onto its planned key. Keys holding your own buttons are left alone.")
buttonTip(keys.force, "Replace my buttons", "Puts the plan on the keys that hold your own buttons too. Nothing is lost: spells stay in your spellbook, macros in your macro list, items in your bags.")
keys.bottomRule = tex(keys, "BORDER", { 0.30, 0.24, 0.14, 1 }); keys.bottomRule:SetPoint("TOPLEFT", keys, "TOPLEFT", 12, -474); keys.bottomRule:SetPoint("TOPRIGHT", keys, "TOPRIGHT", -12, -474); keys.bottomRule:SetHeight(1)
keys.status = text(keys, "GameFontHighlightSmall", C.dim); keys.status:SetPoint("BOTTOMLEFT", keys, "BOTTOMLEFT", 16, 19); keys.status:SetWidth(440); keys.status:SetJustifyH("LEFT"); keys.status:SetWordWrap(false)

-- ---------------------------------------------------------------- Talents page
local tal = f.pages.talents
tal.lines = {}
tal.head = text(tal, "GameFontHighlight", C.text); tal.head:SetPoint("TOPLEFT", tal, "TOPLEFT", 16, -68)
for n, def in ipairs({ { 16, "Level" }, { 90, "Talent  (you have / plan)" }, { 300, "Tree" }, { 400, "Why" } }) do
  local h = text(tal, "GameFontNormalSmall", C.gold); h:SetPoint("TOPLEFT", tal, "TOPLEFT", def[1], -92); h:SetText(def[2])
end
tal.headRule = tex(tal, "BORDER", { 0.30, 0.24, 0.14, 1 }); tal.headRule:SetPoint("TOPLEFT", tal, "TOPLEFT", 12, -106); tal.headRule:SetPoint("TOPRIGHT", tal, "TOPRIGHT", -12, -106); tal.headRule:SetHeight(1)
for row = 1, 24 do
  local y = -112 - (row - 1) * 14
  local bg = tex(tal, "BACKGROUND", { 0.22, 0.17, 0.05, 1 }); bg:SetPoint("TOPLEFT", tal, "TOPLEFT", 10, y + 2); bg:SetSize(W - 20, 14); bg:Hide()
  local lv = text(tal, "GameFontHighlightSmall", C.dim); lv:SetPoint("TOPLEFT", tal, "TOPLEFT", 16, y)
  local nm = text(tal, "GameFontHighlightSmall", C.text); nm:SetPoint("TOPLEFT", tal, "TOPLEFT", 90, y)
  local tree = text(tal, "GameFontHighlightSmall", C.dim); tree:SetPoint("TOPLEFT", tal, "TOPLEFT", 300, y)
  local why = text(tal, "GameFontHighlightSmall", C.dim); why:SetPoint("TOPLEFT", tal, "TOPLEFT", 400, y); why:SetWidth(W - 416); why:SetJustifyH("LEFT"); why:SetWordWrap(false)
  tal.lines[row] = { bg = bg, lv = lv, nm = nm, tree = tree, why = why }
end
tal.notes = text(tal, "GameFontHighlightSmall", C.dim); tal.notes:SetPoint("BOTTOMLEFT", tal, "BOTTOMLEFT", 16, 14); tal.notes:SetWidth(W - 32); tal.notes:SetJustifyH("LEFT")

-- ---------------------------------------------------------------- Setup page
local set = f.pages.setup
set.checks = {}
-- three groups, each under a heading: what BarPlan does to your keys, the on-screen key display, targeting and camera
local CHECKS = {
  { "keys", "Use the 12-key system", "1-4, Q E R F, Z X C V, plain and with Shift, Ctrl or Alt. Untick to get your own keys back.", group = 1 },
  { "auto", "Place new abilities as soon as I learn them", "Out of combat. Buttons you put somewhere yourself are left alone.", group = 1 },
  { "mount", "Mount on Shift-Space", "Presses the last button on the Alt bar, where your mount goes.", group = 1 },
  { "interact", "Interact key on 5", "Walk up to an herb, ore or NPC and press 5 instead of clicking it.", group = 1 },
  { "announce", "Say in chat what got placed", "A short line each time a new ability lands on its key.", group = 1 },
  { "hud", "Show the key display on screen", "Your keys with names; hold Shift, Ctrl or Alt for the rest.", group = 2 },
  { "hudLocked", "Lock the key display in place", "So you can't drag it by accident.", group = 2 },
  { "hudKeyboard", "Show W A S D in the middle of the key display", "Keys where they sit on your keyboard. Untick for a smaller grid.", group = 2 },
  { "sticky", "Keep my target", "The mob you hit stays your target, and clicking the ground never drops it.", group = 3 },
  { "nextMob", "Next mob after a kill", "When your target dies the next enemy becomes your target.", group = 3 },
  { "camLock", "Right-click tap locks the camera", "Tap right-click on open ground to steer with the mouse; tap again to free the cursor.", group = 3 },
  { "pickFirst", "Pick Pocket first on Stealth openers", "Your Stealth opener keys try Pick Pocket first; on a mob with no pockets the opener goes at once.", group = 3, class = "ROGUE", default = true },
}
local GROUPS = { { "Your keys", 16, -66 }, { "Key display on screen", 16, -318 }, { "Targeting, camera and Stealth", 500, -66 } }
for _, g in ipairs(GROUPS) do
  local h = text(set, "GameFontNormal", C.gold); h:SetPoint("TOPLEFT", set, "TOPLEFT", g[2], g[3]); h:SetText(g[1])
end
local inGroup = {}
for n, def in ipairs(CHECKS) do
  local g = GROUPS[def.group]
  inGroup[def.group] = (inGroup[def.group] or 0) + 1
  local cb = CreateFrame("CheckButton", "BarPlanCheck" .. n, set, "UICheckButtonTemplate")
  cb:SetSize(24, 24)
  cb:SetPoint("TOPLEFT", set, "TOPLEFT", g[2] - 2, g[3] - 20 - (inGroup[def.group] - 1) * 44)
  cb.label = text(set, "GameFontHighlight", C.text); cb.label:SetPoint("TOPLEFT", cb, "TOPRIGHT", 6, -2); cb.label:SetText(def[2])
  cb.help = text(set, "GameFontHighlightSmall", C.dim); cb.help:SetPoint("TOPLEFT", cb.label, "BOTTOMLEFT", 0, -3); cb.help:SetWidth(def.group == 3 and 330 or 420); cb.help:SetJustifyH("LEFT"); cb.help:SetText(def[3])
  cb:SetScript("OnClick", function(self)
    local db = BP.DB(); db[def[1]] = self:GetChecked() and true or false
    if def[1] == "keys" or def[1] == "mount" or def[1] == "interact" then
      if InCombatLockdown() then BP.keysPending = true; BP.Say("key changes wait until this fight ends.") else BP.ApplyKeys() end
    end
    if def[1] == "auto" and db.auto then BP.Fill(false, true) end
    if def[1] == "hud" then BP.HUDShow(db.hud) end
    if def[1] == "hudKeyboard" and BP.HUDLayout then BP.HUDLayout(db.hudKeyboard and "keyboard" or "grid") end
    if def[1] == "camLock" and not db.camLock and BP.CameraLock then BP.CameraLock(false) end
    if def[1] == "sticky" and BP.ApplySticky then BP.ApplySticky() end
    if def[1] == "pickFirst" then if InCombatLockdown() then BP.pending = true else BP.Fill(false, true) end end
    if def[1] == "nextMob" then if InCombatLockdown() then BP.pending = true else BP.Fill(false, true) end; if BP.ApplySticky then BP.ApplySticky() end end
    BP.Refresh()
  end)
  cb.def = def
  set.checks[def[1]] = cb
end
set.movedHead = text(set, "GameFontNormal", C.gold); set.movedHead:SetPoint("TOPLEFT", set, "TOPLEFT", 500, -276); set.movedHead:SetText("Game keys moved to make room")
set.moved = text(set, "GameFontHighlightSmall", C.text); set.moved:SetPoint("TOPLEFT", set.movedHead, "BOTTOMLEFT", 0, -6); set.moved:SetWidth(370); set.moved:SetJustifyH("LEFT")
set.barsHead = text(set, "GameFontNormal", C.gold); set.barsHead:SetPoint("TOPLEFT", set, "TOPLEFT", 500, -392); set.barsHead:SetText("Your action bars")
set.bars = text(set, "GameFontHighlightSmall", C.text); set.bars:SetPoint("TOPLEFT", set.barsHead, "BOTTOMLEFT", 0, -6); set.bars:SetWidth(370); set.bars:SetJustifyH("LEFT")
set.foot = text(set, "GameFontHighlightSmall", C.dim); set.foot:SetPoint("BOTTOMLEFT", set, "BOTTOMLEFT", 16, 16); set.foot:SetWidth(W - 32); set.foot:SetJustifyH("LEFT")
set.foot:SetText("Based on Bellular's keybind guide: 12 easy keys around W A S D on four bars, the fastest keys for what you press most, and the same job on the same key for every character (C stuns, X moves you fast).")

-- ---------------------------------------------------------------- filling the window
local STATE_TEXT = { locked = "", noitem = "x0", note = "drag", free = "" }

local function entryName(e)
  if not e then return nil end
  if e.spell then return type(e.spell) == "table" and e.spell[1] or e.spell end
  if e.item then return BP.ITEMS[e.item].name end
  return e.note
end
local function entryIcon(e, want)
  if want and want.kind == "spell" and want.icon then return want.icon end
  if not e then return nil end
  if e.item then return iconPath(BP.ITEMS[e.item].icon) end
  return iconPath(e.icon)
end

local function lvText(e)
  if e.lv == "T" then return "Talent" end
  if type(e.lv) == "number" and e.lv > 1 then return "Lv " .. e.lv end
  return "train"   -- a level 1 spell you don't have: a racial or profession you haven't picked up
end

function BP.CellEntry(r, i)
  local plan = BP.Plan()
  if not plan then return nil end
  local barId = ROWS[r]
  local pg = r == 1 and f.page and f.page > 0 and plan.pages and plan.pages[f.page]
  if pg then
    local e = pg.bar[i]
    if not e and pg.copy ~= false then return plan.bars.main[i], BP.PageFirst(pg.off) + i - 1, pg.label .. " " .. BP.KEYS[i], true end
    return e, BP.PageFirst(pg.off) + i - 1, pg.label .. " " .. BP.KEYS[i], false
  end
  local bar = BP.BARS[r]
  return plan.bars[barId][i], bar.first + i - 1, (bar.mod:gsub("SHIFT%-", "Shift-"):gsub("CTRL%-", "Ctrl-"):gsub("ALT%-", "Alt-")) .. BP.KEYS[i]
end

local function setEdge(c, col)
  for _, e in ipairs(c.edge) do if col then e:SetColorTexture(col[1], col[2], col[3], 1); e:Show() else e:Hide() end end
end
local function paintCell(c)
  local e, slot, keyName, copied = BP.CellEntry(c.row, c.i)
  c.entry, c.slot, c.keyName = e, slot, keyName
  c.key:SetText(BP.KEYS[c.i])
  c.keybg:SetWidth(#BP.KEYS[c.i] > 1 and 24 or 18)
  if not e then   -- free: an empty dark key, nothing to read
    c.bg:SetColorTexture(C.free[1], C.free[2], C.free[3], C.free[4])
    setEdge(c, nil); c.icon:Hide(); c.lv:Hide(); c.lvbg:Hide()
    c.nm:SetText("")
    c.state = "free"
    c:SetAlpha(1)
    return
  end
  c.bg:SetColorTexture(C.cell[1], C.cell[2], C.cell[3], C.cell[4])
  local st, want = BP.SlotState(slot, e)
  c.state, c.want = st, want
  c.icon:Show(); c.icon:SetTexture(entryIcon(e, want))
  local live = st == "ok" or st == "place" or st == "upgrade" or st == "mine"
  c.icon:SetDesaturated(not live)
  c.icon:SetAlpha(live and 1 or 0.42)
  local nm = (want and want.name) or entryName(e)
  c.nm:SetText(SHORT[nm] or (BP.SHORT and BP.SHORT[nm]) or nm)
  if live then c.nm:SetTextColor(C.text[1], C.text[2], C.text[3]) else c.nm:SetTextColor(0.62, 0.63, 0.68) end
  local tag = (st == "locked") and lvText(e) or TAG[st] or ""
  local tc = (st == "mine" and C.mine) or ((st == "place" or st == "upgrade") and C.ready) or (st == "noitem" and C.need) or (st == "note" and C.text) or { 1, 0.86, 0.45, 1 }
  c.lv:SetText(tag); c.lv:SetTextColor(tc[1], tc[2], tc[3]); c.lv:SetShown(tag ~= ""); c.lvbg:SetShown(tag ~= "")
  c.lvbg:SetWidth(math.min(CELL_W - 4, (c.lv:GetStringWidth() or 30) + 8))
  setEdge(c, (st == "mine" and C.mine) or ((st == "place" or st == "upgrade") and C.ready) or (st == "note" and { 0.42, 0.43, 0.48, 1 }) or nil)
  c:SetAlpha(copied and 0.75 or 1)
end

local STATE_LINE = {
  ok = "On its key.", place = "Ready: press Place new abilities.", upgrade = "A better rank is ready: press Place new abilities.",
  mine = "Your own button is on this key, so BarPlan leaves it alone. Replace my buttons swaps the plan in.",
  locked = "Not learned yet.", noitem = "None in your bags yet.", note = "You add this one: drag it onto this button on your bar.",
}
local TIER_SHORT = { S = "fast key", A = "cooldown", B = "situational" }
function BP.ShowInfo(c)
  if not c then BP.Refresh(); return end
  local e = c.entry
  if not e then
    keys.infokey:SetText(c.keyName .. "  ·  free key")
    keys.info:SetText("Nothing planned here. Put anything you like on this button.")
    return
  end
  local nm = (c.want and c.want.name) or entryName(e)
  local when = e.lv == "T" and "talent" or (type(e.lv) == "number" and e.lv > 1 and ("level " .. e.lv)) or nil
  keys.infokey:SetText(c.keyName .. "  ·  " .. nm .. (when and ("  ·  " .. when) or "") .. "  ·  " .. TIER_SHORT[e.tier or "B"])
  keys.info:SetText(e.why .. "  " .. (STATE_LINE[c.state] or ""))
  if GameTooltip and GameTooltip.SetOwner then
    GameTooltip:SetOwner(c, "ANCHOR_TOP")
    GameTooltip:SetText(nm)
    GameTooltip:AddLine(BP.TIER_TEXT[e.tier or "B"], 0.85, 0.85, 0.85, true)
    GameTooltip:Show()
  end
end

-- Clicking a key picks its ability up, so you can drop it on your bar yourself.
function BP.PickUp(c)
  if GameTooltip and GameTooltip.Hide then GameTooltip:Hide() end
  if not c.want or InCombatLockdown() then return end
  if c.want.kind == "spell" then
    if C_SpellBook and C_SpellBook.PickupSpellBookItem then C_SpellBook.PickupSpellBookItem(c.want.book.index, Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or "spell")
    elseif C_Spell and C_Spell.PickupSpell then C_Spell.PickupSpell(c.want.id) else PickupSpell(c.want.id) end
  elseif c.want.kind == "macro" then
    PickupMacro(c.want.id)
  elseif c.want.kind == "item" then
    if C_Item and C_Item.PickupItem then C_Item.PickupItem(c.want.id) else PickupItem(c.want.id) end
  end
end

local function counts()
  local n = { ok = 0, ready = 0, locked = 0, mine = 0, noitem = 0, note = 0, free = 0 }
  BP.EachSlot(function(bar, i, slot, e, key, copied)
    if copied then return end
    if not e then if not bar:match("^page") then n.free = n.free + 1 end; return end
    local st = BP.SlotState(slot, e)
    if st == "ok" then n.ok = n.ok + 1 elseif st == "place" or st == "upgrade" then n.ready = n.ready + 1
    elseif st == "locked" then n.locked = n.locked + 1 elseif st == "mine" then n.mine = n.mine + 1
    elseif st == "noitem" then n.noitem = n.noitem + 1 elseif st == "note" then n.note = n.note + 1 end
  end)
  return n
end

local function barShown(id)
  local frame = ({ shift = "MultiBarBottomLeft", ctrl = "MultiBarBottomRight", alt = "MultiBarRight" })[id]
  local fr = frame and _G[frame]
  if not fr then return nil end
  return fr:IsShown()
end

function BP.Refresh()
  if not f:IsShown() then return end
  local plan = BP.Plan()
  local db = BP.DB()
  if not plan then
    local _, class = UnitClass("player")
    f.subtitle:SetText("No plan for " .. tostring(class) .. " yet. Ask Claude to add one.")
    return
  end
  local chosen = (BP.DB().spec or {})[select(2, UnitClass("player"))]
  f.subtitle:SetText(plan.name .. "  ·  " .. plan.who .. (chosen and "" or "  ·  picked from your talents"))
  BP.PaintSpecs()
  BP.ScanBook()
  if f.tab == "keys" then
    for r, row in ipairs(keys.rows) do
      local bar = BP.BARS[r]
      local pg = r == 1 and f.page and f.page > 0 and plan.pages and plan.pages[f.page]
      if pg then row.label:SetText(pg.label); row.sub:SetText(pg.sub or ""); row.ui:SetText("")
      else row.label:SetText(bar.id == "main" and "Plain keys" or bar.label); row.sub:SetText(bar.sub); row.ui:SetText("") end
    end
    for _, c in ipairs(keys.cells) do paintCell(c) end
    local n = counts()
    -- legend: only the kinds this character has, each with its count
    local num = { ok = n.ok, ready = n.ready, mine = n.mine, later = n.locked, noitem = n.noitem, note = n.note, free = n.free }
    for _, l in ipairs(keys.legend) do
      local k = num[l.id] or 0
      l.t:SetText(k .. " " .. l.words); l.sw:SetShown(k > 0); l.t:SetShown(k > 0)
    end
    layoutLegend()
    keys.status:SetText(n.mine > 0 and "Place fills empty keys. Replace also swaps out your own buttons." or
      (n.ready > 0 and "New abilities are ready: Place puts them on their keys." or "Everything you've learned is on its key."))
    keys.fill:SetLabel(n.ready > 0 and ("Place " .. n.ready .. " new " .. (n.ready == 1 and "ability" or "abilities")) or "Place new abilities")
    keys.force:SetLabel("Replace my " .. n.mine .. " button" .. (n.mine == 1 and "" or "s"))
    keys.force:SetShown(n.mine > 0)
    keys.fill:SetPrimary(n.ready > 0 or n.mine == 0)
    keys.force:SetPrimary(n.ready == 0 and n.mine > 0)
    -- the main bar views: Normal plus each stance, form or Stealth page
    local pages = plan.pages or {}
    if (f.page or 0) > #pages then f.page = 0 end
    for v, b in ipairs(keys.views) do
      local pg = v == 1 and { label = "Normal" } or pages[v - 1]
      if pg and #pages > 0 then b:SetLabel(pg.label .. (v == 1 and "" or " bar")); b:SetPrimary((f.page or 0) == v - 1); b:Show() else b:Hide() end
    end
    keys.intro:SetText(#pages > 0 and "Showing keys for:" or "Your four bars: the same 12 keys, plain and with Shift, Ctrl or Alt.")
    if n.mine > 0 then
      keys.infokey:SetText(n.mine .. (n.mine == 1 and " key holds" or " keys hold") .. " your own button (orange). BarPlan leaves them alone.")
      keys.info:SetText("Replace my buttons puts the plan there. Nothing is lost: spells stay in your spellbook, macros in your macro list, items in your bags.")
    else
      keys.infokey:SetText(db.keys and "Hover a key to see why it's there." or "The 12-key system is off (Setup tab), so these are only suggestions.")
      keys.info:SetText("Click a key to pick its ability up and drop it anywhere. Grey keys unlock at the level shown.")
    end
  elseif f.tab == "talents" then
    local nxt = BP.NextTalent()
    local lvl = UnitLevel and UnitLevel("player") or 1
    local ranks = BP.TalentRanks()
    local groups = {}
    for n, s in ipairs(plan.talents) do
      local g = groups[#groups]
      if g and g.name == s[3] then g.to, g.last = s[1], n else groups[#groups + 1] = { from = s[1], to = s[1], name = s[3], tree = s[2], max = s[5], first = n, last = n } end
    end
    local ng = nxt and plan.talents[nxt]
    local treeOrder, perTree = {}, {}
    for _, s in ipairs(plan.talents) do
      if not perTree[s[2]] then perTree[s[2]] = 0; treeOrder[#treeOrder + 1] = s[2] end
      perTree[s[2]] = perTree[s[2]] + 1
    end
    local treeCol = {}
    for k, t in ipairs(treeOrder) do treeCol[t] = C.trees[k] or C.trees[3] end
    local split = {}
    for _, t in ipairs(treeOrder) do split[#split + 1] = perTree[t] .. " in " .. t end
    tal.head:SetText(ng and ("Next point: |cffffd24a" .. ng[3] .. "|r, rank " .. ng[4] .. " of " .. ng[5] .. "  (" .. ng[2] .. " tree)") or
      ("Every talent point, level by level: " .. table.concat(split, ", then ") .. "."))
    for row, line in ipairs(tal.lines) do
      local g = groups[row]
      if g then
        local have = ranks and (ranks[g.name] or 0) or 0
        local pts = g.last - g.first + 1
        local done = ranks and have >= (plan.talents[g.last][4])
        local isNext = nxt and nxt >= g.first and nxt <= g.last
        line.lv:SetText(g.from == g.to and ("Lv " .. g.from) or ("Lv " .. g.from .. "-" .. g.to))
        line.nm:SetText(g.name .. "  " .. (ranks and (have .. "/" .. g.max) or (pts .. " pt" .. (pts > 1 and "s" or ""))))
        line.tree:SetText(g.tree)
        local tc = treeCol[g.tree] or C.trees[1]
        line.tree:SetTextColor(tc[1], tc[2], tc[3])
        if done then line.nm:SetTextColor(0.56, 0.57, 0.62); line.lv:SetTextColor(0.5, 0.51, 0.56)
        elseif isNext then line.nm:SetTextColor(1, 0.9, 0.55); line.lv:SetTextColor(1, 0.9, 0.55)
        else line.nm:SetTextColor(C.text[1], C.text[2], C.text[3]); line.lv:SetTextColor(C.dim[1], C.dim[2], C.dim[3]) end
        line.why:SetText(plan.talentWhy[g.name] or "")
        line.bg:SetShown(isNext and true or false)
        line.lv:Show(); line.nm:Show(); line.tree:Show(); line.why:Show()
      else line.lv:Hide(); line.nm:Hide(); line.tree:Hide(); line.why:Hide(); line.bg:Hide() end
    end
    tal.notes:SetText(table.concat(plan.notes, "\n"))
    tal.notes:ClearAllPoints(); tal.notes:SetPoint("TOPLEFT", tal, "TOPLEFT", 16, -112 - math.min(#groups, 24) * 14 - 14)
  elseif f.tab == "setup" then
    local _, myClass = UnitClass("player")
    for k, cb in pairs(set.checks) do
      local def = cb.def
      if def.default then cb:SetChecked(db[k] ~= false) else cb:SetChecked(db[k] and true or false) end
      local mine = not def.class or def.class == myClass
      cb:SetShown(mine); cb.label:SetShown(mine); cb.help:SetShown(mine)
    end
    local m = {}
    for _, mv in ipairs(BP.moved) do
      m[#m + 1] = friendly(mv.cmd) .. ":  " .. mv.from:gsub("ALT%-", "Alt-") .. "  ->  |cffffffff" .. mv.to .. "|r"
    end
    set.moved:SetText(#m > 0 and table.concat(m, "\n") or (db.keys and "Nothing needed moving." or "The 12-key system is off."))
    local b = {}
    for _, bar in ipairs(BP.BARS) do
      if bar.id ~= "main" then
        local shown = barShown(bar.id)
        b[#b + 1] = bar.ui .. " (" .. bar.label:gsub(" %+", "") .. " keys):  " .. (shown == nil and "?" or shown and "shown" or "|cffff9a40hidden: turn it on in Esc > Edit Mode|r")
      end
    end
    set.bars:SetText(table.concat(b, "\n"))
  end
end

function BP.Toggle()
  if f:IsShown() then f:Hide() else f:Show(); selectTab(f.tab or "keys") end
end
f:SetScript("OnShow", function() BP.Refresh() end)
f:SetScript("OnHide", function() if GameTooltip and GameTooltip.Hide then GameTooltip:Hide() end end)
BP.frame = f
BP.SelectTab = selectTab
