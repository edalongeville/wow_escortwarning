-- Small helpers shared by every file.
local _, ns = ...

-- Calls a game API that may be missing or blocked on Forever; nil instead of an error.
local function after(ok, ...)
  if ok then return ... end
  return nil
end
function ns.Try(fn, ...)
  if type(fn) ~= "function" then return nil end
  return after(pcall(fn, ...))
end

-- Forever, like recent retail clients, hands addons "secret" values for some unit data (health,
-- power...): they can be shown by the game's own widgets but an addon may not compare them or do
-- arithmetic on them. Plain() turns a secret value into nil, so the caller treats it as unknown.
function ns.Plain(v)
  if v ~= nil and type(issecretvalue) == "function" and issecretvalue(v) then return nil end
  return v
end

-- Try() + Plain() on the first two results.
function ns.Read(fn, ...)
  local a, b = ns.Try(fn, ...)
  return ns.Plain(a), ns.Plain(b)
end

function ns.Print(...)
  print("|cffff8800EscortWarning|r:", ...)
end
