# EscortWarning

A World of Warcraft: Forever addon that warns you before you accept an escort quest.

- A red banner above the quest window when the quest is an escort, with what your group is missing (someone dead, offline, too far, low on health or mana).
- Accepting asks for a confirmation first ("Start the escort now?").
- When a group member starts an escort, a raid-warning style alert so you don't miss the game's "join" popup.
- English and French.

The game does not say which quests are escorts, so they are recognised from the words of their title and objectives (English and French). When it gets one wrong, `/escort mark` or `/escort unmark` on the open quest decides for good.

`/escort confirm` turns the confirmation off (the banner stays), `/escort test` shows the warning.

Installed through the MyForeverJourney companion. See [SPEC.md](SPEC.md) for the full behaviour.

## Development

`tools/check.sh` runs luacheck and the busted specs, like the CI. Bump `## Version` in `EscortWarning/EscortWarning.toc` with every change to the addon.
