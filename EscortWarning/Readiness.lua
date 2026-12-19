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

local Read = ns.Read

-- nil when either value is unknown (missing API, secret value) or the maximum is 0
local function ratio(cur, max)
  if type(cur) ~= "number" or type(max) ~= "number" or max <= 0 then return nil end
  local ok, r = pcall(function() return cur / max end)
  return ok and r or nil
end

-- Every value is read through Read(): a secret or missing one is simply not checked.
local function readUnit(unit, isPlayer)
  local m = { isPlayer = isPlayer, name = Read(UnitName, unit) or unit }
  m.offline = not isPlayer and Read(UnitIsConnected, unit) == false
  m.dead = Read(UnitIsDeadOrGhost, unit) == true
  m.health = ratio(Read(UnitHealth, unit), Read(UnitHealthMax, unit))
  -- mana only for mana users (power type 0)
  if Read(UnitPowerType, unit) == 0 then
    m.mana = ratio(Read(UnitPower, unit, 0), Read(UnitPowerMax, unit, 0))
  end
  if not isPlayer and not m.offline then
    local inRange, checked = Read(UnitInRange, unit)
    if checked == true and inRange ~= nil then
      m.far = inRange == false
    else
      -- 4 = follow distance, about 28 yards
      m.far = Read(CheckInteractDistance, unit, 4) == false
    end
  end
  return m
end

function Readiness.Collect()
  local members = { readUnit("player", true) }
  if Read(IsInRaid) ~= true then
    for i = 1, 4 do
      local unit = "party" .. i
      if Read(UnitExists, unit) == true then members[#members + 1] = readUnit(unit, false) end
    end
  end
  return members
end
