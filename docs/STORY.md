# LowTide story: The Last Lamplighter

**Status:** Proposed. SRENG SOPHEAKANHA chose this direction on 2026-12-21. TEK CHANSETHA has not approved it, and [GDD.md](GDD.md) is unchanged.

## Premise

Tidewatch is an old sea castle with a lighthouse tower. An engine in the tower holds the sea out and powers the great lamp. One night the lamp went dark, the engine stopped and the sea began filling the castle.

The game opens on three lines: "The great lamp has gone out. The sea is coming in." / "Your master went down to the engine and never came back." / "Climb. Relight the lamp."

## Characters

- **The lamplighter (player).** The Keeper's apprentice, hooded and carrying a small lantern.
- **The Keeper.** Looked after the lamp and the engine. Went down to fix the engine and never came back. The player meets the Keeper only through collectable pages.

## Goal and ending

Climb to the engine, repair its three mechanisms and relight the great lamp. The water drains and the lamp shines. The Keeper's lantern is beside it. The player is the Keeper now.

## Room by room

Rooms, puzzles and route follow the GDD: R1 → R2 → R3 → R4 → R5 → R4 → R2 → R6 → R7. There are no cutscenes. The notes below were pinned up in R1 to R4 until 2026-12-31. They were taken out because the pop-ups broke the mood, and are kept here as background. The Keeper's collectable pages stay.

| Room | Inside the castle | Story beat | Keeper's note |
|---|---|---|---|
| R1 Shallows | Cells and water gate cellar | The player wakes in an open cell. The lamp is dark. | "If you are reading this, the lamp is out. Come up. Mind the water." |
| R2 Ferry Hall | Indoor boat dock | A high window shows the dead lighthouse. | "Look up whenever you lose your way. The tower is where you are going." |
| R3 Flooded Street | Workshop passage | The player finds the brass handle. | "The street went under in one night. The water still listens to brass." |
| R4 Sunken Market | Great market hall | People left in a hurry. | "I rang the bell and sent them all to the boats. Two locks, so no one opens the way by accident." |
| R5 Archive | Flooded library | The player gets the Diving Bell and learns why the engine stopped. | "I stopped the engine. It was tearing itself apart, and the castle with it." |
| R6 Conduit | Waterways under the tower | The player follows the Keeper's trail. | "The old channels still lead to the engine. I will try them." |
| R7 Lighthouse Engine | Tower engine room | The player repairs the engine and relights the lamp. | "Three parts, all three sound, then light her. I could manage only the first step. Finish it." |

## The Keeper's stair lamps (R1 puzzle, proposed)

The Keeper never let anyone climb in the dark, so the stair door out of the cellar stays sealed until all three stair lamps burn. Nothing says so in words: three dark lanterns hang around the door.

- One lamp is up the climb.
- One is at the end of the broken gallery above the flooded undercroft, west of the water gate.
- One is on a high ledge: slide the crate under its edge, climb the crate, then jump.
- Each lantern around the door lights with one of the three lamps.
- Lit lamps stay lit after leaving the room or returning to a checkpoint. The crate goes back to its start.

This adds a puzzle to the GDD's R1 tutorial and needs the puzzle owner's approval.

## The cargo hoists (R2 puzzle, proposed)

The workshop door is in a loft high above the Ferry Hall. Three cargo hoists can be stopped to make a stair up to it. Nothing marks the answer: the loft door is in sight, and the pallets have to rise towards it.

- Three winches on the high walk. Each moves two hoists one stop on, so no hoist can be set alone; watching them move shows which.
- Each hoist has three stops. From the top it returns to the bottom, so the player can never get stuck.
- When the three make a stair, lowest on the left and highest on the right, it locks for the rest of the session.
- From the loft, high ledges lead west to the Keeper's page.

This makes the GDD's R2 hub taller, adds a puzzle before R3 and needs the puzzle owner's approval.

## Look

Every room is part of one dungeon built into a sea cave, on the same drowned harbour: cells, cages, drains, timber quays and lantern light. The harbour lies behind every open arch, in two depth layers, with moored ships, cranes and the dead lighthouse. Moonlight and mist come in from it; warm light comes only from flames. Everything else is close to black: the lantern, lamps, moon shafts, open doors and the embers inside creatures are what show the rooms.

The rooms use light and shape instead of fixed signs, directions or arrows. Ferry Hall and the Market make one exception. A single short HUD prompt appears within reach of a dock or tide mechanism. It shows the available action and input, a missing lock, the required tide or a wait message. It disappears when the player moves away.

- a small glint sits on whatever can be used from here;
- a door's lanterns burn when it will open, and a locked door rattles;
- the R4 gate stands shut until both locks are open, then lifts.

The controls are listed in the pause menu. The rules for walls, supports, props and water are in [LEVEL_DESIGN.md](LEVEL_DESIGN.md).

## Open points

- TEK CHANSETHA to approve the castle setting and the Keeper before the GDD changes.
- R3 uses the brass handle as built. The GDD specifies a release lever, and that decision is still pending.
- Room names such as "Flooded Street" and "Sunken Market" come from the GDD. Decide whether to rename them.
