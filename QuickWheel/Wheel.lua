-- QUICKWHEEL v48
-- QuickWheel: Wheel.lua
-- The wheel frame, the hold-to-open key binding and /qw commands.
-- Every chat line or emote is sent only from your own key release or click.

local QW = QuickWheel
local CreateFrame = QW.CreateFrame                 -- colour fix for bright screens (Core.lua)
QuickWheelDB = QuickWheelDB or {}

BINDING_HEADER_QUICKWHEEL = "QuickWheel"
BINDING_NAME_QUICKWHEEL_OPEN = "Hold to open the wheel"
BINDING_NAME_QUICKWHEEL_REPEAT = "Repeat the last line"

local wheel, slices, hub
local page, selected = 1, nil
local MAX = 12
local TAP = 0.25          -- a press shorter than this (with nothing picked) keeps the wheel open
local holding, sticky, openedAt = false, false, 0

local function pages() return QuickWheelDB.pages or QW.DefaultPages() end

-- one table, refilled on each call (read it straight away; don't keep it)
local GS = {}
local function groupState()
  GS.raid = IsInRaid and IsInRaid() or false
  GS.group = IsInGroup and IsInGroup() or false
  GS.default = QuickWheelDB.chan
  return GS
end

local function note(msg) print("|cffffd100QuickWheel:|r " .. msg) end

-- WoW: Forever hides some values from addons ("secret values"): no maths, no text joins.
-- Check every game value before using it, and only read what the line actually needs.
local function usable(v)
  if v == nil then return false end
  if issecretvalue and issecretvalue(v) then return false end
  if canaccessvalue and not canaccessvalue(v) then return false end
  return true
end
QW.usable = usable

local function percent(cur, max)
  if not (usable(cur) and usable(max)) then return "low" end      -- hidden: say "low" rather than fail
  if type(max) ~= "number" or max <= 0 then return "low" end
  return math.floor(cur / max * 100 + 0.5)
end

local function targetName()
  if not UnitExists("target") then return nil end
  local n = UnitName("target")
  return usable(n) and n or nil
end
QW.targetName = targetName

function QW.ReportError(err)
  local e = tostring(err)
  if e:lower():find("lockdown") then
    note("chat is locked right now (Blizzard locks addon chat during some boss fights and PvP). It works again afterwards.")
  else
    note("something went wrong sending that (" .. e .. "). Tell Claude what you picked.")
  end
end

local function context(text)
  text = text or ""
  local ctx = { has = UnitExists("target") and true or false }
  ctx.target = targetName()
  if ctx.has and text:find("%%h") then ctx.thp = percent(UnitHealth("target"), UnitHealthMax("target")) end
  if text:find("%%m") then ctx.power = percent(UnitPower("player"), UnitPowerMax("player")) end
  if text:find("%%z") then
    local sub, zone = GetSubZoneText and GetSubZoneText() or "", GetZoneText and GetZoneText() or ""
    if not usable(sub) then sub = "" end
    if not usable(zone) then zone = "" end
    ctx.zone = (sub ~= "" and sub ~= zone and zone ~= "") and (sub .. ", " .. zone) or (zone ~= "" and zone or sub)
  end
  return ctx
end

-- What a line would send right now: text, channel, whisper target, or nil + reason.
local function resolve(entry)
  local accent = QW.AccentOn()
  local base = (accent and entry.troll) or entry.text or entry.label
  local ctx = context(base)
  local text = QW.Fill(base, ctx)
  if not text then return nil, "needs a target" end
  if accent and not entry.troll then text = QW.Trollify(text) end
  text = QW.Clean(text)
  if text == "" then return nil, "nothing to send" end
  local chan = QW.Channel(entry, groupState())
  local to
  if chan == "WHISPER" then
    if not (UnitExists("target") and UnitIsPlayer("target")) then return nil, "needs a player target" end
    to = targetName()
    if not to then return nil, "can't read that player's name right now" end
  end
  return text, chan, to
end

-- Since 12.0 (and so in Forever), addons can't send chat messages during combat, encounters, PvP or M+.
-- Check first instead of calling and getting blocked.
local function chatLocked()
  if InCombatLockdown() or QW.inCombat then return true end
  if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown then
    local ok, v = pcall(C_ChatInfo.InChatMessagingLockdown)
    if ok and v == true then return true end
  end
  if C_RestrictedActions and C_RestrictedActions.IsAddOnRestrictionActive and Enum and Enum.AddOnRestrictionType and Enum.AddOnRestrictionType.Chat then
    local ok, v = pcall(C_RestrictedActions.IsAddOnRestrictionActive, Enum.AddOnRestrictionType.Chat)
    if ok and v == true then return true end
  end
  return false
end
-- Say, Yell and /e lines only go out from a click or key press outside instances (never a key release),
-- so for those the wheel asks for a click instead of filling the chat box.
function QW.NeedsClick(chan)
  if not chan then return false end
  if QW.blockedChan and QW.blockedChan[chan .. "|key release"] then return true end
  if chan == "SAY" or chan == "YELL" or chan == "EMOTE" then
    local inst = IsInInstance and IsInInstance()
    return not inst
  end
  return false
end
QW.ChatLocked = chatLocked
local CHAT_LOCK_NOTE = "chat lines can't be sent by addons during combat (Blizzard rule since Midnight). Emotes still work; try the line after the fight."

-- The macro line a secure chat button runs: "/p Need a heal!" (resolved now: target, accent, channel).
local SLASH_MACRO = { SAY = "/s ", YELL = "/y ", PARTY = "/p ", RAID = "/raid ", GUILD = "/g ", INSTANCE_CHAT = "/i ", RAID_WARNING = "/rw " }
function QW.MacroFor(entry)
  if not entry or entry.kind ~= "chat" then return nil end
  local text, chan, to = resolve(entry)
  if not text then return nil end
  text = text:gsub("[\r\n]", " ")
  if chan == "WHISPER" then return to and ("/w " .. to .. " " .. text) or nil end
  return (SLASH_MACRO[chan] or "/s ") .. text
end

-- When the game won't let an addon send a line, put it in the chat box ready to go: one Enter sends it,
-- because the player's own Enter runs Blizzard's chat code, not ours.
local SLASH = { SAY = "/s ", YELL = "/y ", PARTY = "/p ", RAID = "/raid ", GUILD = "/g ", INSTANCE_CHAT = "/i ", RAID_WARNING = "/rw " }
local function prefill(text, chan, to)
  local open = (ChatFrameUtil and ChatFrameUtil.OpenChat) or ChatFrame_OpenChat
  if not open then return false end
  local pre = (chan == "WHISPER" and to) and ("/w " .. to .. " ") or SLASH[chan] or "/s "
  return (pcall(open, pre .. text))
end
QW.blockedChan = {}            -- channels the game refused this session (reset on zone change)
local function nice2(c) return c:sub(1, 1) .. c:sub(2):lower() end
local function fallback(text, chan, to, why)
  local tag = " |cff9a9aa6(" .. nice2(chan) .. " via " .. tostring(QW.via) .. ")|r"
  if prefill(text, chan, to) then note(why .. " It's in your chat box: press |cffffffffEnter|r to send it." .. tag)
  else note(why .. " Type it yourself this time." .. tag) end
end
QW.Fallback = fallback

-- The current send and emote functions (WoW: Forever runs on the 12.x client), with old-client fallbacks.
local function send(text, chan, to)
  if chatLocked() then fallback(text, chan, to, "addons can't send chat during combat (Blizzard rule)."); return end
  if QW.blockedChan[chan .. "|" .. tostring(QW.via)] then fallback(text, chan, to, "the game isn't letting addons send to " .. nice2(chan) .. " here."); return end
  local f = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
  QW.sending, QW.sendBlocked = { chan = chan }, false
  local ok, err = pcall(f, text, chan, nil, to)
  local blocked = QW.sendBlocked
  QW.sending = nil
  if blocked then
    QW.blockedChan[chan .. "|" .. tostring(QW.via)] = true
    fallback(text, chan, to, "the game only lets " .. nice2(chan) .. " lines go out from a click: next time click the line (or press its number) instead of letting go.")
    return
  end
  if not ok then error(err, 0) end
end
local function emote(token)
  local f = (C_ChatInfo and C_ChatInfo.PerformEmote) or DoEmote
  if not f then error("no emote function in this client") end
  return f(token)
end

-- Mark call-out ("Kill Hogger first (skull)"), sent from the click that set the mark.
local function announceMark(entry)
  local st = groupState()
  if not (entry.text and (st.group or st.raid)) then return end
  if not QW.Allow("chat", GetTime()) then return end
  local line = entry.text
  if not targetName() then line = line:gsub("%%t", "my target") end
  local text, chan = resolve({ kind = "chat", text = line, chan = entry.chan })
  if text then send(text, chan) end
end
QW.announceMark = announceMark
-- The call-out a mark says, as a macro line run by the same secure click ("/s Kill Hogger first (skull)").
-- Solo it goes to Say, in a group to Party/Raid. Off with /qw callouts.
function QW.MarkCallout(entry)
  if not (entry and entry.text) or QuickWheelDB.callouts == false then return nil end
  local line = entry.text
  if not targetName() then line = line:gsub("%%t", "my target") end
  return QW.MacroFor({ kind = "chat", text = line, chan = entry.chan })
end

-- Can this line work right now? (dimmed on the wheel when not, with the reason in the hub)
local function canRun(entry)
  if entry.kind == "chat" then
    if chatLocked() then return false, "chat: after combat" end
    local text, why = resolve(entry)
    if not text then return false, why end
    local c = entry.chan or QuickWheelDB.chan
    c = c and c:upper()
    local st = groupState()
    if c == "PARTY" and not (st.group or st.raid) then return false, "you're not in a group" end
    if c == "RAID" and not st.raid then return false, "you're not in a raid" end
    return true
  elseif entry.kind == "mark" then
    if InCombatLockdown() then return false, "marks: after combat" end
    if not UnitExists("target") then return false, "needs a target" end
    return true
  elseif entry.kind == "wmark" then
    if InCombatLockdown() then return false, "world markers: after combat" end
    local st = groupState()
    if not (st.group or st.raid) then return false, "world markers need a group" end
    if st.raid and not ((UnitIsGroupLeader and UnitIsGroupLeader("player")) or (UnitIsGroupAssistant and UnitIsGroupAssistant("player"))) then
      return false, "in a raid only the leader or assist can"
    end
    return true
  end
  return true
end
QW.canRun = canRun

local function run(entry)
  if not entry then return end
  local now = GetTime()
  if entry.kind == "chat" then
    local text, chan, to = resolve(entry)
    if not text then note("\"" .. (entry.label or "?") .. "\" " .. chan .. "."); return end
    if chatLocked() then fallback(text, chan, to, "addons can't send chat during combat (Blizzard rule)."); return end
    if not QW.Allow("chat", now) then note(string.format("spam guard: one chat line per second - wait %.1f s.", math.max(0.1, QW.Wait("chat", now)))); return end
    send(text, chan, to)
  elseif entry.kind == "emote" then
    if not QW.Allow("emote", now) then note(string.format("too quick - wait %.1f s between emotes.", math.max(0.1, QW.Wait("emote", now)))); return end
    emote(entry.token)
  elseif entry.kind == "mark" then
    -- Blizzard only lets raid marks be set by its own secure buttons, from a real click.
    if InCombatLockdown() then note("raid marks can't be set by addons during combat (Blizzard rule). Try after the fight.")
    elseif not UnitExists("target") then note("pick a target to mark first.")
    else note("marks need a click or key press (Blizzard rule): click anywhere while aiming, press its number, or tap your key, aim, then tap it again.") end
    return
  elseif entry.kind == "wmark" then
    local ok, why = canRun(entry)
    if not ok then note(why .. ".") else note("click the marker, then click the ground (Blizzard only allows world markers from a click).") end
    return
  end
  QW.lastEntry = entry
end

local ORB, ORB_SEL = 44, 54          -- round slice; the pick grows ~23%
local MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local RING = "Interface\\Minimap\\MiniMap-TrackingBorder"   -- WoW's gold minimap-button ring

local function round(tex) if tex.SetMask then pcall(tex.SetMask, tex, MASK) end; return tex end
-- A round fill. WoW only masks file textures (a colour fill stays square), so tint a white texture.
local WHITE = "Interface\\Buttons\\WHITE8X8"
local function disc(parent, layer, r, g, b, a)
  local t = parent:CreateTexture(nil, layer)
  t:SetTexture(WHITE)
  t:SetVertexColor(r, g, b, a)
  return round(t)
end
local function hex3(h) return tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 end

local fileOK = {}                                       -- asked once per icon path
local function hasFile(path)
  if not path then return false end
  local ok = fileOK[path]
  if ok == nil then
    if GetFileIDFromPath then ok = GetFileIDFromPath(path) ~= nil
    else ok = path:find("RaidTargetingIcon") ~= nil end   -- without the check, only trust the raid icons
    fileOK[path] = ok
  end
  return ok
end

local function iconFor(entry)
  if entry.kind == "mark" then return "Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. entry.mark end
  if entry.kind == "wmark" then return "Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. (QW.WM_ICON[entry.mark] or 8) end
  if entry.icon then return "Interface\\Icons\\" .. entry.icon end
end

local CHAN = { WHISPER = "ff80ff", SAY = "ffffff", PARTY = "aaaaff", RAID = "ff7f00", YELL = "ff4040", GUILD = "40ff40", INSTANCE_CHAT = "ff7f00" }

-- state: "pick" (the one you're on), "dim" (others while you aim), "rest" (nothing picked yet)
local ART = { "bg", "icon", "ring", "mono", "numBg", "num" }
local function paint(b, state)
  if b.state == state and not b.repaint then return end   -- only orbs whose look changes are touched
  b.state, b.repaint = state, false
  b.isSelected = state == "pick"
  if state == "pick" then
    b:SetSize(ORB_SEL, ORB_SEL)
    b:SetAlpha(1)
    for _, k in ipairs(ART) do b[k]:SetAlpha(1) end
    b.glow:Show()
    b.ring:SetVertexColor(1, 1, 1, 1)                  -- the art's own gold: only the pick wears it
    b.text:SetFontObject("GameFontNormalLarge")       -- the pick's name: larger, gold, on a darker plate
    b.text:SetTextColor(1, 0.82, 0)
    b.plate:SetColorTexture(0.02, 0.02, 0.05, 0.92)
  else
    b:SetSize(ORB, ORB)
    b:SetAlpha(b.blocked and 0.45 or 1)                 -- lines that can't work right now stay dim
    -- while you aim, the other orbs fade but their names stay readable
    local a = state == "dim" and QW.DIM_ART or 1
    for _, k in ipairs(ART) do b[k]:SetAlpha(a) end
    b.glow:Hide()
    b.ring:SetVertexColor(0.55, 0.56, 0.62, 1)          -- silvered ring at rest
    b.text:SetFontObject("GameFontHighlight")
    if state == "dim" then b.text:SetTextColor(0.69, 0.69, 0.73) else b.text:SetTextColor(0.95, 0.95, 0.95) end
    b.plate:SetColorTexture(0.02, 0.02, 0.05, 0.78)   -- every label gets a backing that holds over bright ground
  end
  local pw, ph = math.ceil(b.text:GetStringWidth()) + 16, state == "pick" and 24 or 20   -- same padding everywhere
  if b.pw ~= pw or b.ph ~= ph then
    b.plate:SetSize(pw, ph); b.pw, b.ph = pw, ph
    if b.place then b.place(b) end                       -- the name's size changed: keep it clear of the dial
    if b.placeBadge then b.placeBadge(b) end
  end
  if not b.plateOn then b.plate:Show(); b.plateOn = true end
end

-- Put a slice's name beside its orb (outward side), one even gap from the orb's ring. The dial ends just
-- outside the orbs, so names sit on open ground, never across its rim. The pick's name moves out past its glow.
local GAP_SIDE, GAP_UP, GAP_PICK = 24, 15, 6
-- the number badge sits on the orb's inner side (toward the hub): off the ring, away from the name,
-- and past the gold glow when the orb is the pick
local function placeBadge(b)
  if not b.ux then return end
  local d = (b.isSelected and (ORB_SEL / 2 + 7 + 9) or (ORB / 2 + 9))
  if b.badgeAt == d then return end
  b.badgeAt = d
  b.numBg:SetPoint("CENTER", b, "CENTER", math.floor(b.ux * d + 0.5), math.floor(b.uy * d + 0.5))
end
local function placeLabel(b)
  local dx, dy = b.px or 0, b.py or 0
  local len = math.sqrt(dx * dx + dy * dy); if len == 0 then len = 1 end
  local c = dx / len
  local extra = b.isSelected and GAP_PICK or 0
  b.text:ClearAllPoints()
  if c > 0.38 then b.text:SetPoint("LEFT", b, "RIGHT", GAP_SIDE + extra, 0)
  elseif c < -0.38 then b.text:SetPoint("RIGHT", b, "LEFT", -GAP_SIDE - extra, 0)
  elseif dy > 0 then b.text:SetPoint("BOTTOM", b, "TOP", 0, GAP_UP + extra)
  else b.text:SetPoint("TOP", b, "BOTTOM", 0, -GAP_UP - extra) end
end

local function build()
  wheel = CreateFrame("Frame", "QuickWheelFrame", UIParent)
  local R = QW.RadiusFor(QW.MAX)
  wheel:SetSize(2 * R + 260, 2 * R + 140)
  wheel:SetFrameStrata("DIALOG")
  wheel:Hide()
  tinsert(UISpecialFrames, "QuickWheelFrame")   -- Esc closes it

  -- the dial: a dark compass face with bronze rims behind the orbs, and a gold wedge that swings to the pick
  -- (art: Media\dial.tga, Media\wedgeN.tga; gold is kept for the pick only)
  local MEDIA = "Interface\\AddOns\\QuickWheel\\Media\\"
  wheel.dial = wheel:CreateTexture(nil, "BACKGROUND", nil, -8)
  wheel.dial:SetTexture(MEDIA .. "dial"); wheel.dial:SetPoint("CENTER")
  wheel.wedge = wheel:CreateTexture(nil, "BACKGROUND", nil, -7)
  wheel.wedge:SetPoint("CENTER"); wheel.wedge:Hide()
  QW.MEDIA = MEDIA

  -- gold line from the hub's edge to the orb you're on (only when there's no wedge art for this page)
  if wheel.CreateLine then
    wheel.line = wheel:CreateLine(nil, "BACKGROUND")
    if wheel.line then
      wheel.line:SetThickness(3)
      wheel.line:SetColorTexture(1, 0.82, 0, 0.85)
      wheel.line:Hide()
    end
  end

  -- centre mode: a small dot that shows where you're aiming (the real cursor stays where it was)
  wheel.aim = wheel:CreateTexture(nil, "OVERLAY", nil, 7)
  wheel.aim:SetSize(14, 14)
  wheel.aim:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
  wheel.aim:SetVertexColor(1, 1, 1, 0.9)
  wheel.aim:Hide()

  -- round centre hub: page, the exact line that will be sent, where it goes, how to cancel
  hub = CreateFrame("Frame", nil, wheel)
  hub:SetSize(156, 156)
  hub:SetPoint("CENTER")
  hub.ring = disc(hub, "BACKGROUND", 0.42, 0.33, 0.14, 1)   -- bronze: gold is kept for the pick; hub.ring:SetAllPoints()
  hub.disc = disc(hub, "BORDER", 0.02, 0.02, 0.05, 0.96); hub.disc:SetPoint("TOPLEFT", 3, -3); hub.disc:SetPoint("BOTTOMRIGHT", -3, 3)
  hub.page = hub:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  hub.page:SetTextColor(0.78, 0.72, 0.58)                 -- parchment, not gold: gold is for the pick
  hub.page:SetPoint("TOP", hub, "TOP", 0, -24)
  hub.preview = hub:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
  hub.preview:SetPoint("CENTER", hub, "CENTER", 0, 8)
  hub.preview:SetWidth(124)
  hub.where = hub:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  hub.where:SetPoint("CENTER", hub, "CENTER", 0, -20)
  hub.where:SetWidth(120)                                    -- long hints wrap inside the disc
  hub.hint = hub:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  hub.hint:SetPoint("BOTTOM", hub, "BOTTOM", 0, 18)
  hub.hint:SetText("")                                     -- set in ShowPreview

  -- page tabs: a framed bar above the wheel, the current page on a gold plate
  wheel.tabBar = wheel:CreateTexture(nil, "BACKGROUND"); wheel.tabBar:SetColorTexture(0.03, 0.03, 0.07, 0.85); wheel.tabBar.draw = true
  wheel.tabEdge = wheel:CreateTexture(nil, "BACKGROUND", nil, -1); wheel.tabEdge:SetColorTexture(0.35, 0.28, 0.12, 1); wheel.tabEdge.draw = true
  wheel.tabPlate = wheel:CreateTexture(nil, "BORDER"); wheel.tabPlate:SetColorTexture(0.2, 0.16, 0.06, 1); wheel.tabPlate.draw = true
  wheel.tabFS, wheel.tabBtn, wheel.controls = {}, {}, {}
  for i = 1, 8 do
    local t = CreateFrame("Button", nil, wheel)
    t.tabIndex = i
    t.fs = t:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); t.fs:SetPoint("CENTER")
    t:RegisterForClicks("LeftButtonUp")
    t:SetScript("OnClick", function(self) page = self.tabIndex; QW.Refresh() end)   -- click a tab = open that page
    wheel.tabFS[i], wheel.tabBtn[i] = t.fs, t
    wheel.controls[#wheel.controls + 1] = t
  end

  -- "Send to" button: where chat lines go. Left-click: next channel, right-click: back to Auto.
  local c = CreateFrame("Button", nil, wheel)
  c.isChanButton = true
  c:SetSize(190, 24)
  c.bg = c:CreateTexture(nil, "BACKGROUND"); c.bg:SetAllPoints(); c.bg:SetColorTexture(0.03, 0.03, 0.07, 0.85); c.bg.draw = true
  c.fs = c:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); c.fs:SetPoint("CENTER")
  c:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  c:SetScript("OnClick", function(_, button)
    local order = { "AUTO", "SAY", "PARTY", "RAID", "YELL", "GUILD" }
    local cur = QuickWheelDB.chan or "AUTO"
    local i = 1
    for k, v in ipairs(order) do if v == cur then i = k end end
    local nxt = button == "RightButton" and "AUTO" or order[i % #order + 1]
    QuickWheelDB.chan = nxt ~= "AUTO" and nxt or nil
    QW.Refresh()
  end)
  wheel.chanBtn = c
  wheel.controls[#wheel.controls + 1] = c

  -- quick fade-in when it opens
  if wheel.CreateAnimationGroup then
    wheel.fade = wheel:CreateAnimationGroup()
    local a = wheel.fade:CreateAnimation("Alpha")
    if a and a.SetFromAlpha then a:SetFromAlpha(0); a:SetToAlpha(1); a:SetDuration(0.09) end
  end

  slices = {}
  for i = 1, MAX do
    local b = CreateFrame("Button", nil, wheel)
    b:SetSize(ORB, ORB)
    b.glow = disc(b, "BACKGROUND", 1, 0.82, 0, 0.9)            -- the pick's gold glow
    b.glow:SetPoint("TOPLEFT", -7, 7); b.glow:SetPoint("BOTTOMRIGHT", 7, -7); b.glow:Hide()
    b.rim = disc(b, "BACKGROUND", 1, 0.95, 0.6, 1)               -- bright rim just outside the ring on the pick
    b.rim:SetPoint("TOPLEFT", -3, 3); b.rim:SetPoint("BOTTOMRIGHT", 3, -3); b.rim:Hide()
    b.bg = disc(b, "BORDER", 0.05, 0.05, 0.09, 0.95); b.bg:SetAllPoints()
    b.icon = round(b:CreateTexture(nil, "ARTWORK"))
    b.icon:SetPoint("TOPLEFT", 3, -3); b.icon:SetPoint("BOTTOMRIGHT", -3, 3)
    b.mono = b:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")   -- letter when there's no icon
    b.mono:SetPoint("CENTER")
    b.ring = b:CreateTexture(nil, "OVERLAY")
    b.ring:SetTexture(RING)
    b.ring:SetSize(ORB * 53 / 31, ORB * 53 / 31)              -- the art's ring sits in its top-left (as on minimap buttons)
    b.ring:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
    b.edge = disc(b, "OVERLAY", 1, 1, 1, 1)                     -- small pip: where it goes (channel colour), orange = emote
    b.edge:SetSize(10, 10); b.edge:SetPoint("CENTER", b, "BOTTOM", 0, 3)
    b.numBg = b:CreateTexture(nil, "OVERLAY")                 -- number key badge: the round mask file itself, so it's round at 15 px
    b.numBg:SetTexture(MASK); b.numBg:SetVertexColor(0.03, 0.03, 0.07, 0.95)
    b.numBg:SetSize(15, 15); b.numBg:SetPoint("CENTER", b, "TOPLEFT", -1, 1)   -- just outside the ring, not on it
    b.num = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.num:SetPoint("CENTER", b.numBg, "CENTER", 0, 0); b.num:SetTextColor(0.85, 0.85, 0.9)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    b.plate = b:CreateTexture(nil, "BACKGROUND")
    b.plate:SetColorTexture(0.02, 0.02, 0.05, 0.85)
    b.plate:SetPoint("CENTER", b.text, "CENTER", 0, 0)
    b.plate.draw = true
    paint(b, "rest")
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnClick", function(self, button)
      if button == "RightButton" then wheel:Hide(); return end   -- right-click = cancel
      local entry = pages()[page][self.index]; wheel:Hide()
      QW.via = "click"
      local ok, err = pcall(run, entry)
      if not ok then QW.ReportError(err) end
    end)
    b.place, b.placeBadge = placeLabel, placeBadge
    slices[i] = b
  end

  wheel:SetScript("OnUpdate", function(self)
    local x, y = GetCursorPosition()
    if x == self.lx and y == self.ly and not self.dirty then return end   -- nothing moved: nothing to do
    self.lx, self.ly = x, y
    local list = pages()[page]
    local s = self:GetEffectiveScale()
    local cx, cy = self:GetCenter()
    local ox, oy = cx, cy
    if QW.anchor then ox, oy = QW.anchor.x, QW.anchor.y end
    local now = QW.SliceAt(x / s - ox, y / s - oy, #list)
    if self.aim then                               -- centre mode: your cursor isn't on the wheel, so show the aim
      local ax, ay = x / s - ox, y / s - oy
      local d = math.sqrt(ax * ax + ay * ay)
      if QW.anchor and d >= QW.DEADZONE then
        local k = math.min(d, QW.RadiusFor(#list)) / d
        self.aim:SetPoint("CENTER", self, "CENTER", ax * k, ay * k)   -- (a point set again replaces itself)
        if not self.aim:IsShown() then self.aim:Show() end
      elseif self.aim:IsShown() then self.aim:Hide() end
    end
    -- over a tab or the Send-to button (they sit outside the ring): you're clicking a control, not picking a line
    local dx, dy = x / s - cx, y / s - cy
    local reach = QW.RadiusFor(#list) + ORB
    if dx * dx + dy * dy > reach * reach then
      for _, ctl in ipairs(self.controls) do if ctl:IsShown() and ctl:IsMouseOver() then now = nil; self.overControl = true; break end end
    end
    if not now then self.overControl = self.overControl and true or false end
    if now then self.overControl = false end
    -- centre mode: keep the aimed line's secure button under the real cursor every frame (out of combat)
    if QW.aimMoved and QW.anchor and not InCombatLockdown() then
      local us = UIParent:GetEffectiveScale()
      QW.aimMoved[1]:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / us, y / us)
    end
    if now ~= selected or self.dirty then
      if now and now ~= selected and QuickWheelDB.sound ~= false and PlaySound and SOUNDKIT then
        PlaySound(SOUNDKIT.U_CHAT_SCROLL_BUTTON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
      end
      selected, self.dirty = now, false
      if QW.SecureAim then QW.SecureAim(list[selected], selected) end
      for i = 1, #list do paint(slices[i], i == selected and "pick" or (selected and "dim" or "rest")) end
      QW.ShowPreview(list[selected])
      local n = #list
      if self.wedge and selected and n >= 3 and n <= 8 then
        self.wedge:SetTexture(QW.MEDIA .. "wedge" .. n)
        if self.wedge.SetRotation then self.wedge:SetRotation(-math.rad((selected - 1) * 360 / n)) end
        if slices[selected].blocked then self.wedge:SetVertexColor(0.6, 0.6, 0.66, 0.8) else self.wedge:SetVertexColor(1, 1, 1, 1) end
        self.wedge:Show()
      elseif self.wedge then self.wedge:Hide() end
      if self.line and self.wedge and self.wedge:IsShown() then self.line:Hide()
      elseif self.line then
        if selected then
          -- start at the hub's edge, not across the hub's text
          local sx, sy = slices[selected]:GetCenter()
          local hx, hy = hub:GetCenter()
          local dx, dy = sx - hx, sy - hy
          local k = (hub:GetWidth() / 2) / math.max(1, math.sqrt(dx * dx + dy * dy))   -- round hub: start on its rim
          self.line:SetStartPoint("CENTER", hub, dx * k, dy * k)
          self.line:SetEndPoint("CENTER", slices[selected], 0, 0)
          self.line:Show()
        else self.line:Hide() end
      end
    end
  end)
  wheel:EnableMouse(true)          -- so a right-click on the wheel doesn't turn the camera
  wheel:SetScript("OnMouseDown", function(_, button) if button == "RightButton" then wheel:Hide() end end)
  wheel:SetScript("OnHide", function()
    holding, sticky, selected = false, false, nil
    if QW.marksFrame and not InCombatLockdown() then QW.marksFrame:Hide() end
    if not InCombatLockdown() then ClearOverrideBindings(wheel) end   -- give 1-8 back to your action bars
    if not InCombatLockdown() and QW.marksFrame then ClearOverrideBindings(QW.marksFrame); QW.marksFrame.keyBound = nil; QW.aimMoved = nil end
  end)

  -- Raid marks: Blizzard's secure /tm macro buttons over the Mark orbs. They are made, moved and
  -- shown only out of combat (protected frames can't be changed in combat), on their own frame.
  -- Secure buttons can only be made and set up out of combat; if the wheel is first built in combat,
  -- they are made the moment combat ends.
  local function buildSecure()
  if QW.marksFrame then return end
  -- A secure state driver hides the mark buttons the moment combat starts. It runs in Blizzard's secure
  -- code, so it works even if combat lockdown has already begun (PLAYER_REGEN_DISABLED can come too late).
  local okTmpl, mf = pcall(CreateFrame, "Frame", "QuickWheelMarks", UIParent, "SecureHandlerStateTemplate")
  if not okTmpl or not mf then mf = CreateFrame("Frame", "QuickWheelMarks", UIParent) end
  mf:SetFrameStrata("FULLSCREEN_DIALOG")
  mf:Hide()
  if RegisterStateDriver and mf.SetAttribute then
    mf:SetAttribute("_onstate-qwcombat", [[ if newstate == "on" then self:Hide(); self:ClearBindings() end ]])
    pcall(RegisterStateDriver, mf, "qwcombat", "[combat] on; off")
  end
  mf.buttons = {}
  mf.placed = {}                                       -- the secure buttons in use on the open page
  for i = 1, 8 do
    local mb = CreateFrame("Button", "QuickWheelMark" .. i, mf, "SecureActionButtonTemplate")
    mb:SetAttribute("type", "macro")
    mb:SetAttribute("macrotext", "/tm " .. i)
    -- Modern client: secure buttons act on mouse DOWN when ActionButtonUseKeyDown is on (the default),
    -- so register both edges; our own Pre/PostClick then run only on the edge the game acts on.
    mb:RegisterForClicks("AnyUp", "AnyDown")
    mb.markIndex = i
    local function actingEdge(down)
      local useDown = GetCVarBool and GetCVarBool("ActionButtonUseKeyDown")
      return (down and true or false) == (useDown and true or false)
    end
    mb:SetScript("PreClick", function(self, _, down)
      if not actingEdge(down) then return end
      if InCombatLockdown() then return end              -- attributes can't change in combat; /tm still runs
      -- /tm toggles: clicking the icon the target already has would remove it
      local cur = GetRaidTargetIndex and UnitExists("target") and GetRaidTargetIndex("target")
      if cur and usable(cur) and cur == self.markIndex then
        self:SetAttribute("macrotext", "")
        note("that target already has this mark.")
      else
        local say = UnitExists("target") and QW.MarkCallout(self.entry)
        if say and not QW.Allow("chat", GetTime()) then say = nil end
        self:SetAttribute("macrotext", "/tm " .. self.markIndex .. (say and ("\n" .. say) or ""))
      end
    end)
    mb:SetScript("PostClick", function(self, _, down)
      if not actingEdge(down) then return end
      local entry, want = self.entry, self.markIndex
      wheel:Hide()
      -- the call-out already went out with the mark (same secure macro); put the plain mark back,
      -- so a click that can't run PreClick (combat) never repeats an old call-out with an old name
      if not InCombatLockdown() then self:SetAttribute("macrotext", "/tm " .. want) end
      -- check it actually landed, so a silent failure can't hide
      if C_Timer and C_Timer.After and GetRaidTargetIndex then
        C_Timer.After(0.3, function()
          if not UnitExists("target") then return end
          local now = GetRaidTargetIndex("target")          -- nil = no mark at all
          if now ~= nil and not usable(now) then return end
          if (now or 0) ~= want and self:GetAttribute("macrotext") ~= "" then
            note("the mark didn't stick. In a raid only the leader and assistants can mark; otherwise tell Claude (mark " .. want .. ").")
          end
        end)
      end
    end)
    mf.buttons[i] = mb
  end
  -- Chat lines: secure macro buttons over the chat orbs. Blizzard's own macro code sends the line on a
  -- real click or key press, so Say works with no Enter (an addon can't send Say from a key release).
  mf.cbuttons = {}
  for i = 1, 8 do
    local cb = CreateFrame("Button", "QuickWheelChat" .. i, mf, "SecureActionButtonTemplate")
    cb:SetAttribute("type", "macro")
    cb:SetAttribute("macrotext", "")
    cb:RegisterForClicks("AnyUp", "AnyDown")
    local function actingEdge(down)
      local useDown = GetCVarBool and GetCVarBool("ActionButtonUseKeyDown")
      return (down and true or false) == (useDown and true or false)
    end
    cb:SetScript("PreClick", function(self, button, down)
      if not actingEdge(down) then return end
      if InCombatLockdown() then return end                   -- attributes can't change in combat
      local e = self.entry
      local ok, line = pcall(QW.MacroFor, e)
      if button == "RightButton" or not ok or not line or not QW.Allow("chat", GetTime()) then
        self:SetAttribute("macrotext", "")
        if button ~= "RightButton" then
          if not ok or not line then note("\"" .. (e and e.label or "?") .. "\" can't be sent right now.")
          else note("spam guard: one chat line per second.") end
        end
        return
      end
      self:SetAttribute("macrotext", line)
      self.sent = true
    end)
    cb:SetScript("PostClick", function(self, button, down)
      if not actingEdge(down) then return end
      wheel:Hide()
      if self.sent then QW.lastEntry = self.entry end
      self.sent = nil
    end)
    mf.cbuttons[i] = cb
  end
  -- World markers: secure /wm N (left: place with the ground circle) and /cwm N (right: clear).
  mf.wbuttons = {}
  for i = 1, 8 do
    local wb = CreateFrame("Button", "QuickWheelWMark" .. i, mf, "SecureActionButtonTemplate")
    wb:SetAttribute("type", "macro")
    wb:SetAttribute("macrotext", "/wm " .. i)
    wb:SetAttribute("type2", "macro")                 -- right button = suffix 2
    wb:SetAttribute("macrotext2", "/cwm " .. i)
    wb:RegisterForClicks("AnyUp", "AnyDown")
    wb:SetScript("PostClick", function(self, button, down)
      local useDown = GetCVarBool and GetCVarBool("ActionButtonUseKeyDown")
      if (down and true or false) ~= (useDown and true or false) then return end
      local entry = self.entry
      wheel:Hide()
      local ok, why = true, nil
      if entry then ok, why = canRun(entry) end
      if not ok then note(why .. " (nothing placed).")
      elseif button ~= "RightButton" and not QW.wmHinted then
        QW.wmHinted = true
        note("now click the ground to drop the marker. Right-click a marker on the wheel to clear it.")
      end
    end)
    mf.wbuttons[i] = wb
  end
  QW.marksFrame = mf
  end
  if InCombatLockdown() then QW.secureLater = true else buildSecure() end

  -- Number keys 1-8 while the wheel is open (out of combat only: key overrides are blocked in combat).
  -- Each key clicks a hidden button for that slot; on the Marks page it clicks the secure mark button.
  wheel.keyBtns = {}
  for i = 1, 8 do
    local kb = CreateFrame("Button", "QuickWheelKey" .. i, UIParent)
    kb:SetSize(1, 1); kb:SetPoint("CENTER"); kb:Hide()   -- never seen; key bindings click hidden buttons fine
    kb:SetScript("OnClick", function()
      local e = pages()[page][i]
      if not e or not wheel:IsShown() then return end
      wheel:Hide()
      QW.via = "number key"
      local ok, err = pcall(run, e)
      if not ok then QW.ReportError(err) end
    end)
    wheel.keyBtns[i] = kb
  end
  local ev = CreateFrame("Frame")
  ev:RegisterEvent("PLAYER_REGEN_DISABLED")       -- fires just before combat lockdown: last chance to hide
  ev:RegisterEvent("PLAYER_TARGET_CHANGED")
  ev:RegisterEvent("PLAYER_REGEN_ENABLED")
  ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
  ev:SetScript("OnEvent", function(_, event)
    if event == "ZONE_CHANGED_NEW_AREA" then QW.blockedChan = {}; return end
    if event == "PLAYER_REGEN_DISABLED" then QW.inCombat = true elseif event == "PLAYER_REGEN_ENABLED" then QW.inCombat = false end
    if event == "PLAYER_REGEN_ENABLED" then
      if QW.secureLater then QW.secureLater = nil; buildSecure() end
      if wheel:IsShown() then QW.Refresh() end            -- marks and keys work again
    elseif event == "PLAYER_REGEN_DISABLED" then
      -- usually the last moment before lockdown, but not always: never touch protected things once it has begun
      -- (the secure state driver hides the mark buttons either way)
      if not InCombatLockdown() then
        if QW.marksFrame then QW.marksFrame:Hide() end; ClearOverrideBindings(wheel)
      end
      if wheel:IsShown() then wheel.dirty = true; QW.Refresh() end   -- chat lines dim: "chat: after combat"
    elseif wheel:IsShown() then QW.Refresh() end      -- new target: re-check which lines can work
  end)
  wheel:EnableMouseWheel(true)
  wheel:SetScript("OnMouseWheel", function(_, delta)
    local n = #pages()
    page = (page - 1 - delta) % n + 1
    QW.Refresh()
  end)
end

function QW.Build() if not wheel then build() end end

-- The secure button behind a line (chat / mark / world marker), or nil.
local function secureFor(e, i)
  local mf = QW.marksFrame
  if not (mf and e) then return nil end
  if e.kind == "mark" then return mf.buttons[e.mark] end
  if e.kind == "wmark" then return mf.wbuttons[e.mark] end
  if e.kind == "chat" and mf.cbuttons and mf.cbuttons[i] and mf.cbuttons[i].entry == e then return mf.cbuttons[i] end
end
-- Make the aimed line fire securely (Blizzard's code acts on a press or click, never on a key release):
--  * centre mode: its secure button follows your real cursor, so a click anywhere sends it;
--  * after a quick tap: pressing your wheel key again clicks it (override binding, out of combat only).
function QW.SecureAim(e, i)
  local mf = QW.marksFrame
  if not mf or InCombatLockdown() or QW.inCombat then return end
  if QW.aimMoved then                                  -- put the last moved button back over its orb
    local b, x, y = QW.aimMoved[1], QW.aimMoved[2], QW.aimMoved[3]
    b:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
    QW.aimMoved = nil
  end
  if mf.keyBound then ClearOverrideBindings(mf); mf.keyBound = nil end   -- only if a key was bound last time
  local sb = secureFor(e, i)
  if not (sb and sb:IsShown()) then return end
  if QW.anchor then
    local px, py = sb:GetCenter()
    local cx, cy = GetCursorPosition(); local sc = UIParent:GetEffectiveScale()
    if px then local m = mf.moved or {}; mf.moved = m; m[1], m[2], m[3] = sb, px, py; QW.aimMoved = m end
    sb:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx / sc, cy / sc)   -- (a point set again replaces itself)
    sb:SetFrameLevel((mf:GetFrameLevel() or 1) + 20)
  end
  if sticky then
    for _, key in ipairs(QW.OpenKeys()) do
      if key then SetOverrideBindingClick(mf, true, key, sb:GetName(), "LeftButton"); mf.keyBound = true end
    end
  end
end

function QW.ArmOnRelease(e, i)
  if not secureFor(e, i) then return false end
  if e.kind == "mark" then return UnitExists("target") and true or false end
  if e.kind == "wmark" then return true end
  if e.kind == "chat" then return QW.NeedsClick(QW.Channel(e, groupState())) end
  return false
end

local function nice(chan) return chan:sub(1, 1) .. chan:sub(2):lower() end

local function setFont(fs, font) if fs.qwFont ~= font then fs:SetFontObject(font); fs.qwFont = font end end
local function whereFont(s)      -- short "to Party" reads big; longer two-line hints at body size
  local plain = (s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  setFont(hub.where, #plain <= 16 and "GameFontNormalLarge" or "GameFontHighlight")
end
local function setWhere(t) whereFont(t); hub.where:SetText(t) end
local CANCEL_HINT = "|cffc4c4ccEsc or centre\nto cancel|r"   -- two short lines fit the round hub at body size
-- The action word under a pick that will work: hold = "let go", quick-tap mode = "click".
local function actionHint(verb, chan)
  setFont(hub.hint, "GameFontHighlight")   -- body size, one colour: the reviewer found small two-tone text hardest to read
  -- a channel the game refused on key release (usually Say/Yell): only a click sends it straight away
  local word = (holding and not QW.NeedsClick(chan)) and "let go" or "click"
  hub.hint:SetText("|cffe6e6ee" .. word .. " to " .. verb .. "|r")
  hub.hint:Show()
end
function QW.ShowPreview(entry)
  setFont(hub.hint, "GameFontHighlight")                 -- body size: small grey hints were the hardest text to read
  if not entry then hub.hint:SetText(CANCEL_HINT) end
  hub.hint:SetShown(not entry)            -- how to cancel: only while nothing is picked, so the pick's details have room
  if not entry then
    hub.preview:SetText("|cffc8c8d0Aim, then let go|r")
    local chan = QW.Channel({}, groupState())
    setWhere("|cff" .. (CHAN[chan] or "ffffff") .. "chat goes to " .. nice(chan) .. "|r")
    return
  end
  if entry.kind == "chat" then
    local text, chan, to = resolve(entry)
    if not text then
      hub.preview:SetText("|cff9a9aa6" .. (entry.label or "") .. "|r")
      setWhere("|cffff6060" .. chan .. "|r")
      return
    end
    if chatLocked() then
      hub.preview:SetText("|cff9a9aa6" .. text .. "|r")
      setWhere("|cffff9a40combat: chat box, Enter sends|r")
      return
    end
    hub.preview:SetText(text)
    setWhere("|cff" .. (CHAN[chan] or "ffffff") .. "to " .. (to or nice(chan)) .. "|r")
    actionHint("send", chan)
  elseif entry.kind == "mark" then
    local icon = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_" .. entry.mark .. ":18|t "
    if not UnitExists("target") then
      hub.preview:SetText(icon .. (entry.label or ""))
      setWhere("|cffff6060needs a target|r")
      return
    end
    if InCombatLockdown() then
      hub.preview:SetText(icon .. (entry.label or ""))
      setWhere("|cffff6060marks: after combat|r")
      return
    end
    hub.preview:SetText(icon .. "on " .. (targetName() or "your target"))
    local st = groupState()
    setWhere("|cffffd100" .. (sticky and "click or tap key" or "click") .. "|r to mark" .. ((entry.text and QuickWheelDB.callouts ~= false and UnitExists("target")) and ("\n+ says it in " .. nice(QW.Channel(entry, st))) or ""))
  elseif entry.kind == "wmark" then
    local icon = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_" .. (QW.WM_ICON[entry.mark] or 8) .. ":18|t "
    hub.preview:SetText(icon .. (entry.label or "") .. " marker")
    local ok, why = canRun(entry)
    if not ok then setWhere("|cffff6060" .. why .. "|r")
    else setWhere("|cffffd100click|r, then ground\nright-click: clear") end
  else
    hub.preview:SetText("/" .. (entry.token or ""):lower())
    setWhere("|cffff9a40emote|r")
    actionHint("emote")
  end
end

function QW.Refresh()
  if page > #pages() then page = 1 end          -- a page was deleted in the settings window
  local list = pages()[page]
  local r = QW.RadiusFor(#list)
  local pos = QW.Layout(#list, r, r)
  if wheel.dial then                                   -- orbs sit at 78% of the dial's radius, the hub covers its middle
    local d = 2 * (r + ORB / 2 + 3) / 0.97                 -- the dial's solid rim (97% of the art) ends 3 px past the orbs
    wheel.dial:SetSize(d, d); wheel.wedge:SetSize(d, d)
    if wheel.wedge:IsShown() and not selected then wheel.wedge:Hide() end
  end
  for i = 1, MAX do
    local b = slices[i]
    local e = list[i]
    if e then
      b.index = i
      -- whole pixels: textures on half pixels look soft. Only what changed since the last open is touched.
      local px, py = math.floor(pos[i].x + 0.5), math.floor(pos[i].y + 0.5)
      if b.px ~= px or b.py ~= py then
        b:ClearAllPoints(); b:SetPoint("CENTER", wheel, "CENTER", px, py)
        b.px, b.py = px, py
        placeLabel(b)
        -- the number badge sits on the orb's inner side (toward the hub): off the ring, away from the name
        local len = math.max(1, math.sqrt(px * px + py * py))
        b.ux, b.uy = -px / len, -py / len
        b.badgeAt = nil; b.placeBadge(b)
      end
      if b.label ~= e.label then b.text:SetText(e.label); b.label = e.label; b.repaint = true end
      local blocked = not canRun(e)
      if b.blocked ~= blocked then b.blocked = blocked; b.repaint = true end
      local hex = e.kind == "emote" and "ff9a40" or (e.kind == "mark" or e.kind == "wmark") and "ffd100" or CHAN[QW.Channel(e, groupState())] or "ffffff"
      local icon = iconFor(e)
      if not (icon and hasFile(icon)) then icon = nil end
      local look = (icon or ("#" .. (e.label or "?"):sub(1, 1):upper() .. hex))
      if b.look ~= look then
        b.look = look
        if icon then
          b.icon:SetTexture(icon); b.icon:Show(); b.mono:Hide()
        else
          b.icon:Hide()
          b.mono:SetText((e.label or "?"):sub(1, 1):upper())
          b.mono:SetTextColor(hex3(hex)); b.mono:Show()
        end
      end
      -- the pip only marks a line with its own channel (e.g. a YELL line); default lines stay clean
      local pip = e.kind == "chat" and e.chan and e.chan:upper() or false
      if b.pip ~= pip then
        b.pip = pip
        if pip then
          local cr, cg, cb = hex3(CHAN[pip] or "ffffff")
          b.edge:SetVertexColor(cr, cg, cb, 1); b.edge:Show()
        else b.edge:Hide() end
      end
      if not b:IsShown() then b:Show() end
    elseif b:IsShown() then
      b:Hide()
    end
  end
  -- secure mark buttons over the Mark orbs (out of combat only)
  local mf = QW.marksFrame
  if mf and not InCombatLockdown() then
    local any = false
    if not mf.tidy then                                -- once: every secure button starts hidden
      for _, set in ipairs({ mf.buttons, mf.wbuttons, mf.cbuttons or {} }) do for _, mb in ipairs(set) do mb:Hide(); mb.entry = nil end end
      mf.tidy = true
    end
    for mb in pairs(mf.placed) do mb:Hide(); mb.entry = nil; mf.placed[mb] = nil end   -- then only the ones used last time
    for i = 1, #list do
      local e = list[i]
      local set = (e.kind == "mark" and mf.buttons) or (e.kind == "wmark" and mf.wbuttons) or nil
      local idx = e.mark
      if e.kind == "chat" and mf.cbuttons and canRun(e) then set, idx = mf.cbuttons, i end
      if set and set[idx] then
        local mb = set[idx]
        -- placed by screen position on UIParent, NEVER anchored to the orbs: anchoring a protected button
        -- to a frame makes that frame (and the wheel behind it) protected, so the wheel then fails in combat
        mb:ClearAllPoints()
        mb:SetPoint("CENTER", UIParent, "BOTTOMLEFT", (QW.centerX or 0) + pos[i].x, (QW.centerY or 0) + pos[i].y)
        mb:SetSize(ORB_SEL, ORB_SEL)
        mb.entry = e; mb:Show(); any = true; mf.placed[mb] = true
      end
    end
    if any then mf:Show() else mf:Hide() end
  end
  -- number keys for this page
  local keysOn = QuickWheelDB.numbers ~= false and not InCombatLockdown() and not QW.inCombat
  if keysOn then
    ClearOverrideBindings(wheel)
    for i = 1, math.min(#list, 8) do
      local e = list[i]
      local name = "QuickWheelKey" .. i
      if e.kind == "mark" and QW.marksFrame and QW.marksFrame.buttons[e.mark] then name = "QuickWheelMark" .. e.mark end
      if e.kind == "wmark" and QW.marksFrame and QW.marksFrame.wbuttons[e.mark] then name = "QuickWheelWMark" .. e.mark end
      if e.kind == "chat" and QW.marksFrame and QW.marksFrame.cbuttons and QW.marksFrame.cbuttons[i] and QW.marksFrame.cbuttons[i].entry == e then name = "QuickWheelChat" .. i end
      SetOverrideBindingClick(wheel, true, tostring(i), name)
      SetOverrideBindingClick(wheel, true, "NUMPAD" .. i, name)
    end
  end
  for i = 1, MAX do
    local b = slices[i]
    if b.num then
      local want = keysOn and list[i] and i <= 8 or false
      if b.numOn ~= want then
        b.numOn = want
        if want then b.num:SetText(tostring(i)); b.num:Show(); b.numBg:Show() else b.num:Hide(); b.numBg:Hide() end
      end
    end
  end
  local all = pages()
  -- the tab row and page count only change when the pages do
  local tabKey = page .. "/" .. #all .. "/" .. r
  for i = 1, #all do tabKey = tabKey .. "|" .. (all[i].name or "?") end
  if wheel.tabKey == tabKey then
    QW.RefreshChan(r)
    wheel.dirty = true
    QW.ShowPreview(nil)
    return
  end
  wheel.tabKey = tabKey
  hub.page:SetText(string.format("%s  %d/%d", list.name or "", page, #all))
  local ty = r + ORB / 2 + 104
  local GAP, widths = 26, {}
  local total = 0
  for i = 1, #wheel.tabFS do
    local fs = wheel.tabFS[i]
    if all[i] then
      fs:SetText(all[i].name or "?")
      if i == page then fs:SetTextColor(1, 0.82, 0) else fs:SetTextColor(0.85, 0.85, 0.9) end
      widths[i] = fs:GetStringWidth(); total = total + widths[i] + (i > 1 and GAP or 0)
      fs:Show()
    else fs:Hide() end
  end
  local x = -total / 2
  for i = 1, #wheel.tabBtn do
    if all[i] then wheel.tabBtn[i]:Show() else wheel.tabBtn[i]:Hide() end
  end
  for i = 1, #all do
    local t = wheel.tabBtn[i]
    t:ClearAllPoints(); t:SetPoint("CENTER", wheel, "CENTER", x + widths[i] / 2, ty); t:SetSize(widths[i] + 16, 28)
    if i == page then
      wheel.tabPlate:ClearAllPoints(); wheel.tabPlate:SetPoint("CENTER", wheel, "CENTER", x + widths[i] / 2, ty)
      wheel.tabPlate:SetSize(widths[i] + 16, 24)
    end
    x = x + widths[i] + GAP
  end
  wheel.tabBar:ClearAllPoints(); wheel.tabBar:SetPoint("CENTER", wheel, "CENTER", 0, ty); wheel.tabBar:SetSize(total + 40, 30)
  wheel.tabEdge:ClearAllPoints(); wheel.tabEdge:SetPoint("CENTER", wheel, "CENTER", 0, ty); wheel.tabEdge:SetSize(total + 44, 34)
  QW.RefreshChan(r)
  wheel.dirty = true
  QW.ShowPreview(nil)
end

-- Send-to button under the tabs (its text changes with your group and the Send-to choice)
local AUTOGS = {}
function QW.RefreshChan(r)
  local st = groupState()
  AUTOGS.raid, AUTOGS.group = st.raid, st.group
  local auto = QW.Channel({}, AUTOGS)
  local cur = QuickWheelDB.chan
  local shown = cur or auto
  local text = "Send to: |cff" .. (CHAN[shown] or "ffffff") .. (cur and nice(cur) or ("Auto (" .. nice(auto) .. ")")) .. "|r"
  local c = wheel.chanBtn
  if c.lastText ~= text then c.fs:SetText(text); c.lastText = text end
  if c.lastR ~= r then c:ClearAllPoints(); c:SetPoint("CENTER", wheel, "CENTER", 0, r + ORB / 2 + 74); c.lastR = r end
end

function QW.Open()
  if not wheel then build() end
  local x, y = GetCursorPosition()
  local s = UIParent:GetEffectiveScale()
  x, y = x / s, y / s
  -- keep every slice on screen: clamp the centre by the wheel's reach
  local r = QW.RadiusFor(#pages()[page])
  local reachX, reachY = r + ORB_SEL / 2 + 128, r + ORB_SEL / 2 + 112   -- + side names, + tab row
  local w, h = UIParent:GetWidth(), UIParent:GetHeight()
  QW.anchor = nil
  if wheel.aim then wheel.aim:Hide() end
  if QuickWheelDB.center then
    QW.anchor = { x = x, y = y }       -- pick by how the mouse moves from here
    x, y = w / 2, h / 2
  end
  x = math.max(reachX, math.min(w - reachX, x))
  y = math.max(reachY, math.min(h - reachY, y))
  wheel:ClearAllPoints()
  wheel:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
  QW.centerX, QW.centerY = x, y          -- the secure mark buttons are placed from this, not anchored to the wheel
  selected = nil
  QW.Refresh()
  wheel:Show()
  if wheel.fade then wheel.fade:Play() end
end

-- The slice under the cursor right now (so a fast flick works even before the next frame).
local function pickNow()
  if not wheel or not wheel:IsShown() then return nil end
  local list = pages()[page]
  local x, y = GetCursorPosition()
  local s = wheel:GetEffectiveScale()
  local cx, cy = wheel:GetCenter()
  if QW.anchor then cx, cy = QW.anchor.x, QW.anchor.y end
  local dx, dy = x / s - cx, y / s - cy
  local reach = QW.RadiusFor(#list) + ORB
  if dx * dx + dy * dy > reach * reach then
    for _, ctl in ipairs(wheel.controls) do if ctl:IsShown() and ctl:IsMouseOver() then wheel.overControl = true; return nil end end
  end
  return QW.SliceAt(dx, dy, #list)
end

function QW.Close(send)
  if not wheel or not wheel:IsShown() then return end
  if send then selected = pickNow() end
  local entry = send and selected and pages()[page][selected]
  wheel:Hide()
  if entry then
    QW.via = "key release"
    local ok, err = pcall(run, entry)
    if not ok then QW.ReportError(err) end
  end
end

-- Repeat-last key (its own binding): resends the last line or emote on key down.
function QuickWheel_Repeat(keystate)
  if keystate == "down" and QW.lastEntry then
    if QW.lastEntry.kind == "chat" and chatLocked() then return end   -- no surprise chat box mid-fight
    QW.via = "repeat key"; run(QW.lastEntry)
  end
end

-- Called from Bindings.xml with "down" or "up".
-- Hold: aim, release to send. Quick tap: the wheel stays open; click a slice,
-- or press the key again and release while aiming.
function QuickWheel_Binding(keystate)
  local open = wheel and wheel:IsShown()
  if keystate == "down" then
    if holding then return end                      -- key repeat
    holding = true
    if not open then QW.Open(); sticky = false; openedAt = GetTime() end
  else
    if not holding then return end                  -- stray release
    holding = false
    if not open then return end
    selected = pickNow()
    if not sticky and selected == nil and GetTime() - openedAt < TAP then
      sticky = true                                 -- quick tap: stay open for clicking
      wheel.dirty = true                            -- the hub's action word changes to "click"; SecureAim binds the key
      return
    end
    if selected == nil and wheel.overControl then  -- let go over a tab or Send-to: keep it open
      sticky = true
      wheel.dirty = true
      return
    end
    -- let go on a line the game won't send from a key release (Say/Yell/marks): stay open with it aimed,
    -- so one click (or a tap of the key) sends it -- never the chat box
    local e = selected and pages()[page][selected]
    if e and not InCombatLockdown() and not chatLocked() and QW.ArmOnRelease(e, selected) then
      sticky = true
      wheel.dirty = true
      QW.armed = GetTime()
      return
    end
    QW.Close(true)
  end
end

-- /qw
local function say(msg) print("|cffffd100QuickWheel:|r " .. msg) end
local function ensure()
  if not QuickWheelDB.pages then QuickWheelDB.pages = QW.Copy(QW.DefaultPages()) end
  return QuickWheelDB.pages
end
-- Your own lines live on a "My lines" page (the default pages are full at 8 and never reshuffle).
local function myPage()
  local all = ensure()
  for _, p in ipairs(all) do if p.name == "My lines" then return #p < QW.RING and p or nil end end
  local p = { name = "My lines" }
  all[#all + 1] = p
  return p
end
local function refreshIfOpen() if wheel and wheel:IsShown() then QW.Refresh() end end
-- for the settings window (Config.lua)
QW.Pages, QW.Ensure, QW.RefreshIfOpen, QW.HasFile, QW.Say = pages, ensure, refreshIfOpen, hasFile, say

-- The game's own Key Bindings page (Esc > Options > Keybindings): always allowed, and saved by the game.
local KEYS_PATH = "Esc > Options > Keybindings > AddOns > QuickWheel"
local function openKeybindings()
  if Settings and Settings.OpenToCategory and Settings.KEYBINDINGS_CATEGORY_ID then
    return pcall(Settings.OpenToCategory, Settings.KEYBINDINGS_CATEGORY_ID)
  end
  return false
end
QW.OpenKeybindings, QW.KEYS_PATH = openKeybindings, KEYS_PATH

local function bind(rest)
  local key, force = rest:match("^(%S+)%s*(%S*)$")
  if not key then say("type /qw bind <key>, for example /qw bind R, or set it in " .. KEYS_PATH .. "."); return end
  key = key:upper()
  if InCombatLockdown() then say("can't change key bindings in combat. Try again after the fight."); return end
  local current = GetBindingAction(key)
  if current and current ~= "" and current ~= "QUICKWHEEL_OPEN" and force:lower() ~= "force" then
    say(key .. " is already used for " .. (GetBindingText and GetBindingText(current, "BINDING_NAME_") or current) ..
      ". Type |cffffffff/qw bind " .. key .. " force|r to replace it, or pick another key.")
    return
  end
  local old = GetBindingKey("QUICKWHEEL_OPEN")
  -- WoW: Forever can refuse key changes made from addon code ("Interface action failed because of an AddOn").
  -- Set the new key first, check it really took, and only then clear the old one and save.
  local ok = pcall(SetBinding, key, "QUICKWHEEL_OPEN")
  if not ok or GetBindingAction(key) ~= "QUICKWHEEL_OPEN" then
    if old and old ~= key then pcall(SetBinding, old, "QUICKWHEEL_OPEN") end   -- put the old key back if the game cleared it
    say("the game didn't let QuickWheel change your keys from chat. Set the hold key in |cffffffff" .. KEYS_PATH .. "|r" ..
      (openKeybindings() and " (opening it now)." or "."))
    return
  end
  if old and old ~= key then pcall(SetBinding, old) end
  pcall(SaveBindings, GetCurrentBindingSet())
  say("hold " .. key .. " to open the wheel.")
end

local function refreshPages() QW.classCache = nil; if QW.RefreshIfOpen then QW.RefreshIfOpen() end end
QW.RefreshPages = refreshPages
local function help()
  local key = QW.OpenKey()
  say(QW.VERSION .. (key and (" - hold " .. key .. " to open") or " - no key yet: /qw bind R"))
  print("  /qw                 open the settings window (edit lines, icons, channels, options)")
  print("  /qw bind <key>      hold this key for the wheel")
  print("  /qw add <text>      add a chat line to your My lines page (%t = your target)")
  print("  /qw edit <n> <text> change chat line n")
  print("  /qw remove <n>      remove chat line n   (add 'my' for your My lines page: /qw remove my 2)")
  print("  /qw chan <n> <where> send line n to say/party/raid/yell/guild/whisper/auto")
  print("  words: %t target, %h target health %, %m your mana/energy %, %z where you are")
  print("  /qw emote <EMOTE>   add an emote, e.g. /qw emote SALUTE")
  print("  /qw list            show the lines   /qw reset  back to defaults   /qw sound  tick on/off")
  print("  /qw more            more pages on/off (Replies, World markers, class page)")
  print("  /qw accent troll|auto|off   QuickWheel's lines in a troll accent (auto = on trolls)")
end

SLASH_QUICKWHEEL1 = "/qw"
SLASH_QUICKWHEEL2 = "/quickwheel"
SlashCmdList.QUICKWHEEL = function(msg)
  msg = msg or ""
  local cmd, rest = msg:match("^%s*(%S*)%s*(.-)%s*$")
  cmd = (cmd or ""):lower()
  -- "my" in front picks your My lines page: /qw remove my 2, /qw edit my 1 <text>, /qw chan my 1 yell
  local target = nil
  if (cmd == "edit" or cmd == "remove" or cmd == "chan") and rest:lower():match("^my%s") then
    rest = rest:gsub("^%S+%s+", "")
    for _, p in ipairs(ensure()) do if p.name == "My lines" then target = p end end
    if not target then say("you don't have a My lines page yet - add one with /qw add <text>."); return end
  end
  local function page1() return target or ensure()[1] end
  if cmd == "" or cmd == "config" or cmd == "options" or cmd == "settings" then
    if QW.OpenConfig then QW.OpenConfig() else help() end
  elseif cmd == "help" then help()
  elseif cmd == "bind" then bind(rest)
  elseif cmd == "add" then
    if rest == "" then say("type /qw add <text>"); return end
    local list = myPage()
    if not list then say("your My lines page is full (8). Remove one with /qw remove my <n>."); return end
    list[#list + 1] = { kind = "chat", label = rest:gsub("%%t", "target"):sub(1, 12), text = rest }
    say("added \"" .. rest .. "\" to your My lines page."); refreshIfOpen()
  elseif cmd == "edit" then
    local n, text = rest:match("^(%d+)%s+(.+)$")
    local list = page1()
    n = tonumber(n)
    if not n or not list[n] then say("type /qw edit <n> <text>, n from 1 to " .. #list); return end
    list[n].text = text; list[n].label = text:gsub("%%t", "target"):sub(1, 12)
    say("line " .. n .. " is now \"" .. text .. "\"."); refreshIfOpen()
  elseif cmd == "chan" then
    local n, ch = rest:match("^(%d+)%s+(%a+)$")
    local list = page1()
    n = tonumber(n)
    local ok = { AUTO = true, SAY = true, PARTY = true, RAID = true, YELL = true, GUILD = true, WHISPER = true }
    ch = ch and ch:upper()
    if not n or not list[n] or not ok[ch] then say("type /qw chan <n> <auto/say/party/raid/yell/guild/whisper>"); return end
    list[n].chan = ch == "AUTO" and nil or ch
    say("line " .. n .. " now goes to " .. ch:lower() .. "."); refreshIfOpen()
  elseif cmd == "remove" then
    local list = page1()
    local n = tonumber(rest)
    if not n or not list[n] then say("type /qw remove <n>, n from 1 to " .. #list); return end
    local gone = table.remove(list, n)
    say("removed \"" .. (gone.text or gone.label) .. "\"."); refreshIfOpen()
  elseif cmd == "emote" then
    local token, label = rest:match("^(%S+)%s*(.*)$")
    if not token then say("type /qw emote <EMOTE>, e.g. /qw emote SALUTE"); return end
    local list = myPage()
    if not list then say("your My lines page is full (8)."); return end
    token = token:upper():gsub("^/", "")
    list[#list + 1] = { kind = "emote", token = token, label = label ~= "" and label or (token:sub(1, 1) .. token:sub(2):lower()) }
    say("added the /" .. token:lower() .. " emote to your My lines page."); refreshIfOpen()
  elseif cmd == "numbers" then
    QuickWheelDB.numbers = QuickWheelDB.numbers == false and true or false
    say("number keys 1-8 while the wheel is open: " .. (QuickWheelDB.numbers == false and "off" or "on") .. ".")
  elseif cmd == "callouts" then
    QuickWheelDB.callouts = QuickWheelDB.callouts == false and true or false
    say("mark call-outs " .. (QuickWheelDB.callouts == false and "off" or "on") .. ' (e.g. "Kill Hogger first (skull)").')
  elseif cmd == "more" then
    QuickWheelDB.extraPages = not QuickWheelDB.extraPages or nil
    refreshPages()
    say(QuickWheelDB.extraPages and "more pages on: Replies, World markers and your class page." or "more pages off: Chat, Emotes and Marks.")
  elseif cmd == "colours" or cmd == "colors" then
    if QW.ScreenFix() then QuickWheelDB.screenfix = false else QuickWheelDB.screenfix = nil end
    say("colour fix for bright screens " .. (QW.ScreenFix() and "on" or "off") .. " - /reload to see it.")
  elseif cmd == "accent" then
    local a = rest:lower()
    if a ~= "troll" and a ~= "auto" and a ~= "off" then a = (QW.AccentOn() and "off") or "troll" end
    QuickWheelDB.accent = a ~= "auto" and a or nil
    say("accent: " .. (a == "auto" and "troll on troll characters" or a) .. (QW.AccentOn() and ' - "Thanks!" becomes "' .. QW.Trollify("Thanks!") .. '"' or "") .. ".")
  elseif cmd == "centre" or cmd == "center" then
    QuickWheelDB.center = not QuickWheelDB.center
    say("open at " .. (QuickWheelDB.center and "screen centre (pick by moving the mouse)" or "the mouse") .. ".")
  elseif cmd == "sound" then
    QuickWheelDB.sound = QuickWheelDB.sound == false and true or false
    say("tick sound " .. (QuickWheelDB.sound == false and "off" or "on") .. ".")
  elseif cmd == "list" then
    for p, list in ipairs(pages()) do
      print(p .. ". " .. (list.name or ""))
      for i, e in ipairs(list) do print("   " .. i .. ") " .. (e.kind == "chat" and (e.text or e.label) or ("/" .. (e.token or ""):lower()))) end
    end
  elseif cmd == "reset" then
    QuickWheelDB.pages = nil
    say("back to the default lines."); refreshIfOpen()
  else help() end
end

-- First login: one hint if no key is bound yet.
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
  QuickWheelDB = QuickWheelDB or {}
  if not InCombatLockdown() and QW.Build then pcall(QW.Build) end   -- make the secure mark buttons now, while it's allowed
  if not QW.OpenKey() then say("set your hold key in |cffffffff" .. KEYS_PATH .. "|r (or type /qw bind R). /qw for help.") end
end)

-- If the game blocks something QuickWheel tried, say exactly what, instead of only the game's vague
-- "Interface action failed because of an AddOn".
local blockedEv = CreateFrame("Frame")
blockedEv:RegisterEvent("ADDON_ACTION_BLOCKED")
blockedEv:RegisterEvent("ADDON_ACTION_FORBIDDEN")
blockedEv:SetScript("OnEvent", function(_, event, addon, fn)
  if addon ~= "QuickWheel" then return end
  if QW.sending then QW.sendBlocked = true; return end          -- send() explains it and uses the chat box
  local now = GetTime()
  if QW.lastBlocked and now - QW.lastBlocked < 2 then return end      -- one line, not a flood
  QW.lastBlocked = now
  local where = ""
  if debugstack then
    -- every QuickWheel line on the stack (the first ones are this handler itself, so list several)
    local ok, st = pcall(debugstack, 1, 30, 0)
    if ok and type(st) == "string" then
      local seen, list = {}, {}
      for file, line in st:gmatch("QuickWheel[/\\](%w+%.lua)\"?%]?:(%d+)") do   -- multi-return: own loop, no and/or
        local k = file .. ":" .. line
        if not seen[k] and #list < 8 then seen[k] = true; list[#list + 1] = k end
      end
      if #list > 0 then where = " (stack " .. table.concat(list, ", ") .. ")" end
    end
  end
  local inst, itype = false, "none"
  if IsInInstance then inst, itype = IsInInstance() end              -- multi-return: its own line
  where = where .. " [via " .. tostring(QW.via) .. ", combat " .. tostring(InCombatLockdown()) .. ", " .. tostring(itype) .. "]"
  say("the game blocked |cffffffff" .. tostring(fn) .. "|r, " .. (event == "ADDON_ACTION_FORBIDDEN" and "never allowed for addons" or "not allowed right now") .. where .. ". Please tell Claude this line.")
end)
