# EscortWarning: specification

A World of Warcraft: Forever addon (Interface 16001) that warns before the player accepts an escort quest, where the NPC sets off as soon as the quest is accepted and the quest fails if they die. It is distributed through the MyForeverJourney companion, not CurseForge.

Status markers: *(v0.1.0)* is implemented, *(later)* is agreed but not built yet.

## Detection

The game has no API that says a quest is an escort: on Forever, `C_QuestLog.GetQuestTagInfo` returns nothing for an escort, even once it is in the quest log (checked on quest 1222, *Sauvetage du Puant*). No hard list of escort quests exists for Forever either (Wowhead's Forever database does not tag them), and lists built from Classic emulator data are not used. So when a quest's text opens (`QUEST_DETAIL`), it is treated as an escort from its words alone *(v0.1.0)*: the title or the objectives contain `escort` (escort, Escortez, escorter…), `accompan` (accompany), `accompagn` (Accompagnez, accompagner), `protect` or `protég` (Protégez, protéger) *(protect / protég: v0.1.6; they also catch defence events that start on accept, like Protect Kanati Greycloud)*, case ignored (É included). Only English and French words: another client language needs its own. The quest description is not read: it mentions escorts too often. Confirmed in game on *Sauvetage du Puant* (objective "Escorter Ignatz « Puant »…").

Escorts are not learned *(v0.1.5; 0.1.0-0.1.4 saved the titles of escorts group members started)*: once an escort is done it is not offered again, so there is nothing to gain from remembering it. There is no manual override either *(v0.1.6; 0.1.0-0.1.5 had `/escort mark` / `unmark`)*: detection only. A missed escort or a false alarm is fixed by changing the words.

## Warning

- **Banner** *(v0.1.0)*: 400 px wide, at the top centre of the screen, under the raid warnings *(v0.1.2; before, anchored above the quest window: Forever protects that window, and measuring text in a frame tied to it was a blocked action, ADDON_ACTION_BLOCKED)*. Its height comes from the number of readiness lines, not from measuring text. **Look** *(v0.1.12)*: the game's portrait frame (`PortraitFrameTemplate`), as ForeverBags' window, with its background at 90 % opacity. At least 120 px high. Measured on Forever (`/escort look`), the outline's top left corner (the portrait ring) is 95 px from 16 px above the top and its bottom left corner 100 px from 8 px below the bottom, so below 171 px they overlap; all on the same draw layer, the bottom corner was drawn over the ring. The top corners are drawn above the bottom ones (`OVERLAY` sublevel 2 against 1) *(v0.1.13; 0.1.12 was 176 px high instead)*. The portrait stays under the outline, as on the game's bag window (portrait level 400, outline 500). Round portrait: a near-black disc with the whole warning sign (`UI-Dialog-Icon-AlertNew`, 36 px, 1 px right and 2 px below the portrait's centre *(v0.1.13)*) on its own frame above the outline (set as the portrait image itself, the sign is stretched to the circle and cropped). Without the template: a dark red box with the sign at the top left. *(0.1.0-0.1.5: a plain dark red box; 0.1.6-0.1.11: 85-120 px high, so the corners overlapped; 0.1.9-0.1.11 also "copied" the bag window's outline, a no-op since its `NineSlice.layoutType` is nil on Forever; 0.1.11 raised the portrait above the outline, hiding the ring.)* `/escort test` prints the loaded version and the look used (template). `/escort look` (not in the help: a debugging aid) saves the geometry of the banner and of the game's bag window (parts, outline pieces, sizes, levels, layers, anchors) in `EscortWarningDB.lookDump`, to compare them outside the game *(v0.1.10)*.  *(0.1.0-0.1.5: a plain dark red box; 0.1.6-0.1.7: the template with its own outline, title bar out of line with the portrait ring; 0.1.8: a frame drawn by the addon, dropped unseen.)* It shows: "Escort quest: <title>" (*Quête d'escorte*) in red in the title bar, one line saying the NPC sets off on accept and the quest fails if they die, then the group's readiness. A raid warning sound plays when it appears. It hides when the quest window closes (`QUEST_FINISHED`) or the quest is accepted, and with its close button (top right) *(v0.1.3)*.
- **Group readiness** *(v0.1.0)*, refreshed every second while the banner shows: only the members with a problem are listed: offline, dead, too far (`UnitInRange`, else follow distance ~28 yd), below 50 % health, below 50 % mana (mana users only). Otherwise "Whole group ready." (green) or "You are alone.". In a raid, only the player is checked. Forever hides some unit data from addons as "secret values" (health and power at least): a secret or missing value is not checked, rather than guessed, so those lines can be missing *(v0.1.1; 0.1.0 raised a Lua error every second on them)*. Range falls back to the follow distance when `UnitInRange` is secret.
- **Confirmation** *(v0.1.0)*: while an escort's text is open, the first click on Accept does not accept: a popup asks "Start the escort now?" with the readiness. The banner hides when the popup opens and does not come back, whatever the answer *(v0.1.4; before, the popup covered it and "Not yet" left it up)*: the popup repeats its warning. *Start* (*Lancer*) accepts with the button's own click; *Not yet* (*Pas encore*) or Escape leaves the quest window open. `/escort confirm` turns the confirmation off and on (account-wide); off, only the banner shows.
- **Group member starts an escort** *(v0.1.0)*: the game sends `QUEST_ACCEPT_CONFIRM` (only escorts send it); raid warning text in the middle of the screen, sound and a chat line: "<name> started the escort <title>: accept the game's popup to join."

## Commands

`/escort` (or `/escortwarning`): `confirm`, `test` (the banner, then 3 s later the popup, as when clicking Accept; nothing is accepted *(v0.1.4)*); anything else prints the help *(v0.1.0)*.

## Not covered

- Escorts that start by talking to the NPC after the quest is accepted ("I'm ready"): the gossip window is not watched *(later, if needed)*.
- Addons that replace the quest window (Immersion-style) bypass the Accept button guard.

## Implementation notes

- `Locales.lua`: English and French strings. `Util.lua`: `ns.Try`, `ns.Plain` / `ns.Read` (secret values become nil), `ns.Print`.
- `Detect.lua`, `Readiness.lua` (`Summarize`): logic without the game API, tested in `spec/`.
- `Warning.lua`: banner, popup, group alert. `Core.lua`: events, saved settings (`EscortWarningDB`), Accept button guard, `/escort`.
