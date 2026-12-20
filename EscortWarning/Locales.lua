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
  HELP = "/escort: options\n/escort test: show the warning",
  OPT_INTRO = "Warns you before you accept an escort quest, where the NPC sets off right away and the "
    .. "quest fails if they die.\nUseful to prevent accidentally starting the quest without your friends.",
  OPT_CONFIRM = "Ask for confirmation after clicking Accept on an escort quest",
  OPT_DETECTION = "Escort quest detection",
  OPT_DETECTION_HINT = "A quest is an escort when its title or objectives contain one of these words "
    .. "(or the start of a word: \"accompagn\" covers Accompagnez and accompagner). Separate them "
    .. "with commas. Every language's words are checked. An empty list brings its default words back.",
  OPT_DEFAULT = "Default",
  OPT_UNAVAILABLE = "The options page could not be opened.",
  LANG_frFR = "French",
  LANG_enUS = "English",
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
  HELP = "/escort : options\n/escort test : affiche l'avertissement",
  OPT_INTRO = "Vous prévient avant d'accepter une quête d'escorte, où le PNJ part tout de suite et où la "
    .. "quête échoue s'il meurt.\nPratique pour ne pas lancer la quête par erreur sans vos amis.",
  OPT_CONFIRM = "Demander confirmation après avoir cliqué sur Accepter une quête d'escorte",
  OPT_DETECTION = "Détection des quêtes d'escorte",
  OPT_DETECTION_HINT = "Une quête est une escorte quand son titre ou ses objectifs contiennent l'un de ces mots "
    .. "(ou un début de mot : « accompagn » couvre Accompagnez et accompagner). Séparez-les par des "
    .. "virgules. Les mots de toutes les langues sont cherchés. Une liste vide remet ses mots par défaut.",
  OPT_DEFAULT = "Par défaut",
  OPT_UNAVAILABLE = "La page d'options n'a pas pu s'ouvrir.",
  LANG_frFR = "Français",
  LANG_enUS = "Anglais",
  TEST_TITLE = "Escorte de test",
}

for k, v in pairs(base) do L[k] = v end
local locale = type(GetLocale) == "function" and GetLocale() or "enUS"
if locale == "frFR" then
  for k, v in pairs(frFR) do L[k] = v end
end
