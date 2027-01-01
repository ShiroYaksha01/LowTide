# Level design rules for R1 to R5

**Status:** Proposed, 2026-12-31. These are the rules the rooms are built to. Room contents and route follow [GDD.md](GDD.md); mood and setting follow [STORY.md](STORY.md).

## Rules

1. **Solid is bright, scenery is dim.** Rock you can touch has a light edge and a worn cap and fades to black inside. The wall behind it is darker and carries the shadow the rock throws. Clutter that cannot be used is dimmed.
2. **Everything is held up by something.** Timber hangs on chains, stands on posts or sits on brackets. Stone shelves have corbels and touch a wall or pillar. Nets hang on racks. If a prop has no support, it does not go in.
3. **Platforms keep their distance.** Two ledges never touch or overlap unless they form one object, such as the ticket booth. Steps rise at most 90 px and gaps are at most 180 px (jump limits: about 106 px up, 200 px across).
4. **Water is a place, not a picture.** It lies only in basins cut into the rock. Falling in splashes and slows the player, who then floats at the surface. Every basin has a way out that needs no Diving Bell.
5. **Props are sprites.** One art pixel is two world units, light comes from the upper left, and usable things have a dark outline. Polygons and `draw_rect` are for shadows, water and masks only.
6. **A held object shows what holds it.** The R3 raft is chained to the bed until the lever frees it.

7. **Light has a source.** The rooms are near black (`GLOOM` in `castle_depths.gd`). Only lamps, moon shafts, the player's lantern, lit doors and creatures' embers show anything, and no lamp may stand behind rock. Each lamp is painted in `make_room_art.py` and lit in the room's `_light_spots()`; keep the two lists alike. Godot draws at most 16 lights on one piece of wall. Each moon shaft starts at the edge of a real arch and falls to the floor: a room's `_moonbeams()` repeats that arch's numbers from `make_room_art.py`, so change both together. `castle_depths.gd` works out the shaft's shape (`BEAM_LEAN` is its slant, `RAY_STRENGTH` its brightness) and `resources/shaders/god_rays.gdshader` draws it. A soft vignette (`VIGNETTE_STRENGTH`, same file) darkens the corners of the view, under the hearts and menus.

## Where it lives

| Thing | File |
|---|---|
| Prop sprites | `tools/make_prop_art.py` → `sprite/props/` |
| Walls and backdrops | `tools/make_room_art.py [room ...]` → `sprite/rooms/` |
| Rock edges and inner darkness | `resources/shaders/dungeon_stone.gdshader` |
| Shadows on the wall behind | `scripts/world/shade.gd` |
| Thin platforms and their supports | `scripts/world/deck.gd` |
| Water and floating | `scripts/world/tide_pool.gd`, `scripts/player/player.gd` |

A platform under `Geometry` says how it is held up with metadata: `hang` (height of the chain's eye), `posts` (floor the posts stand on) or `bracket`. The group `timber` makes it wood; without it, it is stone. Run `--import` after repainting art.

## Checks

`room_wings_test` jumps the west routes of R2 to R5 with real input. It also drops the player into the open water of R1 to R4 and checks that they float and can climb out on each side. `r1_climb_test` covers the R1 climb and gallery.

## Sources

- Adam Saltsman, [Sexy Tiles: Sidescrollers](https://gamedeveloper.com/art/sexy-tiles-sidescrollers), Game Developer, 2009-07-16. Rule 1.
- Ludonauta, [The hidden genius behind Hollow Knight's terrain design](https://ludonauta.itch.io/platformer-essentials/devlog/1084669/the-hidden-genius-behind-hollow-knights-terrain-design), undated. Rules 1 and 3.
- [Corrupted Castle devlog 12: props and environment](https://trweening.itch.io/corrupted-castle/devlog/996129/devlog-12-props-environment), undated. Rule 2.
