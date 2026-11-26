-- AllyBeacon: find your group.
-- Idea: a compass of your friends - a faint ring around you with a class-coloured needle per ally,
-- so you can turn toward them. Outdoors only (the game hides positions in instances); the roster
-- panel works everywhere. Group mode gives friendly players big class-coloured names while grouped.
-- Nothing here acts for you: it only shows things.
local AB = AllyBeacon
local DEFAULTS = { arrows = "hold", group = true, scale = 1, radius = 150 }
local FAR = 40                                     -- "far" mode: only allies further than this (yards)
local LEADER = "|TInterface\\GroupFrame\\UI-Group-LeaderIcon:12:12:0:0|t "
-- the needle art: the minimap's player arrow, or a plain arrow if this client lacks it
local ARROW = "Interface\\Minimap\\MinimapArrow"
if GetFileIDFromPath and not GetFileIDFromPath(ARROW) then ARROW = "Interface\\Buttons\\Arrow-Up-Up" end
local MAXPINS = 10

local function say(msg) print("|cff66ccffAllyBeacon:|r " .. msg) end
local function db() return AllyBeaconDB end

-- class colours lifted toward white for text, so dark ones (shaman, warlock) stay readable
local function textColor(r, g, b) return r + (1 - r) * 0.35, g + (1 - g) * 0.35, b + (1 - b) * 0.35 end
local MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local WHITE = "Interface\\Buttons\\WHITE8X8"

-- ---------------------------------------------------------------- group mode (nameplate settings)
local function getCVar(k) if C_CVar and C_CVar.GetCVar then return C_CVar.GetCVar(k) end; return GetCVar and GetCVar(k) end
local function setCVar(k, v) if C_CVar and C_CVar.SetCVar then return C_CVar.SetCVar(k, v) end; return SetCVar(k, v) end

local pending
local function applyGroupMode()
  if InCombatLockdown() then pending = true; return end      -- nameplate settings can't change in combat
  pending = false
  local want = db().group and IsInGroup()
  if want and not db().saved then
    db().saved = {}
    for k, v in pairs(AB.GROUP_CVARS) do
      local cur = getCVar(k)
      if cur ~= nil then db().saved[k] = cur; pcall(setCVar, k, v) end
    end
  elseif not want and db().saved then
    for k, v in pairs(db().saved) do pcall(setCVar, k, v) end
    db().saved = nil
  end
end
AB.ApplyGroupMode = applyGroupMode

-- ---------------------------------------------------------------- the compass ring
local radar, roster, pins, ticks = nil, nil, {}, {}
local holding = false
local function R() return db().radius or 150 end

local function pin(i)
  if pins[i] then return pins[i] end
  local p = CreateFrame("Frame", nil, radar)
  p:SetSize(30, 30)
  p.arrow = p:CreateTexture(nil, "ARTWORK")
  p.arrow:SetTexture(ARROW)
  if p.arrow.SetDesaturated then p.arrow:SetDesaturated(true) end   -- grey art, so the class colour tints cleanly
  p.arrow:SetSize(30, 30); p.arrow:SetPoint("CENTER")
  p.label = CreateFrame("Frame", nil, p)
  p.label:SetSize(10, 18)
  p.plate = p.label:CreateTexture(nil, "BACKGROUND")
  p.plate:SetTexture(WHITE); p.plate:SetVertexColor(0.02, 0.02, 0.05, 0.78); p.plate:SetAllPoints()
  p.name = p.label:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  p.name:SetPoint("LEFT", p.label, "LEFT", 6, 0)
  p.dist = p.label:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  p.dist:SetPoint("LEFT", p.name, "RIGHT", 5, 0)
  pins[i] = p
  return p
end

-- keep pins apart: spread angles so neighbours are at least `gap` radians apart (needles still point true)
local function spread(list, gap)
  table.sort(list, function(a, b) return a.ang < b.ang end)
  for _ = 1, 6 do
    for i = 2, #list do
      local d = list[i].ang - list[i - 1].ang
      if d < gap then local m = (gap - d) / 2; list[i - 1].ang = list[i - 1].ang - m; list[i].ang = list[i].ang + m end
    end
    if #list > 1 then
      local d = (list[1].ang + 2 * math.pi) - list[#list].ang
      if d < gap then local m = (gap - d) / 2; list[#list].ang = list[#list].ang - m; list[1].ang = list[1].ang + m end
    end
  end
end

local ROLEORDER = { TANK = 1, HEALER = 2, DAMAGER = 3, NONE = 4 }
local function updateRadar()
  local units = AB.Units()
  local myN, myW = AB.Pos("player")
  local facing = GetPlayerFacing and GetPlayerFacing()
  local ok = myN and AB.Usable(facing)
  if not ok and #units > 0 and roster:IsShown() then
    radar.why:Hide()
  elseif not ok and #units > 0 then
    local kind = AB.InstanceKind()
    radar.why:SetText(kind and kind ~= "none" and "Arrows work outdoors only. In dungeons and raids the game hides where allies are - the list still works."
      or "Positions are hidden right now. The list on the right still works.")
    radar.why:Show()
  else radar.why:Hide() end
  local list = {}
  if ok then
    for _, u in ipairs(units) do
      local n, w = AB.Pos(u)
      if n then
        local dx, dy, dist, rel = AB.Relative(myN, myW, n, w, facing)
        local role = UnitGroupRolesAssigned and UnitGroupRolesAssigned(u) or "NONE"
        if db().arrows ~= "far" or holding or dist > FAR then
          list[#list + 1] = { u = u, ang = math.atan2(dx, dy), rel = rel, dist = dist, role = role,
            dead = UnitIsDeadOrGhost and UnitIsDeadOrGhost(u), lead = UnitIsGroupLeader and UnitIsGroupLeader(u) }
        end
      end
    end
  end
  -- raids: tanks and healers first, then the nearest; the rest are counted
  table.sort(list, function(a, b)
    local ra, rb = ROLEORDER[a.role] or 4, ROLEORDER[b.role] or 4
    if ra ~= rb then return ra < rb end
    return a.dist < b.dist
  end)
  local extra = math.max(0, #list - MAXPINS)
  for i = #list, MAXPINS + 1, -1 do list[i] = nil end
  spread(list, 2 * math.asin(math.min(1, 19 / R())))          -- room for a 38 px needle on the ring
  local r = R()
  local labels = {}
  for i, it in ipairs(list) do
    local p = pin(i)
    local x, y = math.sin(it.ang) * r, math.cos(it.ang) * r
    p:ClearAllPoints(); p:SetPoint("CENTER", radar, "CENTER", x, y)
    if p.arrow.SetRotation then p.arrow:SetRotation(it.rel) end
    local big = it.role == "TANK" or it.role == "HEALER"         -- the people you look for first
    p.arrow:SetSize(big and 36 or 28, big and 36 or 28)
    local cr, cg, cb = AB.ClassColor(it.u)
    if it.dead then cr, cg, cb = 0.5, 0.5, 0.5 end
    p.arrow:SetVertexColor(cr, cg, cb, 1)
    p.arrow:SetAlpha((it.dist < 12 and not it.dead) and 0.5 or 1)   -- close by: you can see them anyway
    p.name:SetText((it.lead and LEADER or "") .. AB.Name(it.u)); p.name:SetTextColor(textColor(cr, cg, cb))
    p.dist:SetText(it.dead and string.format("%d yd |cffff6060dead|r", it.dist) or string.format("%d yd", it.dist))
    local lw = p.name:GetStringWidth() + p.dist:GetStringWidth() + 17
    p.label:SetWidth(lw)
    -- the label sits outside the ring, on the side away from the centre
    local side = (math.abs(x) < 40) and 0 or (x > 0 and 1 or -1)
    local lx = side == 0 and x or (x + side * (22 + lw / 2))
    local ly = side == 0 and (y + (y > 0 and 30 or -30)) or y
    labels[#labels + 1] = { p = p, x = lx, y = ly, w = lw, h = 18, side = side }
  end
  -- push overlapping labels apart vertically (same side), a few passes
  for _ = 1, 8 do
    local moved = false
    for i = 1, #labels do for j = i + 1, #labels do
      local a, c = labels[i], labels[j]
      if math.abs(a.x - c.x) < (a.w + c.w) / 2 + 2 and math.abs(a.y - c.y) < 20 then
        local push = (20 - math.abs(a.y - c.y)) / 2 + 0.5
        if a.y >= c.y then a.y, c.y = a.y + push, c.y - push else a.y, c.y = a.y - push, c.y + push end
        moved = true
      end
    end end
    if not moved then break end
  end
  for _, l in ipairs(labels) do
    l.p.label:ClearAllPoints(); l.p.label:SetPoint("CENTER", radar, "CENTER", l.x, l.y)
    l.p:Show()
  end
  for i = #list + 1, #pins do pins[i]:Hide() end
  radar.more:SetText(extra > 0 and string.format("+%d more not shown (tanks, healers and the nearest come first)", extra) or "")
  radar.more:SetShown(ok and not (roster and roster:IsShown()))
  radar.note:ClearAllPoints(); radar.note:SetPoint("TOP", radar, "CENTER", 0, -R() - 44)
  radar.FitNote()
  for i, t in ipairs(ticks) do
    local a = (i - 1) / #ticks * 2 * math.pi
    t:ClearAllPoints(); t:SetPoint("CENTER", radar, "CENTER", math.sin(a) * r, math.cos(a) * r)
    t:SetShown(ok)
  end
end

-- ---------------------------------------------------------------- roster panel
local rows = {}
local ROLETAG = { TANK = "|cff6fa8ffTANK|r", HEALER = "|cff6fe08aHEAL|r", DAMAGER = "|cffff8a7aDPS|r", NONE = "" }
local MAXROWS = 10
local function row(i)
  if rows[i] then return rows[i] end
  local r = CreateFrame("Frame", nil, roster)
  r:SetSize(236, 20); r:SetPoint("TOPLEFT", roster, "TOPLEFT", 8, -30 - (i - 1) * 21)
  r.role = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.role:SetPoint("LEFT", 2, 0); r.role:SetWidth(36); r.role:SetJustifyH("LEFT")
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); r.name:SetPoint("LEFT", 40, 0)
  r.state = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.state:SetPoint("RIGHT", -4, 0)
  rows[i] = r
  return r
end
local function stateOf(u)
  if UnitIsConnected and UnitIsConnected(u) == false then return "|cff9a9aa6offline|r", 1 end
  if UnitIsDeadOrGhost and UnitIsDeadOrGhost(u) then return "|cffff6060dead|r", 2 end
  if UnitInRange then
    local inR, checked = UnitInRange(u)
    if AB.Usable(inR) and AB.Usable(checked) and checked and not inR then return "|cffffb84dfar away|r", 3 end
  end
  return "", 9
end
local function updateRoster()
  local units = AB.Units()
  local list = {}
  for _, u in ipairs(units) do
    local s, pri = stateOf(u)
    local role = UnitGroupRolesAssigned and UnitGroupRolesAssigned(u) or "NONE"
    list[#list + 1] = { u = u, s = s, pri = pri, role = role }
  end
  -- problems first (offline, dead, far), then tanks and healers
  table.sort(list, function(a, b)
    if a.pri ~= b.pri then return a.pri < b.pri end
    return (ROLEORDER[a.role] or 4) < (ROLEORDER[b.role] or 4)
  end)
  local n = math.min(#list, MAXROWS)
  for i = 1, n do
    local it, r = list[i], row(i)
    local cr, cg, cb = AB.ClassColor(it.u)
    r.role:SetText(ROLETAG[it.role] or "")
    r.name:SetText(((UnitIsGroupLeader and UnitIsGroupLeader(it.u)) and LEADER or "") .. AB.Name(it.u)); r.name:SetTextColor(textColor(cr, cg, cb))
    r.state:SetText(it.s)
    r:Show()
  end
  for i = n + 1, #rows do rows[i]:Hide() end
  roster.more:SetText(#list > MAXROWS and string.format("+%d more, all fine", #list - MAXROWS) or "")
  roster:SetHeight(40 + n * 21 + (#list > MAXROWS and 16 or 0) + ((AB.InstanceKind() == "none" and AB.Pos("player")) and 0 or 22))
  roster.title:SetText(IsInRaid() and string.format("Raid  |cff9a9aa6%d|r", #list + 1) or "Your group")
  local outside = AB.InstanceKind() == "none" and AB.Pos("player")
  roster.hint:SetText(outside and "" or "No arrows here: in dungeons the game hides where allies are.")
  roster.hint:SetShown(not outside)
  local top = outside and 30 or 52
  for i = 1, n do rows[i]:ClearAllPoints(); rows[i]:SetPoint("TOPLEFT", roster, "TOPLEFT", 8, -top - (i - 1) * 21) end
end

-- ---------------------------------------------------------------- showing
local function wantArrows() return db().arrows == "always" or db().arrows == "far" or (db().arrows == "hold" and holding) end
local function refresh()
  local grouped = #AB.Units() > 0
  radar:SetScale(db().scale or 1)
  radar:SetShown(grouped and wantArrows())
  roster:SetShown(grouped and holding)
  if radar:IsShown() then updateRadar() end
  if roster:IsShown() then updateRoster() end
  if holding and not grouped then
    radar.solo:Show(); radar:Show(); radar.why:Hide()
    for _, p in ipairs(pins) do p:Hide() end
    for _, t in ipairs(ticks) do t:Hide() end
  else radar.solo:Hide() end
  radar.FitNote()
end
AB.Refresh = refresh

local function build()
  radar = CreateFrame("Frame", "AllyBeaconRadar", UIParent)
  radar:SetSize(560, 460)
  radar:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  radar:SetFrameStrata("HIGH")
  radar:Hide()
  for i = 1, 48 do                                  -- a faint dotted ring; the top dot (ahead of you) is brighter
    local t = radar:CreateTexture(nil, "BACKGROUND")
    t:SetTexture(MASK); t:SetSize(i == 1 and 6 or 3, i == 1 and 6 or 3)
    t:SetVertexColor(1, 1, 1, i == 1 and 0.8 or 0.35)
    ticks[i] = t
  end
  -- one backed note under the ring: why arrows are off, "not in a group", or "+N more"
  radar.note = CreateFrame("Frame", nil, radar)
  radar.note:SetSize(340, 24); radar.note:SetPoint("TOP", radar, "CENTER", 0, -R() - 40)
  local nb = radar.note:CreateTexture(nil, "BACKGROUND"); nb:SetTexture(WHITE); nb:SetVertexColor(0.02, 0.02, 0.05, 0.82); nb:SetAllPoints()
  radar.why = radar.note:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  radar.why:SetPoint("CENTER"); radar.why:SetWidth(324)
  radar.solo = radar.note:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  radar.solo:SetPoint("CENTER"); radar.solo:SetText("You're not in a group.")
  radar.more = radar.note:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  radar.more:SetPoint("CENTER")
  -- show the note only when one of its lines has something to say
  function radar.FitNote()
    local h = 0
    for _, f in ipairs({ radar.why, radar.solo, radar.more }) do
      if f:IsShown() and (f:GetText() or "") ~= "" then h = math.max(h, (f.GetStringHeight and f:GetStringHeight() or 14) + 10) end
    end
    radar.note:SetHeight(math.max(h, 24)); radar.note:SetShown(h > 0)
  end
  local acc = 0
  radar:SetScript("OnUpdate", function(_, dt) acc = acc + (dt or 0); if acc >= 0.05 then acc = 0; if #AB.Units() > 0 then updateRadar() end end end)

  roster = CreateFrame("Frame", "AllyBeaconRoster", UIParent)
  roster:SetSize(252, 40)
  roster:SetPoint("LEFT", UIParent, "CENTER", 300, 0)
  roster:SetFrameStrata("HIGH")
  roster.edge = roster:CreateTexture(nil, "BACKGROUND", nil, -1); roster.edge:SetTexture(WHITE); roster.edge:SetVertexColor(0.24, 0.42, 0.55, 1)
  roster.edge:SetPoint("TOPLEFT", -1, 1); roster.edge:SetPoint("BOTTOMRIGHT", 1, -1)
  roster.bg = roster:CreateTexture(nil, "BACKGROUND"); roster.bg:SetTexture(WHITE); roster.bg:SetVertexColor(0.03, 0.04, 0.07, 0.92); roster.bg:SetAllPoints()
  roster.title = roster:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  roster.title:SetPoint("TOPLEFT", 10, -9); roster.title:SetTextColor(0.55, 0.8, 1)
  roster.hint = roster:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  roster.hint:SetPoint("TOPLEFT", 10, -27); roster.hint:SetWidth(232); roster.hint:SetJustifyH("LEFT"); roster.hint:SetTextColor(0.85, 0.85, 0.9)
  roster.more = roster:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  roster.more:SetPoint("BOTTOMLEFT", 10, 8); roster.more:SetTextColor(0.7, 0.7, 0.76)
  roster:Hide()
end

function AllyBeacon_Binding(keystate)
  if not radar then return end
  holding = keystate == "down"
  refresh()
end

-- ---------------------------------------------------------------- events
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("GROUP_ROSTER_UPDATE")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" then
    AllyBeaconDB = AllyBeaconDB or {}
    for k, v in pairs(DEFAULTS) do if AllyBeaconDB[k] == nil then AllyBeaconDB[k] = v end end
    build()
    if not (GetBindingKey and GetBindingKey("ALLYBEACON_SHOW")) and db().arrows == "hold" then
      say("pick a key to hold: Esc > Options > Key Bindings > AddOns > AllyBeacon (or /ab arrows always).")
    end
  end
  if not radar then return end
  if event == "PLAYER_REGEN_ENABLED" and not pending then return end
  applyGroupMode()
  refresh()
end)

-- ---------------------------------------------------------------- /ab
SLASH_ALLYBEACON1 = "/ab"
SLASH_ALLYBEACON2 = "/allybeacon"
SlashCmdList.ALLYBEACON = function(msg)
  local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
  cmd = cmd:lower(); rest = rest:lower()
  if cmd == "arrows" and (rest == "hold" or rest == "always" or rest == "far" or rest == "off") then
    db().arrows = rest; say("arrows: " .. rest .. "."); refresh()
  elseif cmd == "group" and (rest == "on" or rest == "off") then
    db().group = rest == "on"; applyGroupMode(); say("group mode " .. rest .. (InCombatLockdown() and " (after this fight)." or "."))
  elseif cmd == "scale" and tonumber(rest) then
    db().scale = math.max(0.6, math.min(1.6, tonumber(rest))); say("size " .. db().scale .. "."); refresh()
  elseif cmd == "radius" and tonumber(rest) then
    db().radius = math.max(90, math.min(300, tonumber(rest))); say("ring radius " .. db().radius .. "."); refresh()
  elseif cmd == "status" then
    local kind = AB.InstanceKind()
    local inside = kind and kind ~= "none"
    say((IsInGroup() and ("grouped with " .. #AB.Units() .. ".") or "not in a group.")
      .. (inside and " In a dungeon/raid instance: arrows are off (the game hides positions), the list works." or " Outdoors: arrows and list both work.")
      .. " Group mode " .. (db().group and "on" or "off") .. ", arrows " .. db().arrows .. ".")
  else
    say(AB.VERSION .. " - hold your AllyBeacon key (Esc > Options > Key Bindings > AddOns) to see your group.")
    print("  /ab arrows hold|always|far|off (far = always on, only allies over 40 yd)   /ab group on|off   /ab scale 0.6-1.6   /ab radius 90-300   /ab status")
  end
end
