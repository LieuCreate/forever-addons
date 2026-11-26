-- Wayfinder: Art.lua
-- Writes down which picture files each map is drawn from (the game tells addons this), so the pictures can be read
-- from your own game files, sharpened on your PC, and shipped back as Wayfinder's map art. Read-only; runs at login.
local WF = Wayfinder

function WF.DumpArt()
  if not C_Map or not C_Map.GetMapArtLayers or not C_Map.GetMapArtLayerTextures then return 0 end
  local out = { build = GetBuildInfo and select(2, GetBuildInfo()) or "?", version = select(1, GetBuildInfo and GetBuildInfo() or "?"), maps = {} }
  local seen, n = {}, 0
  local function walk(id, depth)
    if seen[id] or depth > 6 then return end
    seen[id] = true
    local info = C_Map.GetMapInfo(id)
    if not info then return end
    local ok, layers = pcall(C_Map.GetMapArtLayers, id)
    if ok and type(layers) == "table" and #layers > 0 then
      local m = { name = info.name, type = info.mapType, parent = info.parentMapID, layers = {} }
      for li, L in ipairs(layers) do
        local okT, tex = pcall(C_Map.GetMapArtLayerTextures, id, li)
        m.layers[li] = { w = L.layerWidth, h = L.layerHeight, tw = L.tileWidth, th = L.tileHeight, tex = okT and tex or nil }
      end
      out.maps[id] = m
      n = n + 1
    end
    local okC, kids = pcall(C_Map.GetMapChildrenInfo, id)
    for _, c in ipairs(okC and kids or {}) do walk(c.mapID, depth + 1) end
  end
  walk(947, 0)
  WayfinderDB.art = out
  return n
end

-- ---------------------------------------------------------------- the sharper map art
-- WF.ART[mapID] = { w, h, tile, cols, rows } from ArtData.lua: the map's own picture, sharpened 4x on your PC and
-- shrunk to w x h, cut into tile x tile pieces at Interface\AddOns\Wayfinder\Art\<mapID>_<row>_<col>.tga.
-- One pin the size of the canvas, laid just above Blizzard's picture and under every icon.
local ART_DIR = "Interface\\AddOns\\Wayfinder\\Art\\"

WayfinderArtPinMixin = CreateFromMixins(MapCanvasPinMixin)
WayfinderArtPinMixin.SetPassThroughButtons = function() end   -- see Map.lua: blocked in combat, nothing to pass
function WayfinderArtPinMixin:OnLoad()
  self:UseFrameLevelType(WF.artLevelAdded and WF.ART_LEVEL or "PIN_FRAME_LEVEL_MAP_EXPLORATION")
  self:EnableMouse(false)
  self.tiles = {}
end
function WayfinderArtPinMixin:OnAcquired(mapID, e)
  if self.SetIgnoreGlobalPinScale then self:SetIgnoreGlobalPinScale(true) end
  local cw, ch = self:GetMap():GetCanvas():GetSize()
  self:SetSize(cw, ch)
  self:SetPosition(0.5, 0.5)
  local kx, ky = cw / e.w, ch / e.h
  local n = 0
  for r = 0, e.rows - 1 do
    for c = 0, e.cols - 1 do
      n = n + 1
      local t = self.tiles[n] or self:CreateTexture(nil, "BACKGROUND")
      self.tiles[n] = t
      local pw = math.min(e.tile, e.w - c * e.tile)   -- edge pieces are only partly used
      local ph = math.min(e.tile, e.h - r * e.tile)
      t:SetTexture(ART_DIR .. mapID .. "_" .. r .. "_" .. c .. ".tga")
      t:SetTexCoord(0, pw / e.tile, 0, ph / e.tile)
      t:ClearAllPoints()
      t:SetPoint("TOPLEFT", self, "TOPLEFT", c * e.tile * kx, -r * e.tile * ky)
      t:SetSize(pw * kx, ph * ky)
      t:Show()
    end
  end
  for i = n + 1, #self.tiles do self.tiles[i]:Hide() end
  self.mapID = mapID
  self:Show()
end

-- Our own pin level, inserted right above Blizzard's explored-area pieces (the levels manager's own API, read from
-- the client's MapCanvas_PinFrameLevelsManager.lua): above their low-res copies, below the zone highlight you see when
-- hovering a continent, below every icon. If the insert isn't possible, one level above the explored pieces.
WF.ART_LEVEL = "PIN_FRAME_LEVEL_WAYFINDER_ART"
function WF.AddArtLevel(map)
  local mgr = map and map.GetPinFrameLevelsManager and map:GetPinFrameLevelsManager()
  if not mgr or WF.artLevelAdded then return WF.artLevelAdded end
  WF.artLevelAdded = pcall(mgr.InsertFrameLevelAbove, mgr, WF.ART_LEVEL, "PIN_FRAME_LEVEL_MAP_EXPLORATION") and true or false
  return WF.artLevelAdded
end
function WayfinderArtPinMixin:ApplyFrameLevel()
  if WF.artLevelAdded then return MapCanvasPinMixin.ApplyFrameLevel(self) end
  local ok, lvl = pcall(function() return self:GetMap():GetPinFrameLevelsManager():GetValidFrameLevel("PIN_FRAME_LEVEL_MAP_EXPLORATION") end)
  if ok and lvl then self:SetFrameLevel(lvl + 1) else MapCanvasPinMixin.ApplyFrameLevel(self) end
end

-- is there sharper art for this map, and is it switched on?
function WF.ArtFor(mapID)
  local e = mapID and WF.ART and WF.ART[mapID]
  if not e or WF.DB().sharp == false then return nil end
  return e
end
