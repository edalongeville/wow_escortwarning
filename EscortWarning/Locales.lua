-- Strings shown in game. English is the base; French overrides it on a French client.
local _, ns = ...

local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L

local base = {
  BANNER_TITLE = "Escort quest",
  BANNER_TEXT = "The NPC sets off as soon as you accept. If they die, the quest fails.",
  CONFIRM = "%s is an escort quest: the NPC sets off right away.\n\n%s\n\nStart the escort now?",
  START = "Start",
  NOT_YET = "Not yet",
  ALONE = "You are alone.",
  ALL_READY = "Whole group ready.",
  YOU = "You",
  DEAD = "dead",
  OFFLINE = "offline",
  FAR = "too far",
  LOW_HEALTH = "%d%% health",
  LOW_MANA = "%d%% mana",
  PARTY_STARTED = "%s started the escort %s: accept the game's popup to join.",
  MARKED = "%s marked as an escort quest.",
  UNMARKED = "%s will no longer be treated as an escort quest.",
  NO_QUEST = "Open a quest's text first.",
  CONFIRM_STATE = "Confirmation before accepting: %s",
  ON = "on",
  OFF = "off",
  HELP = "/escort mark | unmark: for the quest open now\n"
    .. "/escort confirm: turn the confirmation on or off (the banner stays)\n"
    .. "/escort test: show the warning",
  TEST_TITLE = "Test escort",
}

local frFR = {
  BANNER_TITLE = "Quête d'escorte",
  BANNER_TEXT = "Le PNJ se met en route dès que vous acceptez. S'il meurt, la quête échoue.",
  CONFIRM = "%s est une quête d'escorte : le PNJ part tout de suite.\n\n%s\n\nLancer l'escorte maintenant ?",
  START = "Lancer",
  NOT_YET = "Pas encore",
  ALONE = "Vous êtes seul.",
  ALL_READY = "Tout le groupe est prêt.",
  YOU = "Vous",
  DEAD = "mort",
  OFFLINE = "déconnecté",
  FAR = "trop loin",
  LOW_HEALTH = "%d %% de vie",
  LOW_MANA = "%d %% de mana",
  PARTY_STARTED = "%s a lancé l'escorte %s : acceptez la fenêtre du jeu pour la rejoindre.",
  MARKED = "%s est maintenant traitée comme une quête d'escorte.",
  UNMARKED = "%s ne sera plus traitée comme une quête d'escorte.",
  NO_QUEST = "Ouvrez d'abord le texte d'une quête.",
  CONFIRM_STATE = "Confirmation avant d'accepter : %s",
  ON = "activée",
  OFF = "désactivée",
  HELP = "/escort mark | unmark : pour la quête ouverte\n"
    .. "/escort confirm : active ou non la confirmation (le bandeau reste)\n"
    .. "/escort test : affiche l'avertissement",
  TEST_TITLE = "Escorte de test",
}

for k, v in pairs(base) do L[k] = v end
local locale = type(GetLocale) == "function" and GetLocale() or "enUS"
if locale == "frFR" then
  for k, v in pairs(frFR) do L[k] = v end
end
