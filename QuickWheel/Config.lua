-- QuickWheel settings window: /qw (or Esc > Options > AddOns > QuickWheel).
-- Plain frames only (no secure buttons), so it works in combat too.
-- Look: the wheel laid flat - the same night-blue glass and bronze edges, gold kept for the one
-- thing you're working on (the chosen line, its place on the mini wheel, and Save).
local QW = QuickWheel
local CreateFrame = QW.CreateFrame                 -- colour fix for bright screens (Core.lua)

local W_, H_ = 600, 522
local L1, R1 = 16, 316                     -- left column (lines) and right column (editor) edges
local MAXPAGES = 8                         -- the wheel has 8 page tabs
local CHANS = { false, "SAY", "PARTY", "RAID", "YELL", "GUILD", "WHISPER" }   -- false = Auto
local KINDNAME = { chat = "Chat line", emote = "Emote", mark = "Raid mark", wmark = "World marker" }
local KINDCOL = { chat = "ffffff", emote = "ff9a40", mark = "ffd100", wmark = "ffd100" }
local WHITE = "Interface\\Buttons\\WHITE8X8"
local MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
-- palette (shared with the wheel)
local NIGHT, PANEL, EDGE = { 0.03, 0.03, 0.07, 0.97 }, { 0.07, 0.07, 0.12, 1 }, { 0.42, 0.33, 0.14, 1 }
-- Screenshot 2026-11-24: colours set by code came out about twice as bright as set (Save's gold block clipped
-- to lemon). Save is now a gold frame and gold word, which reads well both ways. harness: PLAYER_SCREEN=1.
local GOLD, SOFT = { 1, 0.82, 0 }, { 0.62, 0.62, 0.68 }

local win, rows, ui
local cur = { page = 1, slot = nil, chan = false, kind = "chat", armed = nil }

local function list() return QW.Pages()[cur.page] end
local function status(msg, bad) if ui then ui.status:SetText((bad and "|cffff7070" or "|cff9be05a") .. msg .. "|r") end end
local function trim(t) return ((t or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
local function chanName(c) return c and (c:sub(1, 1) .. c:sub(2):lower()) or "Auto" end

local function tex(parent, layer, c, sub)
  local t = parent:CreateTexture(nil, layer, nil, sub)
  t:SetTexture(WHITE); t:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
  return t
end
local function round(t) if t.SetMask then pcall(t.SetMask, t, MASK) end; return t end
-- a small round dot: the mask file is a white circle, so tint it directly (masking a tiny square stays square in game)
local function dot(parent, layer, c)
  local t = parent:CreateTexture(nil, layer)
  t:SetTexture(MASK); t:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
  return t
end
local function at(f, x, y) f:SetPoint("TOPLEFT", win, "TOPLEFT", x, y) end

local function text(parent, font, x, y, s, color)
  local f = (parent or win):CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
  if parent == nil or parent == win then at(f, x, y) end
  if s then f:SetText(s) end
  if color then f:SetTextColor(color[1], color[2], color[3]) end
  return f
end

-- Flat buttons in the wheel's style. "primary" = gold (Save only), "quiet" = glass with a bronze edge.
local function button(name, label, w, h, x, y, onClick, style)
  local b = CreateFrame("Button", "QuickWheelConfig" .. name, win)
  b:SetSize(w, h); at(b, x, y)
  local primary = style == "primary"
  b.edge = tex(b, "BACKGROUND", primary and { 0.75, 0.58, 0.16, 1 } or EDGE); b.edge:SetAllPoints()
  b.fill = tex(b, "BORDER", PANEL)                     -- Save: a gold frame and gold word, not a gold block (it clipped to lemon in game)
  b.fill:SetPoint("TOPLEFT", 1, -1); b.fill:SetPoint("BOTTOMRIGHT", -1, 1)
  local hl = tex(b, "HIGHLIGHT", { 1, 1, 1, 0.10 }); hl:SetAllPoints()
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  b.label:SetPoint("CENTER", 0, 0)
  if primary then b.label:SetTextColor(GOLD[1], GOLD[2], GOLD[3]); b.label:SetFontObject("GameFontNormal") else b.label:SetTextColor(0.92, 0.92, 0.95) end
  b:SetFontString(b.label)
  b:SetText(label)
  b.primary = primary
  b:SetScript("OnClick", onClick)
  function b:SetOn(on)                              -- enabled look and state together
    self:SetEnabled(on)
    if self.primary then return end
    if on then self.label:SetTextColor(0.92, 0.92, 0.95); self.edge:SetVertexColor(EDGE[1], EDGE[2], EDGE[3], 1)
    else self.label:SetTextColor(0.42, 0.42, 0.46); self.edge:SetVertexColor(0.16, 0.16, 0.2, 1) end
    if on then self.fill:SetVertexColor(PANEL[1], PANEL[2], PANEL[3], 1) else self.fill:SetVertexColor(NIGHT[1], NIGHT[2], NIGHT[3], 1) end
  end
  return b
end

local function caption(s, x, y) return text(win, "GameFontNormalSmall", x, y, s, { 0.78, 0.72, 0.58 }) end

local function edit(name, w, x, y, maxLetters, onEnter)
  local e = CreateFrame("EditBox", "QuickWheelConfig" .. name, win, "InputBoxTemplate")
  e:SetSize(w, 22); at(e, x + 5, y)                 -- the box's art starts 5 px left of its frame
  e:SetAutoFocus(false)                             -- never grab the keyboard on its own
  e:SetMaxLetters(maxLetters)
  e:SetScript("OnEnterPressed", function(self) self:ClearFocus(); if onEnter then onEnter() end end)
  e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  return e
end

local function hline(y) local t = tex(win, "BORDER", { 0.22, 0.19, 0.12, 1 }); t:SetHeight(1); t:SetPoint("TOPLEFT", win, "TOPLEFT", 1, y); t:SetPoint("TOPRIGHT", win, "TOPRIGHT", -1, y); return t end

local function preview(e)
  local what
  if e.kind == "chat" then what = e.text or ""
  elseif e.kind == "emote" then what = "/" .. (e.token or ""):lower()
  elseif e.kind == "mark" then what = e.text or "raid mark"
  else what = "world marker" end
  if #what > 24 then what = what:sub(1, 23) .. "..." end
  return what
end

local fill        -- forward

-- the mini wheel: where the chosen line sits when you open the real one
local function paintMini(slot, n)
  for i, d in ipairs(ui.mini) do
    if i > n then d:Hide()
    else
      local a = math.rad(90 - (i - 1) * 360 / n)
      local r = 22
      d:ClearAllPoints(); d:SetPoint("CENTER", ui.miniHub, "CENTER", math.cos(a) * r, math.sin(a) * r)
      if i == slot then d:SetSize(11, 11); d:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 1)
      else d:SetSize(7, 7); d:SetVertexColor(0.45, 0.45, 0.52, 1) end
      d:Show()
    end
  end
end

-- Show one line in the editor.
local function showLine(slot)
  cur.slot = slot
  local e = slot and list()[slot]
  for i, r in ipairs(rows) do
    local on = i == slot
    r.sel:SetShown(on); r.bar:SetShown(on)
    if r.empty then r.name:SetTextColor(SOFT[1], SOFT[2], SOFT[3])      -- the free slot stays quiet
    else r.name:SetTextColor(on and GOLD[1] or 0.95, on and GOLD[2] or 0.95, on and GOLD[3] or 0.95) end
  end
  local has = e ~= nil
  for _, w in ipairs({ ui.label, ui.text, ui.icon, ui.kind, ui.chan, ui.up, ui.down, ui.del, ui.save }) do w:SetShown(has) end
  for _, f in ipairs({ ui.lLabel, ui.lText, ui.lIcon, ui.tip, ui.iconTex, ui.miniHub, ui.where, ui.lKind, ui.lChan }) do f:SetShown(has) end
  for _, d in ipairs(ui.mini) do d:SetShown(has) end
  ui.empty:SetShown(not has)
  if not has then return end
  paintMini(slot, #list())
  local dirs = { "north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west" }
  ui.where:SetText(#list() == 8 and ("slot " .. slot .. ", " .. dirs[slot]) or ("slot " .. slot .. " of " .. #list()))
  cur.kind = e.kind
  cur.chan = e.chan and e.chan:upper() or false
  ui.label:SetText(e.label or "")
  ui.kind:SetText(KINDNAME[e.kind] or e.kind)
  ui.kind:SetOn(e.kind == "chat" or e.kind == "emote")      -- marks stay marks
  local showText = e.kind ~= "wmark"
  ui.text:SetShown(showText); ui.lText:SetShown(showText); ui.tip:SetShown(e.kind == "chat" or e.kind == "mark")
  ui.text:SetText(e.kind == "emote" and (e.token or "") or (e.text or ""))
  ui.lText:SetText(e.kind == "emote" and "EMOTE" or e.kind == "mark" and "CALL-OUT (OPTIONAL)" or "TEXT")
  ui.chan:SetShown(e.kind == "chat" or e.kind == "mark"); ui.lChan:SetShown(e.kind == "chat" or e.kind == "mark")
  ui.chan:SetText(chanName(cur.chan))
  local iconOK = e.kind == "chat" or e.kind == "emote"
  ui.icon:SetShown(iconOK); ui.lIcon:SetShown(iconOK)
  ui.icon:SetText(e.icon or "")
  if iconOK and e.icon and QW.HasFile("Interface\\Icons\\" .. e.icon) then ui.iconTex:SetTexture("Interface\\Icons\\" .. e.icon); ui.iconTex:Show() else ui.iconTex:Hide() end
  ui.up:SetOn(slot > 1); ui.down:SetOn(slot < #list())
end

-- Write the editor back into the line. Copies the default pages into your saved pages first.
local function save()
  local all = QW.Ensure()
  local p = all[cur.page]
  local e = cur.slot and p and p[cur.slot]
  if not e then return end
  local lab, txt, icon = trim(ui.label:GetText()), trim(ui.text:GetText()), trim(ui.icon:GetText())
  local warn
  if cur.kind == "chat" then
    if txt == "" then status("type the line to send first.", true); return end
    e.kind, e.text, e.token = "chat", txt, nil
    e.chan = cur.chan or nil
  elseif cur.kind == "emote" then
    local tok = txt:gsub("^/", ""):upper()
    if not tok:match("^%a+$") then status("an emote is one word, like WAVE or SALUTE.", true); return end
    e.kind, e.token, e.text, e.chan = "emote", tok, nil, nil
  elseif cur.kind == "mark" then
    e.text = txt ~= "" and txt or nil
    e.chan = cur.chan or nil
  end
  if lab == "" then lab = (e.kind == "emote" and e.token or (e.text or "?")):match("^(%S+)") or "?" end
  e.label = lab
  if e.kind == "chat" or e.kind == "emote" then
    icon = icon:gsub("^[Ii]nterface\\[Ii]cons\\", "")
    if icon == "" then e.icon = nil
    else
      e.icon = icon
      if not QW.HasFile("Interface\\Icons\\" .. icon) then warn = "saved - but no icon called \"" .. icon .. "\" was found, so it shows a letter." end
    end
  end
  QW.RefreshIfOpen()
  fill()
  showLine(cur.slot)
  if warn then status(warn, true) else status("saved.") end
end

function fill()
  local l = list()
  if not l then cur.page = 1; l = list() end
  local n = #QW.Pages()
  ui.pageName:SetText(l.name or "")
  ui.count:SetText(cur.page .. "/" .. n)
  for i, r in ipairs(rows) do
    local e = l[i]
    r.empty = not e
    if e then
      r.num:SetText(tostring(i)); r.kind:Show(); r.name:SetTextColor(1, 1, 1)
      r.name:SetText(e.label or "?")
      r.label:SetText(e.label or "?")               -- (kept for the tests and screen readers)
      r.what:SetText(preview(e))
      local c = KINDCOL[e.kind] or "ffffff"
      r.kind:SetVertexColor(tonumber(c:sub(1, 2), 16) / 255, tonumber(c:sub(3, 4), 16) / 255, tonumber(c:sub(5, 6), 16) / 255, 1)
      r:Show()
    else                                              -- free slots show as quiet rows: the list is always 8 tall, no gap
      r.num:SetText(tostring(i)); r.kind:Hide()
      r.name:SetText(i == #l + 1 and "+ empty slot: click to add" or "empty slot"); r.name:SetTextColor(SOFT[1], SOFT[2], SOFT[3])
      r.label:SetText(""); r.what:SetText("")
      r:Show()
    end
  end
  ui.add:SetOn(#l < QW.RING)
  ui.add:Hide()                                       -- the empty-slot rows do this now (the function stays for /qw and tests)
  ui.add:SetText(#l < QW.RING and "+  Add a line" or "Page full - 8 lines")
  ui.delPage:SetOn(#l == 0 and n > 1)
  ui.newPage:SetOn(n < MAXPAGES)
  ui.optSound:SetChecked(QuickWheelDB.sound ~= false)
  ui.optNumbers:SetChecked(QuickWheelDB.numbers ~= false)
  ui.optCentre:SetChecked(QuickWheelDB.center and true or false)
  if ui.optMore then ui.optMore:SetChecked(QuickWheelDB.extraPages and true or false) end
  if ui.optScreen then ui.optScreen:SetChecked(QW.ScreenFix()) end
  if ui.optAccent then ui.optAccent:SetChecked(QW.AccentOn and QW.AccentOn() and true or false) end
  if cur.slot and not l[cur.slot] then cur.slot = #l > 0 and #l or nil end
end

local function goPage(d)
  local n = #QW.Pages()
  cur.page = (cur.page - 1 + d) % n + 1
  fill(); showLine(#list() > 0 and 1 or nil); status("")
end

local function build()
  win = CreateFrame("Frame", "QuickWheelConfig", UIParent)
  win:SetSize(W_, H_); win:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
  win:SetFrameStrata("DIALOG")
  win:EnableMouse(true); win:SetMovable(true); win:SetClampedToScreen(true)
  win:RegisterForDrag("LeftButton")
  win:SetScript("OnDragStart", function(self) self:StartMoving() end)
  win:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
  tinsert(UISpecialFrames, "QuickWheelConfig")          -- Esc closes it
  local edge = tex(win, "BACKGROUND", EDGE, -2); edge:SetPoint("TOPLEFT", -1, 1); edge:SetPoint("BOTTOMRIGHT", 1, -1)
  local bg = tex(win, "BACKGROUND", NIGHT, -1); bg:SetAllPoints()
  local head = tex(win, "BACKGROUND", PANEL, 0); head:SetPoint("TOPLEFT", 0, 0); head:SetPoint("TOPRIGHT", 0, 0); head:SetHeight(44)
  local foot = tex(win, "BACKGROUND", PANEL, 0); foot:SetPoint("BOTTOMLEFT", 0, 0); foot:SetPoint("BOTTOMRIGHT", 0, 0); foot:SetHeight(44)
  hline(-44); hline(-(H_ - 44))
  win:Hide()

  ui = {}
  -- header: name, how to open it, version
  text(win, "GameFontNormalLarge", L1, -14, "QuickWheel")
  local key = QW.OpenKey and QW.OpenKey()
  ui.keyInfo = text(win, "GameFontHighlightSmall", 122, -18, (key and ("Hold " .. key .. " to open the wheel") or "No key yet: set it in Esc > Options > Keybindings"), SOFT)
  local close = CreateFrame("Button", "QuickWheelConfigClose", win, "UIPanelCloseButton")
  close:SetSize(26, 26); close:SetPoint("TOPRIGHT", win, "TOPRIGHT", -8, -9)
  close:SetScript("OnClick", function() win:Hide() end)

  -- left column: the page, then its lines
  caption("PAGE", L1, -58)
  ui.count = text(win, "GameFontHighlightSmall", 250, -58, "", SOFT)
  button("Prev", "<", 24, 24, L1, -72, function() goPage(-1) end)
  ui.pageName = edit("PageName", 210, L1 + 30, -73, 16, function()
    local name = trim(ui.pageName:GetText())
    if name == "" then return end
    QW.Ensure()[cur.page].name = name; QW.RefreshIfOpen(); fill(); status("page renamed.")
  end)
  button("Next", ">", 24, 24, L1 + 250, -72, function() goPage(1) end)

  rows = {}
  for i = 1, QW.RING do
    local r = CreateFrame("Button", "QuickWheelConfigRow" .. i, win)
    r:SetSize(274, 28); at(r, L1, -106 - (i - 1) * 31)
    local rb = tex(r, "BACKGROUND", { 1, 1, 1, 0.04 }); rb:SetAllPoints()
    r.sel = tex(r, "BORDER", { 0.10, 0.085, 0.035, 1 }); r.sel:SetAllPoints(); r.sel:Hide()
    r.bar = tex(r, "ARTWORK", { GOLD[1], GOLD[2], GOLD[3], 1 }); r.bar:SetPoint("TOPLEFT", 0, 0); r.bar:SetPoint("BOTTOMLEFT", 0, 0); r.bar:SetWidth(3); r.bar:Hide()
    local hl = tex(r, "HIGHLIGHT", { 1, 1, 1, 0.07 }); hl:SetAllPoints()
    r.num = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.num:SetPoint("CENTER", r, "LEFT", 16, 0); r.num:SetTextColor(SOFT[1], SOFT[2], SOFT[3])
    r.kind = dot(r, "ARTWORK", { 1, 1, 1, 1 }); r.kind:SetSize(6, 6); r.kind:SetPoint("CENTER", r, "LEFT", 32, 0)   -- chat white, emote orange, mark gold
    r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    r.name:SetPoint("LEFT", r, "LEFT", 42, 0)
    r.what = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.what:SetPoint("RIGHT", r, "RIGHT", -10, 0); r.what:SetJustifyH("RIGHT"); r.what:SetWidth(130); r.what:SetTextColor(SOFT[1], SOFT[2], SOFT[3])
    if r.what.SetWordWrap then r.what:SetWordWrap(false) end
    r.label = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); r.label:Hide()
    r:SetScript("OnClick", function(self)
      if self.empty then ui.addLine(); return end     -- the free slot adds a line, like "+ Add a line"
      showLine(i); status("")
    end)
    rows[i] = r
  end
  function ui.addLine()
    local p = QW.Ensure()[cur.page]
    if #p >= QW.RING then status("a page holds 8 lines (more gets slow to aim). Make a new page.", true); return end
    p[#p + 1] = { kind = "chat", label = "New", text = "Hello!" }
    QW.RefreshIfOpen(); fill(); showLine(#p); status("added - change it on the right, then Save.")
  end
  ui.add = button("Add", "+  Add a line", 274, 26, L1, -357, function() ui.addLine() end)

  -- right column: the chosen line
  caption("THIS LINE", R1, -58)
  ui.miniHub = dot(win, "ARTWORK", { 0.12, 0.12, 0.18, 1 }); ui.miniHub:SetSize(14, 14); at(ui.miniHub, R1 + 18, -92)
  ui.mini = {}
  for i = 1, QW.RING do ui.mini[i] = dot(win, "OVERLAY", { 1, 1, 1, 1 }) end
  ui.where = text(win, "GameFontHighlightSmall", R1 + 66, -122, "", SOFT)     -- under the type buttons, beside the mini wheel
  ui.lKind = caption("TYPE", R1 + 66, -78)
  ui.lChan = caption("SEND TO", R1 + 170, -78)
  ui.kind = button("Kind", "Chat line", 98, 24, R1 + 66, -92, function()
    if cur.kind == "chat" then cur.kind = "emote"; ui.text:SetText("WAVE"); ui.lText:SetText("EMOTE"); ui.chan:Hide(); ui.lChan:Hide(); ui.tip:Hide()
    elseif cur.kind == "emote" then cur.kind = "chat"; ui.text:SetText(""); ui.lText:SetText("TEXT"); ui.chan:Show(); ui.lChan:Show(); ui.tip:Show() end
    ui.kind:SetText(KINDNAME[cur.kind])
    status("now Save to keep it as " .. (cur.kind == "emote" and "an emote" or "a chat line") .. ".")
  end)
  ui.chan = button("Chan", "Auto", 98, 24, R1 + 170, -92, function()
    local i = 1
    for k, v in ipairs(CHANS) do if v == cur.chan then i = k end end
    cur.chan = CHANS[i % #CHANS + 1]
    ui.chan:SetText(chanName(cur.chan))
  end)
  ui.lLabel = caption("LABEL ON THE WHEEL", R1, -146)
  ui.label = edit("Label", 263, R1, -160, 16, save)
  ui.lText = caption("TEXT", R1, -194)
  ui.text = edit("Text", 263, R1, -208, 255, save)
  ui.tip = text(win, "GameFontHighlightSmall", R1, -236, "%t target · %h health · %m mana · %z place", { 0.8, 0.8, 0.86 })
  ui.tip:SetWidth(268); ui.tip:SetJustifyH("LEFT")
  ui.lIcon = caption("ICON (A FILE NAME, LIKE Ability_Sap)", R1, -268)
  ui.icon = edit("Icon", 233, R1, -282, 64, save)
  ui.iconTex = round(win:CreateTexture(nil, "ARTWORK")); ui.iconTex:SetSize(24, 24); at(ui.iconTex, R1 + 244, -281)
  ui.up = button("Up", "Up", 52, 26, R1, -318, function()
    local p = QW.Ensure()[cur.page]; local i = cur.slot
    if not i or i < 2 then return end
    p[i], p[i - 1] = p[i - 1], p[i]; QW.RefreshIfOpen(); fill(); showLine(i - 1); status("moved up.")
  end)
  ui.down = button("Down", "Down", 52, 26, R1 + 58, -318, function()
    local p = QW.Ensure()[cur.page]; local i = cur.slot
    if not i or i >= #p then return end
    p[i], p[i + 1] = p[i + 1], p[i]; QW.RefreshIfOpen(); fill(); showLine(i + 1); status("moved down.")
  end)
  ui.del = button("Delete", "Delete", 62, 26, R1 + 116, -318, function()
    local p = QW.Ensure()[cur.page]; local i = cur.slot
    if not i or not p[i] then return end
    local gone = p[i].label
    table.remove(p, i); QW.RefreshIfOpen(); fill(); showLine(#p > 0 and math.min(i, #p) or nil); status("deleted \"" .. (gone or "?") .. "\".")
  end)
  ui.save = button("Save", "Save", 84, 26, R1 + 184, -318, save, "primary")
  ui.status = text(win, "GameFontHighlight", L1, -(H_ - 16), "")             -- status bar in the footer
  ui.status:SetWidth(460); ui.status:SetJustifyH("LEFT")
  ui.empty = text(win, "GameFontHighlight", R1, -92, "This page is empty.\nAdd a line on the left.", SOFT)
  ui.empty:SetJustifyH("LEFT")

  -- footer: page tools on the left, options on the right
  ui.newPage = button("NewPage", "New page", 134, 24, L1, -386, function()
    local all = QW.Ensure()
    if #all >= MAXPAGES then status("8 pages is the most the wheel can show.", true); return end
    all[#all + 1] = { name = "Page " .. (#all + 1) }
    cur.page = #all; fill(); showLine(nil); status("new empty page - add lines to it.")
  end)
  ui.delPage = button("DelPage", "Delete empty page", 134, 24, L1 + 140, -386, function()
    local all = QW.Ensure()
    if #all[cur.page] > 0 then status("empty the page first (delete its lines).", true); return end
    table.remove(all, cur.page); cur.page = math.max(1, cur.page - 1); QW.RefreshIfOpen(); fill(); showLine(#list() > 0 and 1 or nil); status("page deleted.")
  end)
  local function check(name, label, x, y, get, set)
    local c = CreateFrame("CheckButton", "QuickWheelConfig" .. name, win, "UICheckButtonTemplate")
    c:SetSize(24, 24); at(c, x, y)
    local t = c:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    t:SetPoint("LEFT", c, "RIGHT", 4, 0); t:SetText(label)
    c:SetScript("OnClick", function(self) local v = not get(); set(v); self:SetChecked(v); QW.RefreshIfOpen() end)
    return c
  end
  ui.lOpt = caption("OPTIONS", R1, -360)
  ui.optSound = check("OptSound", "Tick sound", R1, -374, function() return QuickWheelDB.sound ~= false end, function(v) QuickWheelDB.sound = v end)
  ui.optNumbers = check("OptNumbers", "Number keys 1-8", R1 + 120, -374, function() return QuickWheelDB.numbers ~= false end, function(v) QuickWheelDB.numbers = v end)
  ui.optCentre = check("OptCentre", "Open at screen centre", R1, -398, function() return QuickWheelDB.center and true or false end, function(v) QuickWheelDB.center = v or nil end)
  ui.optMore = check("OptMore", "More pages", R1 + 120, -422, function() return QuickWheelDB.extraPages and true or false end,
    function(v) QuickWheelDB.extraPages = v or nil; if QW.RefreshPages then QW.RefreshPages() end; if fill then fill() end end)
  ui.optAccent = check("OptAccent", "Troll accent", R1, -422, function() return QW.AccentOn and QW.AccentOn() end,
    function(v) QuickWheelDB.accent = v and "troll" or "off" end)
  ui.optScreen = check("OptScreen", "Colours for a bright screen", R1, -446, function() return QW.ScreenFix() end,
    function(v) QuickWheelDB.screenfix = (not v) and false or nil; status("colours change after /reload.") end)
  ui.reset = button("Reset", "Reset all", 86, 24, W_ - 16 - 86, -(H_ - 32), function(self)
    local now = GetTime()
    if cur.armed and now - cur.armed < 4 then
      cur.armed = nil; QuickWheelDB.pages = nil; cur.page = 1
      self:SetText("Reset all"); QW.RefreshIfOpen(); fill(); showLine(1); status("back to the default lines.")
    else
      cur.armed = now; self:SetText("Sure?"); status("Reset all removes every change you made to the lines. Click again to confirm.", true)
    end
  end)
end

function QW.OpenConfig()
  if not win then build() end
  if not QW.Pages()[cur.page] then cur.page = 1 end
  fill(); showLine(cur.slot or (#list() > 0 and 1 or nil)); status("")
  win:Show()
end

-- Esc > Options > AddOns > QuickWheel: a small page with a button that opens the window.
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
  if QW.settingsCat or not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
  local ok = pcall(function()
    local panel = CreateFrame("Frame")
    panel:Hide()
    local t = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); t:SetPoint("TOPLEFT", 16, -16); t:SetText("QuickWheel")
    local d = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); d:SetPoint("TOPLEFT", 16, -44)
    d:SetText("Edit your wheel's lines, icons and channels in its own window (or type /qw).")
    local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    b:SetSize(200, 26); b:SetPoint("TOPLEFT", 16, -72); b:SetText("Open QuickWheel settings")
    b:SetScript("OnClick", function()
      if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel then pcall(HideUIPanel, SettingsPanel) end
      QW.OpenConfig()
    end)
    local cat = Settings.RegisterCanvasLayoutCategory(panel, "QuickWheel")
    Settings.RegisterAddOnCategory(cat)
    QW.settingsCat = cat
  end)
  if not ok then QW.settingsCat = nil end
end)
