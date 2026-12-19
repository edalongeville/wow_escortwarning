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

function ns.Print(...)
  print("|cffff8800EscortWarning|r:", ...)
end
