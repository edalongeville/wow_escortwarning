-- Is a quest an escort quest? No game API says so, so this decides from, in order:
--   1. the player's own choice (/escort mark | unmark), by quest ID;
--   2. titles learned when a group member started an escort (QUEST_ACCEPT_CONFIRM is only sent
--      for escorts);
--   3. the words of the title and the objectives (English and French).
-- No game API here: busted tests in spec/detect_spec.lua.
local _, ns = ...

local Detect = {}
ns.Detect = Detect

-- Matched on the lower-cased title and objectives. "escort" covers escort / escorting /
-- Escortez / escorter / escorte; "accompan" accompany, "accompagn" accompagnez / accompagner.
Detect.PATTERNS = { "escort", "accompan", "accompagn" }

local function norm(s)
  return type(s) == "string" and s:lower() or ""
end

function Detect.TextLooksLikeEscort(title, objectives)
  local text = norm(title) .. "\n" .. norm(objectives)
  for _, p in ipairs(Detect.PATTERNS) do
    if text:find(p, 1, true) then return true end
  end
  return false
end

-- db: { marked = { [id] = true|false }, learned = { [title] = true } }
-- Returns is_escort, reason ("marked" | "unmarked" | "learned" | "text" | nil).
function Detect.IsEscort(db, questID, title, objectives)
  local choice = questID and db.marked[questID]
  if choice == true then return true, "marked" end
  if choice == false then return false, "unmarked" end
  if title and db.learned[title] then return true, "learned" end
  if Detect.TextLooksLikeEscort(title, objectives) then return true, "text" end
  return false
end

function Detect.Learn(db, title)
  if type(title) == "string" and title ~= "" then db.learned[title] = true end
end
