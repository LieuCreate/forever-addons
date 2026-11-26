-- BarPlan: UI.lua
-- The window: your four bars laid out as keys (what each key does, what's coming and why), the talent plan, setup.
-- Plain frames only (no secure templates), so it opens in combat too.

local BP = BarPlan
local W, H = 896, 500
local CELL_W, CELL_H, GAP, LEFT = 58, 64, 5, 128
local ROW_H, TOP = 74, -82

local C = {
  -- fills are set dark: the player's screen shows them at about 0.07 + 1.9 x the set value (QuickWheel, 24 Nov)
  bg = { 0.012, 0.014, 0.02, 0.97 }, panel = { 0.035, 0.04, 0.05, 1 }, cell = { 0.055, 0.06, 0.075, 1 }, free = { 0.025, 0.028, 0.035, 1 },
  edge = { 0.52, 0.40, 0.22, 1 }, gold = { 1, 0.82, 0.2, 1 }, text = { 0.92, 0.92, 0.94, 1 }, dim = { 0.70, 0.71, 0.75, 1 },
  S = { 1, 0.80, 0.18, 1 }, A = { 0.78, 0.80, 0.86, 1 }, B = { 0.78, 0.52, 0.28, 1 }, mine = { 1, 0.62, 0.25, 1 },
  combat = { 0.95, 0.55, 0.45, 1 }, assassination = { 0.55, 0.88, 0.55, 1 },
}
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
  local lab = text(keys, "GameFontHighlight", C.text); lab:SetPoint("TOPLEFT", keys, "TOPLEFT", 16, y - 14)
  local sub = text(keys, "GameFontHighlightSmall", C.dim); sub:SetPoint("TOPLEFT", lab, "BOTTOMLEFT", 0, -3)
  local ui = text(keys, "GameFontHighlightSmall", { 0.58, 0.60, 0.66, 1 }); ui:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -3)
  keys.rows[r] = { label = lab, sub = sub, ui = ui, bar = barId }
  for i = 1, 12 do
    local c = CreateFrame("Button", "BarPlanCell" .. r .. "_" .. i, keys)
    c:SetSize(CELL_W, CELL_H)
    c:SetPoint("TOPLEFT", keys, "TOPLEFT", LEFT + (i - 1) * (CELL_W + GAP), y)
    c.bg = tex(c, "BACKGROUND", C.cell); c.bg:SetAllPoints(c)
    c.tier = tex(c, "BORDER", C.S); c.tier:SetPoint("TOPLEFT", c, "TOPLEFT", 0, 0); c.tier:SetPoint("TOPRIGHT", c, "TOPRIGHT", 0, 0); c.tier:SetHeight(2)
    c.icon = c:CreateTexture(nil, "ARTWORK"); c.icon:SetSize(30, 30); c.icon:SetPoint("TOP", c, "TOP", 0, -6)
    c.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    c.keybg = tex(c, "OVERLAY", { 0, 0, 0, 0.88 }); c.keybg:SetSize(18, 14); c.keybg:SetPoint("TOPLEFT", c, "TOPLEFT", 2, -4)
    c.key = text(c, "GameFontHighlightSmall", { 1, 1, 1, 1 }); c.key:SetPoint("CENTER", c.keybg, "CENTER", 0, 0)
    c.lv = text(c, "GameFontHighlightSmall", { 1, 0.86, 0.45, 1 }); c.lv:SetPoint("CENTER", c.icon, "CENTER", 0, 0)
    c.lvbg = tex(c, "ARTWORK", { 0, 0, 0, 0.72 }); c.lvbg:SetSize(30, 14); c.lvbg:SetPoint("CENTER", c.icon, "CENTER", 0, 0); c.lvbg:SetDrawLayer("ARTWORK", 2)
    c.nm = text(c, "GameFontHighlightSmall", C.text); c.nm:SetPoint("TOP", c.icon, "BOTTOM", 0, -2); c.nm:SetWidth(CELL_W - 4)
    do local ff = GameFontHighlightSmall and GameFontHighlightSmall.GetFont and GameFontHighlightSmall:GetFont(); if ff then c.nm:SetFont(ff, 9, "") end end
    c.nm:SetWordWrap(true); if c.nm.SetMaxLines then c.nm:SetMaxLines(2) end   -- "Mortal Strike" on two lines, not "Mortal St"
    c.mark = tex(c, "OVERLAY", C.mine); c.mark:SetSize(8, 8); c.mark:SetPoint("TOPRIGHT", c, "TOPRIGHT", -3, -5)
    c.hl = c:CreateTexture(nil, "HIGHLIGHT"); c.hl:SetColorTexture(1, 1, 1, 0.07); c.hl:SetAllPoints(c)
    c.row, c.i = r, i
    c:SetScript("OnEnter", function(self) BP.ShowInfo(self) end)
    c:SetScript("OnLeave", function() BP.ShowInfo(nil) end)
    c:SetScript("OnClick", function(self) BP.PickUp(self) end)
    keys.cells[#keys.cells + 1] = c
  end
end

keys.infobg = tex(keys, "BACKGROUND", C.panel); keys.infobg:SetPoint("BOTTOMLEFT", keys, "BOTTOMLEFT", 12, 50); keys.infobg:SetPoint("BOTTOMRIGHT", keys, "BOTTOMRIGHT", -12, 50); keys.infobg:SetHeight(44)
keys.infokey = text(keys, "GameFontNormal", C.gold); keys.infokey:SetPoint("TOPLEFT", keys.infobg, "TOPLEFT", 10, -6)
keys.info = text(keys, "GameFontHighlightSmall", C.text); keys.info:SetPoint("TOPLEFT", keys.infokey, "BOTTOMLEFT", 0, -4)
keys.info:SetPoint("RIGHT", keys.infobg, "RIGHT", -10, 0); keys.info:SetJustifyH("LEFT")

keys.status = text(keys, "GameFontHighlightSmall", C.dim); keys.status:SetPoint("BOTTOMLEFT", keys, "BOTTOMLEFT", 16, 20); keys.status:SetWidth(360); keys.status:SetJustifyH("LEFT"); keys.status:SetWordWrap(false)
keys.fill = flatButton(keys, "Fill my bars now", 150, true); keys.fill:SetPoint("BOTTOMRIGHT", keys, "BOTTOMRIGHT", -14, 12)
keys.fill:SetScript("OnClick", function() BP.Fill(false) end)
keys.force = flatButton(keys, "Use the plan on all", 170, true); keys.force:SetPoint("RIGHT", keys.fill, "LEFT", -8, 0)
keys.force:SetScript("OnClick", function() BP.Fill(true) end)
-- stances, forms and Stealth swap the main bar: this button steps through them ("Stealth bar", "Cat bar"...)
keys.stealth = flatButton(keys, "Stealth bar", 110)
keys.stealth:SetScript("OnClick", function()
  local plan = BP.Plan()
  local n = plan and #(plan.pages or {}) or 0
  f.page = ((f.page or 0) + 1) % (n + 1)
  BP.Refresh()
end)

-- ---------------------------------------------------------------- Talents page
local tal = f.pages.talents
tal.lines = {}
tal.head = text(tal, "GameFontHighlight", C.text); tal.head:SetPoint("TOPLEFT", tal, "TOPLEFT", 16, -70)
for row = 1, 24 do
  local y = -96 - (row - 1) * 15
  local bg = tex(tal, "BACKGROUND", { 0.22, 0.17, 0.05, 1 }); bg:SetPoint("TOPLEFT", tal, "TOPLEFT", 10, y + 2); bg:SetSize(W - 20, 15); bg:Hide()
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
local CHECKS = {
  { "keys", "Use the 12-key system", "1-4, Q E R F, Z X C V, and the same keys with Shift, Ctrl and Alt (Action Bars 2-4). Untick to get your own keys back." },
  { "auto", "Place new abilities on their keys as soon as I learn them", "Out of combat only. Buttons you put somewhere yourself are left alone." },
  { "mount", "Mount on Shift-Space", "Presses the last button on the Alt bar, where your mount goes." },
  { "interact", "Interact key on 5", "Walk up to an herb, ore or NPC and press 5 instead of clicking it." },
  { "announce", "Say in chat what got placed", "A short line each time a new ability lands on its key." },
  { "hud", "Show the key display on screen", "Your keys with names; hold Shift, Ctrl or Alt for the rest. Resize it with /bp hud scale 0.8." },
  { "hudLocked", "Lock the key display in place", "So you can't drag it by accident." },
  { "hudKeyboard", "Show W A S D in the middle of the key display", "Keys where they sit on your keyboard. Untick for a smaller grid (1-4 / Q E R F / Z X C V)." },
  { "camLock", "Right-click tap locks the camera", "Tap right-click on open ground to steer with the mouse; tap again to free the cursor.", right = -300 },
  { "nextMob", "Next mob after a kill", "When your target dies the next enemy becomes your target; your attack keys skip a corpse.", right = -400 },
  { "sticky", "Keep my target", "The mob you hit stays your target (no drifting to the next one as you turn), and clicking the ground never drops it.", right = -350 },
}
for n, def in ipairs(CHECKS) do
  local cb = CreateFrame("CheckButton", "BarPlanCheck" .. n, set, "UICheckButtonTemplate")
  cb:SetSize(24, 24)
  if def.right then   -- the right column, under "Your bars"
    cb:SetPoint("TOPLEFT", set, "TOPLEFT", 496, def.right)
  else
    cb:SetPoint("TOPLEFT", set, "TOPLEFT", 14, -72 - (n - 1) * 46)
  end
  cb.label = text(set, "GameFontHighlight", C.text); cb.label:SetPoint("TOPLEFT", cb, "TOPRIGHT", 6, -2); cb.label:SetText(def[2])
  cb.help = text(set, "GameFontHighlightSmall", C.dim); cb.help:SetPoint("TOPLEFT", cb.label, "BOTTOMLEFT", 0, -3); cb.help:SetWidth(def.right and 340 or 420); cb.help:SetJustifyH("LEFT"); cb.help:SetText(def[3])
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
    if def[1] == "nextMob" then if InCombatLockdown() then BP.pending = true else BP.Fill(false, true) end; if BP.ApplySticky then BP.ApplySticky() end end
    BP.Refresh()
  end)
  set.checks[def[1]] = cb
end
set.movedHead = text(set, "GameFontNormal", C.gold); set.movedHead:SetPoint("TOPLEFT", set, "TOPLEFT", 500, -74); set.movedHead:SetText("Moved to make room")
set.moved = text(set, "GameFontHighlightSmall", C.text); set.moved:SetPoint("TOPLEFT", set.movedHead, "BOTTOMLEFT", 0, -6); set.moved:SetWidth(370); set.moved:SetJustifyH("LEFT")
set.barsHead = text(set, "GameFontNormal", C.gold); set.barsHead:SetPoint("TOPLEFT", set, "TOPLEFT", 500, -214); set.barsHead:SetText("Your bars")
set.bars = text(set, "GameFontHighlightSmall", C.text); set.bars:SetPoint("TOPLEFT", set.barsHead, "BOTTOMLEFT", 0, -6); set.bars:SetWidth(370); set.bars:SetJustifyH("LEFT")
set.foot = text(set, "GameFontHighlightSmall", C.dim); set.foot:SetPoint("BOTTOMLEFT", set, "BOTTOMLEFT", 16, 16); set.foot:SetWidth(W - 32); set.foot:SetJustifyH("LEFT")
set.foot:SetText("From Bellular's keybind guide: 12 easy keys around WASD, the same keys on four bars with Shift, Ctrl and Alt, the best keys for the abilities you press most, the same job on the same key for every character (C stuns, X moves you fast).")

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

local function paintCell(c)
  local e, slot, keyName, copied = BP.CellEntry(c.row, c.i)
  c.entry, c.slot, c.keyName = e, slot, keyName
  c.key:SetText(BP.KEYS[c.i])
  c.keybg:SetWidth(#BP.KEYS[c.i] > 1 and 24 or 18)
  if not e then
    c.bg:SetColorTexture(C.free[1], C.free[2], C.free[3], C.free[4])
    c.tier:Hide(); c.icon:Hide(); c.lv:Hide(); c.lvbg:Hide(); c.mark:Hide()
    c.nm:SetText("free"); c.nm:SetTextColor(0.55, 0.57, 0.62)
    c.state = "free"
    return
  end
  c.bg:SetColorTexture(C.cell[1], C.cell[2], C.cell[3], C.cell[4])
  local st, want = BP.SlotState(slot, e)
  c.state, c.want = st, want
  local tc = C[e.tier or "B"]
  c.tier:SetColorTexture(tc[1], tc[2], tc[3], 1); c.tier:Show()
  c.icon:Show(); c.icon:SetTexture(entryIcon(e, want))
  local live = st == "ok" or st == "place" or st == "upgrade" or st == "mine"
  c.icon:SetDesaturated(not live)
  c.icon:SetAlpha(live and 1 or 0.42)
  local nm = (want and want.name) or entryName(e)
  c.nm:SetText(SHORT[nm] or (BP.SHORT and BP.SHORT[nm]) or nm)
  if live then c.nm:SetTextColor(C.text[1], C.text[2], C.text[3]) else c.nm:SetTextColor(0.62, 0.63, 0.68) end
  local lv = (st == "locked") and lvText(e) or STATE_TEXT[st] or ""
  c.lv:SetText(lv); c.lv:SetShown(lv ~= ""); c.lvbg:SetShown(lv ~= "")
  c.mark:SetShown(st == "mine")
  c:SetAlpha(copied and 0.75 or 1)
end

local STATE_LINE = {
  ok = "On its key.", place = "Ready to place: press Fill my bars now.", upgrade = "A better rank is ready: press Fill my bars now.",
  mine = "You have your own button on this key; BarPlan leaves it alone unless you press Replace my own.",
  locked = "Not learned yet.", noitem = "You don't have one in your bags yet.", note = "You fill this one: drag it onto this button on your bar.",
}
function BP.ShowInfo(c)
  if not c then BP.Refresh(); return end
  local e = c.entry
  if not e then
    keys.infokey:SetText(c.keyName .. "  ·  free")
    keys.info:SetText("Nothing planned here yet. Put anything you like on this button.")
    return
  end
  local nm = (c.want and c.want.name) or entryName(e)
  local when = e.lv == "T" and "talent" or (type(e.lv) == "number" and e.lv > 1 and ("level " .. e.lv)) or nil
  keys.infokey:SetText(c.keyName .. "  ·  " .. nm .. (when and ("  ·  " .. when) or "") .. "  ·  " .. (e.tier or "B") .. " tier")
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
  local n = { ok = 0, ready = 0, locked = 0, mine = 0 }
  BP.EachSlot(function(bar, i, slot, e, key, copied)
    if not e or copied then return end
    local st = BP.SlotState(slot, e)
    if st == "ok" then n.ok = n.ok + 1 elseif st == "place" or st == "upgrade" then n.ready = n.ready + 1
    elseif st == "locked" then n.locked = n.locked + 1 elseif st == "mine" then n.mine = n.mine + 1 end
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
      if pg then row.label:SetText(pg.label); row.sub:SetText(pg.sub or ""); row.ui:SetText(pg.ui or ("Bar 1 in " .. pg.label))
      else row.label:SetText(bar.label); row.sub:SetText(bar.sub); row.ui:SetText(bar.ui) end
    end
    for _, c in ipairs(keys.cells) do paintCell(c) end
    local n = counts()
    keys.status:SetText(string.format("%d on their keys  ·  %d ready  ·  %d come later%s",
      n.ok, n.ready, n.locked, n.mine > 0 and string.format("  ·  |cffff9e40%d hold your own buttons|r", n.mine) or ""))
    keys.force:SetShown(n.mine > 0)
    keys.fill:SetPrimary(n.mine == 0)
    keys.force:SetLabel("Use the plan on all " .. n.mine)
    keys.stealth:ClearAllPoints()
    keys.stealth:SetPoint("RIGHT", n.mine > 0 and keys.force or keys.fill, "LEFT", -8, 0)
    local pages = plan.pages or {}
    if (f.page or 0) > #pages then f.page = 0 end
    local nextPg = pages[(f.page or 0) + 1]
    keys.stealth:SetLabel(nextPg and (nextPg.label .. " bar") or "Normal bar")
    keys.stealth:SetShown(#pages > 0)
    if n.mine > 0 then
      keys.infokey:SetText(n.mine .. " keys already hold buttons you put there yourself (orange dot).")
      keys.info:SetText("Press Use the plan to swap them in. Nothing is lost: replaced spells stay in your spellbook, macros in your macro list, items in your bags.")
    else
      keys.infokey:SetText(db.keys and "Hover a key to see why it's there." or "The 12-key system is off (Setup tab), so these are only suggestions.")
      keys.info:SetText("Gold top edge: S tier, your fastest keys. Silver: A tier cooldowns. Bronze: B tier, situational. Grey: comes later. Click a key to pick its ability up.")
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
    tal.head:SetText(ng and ("Next point: |cffffd24a" .. ng[3] .. "|r, rank " .. ng[4] .. " of " .. ng[5] .. "  (" .. ng[2] .. " tree)") or
      "Talent order by level: 36 points in Combat, then 15 in Assassination")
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
        local tc = g.tree == "Combat" and C.combat or C.assassination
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
  elseif f.tab == "setup" then
    for k, cb in pairs(set.checks) do cb:SetChecked(db[k] and true or false) end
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
