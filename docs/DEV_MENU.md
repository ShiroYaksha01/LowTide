# LowTide · Dev menu

Press **`** (left of 1) anywhere, in the editor or in a build. The game keeps running and the keys still move the player; the panel is used with the mouse. **Right-click** in the room moves the player there.

The top of the panel shows frame rate, slow frames, room, tide, flames, oil, position, speed, animation, nearest enemy with its health (and the Tollkeeper's state), music and the last sounds.

| Tab | What it does |
|---|---|
| Play | No damage, endless oil, flying, hitboxes, wide camera, numbers on screen while closed, freeze, speed 0.1x to 4x, fill up, turn the tide, kill enemies, boss to phase 2, give abilities |
| Rooms | Go to any room or the boss, to any entrance of this room, reload, back to the lamp, new game |
| Flags | Every flag in `Ids`, on or off, and one button that opens every door |
| Log | What happened and when, newest first. **Copy report** puts the numbers, flags and log on the clipboard and in the console |

Hitbox colours: blue is solid, green the player, red an enemy or a pit, yellow usable, purple any other area. The Tollkeeper's blows are worked out in its script and have no shape to draw.

Code: `scripts/dev/dev_menu.gd` (autoload `DevMenu`). Test: `scenes/tests/dev_menu_test.tscn`.

**Before handing in or publishing:** set `ENABLED` to `false` in `dev_menu.gd`, or players can open it too. `dev_menu_test` only passes while it is `true`.
