-- AllyBeacon core: pure maths and helpers (no frames), so they can be tested on their own.
AllyBeacon = AllyBeacon or {}
local AB = AllyBeacon
AB.VERSION = "0.5"

BINDING_HEADER_ALLYBEACON = "AllyBeacon"
BINDING_NAME_ALLYBEACON_SHOW = "Hold to show your group"

-- WoW: Forever can hide values from addons ("secret values"); never do maths on them.
function AB.Usable(v)
  if v == nil then return false end
  if issecretvalue and issecretvalue(v) then return false end
  if canaccessvalue and not canaccessvalue(v) then return false end
  return true
end

-- UnitPosition returns (west, north) in yards, and only outdoors (nil in instances).
function AB.Pos(unit)
  if not UnitPosition then return nil end
  local w, n = UnitPosition(unit)
  if not (AB.Usable(w) and AB.Usable(n)) then return nil end
  return n, w
end

-- Where an ally is, relative to the way you face.
-- Returns the screen direction (dx right, dy up; unit length), the distance in yards, and the
-- relative angle (radians, + = to your left). Facing: 0 = north, counter-clockwise.
function AB.Relative(myN, myW, n, w, facing)
  local dN, dW = n - myN, w - myW
  local dist = math.sqrt(dN * dN + dW * dW)
  local bearing = math.atan2(dW, dN)            -- counter-clockwise from north
  local rel = bearing - facing
  return -math.sin(rel), math.cos(rel), dist, rel
end

-- "none" outdoors, else "party"/"raid"/"pvp"/"arena"/"scenario".
-- (Careful: "IsInInstance and IsInInstance()" would keep only the first return value.)
function AB.InstanceKind()
  if not IsInInstance then return "none" end
  local inside, kind = IsInInstance()
  if not inside then return "none" end
  return kind or "party"
end

-- Group units in a stable order.
function AB.Units()
  local out = {}
  if IsInRaid and IsInRaid() then
    for i = 1, (GetNumGroupMembers and GetNumGroupMembers() or 0) do
      local u = "raid" .. i
      if UnitExists(u) and not UnitIsUnit(u, "player") then out[#out + 1] = u end
    end
  elseif IsInGroup and IsInGroup() then
    for i = 1, 4 do local u = "party" .. i; if UnitExists(u) then out[#out + 1] = u end end
  end
  return out
end

-- Class colour as r,g,b (grey when unknown or hidden).
function AB.ClassColor(unit)
  local _, cls = UnitClass(unit)
  if AB.Usable(cls) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls] then
    local c = RAID_CLASS_COLORS[cls]
    return c.r, c.g, c.b, cls
  end
  return 0.7, 0.7, 0.7, nil
end

function AB.Name(unit)
  local n = UnitName(unit)
  if AB.Usable(n) then return n end
  return "ally"
end

-- The nameplate settings group mode changes. Each is only touched if this client has it.
AB.GROUP_CVARS = {
  nameplateShowFriends = "1",                -- show friendly player nameplates
  nameplateShowOnlyNames = "1",              -- just the name, no health bar (works in instances too)
  ShowClassColorInFriendlyNameplate = "1",   -- class-coloured names
}

return AB
