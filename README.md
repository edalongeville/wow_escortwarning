# EscortWarning

A World of Warcraft: Forever addon that warns you before you accept an escort quest.

- A warning banner at the top of the screen when the quest is an escort, with what your group is missing (someone dead, offline, too far, low on health or mana).
- Accepting asks for a confirmation first ("Start the escort now?").
- When a group member starts an escort, a raid-warning style alert so you don't miss the game's "join" popup.
- English and French.

The game does not say which quests are escorts, so they are recognised from the words of their title and objectives (escort, accompany, protect, in English and French).

Options (Options → AddOns → EscortWarning, or `/escort`): the confirmation on or off, and each language's detection words. `/escort test` shows the warning.

Installed through the MyForeverJourney companion. See [SPEC.md](SPEC.md) for the full behaviour.

## Development

`tools/check.sh` runs luacheck and the busted specs, like the CI. Bump `## Version` in `EscortWarning/EscortWarning.toc` with every change to the addon.
