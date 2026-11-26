-- SpellInk: SpellInk.lua
-- Hooks spell and item tooltips, recolours their text with Format.lua, and adds a summary line.
-- Read-only: it only changes how tooltip text looks. It never casts, clicks or automates anything.

local SI = SpellInk
local ADDON = ...
local VERSION = "1.4.2"   -- SPELLINK v12 (quests, brighter page inks)

local defaults = { colors = true, keywords = true, extras = true, items = true, ids = false, questcard = true, questtext = true }
SpellInkDB = SpellInkDB or {}

local function opt(k)
  local v = SpellInkDB[k]
  if v == nil then return defaults[k] end
  return v
end

-- Forever can hand addons "secret" values (mostly in combat). Never touch those.
local function usable(v)
  if v == nil then return false end
  if issecretvalue and issecretvalue(v) then return false end
  if canaccessvalue and not canaccessvalue(v) then return false end
  return true
end

local function hex(s) return "|cff" .. SI.colors.extra .. s .. "|r" end

local itemPrefixes = { "^Use:", "^Equip:", "^Chance on hit:", "^%(%d+%) Set:", "^Set:" }
local function isEffectLine(text)
  for _, p in ipairs(itemPrefixes) do if text:find(p) then return true end end
  return false
end

local function lineRegions(tooltip, i)
  local name = tooltip.GetName and tooltip:GetName()
  if not name then return nil end
  return _G[name .. "TextLeft" .. i], _G[name .. "TextRight" .. i]
end

local function recolour(region, onlyEffects)
  if not region then return nil end
  local text = region:GetText()
  if not usable(text) or type(text) ~= "string" or text == "" then return nil end
  if onlyEffects and not isEffectLine(text) then return text end
  local new = SI.FormatLine(text, { colors = opt("colors"), keywords = opt("keywords") })
  if new ~= text then region:SetText(new) end
  return text
end

local function powerName(token)
  if type(token) ~= "string" then return nil end
  local names = { MANA = "Mana", RAGE = "Rage", ENERGY = "Energy", FOCUS = "Focus", HEALTH = "Health" }
  return names[token] or token
end

local function spellCost(spellID)
  local get = (C_Spell and C_Spell.GetSpellPowerCost) or GetSpellPowerCost
  if not get then return nil end
  local ok, costs = pcall(get, spellID)
  if not ok or not usable(costs) or type(costs) ~= "table" then return nil end
  local c = costs[1]
  if type(c) ~= "table" or not usable(c.cost) then return nil end
  return c.cost, powerName(c.name)
end

local function castTime(spellID)
  if C_Spell and C_Spell.GetSpellInfo then
    local ok, info = pcall(C_Spell.GetSpellInfo, spellID)
    if ok and type(info) == "table" and usable(info.castTime) then return info.castTime end
  end
  if GetSpellInfo then
    local ok, _, _, _, ms = pcall(GetSpellInfo, spellID)
    if ok and usable(ms) then return ms end
  end
  return nil
end

local function onSpell(tooltip, data)
  local spellID = data and data.id
  if spellID ~= nil and not usable(spellID) then spellID = nil end
  local raw = {}
  for i = 2, tooltip:NumLines() do
    local left, right = lineRegions(tooltip, i)
    local t = recolour(left, false)
    recolour(right, false)
    if t then raw[#raw + 1] = t end
  end
  local added = false
  if opt("extras") then
    local cost, costName, ms
    if spellID then
      cost, costName = spellCost(spellID)
      ms = castTime(spellID)
    end
    local line = SI.ExtraLine({ lines = raw, cost = cost, costName = costName, castMs = ms })
    if line then tooltip:AddLine(hex(line), 1, 1, 1, true); added = true end
  end
  if opt("ids") and spellID then tooltip:AddLine(hex("Spell ID " .. spellID)); added = true end
  if added then tooltip:Show() end
end

local function onItem(tooltip)
  if not opt("items") then return end
  for i = 2, tooltip:NumLines() do
    local left = lineRegions(tooltip, i)
    recolour(left, true)
  end
end

local function safe(fn)
  return function(...)
    local ok, err = pcall(fn, ...)
    if not ok and SpellInkDB.debug then print("|cffff5a3cSpellInk error:|r", err) end
  end
end

-- Hook up: the newer tooltip system first (Forever has it), the old script hooks as a fallback.
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
  local T = Enum.TooltipDataType
  if T.Spell then TooltipDataProcessor.AddTooltipPostCall(T.Spell, safe(onSpell)) end
  if T.Macro then TooltipDataProcessor.AddTooltipPostCall(T.Macro, safe(function(tip) onSpell(tip, nil) end)) end
  if T.Item then TooltipDataProcessor.AddTooltipPostCall(T.Item, safe(onItem)) end
else
  for _, tip in ipairs({ GameTooltip, ItemRefTooltip }) do
    if tip and tip.HookScript then
      tip:HookScript("OnTooltipSetSpell", safe(function(self)
        local _, id = self:GetSpell()
        onSpell(self, { id = id })
      end))
      tip:HookScript("OnTooltipSetItem", safe(onItem))
    end
  end
end

-- /ink commands
local names = {
  colors = "Colour spell text", keywords = "Colour stun/slow/fear words",
  extras = "Summary line (avg, per sec, per mana)", items = "Colour item Use/Equip lines",
  ids = "Show spell IDs",
  questcard = "Quest log: where to go (hover a quest)", questtext = "Colour quest text (enemies, items, places)",
}
local order = { "colors", "keywords", "extras", "items", "ids", "questcard", "questtext" }

local function status()
  print("|cff6fd0ffSpellInk " .. VERSION .. "|r  type /ink <option> to switch on or off:")
  for _, k in ipairs(order) do
    print(string.format("  |cffffffff%s|r  %s: %s", k, names[k], opt(k) and "|cff3cff9aon|r" or "|cffff5a3coff|r"))
  end
  print("  |cffffffffcolours|r  show the colour key   |cfffffffftest|r  sample spell lines   |cffffffffoptions|r  open the options window")
end

local function test()
  local samples = {
    "Causes 596 to 760 Fire damage and an additional 76 Fire damage over 8 sec.",
    "Causes 515 to 555 Frost damage and slowing movement speed by 40% for 9 sec.",
    "Heals a friendly target for 812 to 958.",
    "Finishing move that stuns the target. Lasts longer per combo point:",
    "410 Mana   30 yd range   3.5 sec cast",
  }
  for _, s in ipairs(samples) do
    local f = SI.FormatLine(s, { colors = true, keywords = true }):gsub("|r", "|r|cffffd100")
    print("|cffffd100" .. f .. "|r")
  end
end

function SI.KeyText()
  local C = SI.colors
  local function c(h, s) return "|cff" .. h .. s .. "|r" end
  return c(C.fire, "Fire") .. " " .. c(C.frost, "Frost") .. " " .. c(C.shadow, "Shadow") .. " "
    .. c(C.nature, "Nature") .. " " .. c(C.arcane, "Arcane") .. " " .. c(C.holy, "Holy") .. " " .. c(C.physical, "Physical")
    .. "\n" .. c(C.heal, "Healing") .. "  " .. c(C.time, "Time/%") .. "  " .. c(C.range, "Range") .. "  "
    .. c(C.mana, "Mana") .. " " .. c(C.rage, "Rage") .. " " .. c(C.energy, "Energy") .. " " .. c(C.combo, "Combo") .. "  "
    .. c(C.control, "Control") .. "  " .. c(C.defense, "Defence")
end
local function key()
  local a, b = SI.KeyText():match("^(.-)\n(.*)$")
  print("SpellInk colours: " .. a)
  print("  " .. b)
end

-- Esc > Options > AddOns > SpellInk: tick boxes for every option, plus the colour key and a live sample.
local panel
local function buildPanel()
  if SI.settingsCat or not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
  local ok = pcall(function()
    panel = CreateFrame("Frame", "SpellInkOptions")
    panel:Hide()
    local t = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); t:SetPoint("TOPLEFT", 16, -16)
    t:SetText("|cff6fd0ffSpell|r|cffff7a33Ink|r " .. VERSION)
    local d = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); d:SetPoint("TOPLEFT", 16, -42)
    d:SetText("Colours spell and item tooltip text. Changes apply to the next tooltip you open.")
    panel.boxes = {}
    for i, k in ipairs(order) do
      local cb = CreateFrame("CheckButton", "SpellInkOption_" .. k, panel, "UICheckButtonTemplate")
      cb:SetSize(26, 26); cb:SetPoint("TOPLEFT", 14, -66 - (i - 1) * 30)
      local label = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
      label:SetPoint("LEFT", cb, "RIGHT", 4, 0); label:SetText(names[k]); cb.label = label
      cb:SetScript("OnClick", function(self) SpellInkDB[k] = self:GetChecked() and true or false end)
      cb.key = k
      panel.boxes[k] = cb
    end
    local below = -66 - #order * 30 - 14
    local kt = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal"); kt:SetPoint("TOPLEFT", 16, below); kt:SetText("Colour key")
    panel.key = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); panel.key:SetPoint("TOPLEFT", 16, below - 20)
    panel.key:SetWidth(560); panel.key:SetJustifyH("LEFT")
    local st = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal"); st:SetPoint("TOPLEFT", 16, below - 90); st:SetText("Sample")
    panel.sample = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal"); panel.sample:SetPoint("TOPLEFT", 16, below - 110)
    panel.sample:SetWidth(560); panel.sample:SetJustifyH("LEFT")
    panel:SetScript("OnShow", function()
      for k, cb in pairs(panel.boxes) do cb:SetChecked(opt(k)) end
      panel.key:SetText(SI.KeyText())
      panel.sample:SetText(SI.FormatLine("Causes 596 to 760 Fire damage and stuns the target for 4 sec. Costs 410 Mana.", { colors = true, keywords = true }))
    end)
    local cat = Settings.RegisterCanvasLayoutCategory(panel, "SpellInk")
    Settings.RegisterAddOnCategory(cat)
    SI.settingsCat = cat
  end)
  if not ok then SI.settingsCat = nil end
end
local function openPanel()
  buildPanel()
  if SI.settingsCat and Settings and Settings.OpenToCategory then
    local id = SI.settingsCat.GetID and SI.settingsCat:GetID() or SI.settingsCat.ID
    if pcall(Settings.OpenToCategory, id) then return true end
  end
  status()   -- no options window in this client: the chat list still works
  return false
end
SI.OpenOptions = openPanel
local loginFrame = CreateFrame and CreateFrame("Frame")
if loginFrame then
  loginFrame:RegisterEvent("PLAYER_LOGIN")
  loginFrame:RegisterEvent("ADDON_LOADED")
  loginFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then buildPanel(); if SI.Quest and opt("questtext") then pcall(SI.Quest.StartAreaScan) end end
    -- the quest log may load after SpellInk: hook it whenever it appears
    if SI.Quest then pcall(SI.Quest.Hook, opt) end
  end)
end
if SI.Quest then pcall(SI.Quest.Hook, opt) end

SLASH_SPELLINK1 = "/ink"
SLASH_SPELLINK2 = "/spellink"
SlashCmdList.SPELLINK = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if msg == "" then status()
  elseif msg == "test" then test()
  elseif msg == "options" or msg == "config" or msg == "settings" then openPanel()
  elseif msg == "colours" or msg == "colourkey" or msg == "key" then key()
  elseif msg == "debug" then SpellInkDB.debug = not SpellInkDB.debug; print("SpellInk debug:", SpellInkDB.debug and "on" or "off")
  elseif defaults[msg] ~= nil then
    SpellInkDB[msg] = not opt(msg)
    print(string.format("SpellInk: %s %s", names[msg], opt(msg) and "|cff3cff9aon|r" or "|cffff5a3coff|r"))
  else status() end
end
