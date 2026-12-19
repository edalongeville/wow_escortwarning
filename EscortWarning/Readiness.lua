-- Group readiness for an escort: who is dead, offline, too far, low on health or mana.
-- Summarize() takes plain tables (no game API) and is tested in spec/readiness_spec.lua;
-- Collect() reads them from the game.
local _, ns = ...
local L = ns.L

local Readiness = {}
ns.Readiness = Readiness

Readiness.LOW = 0.5 -- below half health or mana is worth a mention

-- members: { { name, isPlayer, dead, offline, far, health (0-1), mana (0-1 or nil) } }
-- Returns the lines to show (problems only) and whether everyone is ready.
function Readiness.Summarize(members)
  local lines, ready = {}, true
  for _, m in ipairs(members) do
    local issues = {}
    if m.offline then
      issues[#issues + 1] = L.OFFLINE
    elseif m.dead then
      issues[#issues + 1] = L.DEAD
    else
      if m.far then issues[#issues + 1] = L.FAR end
      if m.health and m.health < Readiness.LOW then
        issues[#issues + 1] = L.LOW_HEALTH:format(math.floor(m.health * 100))
      end
      if m.mana and m.mana < Readiness.LOW then
        issues[#issues + 1] = L.LOW_MANA:format(math.floor(m.mana * 100))
      end
    end
    if #issues > 0 then
      ready = false
      lines[#lines + 1] = (m.isPlayer and L.YOU or m.name) .. " : " .. table.concat(issues, ", ")
    end
  end
  if ready then
    lines[#lines + 1] = (#members <= 1) and L.ALONE or L.ALL_READY
  end
  return lines, ready
end

local Try = ns.Try

local function ratio(cur, max)
  if not cur or not max or max <= 0 then return nil end
  return cur / max
end

local function readUnit(unit, isPlayer)
  local m = { isPlayer = isPlayer, name = Try(UnitName, unit) or unit }
  m.offline = not isPlayer and Try(UnitIsConnected, unit) == false
  m.dead = Try(UnitIsDeadOrGhost, unit) and true or false
  m.health = ratio(Try(UnitHealth, unit), Try(UnitHealthMax, unit))
  -- mana only for mana users (power type 0)
  if Try(UnitPowerType, unit) == 0 then
    m.mana = ratio(Try(UnitPower, unit, 0), Try(UnitPowerMax, unit, 0))
  end
  if not isPlayer and not m.offline then
    local inRange, checked = Try(UnitInRange, unit)
    if checked then
      m.far = not inRange
    else
      -- 4 = follow distance, about 28 yards
      m.far = Try(CheckInteractDistance, unit, 4) == false
    end
  end
  return m
end

function Readiness.Collect()
  local members = { readUnit("player", true) }
  if not Try(IsInRaid) then
    for i = 1, 4 do
      local unit = "party" .. i
      if Try(UnitExists, unit) then members[#members + 1] = readUnit(unit, false) end
    end
  end
  return members
end
