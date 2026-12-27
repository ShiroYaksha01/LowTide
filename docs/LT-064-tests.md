# LT-064 · Sunken Archive and pickup pedestal

The [archive graybox](../scenes/rooms/r5_sunken_archive.tscn) passed the placement and traversal checks on 2026-12-27 with Godot 4.8 on Windows. It uses the existing [lamp](../scenes/props/checkpoint_lamp.tscn) and [Diving Bell pedestal](../scenes/props/diving_bell_pedestal.tscn). The placeholder already grants the ability. Final verification remains due after LT-062 under the [task criteria](../plan.md#L282-L284).

The [layout handoff](LT-064.md) calls for a dry exit and a Bell-only page. The dry gallery slopes down to the pedestal. The optional page is on the dry east bank beyond the submerged arch, beside the chest route. This keeps the existing chest and makes the page readable out of the water. The chest adds a shortcut for this visit only.

## Reproduce the keyboard check

| Action | Result observed |
| --- | --- |
| Enter from the [R4 Floodgate](LT-053.md), then take the left door before pickup. | The player arrived dry at Low Tide and could return without the Bell. |
| Walk or jump past the lamp. Press R before pickup. | CP2 activated on both approaches. Reset returned the player to the lamp with the Bell available. |
| Walk down to the Bell and back up to the door. Pass the pedestal and enter the pool. | The ramp was walkable in both directions before and after pickup. Without the Bell, diving stayed limited near the surface. W and A returned the player to the dry west bank. |
| Return to the pedestal, press E and hold S in the pool. Swim right with D under the book stack. | The player reached the bottom, about 250 pixels below the surface, and passed under the arch. Without the Bell, swimming straight across stopped at the stack. |
| Use W and D to exit on the east bank. Read the [Keeper's page](../scenes/interactables/keeper_page.tscn) with E. Jump onto the stone ledge and press E at the [chest](../scenes/interactables/chest.tscn). | The page stayed collected after reset. A pearl rose into the arch and a wooden bridge extended from the central stack. A second press did not repeat the interaction. |
| Jump left with Right Shift via the two ledges to the top of the stack. Walk across the bridge. Repeat without opening the chest and jump the last gap. | Both routes returned to the west bank without swimming again. The chest and bridge reset when the room reloads. |
| Reset, leave through R4, take the ferry to R2 and reset again. | The Bell stayed collected, both routes remained usable and reset returned the player to CP2. |

The route used simulated keyboard inputs from R4 without granting progress directly. The [Diving Bell traversal test](../scenes/tests/diving_bell_traversal_test.tscn) also passed. After LT-062, repeat the pickup, revisit and reset cases with the final components and confirm that the Bell can only be collected once.
