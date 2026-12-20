# EscortWarning: specification

A World of Warcraft: Forever addon (Interface 16001) that warns before the player accepts an escort quest, where the NPC sets off as soon as the quest is accepted and the quest fails if they die. It is distributed through the MyForeverJourney companion, not CurseForge.

## Detection

When a quest's text opens (`QUEST_DETAIL`), it is an escort if its title or objectives contain one of these words, or word starts, case ignored (É included). These are the defaults; each language's list can be changed in the options, and every language's list is checked whatever the client's language:

| Stem | French | English |
|---|---|---|
| `escort` | Escortez, escorter, escorte | escort, escorting |
| `accompagn` / `accompan` | Accompagnez, accompagner | accompany |
| `protég` / `protect` | Protégez, protéger | protect, protecting |

`protég` / `protect` also catch defence events that start on accept (an NPC to keep alive). The quest description is not read: it mentions escorts too often. Only English and French lists: another client language would need its own. Confirmed in game on *Sauvetage du Puant* (objective "Escorter Ignatz « Puant »…").

Why words only:
- The game has no escort flag: on Forever, `C_QuestLog.GetQuestTagInfo` returns nothing for an escort, even once it is in the quest log.
- No list of Forever's escort quests exists (Wowhead's Forever database does not tag them), and lists built from Classic emulator data are not used.
- Nothing is learned (an escort done is not offered again) and there is no per-quest override: a missed escort or a false alarm is fixed by changing the words in the options.

## Warning

- **Banner**: at the top centre of the screen, under the raid warnings, 400 px wide. A raid warning sound plays when it appears. It shows the quest in red in the title bar ("Quête d'escorte : <title>"), one line saying the NPC sets off on accept and the quest fails if they die, then the group's readiness. It hides when the quest window closes (`QUEST_FINISHED`), when the confirmation opens, and with its close button.
  - Never anchored to the quest window: Forever protects that window, and measuring text in a frame tied to it is a blocked action (`ADDON_ACTION_BLOCKED`). So its height comes from the number of readiness lines, not from measuring text.
- **Look**: the game's portrait frame (`PortraitFrameTemplate`), as ForeverBags' window, background at 90 % opacity. The warning sign (`UI-Dialog-Icon-AlertNew`) is the portrait image: the game stretches it to fill the circle, so it looks zoomed in (drawn whole and smaller, it never looked centred: the image is not centred on its triangle).
  - At least 120 px high. Measured on Forever, the outline's top left corner (the portrait ring) is 95 px from 16 px above the top and its bottom left corner 100 px from 8 px below the bottom: below 171 px they overlap, and on one draw layer the bottom corner covers the ring. So the top corners are drawn above the bottom ones (`OVERLAY` sublevel 2 against 1). The portrait stays under the outline, as on the game's bag window.
- **Group readiness**, refreshed every second while the banner shows: only the members with a problem are listed: offline, dead, too far (`UnitInRange`, else follow distance ~28 yd), below 50 % health, below 50 % mana (mana users only). Otherwise "Tout le groupe est prêt." (green) or "Vous êtes seul.". In a raid, only the player is checked.
  - Forever hides some unit data from addons as "secret values" (health and power at least): an addon may not compare them or do arithmetic on them. A secret or missing value is not checked rather than guessed, so those lines can be missing. Range falls back to the follow distance when `UnitInRange` is secret.
- **Confirmation**: while an escort's text is open, a click on Accept does not accept: the banner gives way to a popup "Lancer l'escorte maintenant ?" that repeats the warning and the readiness. *Lancer* accepts with the button's own click; *Pas encore* or Escape leaves the quest window open, and a new click on Accept asks again. It can be turned off in the options (on by default, account-wide); off, only the banner shows.
- **Group member starts an escort**: the game sends `QUEST_ACCEPT_CONFIRM` (only escorts send it). Raid warning text in the middle of the screen, sound and a chat line: "<name> a lancé l'escorte <title> : acceptez la fenêtre du jeu pour la rejoindre."

## Options

A page in the game's Settings panel (Options → AddOns → EscortWarning), also opened by `/escort`. Built like WhoRolled's (a canvas category with plain widgets), saved account-wide in `EscortWarningDB`:

- **EscortWarning <version>** at the top, then between two separators (a thin gold line fading out at both ends, a small gold diamond in its middle) what the addon does, in the client's language (French on a French client, English otherwise): "Vous prévient avant d'accepter une quête d'escorte, où le PNJ part tout de suite et où la quête échoue s'il meurt. Pratique pour ne pas lancer la quête par erreur sans vos amis."
- **Ask for confirmation after clicking Accept on an escort quest** (*Demander confirmation…*): a checkbox, on by default (`confirm`).
- **Escort quest detection** (*Détection des quêtes d'escorte*), with a short explanation, then one line per language: **Français**, **Anglais**, each with its words in a text box, separated by commas, and a **Par défaut** button.
  - A box is filled again each time it shows, with the cursor at the start (filled while the page was hidden, it showed empty: v0.2.0).
  - A list is saved when the box loses focus or on Enter; Escape puts back the saved words. Words are lower-cased (É included), trimmed, without empties or repeats.
  - An empty list, the default words or the Default button save nothing: the language follows its defaults (`words[language]` nil).

## Commands

`/escort` (or `/escortwarning`) opens the options; `/escort test` prints the loaded version, shows the banner, then 3 s later the popup, as when clicking Accept (nothing is accepted); anything else prints the help.

## Not covered

- Escorts that start by talking to the NPC after the quest is accepted ("I'm ready"): the gossip window is not watched.
- Addons that replace the quest window (Immersion-style) bypass the Accept button guard.

## Implementation notes

- `Locales.lua`: English and French strings. `Util.lua`: `ns.Try` (a missing or blocked API gives nil), `ns.Read` (`Try` + secret values become nil), `ns.Print`.
- `Detect.lua`, `Readiness.lua` (`Summarize`): logic without the game API, tested in `spec/`.
- `Warning.lua`: banner, popup, group alert. `Options.lua`: the options page. `Core.lua`: events, saved settings (`EscortWarningDB`: `confirm`, `words`), Accept button guard, `/escort`.
