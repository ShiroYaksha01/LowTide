# Keeper's pages and rising water finale

**Status:** Proposed. SRENG SOPHEAKANHA picked this direction on 2026-12-21. It is new scope, so it needs TEK CHANSETHA's approval under the change control in [MVP_SCOPE.md](MVP_SCOPE.md). The pages in R1, R2 and R4 are built and uncommitted. Nothing else is built.

## Why

The game feels short and flat. Rooms 5 to 7 are still to be built, and the tide mostly opens the next path, so nothing rewards exploring or creates tension.

## Approaches considered

| Approach | Gains | Costs | Decision |
|---|---|---|---|
| Hidden Keeper's pages | A reason to explore and to return with the Diving Bell | Small: one pickup, seven page flags, placement | Picked |
| Rising water finale | One tense moment using tide and platforms | Medium: rising water, tower layout, retry | Picked |
| Enemy and health | Action | Largest: AI, health, combat, balancing | Not picked |
| More rooms | Length | Three planned rooms are not built yet | Not picked |

## Keeper's pages

- Seven pages, one per room. Interact to read. A counter shows pages found out of 7.
- Pages are optional. The main route and ending never depend on them.
- Found pages stay found for the session, like switches.
- The notes on the walls were removed on 2026-12-31. The pages are now the only writing in the rooms.

| Room | Where (check in graybox) | Needs Bell | Page |
|---|---|---|---|
| R1 | High side ledge, off the climb | No | "Day one of the storm. The engine groans. I tell the apprentice it is nothing." |
| R2 | High viewpoint ledge by the lighthouse window | No | "I count the boats from here. There is room for everyone but one." |
| R3 | Bottom of the tide basin | Yes | "The brake in the engine has cracked. Someone must hold it by hand." |
| R4 | West of the cashier roof hatch, past the route | No | "They asked who was staying. I said I had a few things to finish." |
| R5 | Beside the Diving Bell | No | "The bell is for the apprentice. If they wake, they will need it." |
| R6 | A flooded side passage | Yes | "If the lamp is lit again, the sea goes down. I will not be able to climb back." |
| R7 | By the engine | No | "Do not look for me below. Look up, and keep it burning." |

**All seven found:** the ending adds one line: "The Keeper held the brake so the castle would still be here when you woke."

## Rising water finale

1. In R7, set the three mechanisms as the GDD describes.
2. Start the engine. The tower floods from below as the pumps turn over.
3. Climb the platforms to the lamp while the water rises.
4. Interact with the lamp. This sets `ENDING_TRIGGERED`, and the water drains.

- If the water reaches the player, they restart at the foot of the climb. The three mechanisms stay set.
- The water starts slow. A first climb should take about 30 to 45 seconds, tuned by playtest.
- This changes the GDD: the lamp, not the engine, completes the game.

## Who it touches

| Work | Owner to confirm |
|---|---|
| Page flags and page pickup | SRENG SOPHEAKANHA |
| Rising water and retry | TEK CHANSETHA (R7 logic) |
| Page spots and tower layout | TAK TOEK |
| Page and water art | TANG NAKRY |

## Order

1. Pages in R1, R2 and R4.
2. The R3 page, once the Diving Bell works.
3. Pages in R5 to R7 as those rooms are built.
4. The finale with R7, before the 2027-01-15 feature freeze.

If time runs short, drop the finale first, then the pages that need the Bell.

## Open points

- Task IDs are not assigned.
- Page text is a draft.
