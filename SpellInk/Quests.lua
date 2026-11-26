-- SpellInk: Quests.lua
-- Quest ink. For any quest you have, a short card that says, objective by objective, WHAT to do (enemies in red,
-- items in amber, things to click in violet, people in green) and WHERE (zone, how far, which way, how many camps),
-- plus who takes it back. Shown when you hover a quest in the quest log, and the quest's own text is inked the same
-- way when you open it. Read-only: names and places come from QuestieDB (it ships with Questie), progress from the
-- game. It never clicks, moves or automates anything.

local SI = SpellInk
local Q = {}
SI.Quest = Q

-- ------------------------------------------------------------------ colours
-- dark: tooltips and the dark quest list.  paper: text printed dark on parchment (the quest details page).
Q.colors = {
  dark  = { enemy = "ff5a4a", item = "ff7ad0", object = "c79cff", npc = "5cf08a", place = "86c8ff",
            count = "ffffff", done = "8c8c8c", dim = "b4bfcc", head = "aac4dc" },
  -- v14: where-words (west of, below...) in the place colour.
  -- v13: items pink on both (the orange was still hard to read on his parchment; he picked pink from three).
  -- v12: brighter again, at the player's request (v11's 4.5:1 inks read as too dark on his screen). On his screen
  -- (shown = 24 + 2 x set, measured) each ink keeps at least 3:1 on the parchment, against 2.1 for v10's gold item.
  paper = { enemy = "c00a00", item = "6e0050", object = "4a14a8", npc = "0c4700", place = "003e94",
            count = "1a1208", done = "6e6457", dim = "352a20", head = "2c3846" },
}
local KIND_COLOR = { kill = "enemy", item = "item", object = "object", event = "place", talk = "npc" }
Q.ICON = {
  kill   = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull",
  item   = "Interface\\GossipFrame\\VendorGossipIcon",
  object = "Interface\\Cursor\\Interact",
  event  = "Interface\\Icons\\INV_Misc_Map_01",
  talk   = "Interface\\GossipFrame\\ActiveQuestIcon",
  done   = "Interface\\RaidFrame\\ReadyCheck-Ready",
}

local function c(hex, s) return "|cff" .. hex .. s .. "|r" end
local function icon(path, size) return "|T" .. path .. ":" .. (size or 14) .. ":" .. (size or 14) .. "|t" end

local function usable(v)
  if v == nil then return false end
  if issecretvalue and issecretvalue(v) then return false end
  if canaccessvalue and not canaccessvalue(v) then return false end
  return true
end

-- ------------------------------------------------------------------ QuestieDB access (read-only)
local function DB()
  local L = _G.LibQuestieDB
  if type(L) == "table" and L.Quest and L.Npc then return L end
end
Q.DB = DB

local function call(entity, field, id)
  if not entity or not entity[field] or not id then return nil end
  local ok, v = pcall(entity[field], id)
  if ok then return v end
end

local areaToMap
local function areaMap(L)
  if areaToMap then return areaToMap end
  areaToMap = {}
  local zone = L.Support and L.Support.Get and L.Support.Get("ZoneDB")
  local priv = zone and zone.private
  for _, key in ipairs({ "areaIdToUiMapId", "areaIdToUiMapIdOverride" }) do
    local t = priv and priv[key]
    if type(t) == "string" then
      local fn = loadstring(t)
      local ok, res = pcall(fn or function() end)
      t = ok and res or nil
    end
    if type(t) == "table" then for a, m in pairs(t) do if m and m > 0 then areaToMap[a] = m end end end
  end
  return areaToMap
end
function Q.ResetCaches() areaToMap = nil; Q.places = nil end

-- spawns {[areaId] = {{x%, y%}, ...}} -> list of { map, x, y } (0..1), capped
local MAX_POINTS = 600
local function addSpawns(L, spawns, into)
  if type(spawns) ~= "table" then return end
  local amap = areaMap(L)
  for area, list in pairs(spawns) do
    local map = amap[area]
    if map and type(list) == "table" then
      for _, p in ipairs(list) do
        if #into >= MAX_POINTS then return end
        local x, y = p[1], p[2]
        if type(x) == "number" and type(y) == "number" and x >= 0 and y >= 0 then
          into[#into + 1] = { map = map, x = x / 100, y = y / 100 }
        end
      end
    end
  end
end

-- ------------------------------------------------------------------ where: zone, distance, direction, camps
-- World coordinates (C_Map.GetWorldPosFromMapPos): vector x grows north, y grows west, in yards.
local function world(map, x, y)
  if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return nil end
  local ok, cont, v = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x, y))
  if not ok or not v then return nil end
  local wx, wy = v:GetXY()
  if not usable(wx) or not usable(wy) then return nil end
  return cont, wx, wy
end

function Q.PlayerWorld()
  if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return nil end
  local okM, map = pcall(C_Map.GetBestMapForUnit, "player")
  if not okM or not usable(map) or not map then return nil end
  local okP, pos = pcall(C_Map.GetPlayerMapPosition, map, "player")
  if not okP or not pos then return nil end
  local x, y = pos:GetXY()
  if not usable(x) or not x or (x == 0 and y == 0) then return { map = map } end
  local cont, wx, wy = world(map, x, y)
  return { map = map, x = x, y = y, cont = cont, wx = wx, wy = wy }
end

local DIRS = { "E", "NE", "N", "NW", "W", "SW", "S", "SE" }
function Q.Compass(east, north)
  if east == 0 and north == 0 then return "" end
  local a = math.atan2(north, east)
  return DIRS[(math.floor(a / (2 * math.pi) * 8 + 0.5) % 8) + 1]
end

function Q.MapName(map)
  local info = map and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
  return info and info.name
end

-- the named place at a map point, e.g. "Razormane Grounds" (the game only names areas you have explored)
function Q.AreaName(map, x, y)
  if not (C_MapExplorationInfo and C_MapExplorationInfo.GetExploredAreaIDsAtPosition and C_Map.GetAreaInfo and CreateVector2D) then return nil end
  local ok, ids = pcall(C_MapExplorationInfo.GetExploredAreaIDsAtPosition, map, CreateVector2D(x, y))
  if not ok or type(ids) ~= "table" then return nil end
  for _, id in ipairs(ids) do
    local okN, name = pcall(C_Map.GetAreaInfo, id)
    if okN and type(name) == "string" and name ~= "" and name ~= Q.MapName(map) then return name end
  end
end

local CAMP_YD = 140   -- spawns closer than this are one camp
-- points -> { zone, map, x, y, yards, dir, camps, here }
function Q.Where(points, me)
  if not points or #points == 0 then return nil end
  -- group by zone; in each zone, greedy camps in world yards
  local zones = {}
  for _, p in ipairs(points) do
    local z = zones[p.map]
    if not z then z = { map = p.map, camps = {} }; zones[p.map] = z end
    local cont, wx, wy = world(p.map, p.x, p.y)
    p.cont, p.wx, p.wy = cont, wx, wy
    local joined
    if wx then
      for _, camp in ipairs(z.camps) do
        if camp.wx and math.sqrt((camp.wx - wx) ^ 2 + (camp.wy - wy) ^ 2) < CAMP_YD then
          camp.n = camp.n + 1
          camp.sx, camp.sy, camp.swx, camp.swy = camp.sx + p.x, camp.sy + p.y, camp.swx + wx, camp.swy + wy
          camp.wx, camp.wy = camp.swx / camp.n, camp.swy / camp.n
          joined = true; break
        end
      end
    end
    if not joined then
      z.camps[#z.camps + 1] = { n = 1, sx = p.x, sy = p.y, swx = wx or 0, swy = wy or 0, wx = wx, wy = wy, cont = cont }
    end
  end
  -- the camp to name: the nearest one you can walk to, else the biggest camp of the biggest zone
  local best, bestD, bestZone
  for _, z in pairs(zones) do
    for _, camp in ipairs(z.camps) do
      local d
      if me and me.wx and camp.wx and camp.cont == me.cont then d = math.sqrt((camp.wx - me.wx) ^ 2 + (camp.wy - me.wy) ^ 2) end
      local score = d or (1e9 - camp.n)
      if not best or score < bestD then best, bestD, bestZone = camp, score, z end
    end
  end
  local w = { map = bestZone.map, zone = Q.MapName(bestZone.map), camps = #bestZone.camps,
              x = best.sx / best.n, y = best.sy / best.n, here = me and me.map == bestZone.map }
  if me and me.wx and best.wx and best.cont == me.cont then
    w.yards = math.floor(math.sqrt((best.wx - me.wx) ^ 2 + (best.wy - me.wy) ^ 2) + 0.5)
    w.dir = Q.Compass(me.wy - best.wy, best.wx - me.wx)   -- east = less west; north = more x
  end
  w.area = Q.AreaName(w.map, w.x, w.y)
  local others = {}
  for m in pairs(zones) do if m ~= bestZone.map then others[#others + 1] = Q.MapName(m) or "?" end end
  table.sort(others)
  w.otherZones, w.otherNames = #others, others
  return w
end

-- ------------------------------------------------------------------ one quest -> rows
local function nameOf(L, kind, id)
  if kind == "item" then return call(L.Item, "name", id) end
  if kind == "object" then return call(L.Object, "name", id) end
  return call(L.Npc, "name", id)
end

local function liveObjectives(questID)
  if not (C_QuestLog and C_QuestLog.GetQuestObjectives) then return {} end
  local ok, list = pcall(C_QuestLog.GetQuestObjectives, questID)
  if not ok or type(list) ~= "table" then return {} end
  return list
end

local LIVE_KIND = { monster = "kill", item = "item", object = "object", event = "event", log = "event", reputation = "event" }

function Q.Build(questID)
  if not questID then return nil end
  local L = DB()
  local me = Q.PlayerWorld()
  local q = { id = questID, rows = {}, names = { enemy = {}, item = {}, object = {}, npc = {} } }
  local okC, complete = pcall(function() return C_QuestLog and C_QuestLog.IsComplete and C_QuestLog.IsComplete(questID) end)
  q.complete = okC and complete or false
  local function addName(group, n) if type(n) == "string" and n ~= "" then q.names[group][n] = true end end

  if L then
    local obj = call(L.Quest, "objectives", questID) or {}
    for _, o in ipairs(obj[1] or {}) do
      local name = nameOf(L, "kill", o[1]) or o[2]
      local pts = {}; addSpawns(L, call(L.Npc, "spawns", o[1]), pts)
      q.rows[#q.rows + 1] = { kind = "kill", name = name, points = pts }
      addName("enemy", name)
    end
    for _, o in ipairs(obj[5] or {}) do   -- kill credit: several creatures count for one
      local name = o[3] or nameOf(L, "kill", o[2])
      local pts = {}
      for _, id in ipairs(o[1] or {}) do addSpawns(L, call(L.Npc, "spawns", id), pts); addName("enemy", nameOf(L, "kill", id)) end
      q.rows[#q.rows + 1] = { kind = "kill", name = name, points = pts }
      addName("enemy", name)
    end
    for _, o in ipairs(obj[2] or {}) do
      local name = nameOf(L, "object", o[1]) or o[2]
      local pts = {}; addSpawns(L, call(L.Object, "spawns", o[1]), pts)
      q.rows[#q.rows + 1] = { kind = "object", name = name, points = pts }
      addName("object", name)
    end
    for _, o in ipairs(obj[3] or {}) do
      local name = nameOf(L, "item", o[1]) or o[2]
      local pts, from = {}, {}
      for _, id in ipairs(call(L.Item, "npcDrops", o[1]) or {}) do
        addSpawns(L, call(L.Npc, "spawns", id), pts)
        local n = nameOf(L, "kill", id); if n and not from[n] then from[n] = true; from[#from + 1] = n; addName("enemy", n) end
      end
      for _, id in ipairs(call(L.Item, "objectDrops", o[1]) or {}) do
        addSpawns(L, call(L.Object, "spawns", id), pts)
        local n = nameOf(L, "object", id); if n and not from[n] then from[n] = true; from[#from + 1] = n; addName("object", n) end
      end
      local vendor
      if #pts == 0 then
        for _, id in ipairs(call(L.Item, "vendors", o[1]) or {}) do
          addSpawns(L, call(L.Npc, "spawns", id), pts)
          local n = nameOf(L, "talk", id); if n then from[#from + 1] = n; addName("npc", n); vendor = true end
        end
      end
      q.rows[#q.rows + 1] = { kind = "item", name = name, points = pts, from = from, vendor = vendor }
      addName("item", name)
    end
    local trig = call(L.Quest, "triggerEnd", questID)
    if type(trig) == "table" and trig[1] then
      local pts = {}; addSpawns(L, trig[2], pts)
      q.rows[#q.rows + 1] = { kind = "event", name = trig[1], points = pts }
    end
    local fin = call(L.Quest, "finishedBy", questID)
    if type(fin) == "table" then
      local who = (fin[1] or {})[1]
      local kind = "talk"
      if not who and fin[2] and fin[2][1] then who, kind = fin[2][1], "object" end
      if who then
        local name = nameOf(L, kind, who)
        local pts = {}; addSpawns(L, call(kind == "object" and L.Object or L.Npc, "spawns", who), pts)
        q.turnin = { kind = kind, name = name, points = pts }
        addName(kind == "object" and "object" or "npc", name)
      end
    end
    local st = call(L.Quest, "startedBy", questID)
    for _, id in ipairs(type(st) == "table" and st[1] or {}) do addName("npc", nameOf(L, "talk", id)) end
  end

  -- live progress from the game, matched to rows by name (the game's text names the target)
  local used = {}
  for _, lo in ipairs(liveObjectives(questID)) do
    local text = usable(lo.text) and lo.text or ""
    local low = text:lower()
    local row
    for i, r in ipairs(q.rows) do
      if not used[i] and r.kind ~= "event" and r.name and low:find(r.name:lower(), 1, true) then row = r; used[i] = true; break end
    end
    if not row then
      for i, r in ipairs(q.rows) do
        if not used[i] and r.kind == (LIVE_KIND[lo.type] or "event") then row = r; used[i] = true; break end
      end
    end
    if not row then   -- the database doesn't know it: show the game's own words
      row = { kind = LIVE_KIND[lo.type] or "event", name = text:gsub(":%s*%d+%s*/%s*%d+%s*$", ""), points = {} }
      q.rows[#q.rows + 1] = row; used[#q.rows] = true
    end
    row.have, row.need = lo.numFulfilled, lo.numRequired
    row.finished = lo.finished and true or false
  end
  for _, r in ipairs(q.rows) do r.where = Q.Where(r.points, me) end
  if q.turnin then q.turnin.where = Q.Where(q.turnin.points, me) end
  q.me = me
  return q
end

-- ------------------------------------------------------------------ the card (lines for a tooltip)
local function yards(n)
  if n >= 1000 then return string.format("%.1fk yd", n / 1000) end
  return (math.floor(n / 10 + 0.5) * 10) .. " yd"   -- to the nearest 10: 498 -> 500
end

-- every piece carries its own colour: WoW colour codes don't nest (a |r inside ends the outer colour too)
function Q.WhereText(w, P)
  if not w then return nil end
  local parts = {}
  -- the named spot, then the zone when it isn't the one you're in ("this zone" when there's nothing else to say)
  if w.area and not w.here and w.zone then parts[#parts + 1] = c(P.place, w.area) .. c(P.dim, ", ") .. c(P.place, w.zone)
  elseif w.area then parts[#parts + 1] = c(P.place, w.area)
  elseif not w.here and w.zone then parts[#parts + 1] = c(P.place, w.zone) end
  if w.yards then parts[#parts + 1] = c(P.dim, (w.dir and w.dir ~= "" and (w.dir .. " ") or "") .. yards(w.yards)) end
  if w.camps and w.camps > 1 then parts[#parts + 1] = c(P.dim, w.camps .. " spots") end
  if w.otherZones and w.otherZones > 0 then
    parts[#parts + 1] = c(P.dim, "also ") .. c(P.place, w.otherNames[1]) .. (w.otherZones > 1 and c(P.dim, " +" .. (w.otherZones - 1)) or "")
  end
  if #parts == 0 and w.here then parts[1] = c(P.dim, "this zone") end
  return table.concat(parts, c(P.dim, "  ·  "))
end

local function listNames(list, color, max, P)
  local out = {}
  for i = 1, math.min(#list, max) do out[i] = c(color, list[i]) end
  local s = table.concat(out, c(P.dim, ", "))
  if #list > max then s = s .. c(P.dim, " +" .. (#list - max)) end
  return s
end

-- returns a list of { left, right?, indent? } lines
function Q.Card(q, palette)
  local P = Q.colors[palette or "dark"]
  local lines = {}
  for _, r in ipairs(q.rows) do
    local done = r.finished or q.complete
    local col = done and P.done or P[KIND_COLOR[r.kind] or "enemy"]
    local head = icon(done and Q.ICON.done or Q.ICON[r.kind] or Q.ICON.kill) .. " " .. c(col, r.name or "?")
    local right
    if r.need and r.need >= 1 then right = c(done and P.done or P.count, (r.have or 0) .. "/" .. r.need) end
    lines[#lines + 1] = { head, right }
    if not done then
      if r.kind == "item" and r.from and #r.from > 0 then
        lines[#lines + 1] = { "      " .. c(P.dim, r.vendor and "sold by " or "from ") .. listNames(r.from, r.vendor and P.npc or P.enemy, 2, P) }
      end
      local wt = Q.WhereText(r.where, P)
      if wt and wt ~= "" then lines[#lines + 1] = { "      " .. wt } end
    end
  end
  if q.turnin then
    local col = q.turnin.kind == "object" and P.object or P.npc
    local lead = q.complete and c(P.count, "Turn in: ") or c(P.dim, "Turn in: ")
    lines[#lines + 1] = { icon(Q.ICON.talk) .. " " .. lead .. c(col, q.turnin.name or "?") }
    local wt = Q.WhereText(q.turnin.where, P)
    if wt and wt ~= "" then lines[#lines + 1] = { "      " .. wt } end
  end
  return lines
end

function Q.AddToTooltip(tip, questID)
  local q = Q.Build(questID)
  if not q or (#q.rows == 0 and not q.turnin) then return false end
  tip:AddLine(" ")
  tip:AddLine(c(Q.colors.dark.head, "Where to go"))
  for _, l in ipairs(Q.Card(q, "dark")) do
    if l[2] then tip:AddDoubleLine(l[1], l[2], 1, 1, 1, 1, 1, 1) else tip:AddLine(l[1], 1, 1, 1, false) end
  end
  tip:Show()
  return true
end

-- ------------------------------------------------------------------ ink the quest's own text
-- Known places: every map name the game knows (zones, cities), longest first.
local function placeNames()
  if Q.places then return Q.places end
  local set = {}
  local function walk(id, depth)
    if depth > 5 or set[id] then return end
    local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(id)
    if not info then return end
    if info.name and #info.name > 3 and (info.mapType or 0) >= 2 then set[info.name] = true end
    set[id] = true
    local ok, kids = pcall(C_Map.GetMapChildrenInfo, id)
    for _, k in ipairs(ok and kids or {}) do walk(k.mapID, depth + 1) end
  end
  walk(947, 0)
  for name in pairs(Q.areaNames or {}) do set[name] = true end
  local list = {}
  for k in pairs(set) do if type(k) == "string" then list[#list + 1] = k end end
  if Q.areaScanDone or not C_Map or not C_Map.GetAreaInfo then Q.places = list end   -- cache once the scan is complete
  return list
end

-- Smaller places (The Crossroads, Razor Hill...) aren't maps; the game names them by area ID. Read them a slice
-- per frame after login so there's no hitch. "The Crossroads" is also matched as "Crossroads" ("the Crossroads").
local AREA_MAX, AREA_SLICE = 20000, 1500
function Q.StartAreaScan()
  if Q.areaScanStarted or not (C_Map and C_Map.GetAreaInfo and C_Timer and C_Timer.After) then return end
  Q.areaScanStarted = true
  Q.areaNames = {}
  local id = 1
  local function step()
    local last = math.min(id + AREA_SLICE - 1, AREA_MAX)
    for a = id, last do
      local ok, name = pcall(C_Map.GetAreaInfo, a)
      if ok and type(name) == "string" and #name >= 5 and name:match("^%u") then
        Q.areaNames[name] = true
        local short = name:match("^The (%u.+)$")
        if short and #short >= 5 then Q.areaNames[short] = true end
      end
    end
    id = last + 1
    if id <= AREA_MAX then C_Timer.After(0, step) else Q.areaScanDone = true; Q.places = nil end
  end
  C_Timer.After(0, step)
end

local function escape(s) return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")) end

-- split into plain runs and protected runs (colour codes, links, textures already in the text)
local function segments(text)
  local out, i, n = {}, 1, #text
  while i <= n do
    local s, e = text:find("|c%x%x%x%x%x%x%x%x.-|r", i)
    local s2, e2 = text:find("|T.-|t", i)
    local s3, e3 = text:find("|H.-|h.-|h", i)
    local bs, be = s, e
    if s2 and (not bs or s2 < bs) then bs, be = s2, e2 end
    if s3 and (not bs or s3 < bs) then bs, be = s3, e3 end
    if not bs then out[#out + 1] = { true, text:sub(i) }; break end
    if bs > i then out[#out + 1] = { true, text:sub(i, bs - 1) } end
    out[#out + 1] = { false, text:sub(bs, be) }
    i = be + 1
  end
  return out
end

local indexCache = setmetatable({}, { __mode = "k" })
-- ctx: { enemy = {names}, item = {...}, object = {...}, npc = {...}, place = {...} } (sets or lists)
function Q.InkText(text, ctx, palette)
  if not usable(text) or type(text) ~= "string" or text == "" then return text end
  local P = Q.colors[palette or "dark"]
  -- names indexed by their first word (built once per context): only names whose first word is in the text are tried
  local index = indexCache[ctx]
  if not index then
    index = {}
    for group, set in pairs(ctx) do
      for k, v in pairs(set) do
        local name = type(k) == "string" and k or v
        if type(name) == "string" and #name >= 3 then
          local first = name:match("^[%a']+") or ""
          index[first] = index[first] or {}
          table.insert(index[first], { name, group })
        end
      end
    end
    indexCache[ctx] = index
  end
  -- one list of (name, colour), longest names first so "Razormane Geomancer" wins over "Razormane"
  local list, seen = {}, {}
  for w in text:gmatch("[%a']+") do
    if not seen[w] then
      seen[w] = true
      for _, e in ipairs(index[w] or {}) do if P[e[2]] then list[#list + 1] = { e[1], P[e[2]] } end end
    end
  end
  table.sort(list, function(a, b) return #a[1] > #b[1] end)
  local segs = segments(text)
  for _, entry in ipairs(list) do
    local pat = escape(entry[1])
    local nextSegs = {}
    for _, sg in ipairs(segs) do
      if not sg[1] then nextSegs[#nextSegs + 1] = sg
      else
        local s, pos = sg[2], 1
        while true do
          local a, b = s:find(pat, pos)
          if not a then break end
          -- whole words only; allow a plural s/es after the name
          local before = a > 1 and s:sub(a - 1, a - 1) or " "
          local tail = s:sub(b + 1):match("^e?s") or ""
          local after = s:sub(b + 1 + #tail, b + 1 + #tail)
          if before:match("[%w']") or (after ~= "" and after:match("[%w]")) then
            pos = b + 1
          else
            if a > 1 then nextSegs[#nextSegs + 1] = { true, s:sub(1, a - 1) } end
            nextSegs[#nextSegs + 1] = { false, "|cff" .. entry[2] .. s:sub(a, b + #tail) .. "|r" }
            s = s:sub(b + 1 + #tail); pos = 1
          end
        end
        if s ~= "" then nextSegs[#nextSegs + 1] = { true, s } end
      end
    end
    segs = nextSegs
  end
  -- progress counts like 3/8, and where-words ("west of", "below", "to the southeast") in the place colour:
  -- blue means "where" on the whole page
  local out = {}
  for _, sg in ipairs(segs) do
    if sg[1] then
      local t = sg[2]:gsub("(%d+)%s*/%s*(%d+)", "\1\4" .. "%1/%2" .. "\2")
      t = Q.MarkDirections(t)
      t = t:gsub("\1\4", "|cff" .. P.count):gsub("\1\3", "|cff" .. P.place):gsub("\2", "|r")
      out[#out + 1] = t
    else out[#out + 1] = sg[2] end
  end
  return table.concat(out)
end

-- direction words, matched as whole words in any case; "of" rides along ("west of", "north of")
local DIR_WORDS = {
  "northeast", "northwest", "southeast", "southwest", "north%-east", "north%-west", "south%-east", "south%-west",
  "north", "south", "east", "west", "northern", "southern", "eastern", "western",
  "northeastern", "northwestern", "southeastern", "southwestern",
  "above", "below", "beneath", "underneath", "under", "behind", "beyond", "across", "atop", "inside", "outside",
  "nearby", "near", "upstream", "downstream", "uphill", "downhill", "upstairs", "downstairs",
}
local function anyCase(w) return (w:gsub("%a", function(ch) return "[" .. ch:upper() .. ch:lower() .. "]" end)) end
local DIR_PATTERNS = {}
for _, w in ipairs(DIR_WORDS) do DIR_PATTERNS[#DIR_PATTERNS + 1] = "%f[%w]" .. anyCase(w) .. "%f[%W]" end
-- marks spans with \1\3 ... \2 (turned into colour codes by the caller); text already marked is skipped
function Q.MarkDirections(t)
  for _, pat in ipairs(DIR_PATTERNS) do
    t = t:gsub("()(" .. pat .. ")", function(pos, word)
      if t:sub(pos - 2, pos - 1) == "\1\3" then return nil end   -- already marked (e.g. "southeast" before "east")
      return "\1\3" .. word .. "\2"
    end)
  end
  -- "west of" / "north of the": take the "of" into the mark
  t = t:gsub("\2(%s+[Oo][Ff])%f[%W]", "%1\2")
  -- a word inside an earlier mark ("east" inside "southeast") must not be marked twice
  t = t:gsub("\1\3(%a*)\1\3(%a+)\2(%a*)\2", "\1\3%1%2%3\2")
  return t
end

function Q.Context(q)
  local ctx = { enemy = q.names.enemy, item = q.names.item, object = q.names.object, npc = q.names.npc, place = {} }
  for _, n in ipairs(placeNames()) do ctx.place[n] = true end
  return ctx
end

-- dark text on parchment -> paper inks; light text -> dark-background inks
function Q.PaletteFor(fs)
  local r, g, b = 1, 1, 1
  if fs.GetTextColor then r, g, b = fs:GetTextColor() end
  local lum = 0.2126 * (r or 1) + 0.7152 * (g or 1) + 0.0722 * (b or 1)
  return lum < 0.45 and "paper" or "dark"
end

local function eachFontString(frame, fn, depth)
  if not frame or depth > 7 then return end
  if frame.GetRegions then
    for _, r in ipairs({ frame:GetRegions() }) do
      if r.GetObjectType and r:GetObjectType() == "FontString" then fn(r) end
    end
  end
  if frame.GetChildren then
    for _, ch in ipairs({ frame:GetChildren() }) do eachFontString(ch, fn, depth + 1) end
  end
end

function Q.InkFrame(frame, questID)
  local q = Q.Build(questID)
  if not q then return 0 end
  local ctx = Q.Context(q)
  local n = 0
  eachFontString(frame, function(fs)
    local t = fs:GetText()
    if usable(t) and type(t) == "string" and t ~= "" then
      local new = Q.InkText(t, ctx, Q.PaletteFor(fs))
      if new ~= t then fs:SetText(new); n = n + 1 end
    end
  end, 0)
  return n
end

-- ------------------------------------------------------------------ hooks
-- each hook goes in as soon as its function exists (the quest log can load after SpellInk); safe to call again
Q.hooks = {}
function Q.Hook(opt)
  if not hooksecurefunc then return end
  local function safe(fn) return function(...) local ok, err = pcall(fn, ...); if not ok and SpellInkDB and SpellInkDB.debug then print("|cffff5a3cSpellInk quest error:|r", err) end end end
  if not Q.hooks.enter and QuestMapLogTitleButton_OnEnter then
    Q.hooks.enter = true
    hooksecurefunc("QuestMapLogTitleButton_OnEnter", safe(function(btn)
      if not opt("questcard") then return end
      local id = btn and (btn.questID or (btn.GetQuestID and btn:GetQuestID()))
      if id and GameTooltip:IsShown() and GameTooltip:GetOwner() == btn then Q.AddToTooltip(GameTooltip, id) end
    end))
  end
  if not Q.hooks.details and QuestMapFrame_ShowQuestDetails then
    Q.hooks.details = true
    hooksecurefunc("QuestMapFrame_ShowQuestDetails", safe(function(questID)
      if not opt("questtext") then return end
      -- after Blizzard has laid the page out (next frame), never inside its own call
      C_Timer.After(0, safe(function()
        local f = QuestMapFrame and QuestMapFrame.DetailsFrame
        if f and f:IsShown() then Q.InkFrame(f, questID) end
      end))
    end))
  end
end
