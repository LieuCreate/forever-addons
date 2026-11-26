-- Wayfinder: Places.lua
-- Builds the list of places per zone map from QuestieDB, a little at a time after login so the game never stutters.
-- WF.places[uiMapID] = { { x, y, kind, name, sub, icon }, ... }   (x, y = 0..1 on that map)

local WF = Wayfinder
WF.places = {}
WF.ready = false

local function say(msg) print("|cff7fd4ffWayfinder|r: " .. msg) end
WF.Say = say

local function faction()
  local f = UnitFactionGroup and UnitFactionGroup("player")
  return f == "Alliance" and "A" or f == "Horde" and "H" or nil
end

-- AreaID (the zone an NPC's coordinates belong to) -> the world map's UiMapID, from QuestieDB's own zone table
local areaToMap
local function loadAreaMap(db)
  if areaToMap then return areaToMap end
  areaToMap = {}
  local zone = db.Support and db.Support.Get and db.Support.Get("ZoneDB")
  local priv = zone and zone.private
  for _, key in ipairs({ "areaIdToUiMapId", "areaIdToUiMapIdOverride" }) do
    local src = priv and priv[key]
    local t = src
    if type(src) == "string" then
      local fn = loadstring(src)
      local ok, res = pcall(fn or function() end)
      t = ok and res or nil
    end
    if type(t) == "table" then for a, m in pairs(t) do if m and m > 0 then areaToMap[a] = m end end end
  end
  return areaToMap
end

local function subFind(sub, list) for _, w in ipairs(list) do if sub:find(w, 1, true) then return w end end end

-- which kind an NPC is (or nil), and its icon
local function classify(flags, sub, classToken, F)
  sub = sub or ""
  for _, k in ipairs(WF.KINDS) do
    if not k.object then
      local hit = false
      if k.classTrainer then
        hit = F.TRAINER and bit.band(flags, F.TRAINER) ~= 0 and sub == (WF.CLASS_NAME[classToken] or "?") .. " Trainer"
      elseif k.profTrainer then
        if F.TRAINER and bit.band(flags, F.TRAINER) ~= 0 and not subFind(sub, WF.NOT_PROF) then
          local isClass = false
          for _, n in pairs(WF.CLASS_NAME) do if sub == n .. " Trainer" then isClass = true end end
          if not isClass then
            for _, p in ipairs(WF.PROF_ICONS) do if sub:find(p[1], 1, true) then return k, "Interface\\Icons\\" .. p[2] end end
          end
        end
      elseif k.flag then
        hit = F[k.flag] and bit.band(flags, F[k.flag]) ~= 0
      elseif k.sub then
        hit = k.sub[sub] == true
      elseif k.subFind then
        hit = sub:find(k.subFind, 1, true) ~= nil
      end
      if hit then
        local icon = k.icon
        if k.classTrainer then icon = "Interface\\Icons\\" .. (WF.CLASS_ICON[classToken] or "INV_Misc_Book_11") end
        return k, icon
      end
    end
  end
end
WF.Classify = classify

local function add(map, x, y, kind, icon, name, sub)
  local list = WF.places[map]
  if not list then list = {}; WF.places[map] = list end
  list[#list + 1] = { x = x / 100, y = y / 100, kind = kind.id, icon = icon, name = name, sub = sub }
end

local function addSpawns(db, spawns, kind, icon, name, sub)
  if type(spawns) ~= "table" then return 0 end
  local amap, n = loadAreaMap(db), 0
  for area, coords in pairs(spawns) do
    local map = amap[area]
    if map and type(coords) == "table" then
      for _, c in ipairs(coords) do
        local x, y = c[1], c[2]
        if type(x) == "number" and type(y) == "number" and x >= 0 and y >= 0 then add(map, x, y, kind, icon, name, sub); n = n + 1 end
      end
    end
  end
  return n
end

-- the scan: one coroutine step per frame, a few hundred NPCs a step
local BATCH = 400
function WF.BuildPlaces(done)
  local db = _G.LibQuestieDB
  if not db or not db.Npc or not db.Npc.GetAllIds then
    WF.noData = true
    if done then done(false) end
    return false
  end
  wipe(WF.places)
  local F = db.Enum and db.Enum.npcFlags or {}
  local fac = faction()
  local _, classToken = UnitClass("player")
  local co = coroutine.create(function()
    local ids = db.Npc.GetAllIds()
    local count = 0
    for i, id in ipairs(ids) do
      local ok = pcall(function()
        local flags = db.Npc.npcFlags(id) or 0
        local sub = db.Npc.subName(id)
        if flags ~= 0 or sub then
          local friendly = db.Npc.friendlyToFaction(id)
          if not friendly or not fac or friendly == "AH" or friendly == fac then
            local kind, icon = classify(flags, sub, classToken, F)
            if kind then count = count + addSpawns(db, db.Npc.spawns(id), kind, icon, db.Npc.name(id), sub) end
          end
        end
      end)
      if i % BATCH == 0 then coroutine.yield() end
    end
    -- objects: mailboxes
    for _, k in ipairs(WF.KINDS) do
      if k.object and db.Object and db.Object.IdsByName then
        for _, oid in ipairs(db.Object.IdsByName(k.object) or {}) do
          pcall(function() count = count + addSpawns(db, db.Object.spawns(oid), k, k.icon, k.object, nil) end)
        end
      end
    end
    return count
  end)
  local runner = CreateFrame("Frame")
  runner:SetScript("OnUpdate", function(self)
    local ok, res = coroutine.resume(co)
    if not ok then self:SetScript("OnUpdate", nil); WF.buildError = res; say("couldn't read the place list (" .. tostring(res) .. ").") ; if done then done(false) end; return end
    if coroutine.status(co) == "dead" then
      self:SetScript("OnUpdate", nil)
      WF.ready = true
      WF.placeCount = res
      if done then done(true, res) end
    end
  end)
  return true
end

-- places on one map, filtered by the kinds you have switched on
function WF.PlacesOn(mapID)
  local out, db = {}, WF.DB()
  for _, p in ipairs(WF.places[mapID] or {}) do
    if db.show[p.kind] then out[#out + 1] = p end
  end
  return out
end
