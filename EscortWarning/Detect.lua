-- Is a quest an escort quest? No game API says so (Forever has no escort quest tag, checked with
-- C_QuestLog.GetQuestTagInfo, even for a quest in the log), and no list of Forever's escort quests
-- exists, so it is decided from the words of the title and the objectives.
-- No game API here: busted tests in spec/escortwarning_spec.lua.
local _, ns = ...

local Detect = {}
ns.Detect = Detect

-- Word stems per language, matched anywhere in the lower-cased title and objectives. The player
-- can change them in the options; these are the defaults. Every language's words are checked,
-- whatever the client's language.
--   escort    Escortez, escorter, escorte / escort, escorting
--   accompagn Accompagnez, accompagner     accompan  accompany
--   protég    Protégez, protéger           protect   protect, protecting
-- (protég / protect also catch defence events that start on accept: an NPC to keep alive)
Detect.LANGUAGES = { "frFR", "enUS" } -- in the options' order
Detect.DEFAULTS = {
  frFR = { "escort", "accompagn", "protég" },
  enUS = { "escort", "accompan", "protect" },
}

-- string.lower leaves "É" alone (bytes, not letters): lower it by hand for the French words.
function Detect.Lower(s)
  if type(s) ~= "string" then return "" end
  return (s:lower():gsub("\195\137", "\195\169")) -- É -> é
end

-- "escort, Protég ,, escort" -> { "escort", "protég" }: lower-cased, trimmed, no empties or repeats.
function Detect.ParseWords(text)
  local words, seen = {}, {}
  for word in (text or ""):gmatch("[^,\n]+") do
    word = Detect.Lower(word:match("^%s*(.-)%s*$"))
    if word ~= "" and not seen[word] then
      seen[word] = true
      words[#words + 1] = word
    end
  end
  return words
end

function Detect.FormatWords(words)
  return table.concat(words or {}, ", ")
end

-- saved: { [language] = { words } } from the options; a language not in it keeps its defaults.
function Detect.Words(saved, language)
  return (saved and saved[language]) or Detect.DEFAULTS[language]
end

function Detect.IsEscort(title, objectives, saved)
  local text = Detect.Lower(title) .. "\n" .. Detect.Lower(objectives)
  for _, language in ipairs(Detect.LANGUAGES) do
    for _, word in ipairs(Detect.Words(saved, language)) do
      if text:find(word, 1, true) then return true end
    end
  end
  return false
end
