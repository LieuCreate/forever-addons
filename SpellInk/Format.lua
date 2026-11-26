-- SpellInk: Format.lua
-- v9: frost 48c0f8, fire ff801f (every palette check passes).
-- v7: shields light blue, combo gold-orange, brighter summary. v6: summary maths (any 'amount ... over N sec'), ExtraData. v5: v0 palette + reviewer fixes, negation. v3: more phrases (hyphen ranges, 'additional', mana ranges, armor) and words. v2: colour-checked palette. v1: placeholder engine (protects existing colour codes, one pass per rule).
-- Pure text formatting (no WoW API), so it can be tested outside the game.
-- Colours numbers, damage schools, healing, durations, resources and control
-- effects in spell and item tooltip lines.

SpellInk = SpellInk or {}
local SI = SpellInk

-- Palette (hex RRGGBB). Tooltip description text is gold, so these are picked to stand out from it.
SI.colors = {
  -- v5: v0's palette (best in blind checks) with the reviewers' fixes:
  -- shields/absorbs join healing green ("keeps you alive"), control is a true red,
  -- mana is royal blue (apart from Frost), range grey sits apart from white times.
  physical = "ffffff",  -- plain "X damage" (white: red is kept for loss of control)
  fire     = "ff801f",  -- v9: hue 20+ from control red; v8 ff7a1f was 19 (ff9933 blended into the gold in game)
  frost    = "48c0f8",  -- v9: a deeper sky blue so icy shields (8fe3ff) read apart
  shadow   = "b98cff",
  nature   = "9be05a",
  arcane   = "ff8cf0",
  holy     = "fff2a8",
  heal     = "3cff9a",
  time     = "ffffff",  -- durations, cast times, cooldowns
  percent  = "ffffff",
  range    = "9a9aa6",
  mana     = "4a8cff",
  rage     = "ffffff",  -- white: red is kept for loss of control
  energy   = "ffff66",
  focus    = "ff9a40",
  health   = "3cff9a",
  combo    = "ffb040",  -- close to the gold text on purpose: white looked like a glitch
  control  = "ff2020",  -- stun, slow, fear...
  defense  = "8fe3ff",  -- immune, absorb, shield... (light blue: green read as healing)
  extra    = "aac4dc",  -- SpellInk's own added line
}

local schools = { "Fire", "Frost", "Shadow", "Nature", "Arcane", "Holy", "Physical" }

local controlWords = {
  "stun", "stuns", "stunned", "stunning",
  "slow", "slows", "slowed", "slowing",
  "snare", "snares", "snared",
  "daze", "dazes", "dazed",
  "root", "roots", "rooted",
  "immobilize", "immobilizes", "immobilized", "immobilizing",
  "fear", "fears", "feared", "terror", "flee", "flees", "fleeing", "horrify", "horrified",
  "silence", "silences", "silenced", "silencing",
  "interrupt", "interrupts", "interrupting",
  "incapacitate", "incapacitates", "incapacitated", "incapacitating",
  "disorient", "disorients", "disoriented",
  "polymorph", "polymorphs", "polymorphed",
  "charm", "charms", "charmed",
  "sleep", "asleep",
  "taunt", "taunts", "taunted",
  "disarm", "disarms", "disarmed",
  "knock back", "knocks back", "knocked back",
  "freeze", "freezes", "frozen", "counters", "blind", "blinds", "blinded",
  "cower", "cowers", "interrupted", "shackle", "shackles", "shackled", "banish", "banishes", "banished",
  "seduce", "seduces", "seduced", "sap", "sapped", "confuse", "confuses", "confused",
}

local defenseWords = {
  "immune", "immunity", "invulnerable",
  "absorb", "absorbs", "absorbing",
  "shield", "shields",
  "reflect", "reflects", "absorbed", "shielded", "protect", "protects", "protecting", "protected",
  "invulnerability", "ward", "wards",
}

local resources = {
  { "Mana", "mana" }, { "Rage", "rage" }, { "Energy", "energy" },
  { "Focus", "focus" }, { "Health", "health" }, { "health", "health" },
  { "mana", "mana" }, { "rage", "rage" }, { "energy", "energy" },
}

local NUM = "%d[%d,]*"
local RANGE = NUM .. " to " .. NUM
local DASH = NUM .. "%-" .. NUM          -- "223-325" (combo point lines)

local function wrap(hex, s) return "|cff" .. hex .. s .. "|r" end

-- Placeholders: every coloured span (ours or Blizzard's) and every escape code is swapped for
-- \1 + two control bytes + \2 while rules run, so no later rule can match inside it.
-- Bytes 14-31 avoid tab/newline, which %s would match.
local store, nstore = {}, 0
local function hold(s)
  nstore = nstore + 1
  local i = nstore - 1
  store[nstore] = s
  return "\1" .. string.char(14 + math.floor(i / 18) % 18, 14 + i % 18) .. "\2"
end
local function restore(t)
  for _ = 1, 4 do  -- spans can hold placeholders of earlier escapes
    local changed
    t, changed = t:gsub("\1([\14-\31])([\14-\31])\2", function(a, b)
      return store[(a:byte() - 14) * 18 + (b:byte() - 14) + 1] or ""
    end)
    if changed == 0 then break end
  end
  return t
end
local function protect(t)
  t = t:gsub("||", hold)                               -- escaped pipe
  t = t:gsub("|c%x%x%x%x%x%x%x%x.-|r", hold)           -- closed colour spans
  t = t:gsub("|c%x%x%x%x%x%x%x%x.*$", hold)            -- colour left open to the end of the line
  t = t:gsub("|T.-|t", hold)                           -- textures
  t = t:gsub("|A.-|a", hold)                           -- atlas icons
  t = t:gsub("|H.-|h.-|h", hold)                       -- links
  t = t:gsub("|[rn]", hold)                            -- stray reset, line break
  t = t:gsub("|.", hold)                               -- any other escape or stray pipe
  t = t:gsub("|$", hold)
  return t
end

local function sub(text, pattern, hex)
  return (text:gsub(pattern, function(m) return hold(wrap(hex, m)) end))
end

-- Single-word keywords: one pass over every word, looked up in a set.
local keywordHex = {}
local multiWord = {}
local function addWords(list, key)
  for _, w in ipairs(list) do
    if w:find(" ") then multiWord[#multiWord + 1] = { w, key } else keywordHex[w] = key end
  end
end
addWords(controlWords, "control")
addWords(defenseWords, "defense")

local function isHealLine(text)
  return text:find("[Hh]eal") or text:find("[Rr]estores %d[%d,]* health")
end

-- Format one tooltip line. opts: { colors = true, keywords = true }
function SI.FormatLine(text, opts)
  if type(text) ~= "string" or text == "" then return text end
  opts = opts or {}
  if opts.colors == false then return text end
  local C = SI.colors
  store, nstore = {}, 0
  local t = protect(text)
  local hasDigit = t:find("%d") ~= nil

  if hasDigit then
    -- 1. Healing
    if isHealLine(text) then
      t = sub(t, RANGE, C.heal)
      t = sub(t, DASH, C.heal)
      t = sub(t, "another " .. NUM, C.heal)
      t = sub(t, NUM .. " damage", C.heal)
      t = sub(t, NUM .. " health", C.heal)
    end
    -- 1b. Absorbs read as defence
    if t:find("bsorb", 1, true) then
      t = sub(t, "[Aa]bsorb%a* " .. RANGE .. " damage", C.defense)
      t = sub(t, "[Aa]bsorb%a* " .. NUM .. " damage", C.defense)
    end
    -- 2. Damage by school, ranges before single numbers
    if t:find("damage", 1, true) then
      for _, school in ipairs(schools) do
        if t:find(school, 1, true) then
          local hex = C[school:lower()]
          t = sub(t, RANGE .. " " .. school .. " damage", hex)
          t = sub(t, DASH .. " " .. school .. " damage", hex)
          t = sub(t, NUM .. " additional " .. school .. " damage", hex)
          t = sub(t, NUM .. " " .. school .. " damage", hex)
        end
      end
      -- 3. Plain damage
      t = sub(t, RANGE .. " damage", C.physical)
      t = sub(t, DASH .. " damage", C.physical)
      t = sub(t, NUM .. " damage", C.physical)
    end
    -- 4. Resources
    for _, r in ipairs(resources) do
      if t:find(r[1], 1, true) then
        t = sub(t, RANGE .. " " .. r[1], C[r[2]])
        t = sub(t, NUM .. " " .. r[1], C[r[2]])
      end
    end
  end
  if t:find("ombo", 1, true) then t = sub(t, "%f[%a][Cc]ombo points?%f[%A]", C.combo) end

  if hasDigit then
    -- 5. Times
    t = sub(t, "%d+%.?%d* seconds?", C.time)
    t = sub(t, "%d+%.?%d* minutes?", C.time)
    t = sub(t, "%d+%.?%d* hours?", C.time)
    t = sub(t, "%d+%.?%d* sec", C.time)
    t = sub(t, "%d+%.?%d* min", C.time)
  end
  if t:find("Instant", 1, true) then t = sub(t, "%f[%a]Instant%f[%A]", C.time) end
  if hasDigit then
    if isHealLine(text) then t = sub(t, "for " .. NUM, C.heal) end
    -- 6. Range
    t = sub(t, "%d+%.?%d* yd", C.range)
    t = sub(t, "%d+%.?%d* yards?", C.range)
    -- 7. Percentages and stat bonuses
    t = sub(t, "%d+%.?%d*%%", C.percent)
    t = sub(t, NUM .. " additional armor", C.percent)
    t = sub(t, NUM .. " [Aa]rmor", C.percent)
    t = sub(t, "by up to " .. NUM, C.percent)
    t = sub(t, "by " .. NUM, C.percent)
  end

  -- 8. Control and defence keywords ("will not be interrupted" is a benefit: leave it plain)
  if opts.keywords ~= false then
    t = t:gsub("[Nn]ot be %a+", hold)
    for _, mw in ipairs(multiWord) do
      local p = mw[1]:gsub(" ", "%%s+")
      t = sub(t, "%f[%a][" .. p:sub(1, 1):upper() .. p:sub(1, 1) .. "]" .. p:sub(2) .. "%f[%A]", C[mw[2]])
    end
    t = t:gsub("%f[%a](%a+)%f[%A]", function(w)
      local key = keywordHex[w:lower()]
      if key then return hold(wrap(C[key], w)) end
    end)
  end

  return restore(t)
end

-- Work out the summary numbers from the raw (uncoloured) description lines.
-- info: { lines = {...}, cost = number|nil, costName = "MANA"|nil, castMs = number|nil }
-- Returns { avg, perSec, perCost, costName, perCastSec } (any may be nil), or nil when there's nothing.
function SI.ExtraData(info)
  local text = table.concat(info.lines or {}, " ")
  local function n(s) return tonumber((s:gsub(",", ""))) end
  local d = {}

  -- Direct hit: first "X to Y" range
  local lo, hi = text:match("(" .. NUM .. ") to (" .. NUM .. ")")
  if lo and hi then d.avg = (n(lo) + n(hi)) / 2 end

  -- Over time: the first "<amount> ... over <N> sec" where only words sit between them:
  -- "76 Fire damage over 8 sec", "152 damage over 15 sec", "for 888 over 12 sec", "another 1064 over 21 sec"
  local amount, secs = text:match("(" .. NUM .. ")[%a%s]-over (%d+%.?%d*) sec")
  if amount and tonumber(secs) and tonumber(secs) > 0 then
    d.total = n(amount)
    d.perSec = d.total / tonumber(secs)
  end

  -- Efficiency: average (or total over time) per point of cost
  local value = d.avg or d.total
  if value and info.cost and info.cost > 0 then
    d.perCost = value / info.cost
    d.costName = (info.costName or "cost"):lower()
  end

  -- Per second of cast time (instant spells count as a 1.5 sec global cooldown)
  if d.avg and info.castMs then
    d.perCastSec = d.avg / (info.castMs > 0 and info.castMs / 1000 or 1.5)
  end

  if not (d.avg or d.perSec) then return nil end
  return d
end

-- The summary as one line of text, or nil.
function SI.ExtraLine(info)
  local d = SI.ExtraData(info)
  if not d then return nil end
  local parts = {}
  if d.avg then parts[#parts + 1] = "Avg " .. math.floor(d.avg + 0.5) end
  if d.perSec then parts[#parts + 1] = string.format("%.1f per sec over time", d.perSec) end
  if d.perCost then parts[#parts + 1] = string.format("%.2f per %s", d.perCost, d.costName) end
  if d.perCastSec then parts[#parts + 1] = string.format("%.0f per cast sec", d.perCastSec) end
  return table.concat(parts, "  \194\183  ")  -- middle dot
end

return SI
