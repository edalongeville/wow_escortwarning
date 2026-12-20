-- Is a quest an escort quest? No game API says so (Forever has no escort quest tag, checked with
-- C_QuestLog.GetQuestTagInfo, even for a quest in the log), and no list of Forever's escort quests
-- exists, so it is decided from the words of the title and the objectives.
-- No game API here: busted tests in spec/escortwarning_spec.lua.
local _, ns = ...

local Detect = {}
ns.Detect = Detect

-- Word stems, matched on the lower-cased title and objectives. Only English and French: another
-- client language needs its own words here.
--   escort   escort, escorting / Escortez, escorter, escorte
--   accompan accompany
--   accompagn Accompagnez, accompagner
--   protect  protect, protecting
--   protég   Protégez, protéger (also defence events that start on accept: Protect Kanati...)
Detect.PATTERNS = { "escort", "accompan", "accompagn", "protect", "protég" }

-- string.lower leaves "É" alone (bytes, not letters): lower it by hand for the French stems.
local function norm(s)
  if type(s) ~= "string" then return "" end
  return (s:lower():gsub("\195\137", "\195\169")) -- É -> é
end

function Detect.IsEscort(title, objectives)
  local text = norm(title) .. "\n" .. norm(objectives)
  for _, p in ipairs(Detect.PATTERNS) do
    if text:find(p, 1, true) then return true end
  end
  return false
end
