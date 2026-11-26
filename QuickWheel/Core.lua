-- QuickWheel: Core.lua
-- Pure logic (no frames), so it can be tested outside the game.

QuickWheel = QuickWheel or {}
local QW = QuickWheel

QW.VERSION = "3.7"

-- The keys that open the wheel. Usually your saved binding; but when BarPlan's 12-key system takes that key
-- (e.g. R for Shank), BarPlan moves the wheel to a free key next to it (T), so use that one instead.
function QW.OpenKeys()
  local t = {}
  if GetBindingKey then t = { GetBindingKey("QUICKWHEEL_OPEN") } end   -- not "GetBindingKey and ...": that keeps only one key
  local moved = BarPlan and BarPlan.moved
  if moved then
    for _, m in ipairs(moved) do
      if m.cmd == "QUICKWHEEL_OPEN" then
        for i, k in ipairs(t) do if k == m.from then t[i] = m.to end end
      end
    end
  end
  return t
end
function QW.OpenKey() return QW.OpenKeys()[1] end
QW.RADIUS = 130        -- distance from the centre to each slice (8 slices)
QW.MAX = 12          -- layout can hold 12, but commands cap a ring at 8 (accuracy drops past 8)
QW.RING = 8
QW.DEADZONE = 22       -- release inside this = cancel
QW.DIM_ART = 0.60      -- other orbs' art while you aim (labels stay full strength)
QW.CHAT_COOLDOWN = 1.0 -- seconds between chat lines (spam guard)
QW.EMOTE_COOLDOWN = 0.5

-- Default pages. kind = "chat" (text, chan) or "emote" (token)
QW.defaults = {
  {
    name = "Chat",
    -- 6 lines, not 8: wider slices are easier to hit. Urgent calls sit on the top three.
    { kind = "chat", label = "Inc!", icon = "Ability_Warrior_Charge", text = "Incoming!", troll = "Dey be comin', mon!" },   -- N
    { kind = "chat", label = "Need heal", icon = "Spell_Holy_Heal", text = "Need a heal!", troll = "Need some healin', mon!" }, -- NE
    { kind = "chat", label = "Thanks", icon = "Spell_Holy_Renew", text = "Thanks!", troll = "T'anks, mon!" },                  -- SE
    { kind = "chat", label = "Ready", icon = "Ability_Warrior_DefensiveStance", text = "Ready!", troll = "I be ready, mon!" },  -- S
    { kind = "chat", label = "Target", icon = "Ability_Hunter_SniperShot", text = "Attacking %t!", troll = "Gonna smack %t, mon!" }, -- SW
    { kind = "chat", label = "OOM", icon = "INV_Drink_07", text = "Out of mana!", troll = "Me mana be all dry, mon!" },        -- NW
  },
  {
    name = "Emotes",
    { kind = "emote", label = "Wave", token = "WAVE" },
    { kind = "emote", label = "Cheer", token = "CHEER" },
    { kind = "emote", label = "Thank", token = "THANK" },
    { kind = "emote", label = "Laugh", token = "LAUGH" },
    { kind = "emote", label = "Dance", icon = "INV_Misc_Drum_01", token = "DANCE" },
    { kind = "emote", label = "Bow", token = "BOW" },
  },
}

-- Marks page: raid target icons on your target, with an optional call-out to the group.
local function mark(i, name, text) return { kind = "mark", mark = i, label = name, text = text } end
QW.marksPage = {
  name = "Marks",
  mark(8, "Skull", "Kill %t first (skull)"), mark(7, "Cross", "%t second (cross)"),
  mark(5, "Moon", "Polymorph %t (moon)"), mark(6, "Square", "Trap %t (square)"),
  mark(1, "Star", "Sap %t (star)"), mark(2, "Circle", "Watch %t (circle)"),
}

-- World markers page: the coloured ground markers (/wm). Click one, then click the ground.
-- Number = Blizzard's world marker index; icon = the matching raid icon.
local function wmark(i, name) return { kind = "wmark", mark = i, label = name } end
QW.WM_ICON = { 6, 4, 3, 7, 1, 2, 5, 8 }   -- 1 blue square, 2 green triangle, 3 purple diamond, 4 red cross, 5 yellow star, 6 orange circle, 7 silver moon, 8 white skull
QW.worldPage = {
  name = "World",
  wmark(8, "Skull"), wmark(4, "Cross"), wmark(5, "Star"), wmark(1, "Square"),
  wmark(2, "Triangle"), wmark(3, "Diamond"), wmark(6, "Circle"), wmark(7, "Moon"),
}

-- Class packs: an extra page for your class.
local function say(label, text, icon) return { kind = "chat", label = label, text = text, icon = icon } end
QW.classPacks = {
  ROGUE = { say("Sapping", "Sapping %t", "Ability_Sap"), say("Vanish!", "Vanish - reset!", "Ability_Vanish"), say("Stun", "Stunning %t", "Ability_Rogue_KidneyShot"),
            say("Kick CD", "Kick is on cooldown", "Ability_Kick"), say("Blind", "Blind on %t", "Spell_Shadow_MindSteal"),
            say("Energy", "Low energy, wait a sec", "Ability_Rogue_SliceDice"), say("Stealth", "Stealthing ahead", "Ability_Stealth"), say("Sprint!", "Sprinting out!", "Ability_Rogue_Sprint") },
  WARRIOR = { say("Pulling", "Pulling in 3"), say("Charge!", "Charging %t!"), say("Taunt", "Taunting %t"), say("Low HP", "Low health, %h% on %t"),
              say("Shield wall", "Shield Wall up"), say("Rage", "Need rage, let me hit first") },
  MAGE = { say("Sheep", "Sheeping %t"), say("Water?", "Need water? Trade me"), say("Portal?", "Portals: tell me where"), say("OOM", "OOM, %m% mana"),
           say("Nova", "Frost Nova - kite!"), say("Evocate", "Evocating, wait") },
  PRIEST = { say("Drinking", "Drinking - wait"), say("OOM", "OOM, %m% mana"), say("Shield", "Shielding %t"), say("Fort?", "Need Fortitude? Ask me"),
             say("Fear", "Psychic Scream - watch adds"), say("Rez", "Resurrecting %t") },
  PALADIN = { say("Bubble", "Bubble up"), say("Stun", "Hammer on %t"), say("Blessings", "Blessings: tell me which"), say("OOM", "OOM, %m% mana"),
              say("Rez", "Resurrecting %t"), say("BoP", "BoP on %t") },
  HUNTER = { say("Trap", "Trapping %t"), say("Pet tank", "Pet is tanking"), say("FD", "Feign Death - drop aggro"), say("Pull", "Pulling %t"),
             say("Ammo", "Low on ammo"), say("Mark", "Hunter's Mark on %t") },
  WARLOCK = { say("Banish", "Banishing %t"), say("Fear", "Fearing %t"), say("Summon?", "Summoning: click the portal"), say("Stones?", "Need a healthstone?"),
              say("Life Tap", "Life Tap - low health"), say("Curses", "Curse on %t") },
  SHAMAN = { say("Totems", "Totems down"), say("Purge", "Purging %t"), say("Ankh", "Ankh up"), say("OOM", "OOM, %m% mana"),
             say("Kick", "Earth Shock on %t"), say("Rez", "Resurrecting %t") },
  DRUID = { say("Innervate", "Innervate on %t"), say("Battle rez", "Battle rez on %t"), say("Root", "Rooting %t"), say("OOM", "OOM, %m% mana"),
            say("Bear", "Bear form - tanking"), say("Cat", "Cat form - DPS") },
}

-- Replies page (Apex-style answers): Yes/No and On it/Can't face each other.
QW.repliesPage = {
  name = "Replies",
  say("Yes", "Yes", "Spell_ChargePositive"), say("Follow me", "Follow me", "Ability_Rogue_Sprint"),
  say("On it", "On it!", "Ability_Warrior_Charge"), say("Go", "Go go go!", "Ability_Warrior_BattleShout"),
  say("No", "No", "Spell_ChargeNegative"), say("Stop", "Stop!", "Spell_Holy_SealOfProtection"),
  say("Can't", "Can't right now", "INV_Misc_PocketWatch_01"), say("Help", "Need help!", "Spell_Holy_FlashHeal"),
}

-- The default pages: Chat, Emotes, Replies, Marks, then your class page.
-- Default pages: Chat, Emotes, Marks. "More pages" (/qw more or the settings window) adds Replies,
-- World markers and your class page.
function QW.DefaultPages()
  local more = QuickWheelDB and QuickWheelDB.extraPages and true or false
  if QW.classCache and QW.classCacheMore == more then return QW.classCache end
  local pages = { QW.defaults[1], QW.defaults[2], QW.marksPage }
  if more then
    pages[#pages + 1] = QW.repliesPage
    pages[#pages + 1] = QW.worldPage
    local cls = UnitClass and select(2, UnitClass("player"))
    local pack = cls and QW.classPacks[cls]
    if pack then
      local p = { name = cls:sub(1, 1) .. cls:sub(2):lower() }
      for i, e in ipairs(pack) do p[i] = e end
      pages[#pages + 1] = p
    end
  end
  QW.classCache, QW.classCacheMore = pages, more
  return pages
end

-- Troll accent for QuickWheel's own lines (light, readable: no apostrophe soup).
-- On by default on troll characters; /qw accent troll|auto|off.
function QW.AccentOn()
  local a = QuickWheelDB and QuickWheelDB.accent or "auto"
  if a == "off" then return false end
  if a == "troll" then return true end
  local race = UnitRace and select(2, UnitRace("player"))
  return race == "Troll" or race == "ZandalariTroll"
end
local TROLL = {
  the = "da", this = "dis", that = "dat", these = "dese", those = "dose", them = "dem", they = "dey",
  there = "dere", their = "deir", ["then"] = "den", with = "wit", think = "t'ink", thanks = "t'anks", thank = "t'ank",
  my = "me", you = "ya", your = "ya", ["you're"] = "ya be", man = "mon", friend = "mon", little = "lil",
}
function QW.Trollify(text)
  if type(text) ~= "string" or text == "" then return text end
  text = text:gsub("([Gg])oing to ", "%1onna ")                     -- "going to" -> "gonna"; other "going" -> "goin'"
  local out = text:gsub("(%a[%a']*)", function(w)
    local lw = w:lower()
    local r = TROLL[lw]
    if not r and #lw > 4 and lw:sub(-3) == "ing" then r = lw:sub(1, -2) .. "'" end   -- comin', healin'
    if not r then return w end
    if w:sub(1, 1):match("%u") then r = r:sub(1, 1):upper() .. r:sub(2) end
    return r
  end)
  out = out:gsub("^I am ", "I be "):gsub(" I am ", " I be "):gsub("^I'm ", "I be "):gsub(" I'm ", " I be ")
  out = out:gsub(" is ", " be "):gsub(" are ", " be ")
  if not out:lower():find("mon") and #out <= 40 then                 -- a short call gets one "mon"
    out = out:gsub("([%.!%?]*)$", function(p) return ", mon" .. (p ~= "" and p or "!") end, 1)
  end
  return out
end

-- Fill-in words: %t target, %h target health %, %m my power %, %z where I am.
-- ctx = { target, thp, power, zone }. Returns nil when a needed target is missing.
function QW.Fill(text, ctx)
  local function put(t, tok, v)
    if v == "low" then t = t:gsub("%%" .. tok .. "%%", "low") end   -- "%m% mana" -> "low mana"
    return (t:gsub("%%" .. tok, tostring(v)))
  end
  if text:find("%%h") then
    if not (ctx.has or ctx.target) then return nil end
    text = put(text, "h", ctx.thp or "low")
  end
  if text:find("%%m") then text = put(text, "m", ctx.power or "low") end
  text = text:gsub("%%z", ctx.zone or "")
  return QW.Expand(text, ctx.target)
end

-- Which slice is the cursor pointing at? dx/dy from the centre (y up).
-- Slice 1 is at the top, then clockwise. nil inside the dead zone.
function QW.SliceAt(dx, dy, n, deadzone)
  if n < 1 then return nil end
  if dx * dx + dy * dy < (deadzone or QW.DEADZONE) ^ 2 then return nil end
  local deg = math.deg(math.atan2(dy, dx))      -- 0 = right, 90 = up
  local cw = (90 - deg) % 360                    -- 0 = up, clockwise
  local step = 360 / n
  return math.floor((cw + step / 2) / step) % n + 1
end

-- Radius that keeps n slices of 108x36 apart (grows past 8 slices).
function QW.RadiusFor(n)
  return math.max(QW.RADIUS, math.ceil((n or 8) * 120 / (2 * math.pi)))
end

-- Centre offsets for each slice.
function QW.Layout(n, rx, ry)
  ry = ry or rx
  local out = {}
  for i = 1, n do
    local a = math.rad(90 - (i - 1) * 360 / n)
    out[i] = { x = math.cos(a) * rx, y = math.sin(a) * ry }
  end
  return out
end

-- Where a chat line goes. state = { raid = bool, group = bool }
function QW.Channel(entry, state)
  local c = entry.chan or state.default
  if c and c:lower() ~= "auto" then return c:upper() end
  if state.raid then return "RAID" end
  if state.group then return "PARTY" end
  return "SAY"
end

-- %t -> target name. With no target, the %t word drops out ("Attacking %t!" -> "Attacking!").
function QW.Expand(text, target)
  if target then return (text:gsub("%%t", target)) end
  text = text:gsub("%s*%%t", ""):gsub("%%t%s*", "")
  return text
end

-- Make a line safe for SendChatMessage: a lone "|" is an escape code to WoW and errors,
-- so double it; trim to 255 bytes without cutting a UTF-8 letter in half.
function QW.Clean(text)
  text = tostring(text or ""):gsub("\n", " ")
  text = text:gsub("|", "||")
  if #text > 255 then
    text = text:sub(1, 255)
    text = text:gsub("[\128-\191]*$", "")           -- drop a split multi-byte tail
    if text:sub(-1):byte() and text:sub(-1):byte() >= 192 then text = text:sub(1, -2) end
    text = text:gsub("|$", "")                       -- don't end on half an escape
    if select(2, text:gsub("|", "")) % 2 == 1 then text = text:sub(1, -2) end
  end
  return text
end

-- Seconds left before the next line of this kind may go.
function QW.Wait(kind, now)
  local cd = kind == "chat" and QW.CHAT_COOLDOWN or QW.EMOTE_COOLDOWN
  return math.max(0, cd - (now - QW.last[kind]))
end

-- Spam guard: returns true if allowed now.
QW.last = { chat = -100, emote = -100 }
function QW.Allow(kind, now)
  local cd = kind == "chat" and QW.CHAT_COOLDOWN or QW.EMOTE_COOLDOWN
  if now - QW.last[kind] < cd then return false end
  QW.last[kind] = now
  return true
end

-- Copy defaults into saved settings.
function QW.Copy(t)
  if type(t) ~= "table" then return t end
  local o = {}
  for k, v in pairs(t) do o[k] = QW.Copy(v) end
  return o
end


-- ------------------------------------------------------------------ colour fix for bright screens
-- On the player's client every colour an addon sets in code (fills, vertex colours, text colours, |c codes)
-- shows about twice as bright: shown = 0.07 + 1.9 x set (fit to the 2026-11-24 screenshot, confirmed by the
-- player: "it looks exactly like that"). Art from files is unchanged. With the fix on (the default) QuickWheel
-- sets every colour darker by that rule, so it shows as designed. /qw colours turns it off.
function QW.ScreenFix() return not (QuickWheelDB and QuickWheelDB.screenfix == false) end
local function dk(v) if type(v) ~= "number" then return v end; return math.max(0, math.min(1, (v - 0.07) / 1.9)) end
function QW.Fix(r, g, b)
  if not QW.ScreenFix() then return r, g, b end
  return dk(r), dk(g), dk(b)
end
local function hx(x) return string.format("%02x", math.floor(dk(tonumber(x, 16) / 255) * 255 + 0.5)) end
local function recode(a, r, g, b) return "|c" .. a .. hx(r) .. hx(g) .. hx(b) end
local fixed, nfixed = {}, 0                          -- each text is converted once, then reused (no garbage per frame)
function QW.FixText(s)
  if type(s) ~= "string" or not QW.ScreenFix() or not s:find("|c", 1, true) then return s end
  local o = fixed[s]
  if o then return o end
  o = s:gsub("|c(%x%x)(%x%x)(%x%x)(%x%x)", recode)
  if nfixed > 400 then fixed, nfixed = {}, 0 end    -- chat lines vary; keep the cache small
  fixed[s], nfixed = o, nfixed + 1
  return o
end
-- give one widget colour setters that apply the fix (only this widget: no shared tables are touched).
-- The setters are shared functions; each widget just keeps its own original methods.
local shim
local function sv(self, r, g, b, a) local R, G, B = QW.Fix(r, g, b); return self.qwSV(self, R, G, B, a) end
local function sct(self, r, g, b, a) local R, G, B = QW.Fix(r, g, b); return self.qwSCT(self, R, G, B, a) end
local function stc(self, r, g, b, a) local R, G, B = QW.Fix(r, g, b); return self.qwSTC(self, R, G, B, a) end
local function st(self, t, ...) return self.qwST(self, QW.FixText(t), ...) end
local function ctex(self, ...) return shim(self.qwCT(self, ...)) end
local function cfs(self, ...) return shim(self.qwCFS(self, ...)) end
local function cline(self, ...) return shim(self.qwCL(self, ...)) end
local WRAP = { { "SetVertexColor", "qwSV", sv }, { "SetColorTexture", "qwSCT", sct }, { "SetTextColor", "qwSTC", stc },
  { "SetText", "qwST", st }, { "CreateTexture", "qwCT", ctex }, { "CreateFontString", "qwCFS", cfs }, { "CreateLine", "qwCL", cline } }
function shim(o)
  if type(o) ~= "table" or o.qwShim then return o end
  o.qwShim = true
  local box = o.GetObjectType and o:GetObjectType() == "EditBox"   -- typed text is the player's own: never rewrite it
  for i = 1, #WRAP do
    local w = WRAP[i]; local orig = (not (box and w[2] == "qwST")) and o[w[1]]
    if orig then o[w[2]] = orig; o[w[1]] = w[3] end
  end
  return o
end
QW.Shim = shim
-- CreateFrame for QuickWheel's own frames; Blizzard's secure templates are left exactly as they are
function QW.CreateFrame(kind, name, parent, tmpl, ...)
  local f = CreateFrame(kind, name, parent, tmpl, ...)
  if not (type(tmpl) == "string" and tmpl:find("Secure")) then shim(f) end
  return f
end

return QW
