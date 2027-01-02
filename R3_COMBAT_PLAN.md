# R3 · Flooded Street combat plan

**Proposal only · First visit from R2 to R4 · Target 3:00–4:00**

Keep the [A–I graybox](scripts/tests/r3_expansion_graybox.gd) footprint. Fight across a flat workshop, climb through a mill under attack, then use the raised log to take the Market approach. The only puzzle earns a faster return. All three fights require a clear on the first visit.

This replaces the [expansion draft’s](EXPANSION_PLAN.md) ten-minute R3 target for this proposal. The graybox has a working anchor, log and west bolt. The winch, lamp and doors are markers. Encounters, retry behavior, rewards and progression checks below are proposed.

## First crossing

| Route | What the player does | First successful pass |
|---|---|---:|
| A → B → C | Spot the basin above, follow the drain steps under the hanging wall and descend to the workshop floor. | 12–18 s |
| 1 · C, Low | Learn when to close distance and when to jump a charge. The clear opens D. | 24–34 s |
| D → E | Take the direct line across the service shelves to the mill. Skip the chest. | 8–12 s |
| 2 · E, Low | Choose a safe landing while fighting above and below. The clear frees the log. | 22–32 s |
| E → F | Climb the alternating spillway planks. Use the west anchor once and see the loose log rise. | 16–24 s |
| 3 · G → H → I, High | Fight across the raised deck, then separate a diving threat from a charging one. Includes crossing and staging jumps. | 38–54 s |
| I → R4 | Climb the last switchback to the lit Market door. Depart at High and arrive at Low. | 7–10 s |
| **Required total** | **84–120 s fighting and crossing under attack, 43–64 s elsewhere** | **127–184 s (2:07–3:04)** |

**Likely short.** Only the upper end reaches three minutes. The low estimate misses by 53 seconds and the midpoint by about 25 seconds. These are planning estimates, with no measured R3 combat run. The 0:38 and 0:28 runs were for R2. They caution against budgeting a minute per screen, but cannot establish R3 pace.

## Three fights

Use the existing [Soot Mite](scripts/enemies/soot_mite.gd) (two slashes), [Lamp Moth](scripts/enemies/lamp_moth.gd) (one) and [Drowned Sentry](scripts/enemies/drowned_sentry.gd) (four during recovery). Keep their health, damage and tells. Start the next wave on clear, with enemies visible and away from the player. No timers, extra patrols or required Flare, Dash or Bell.

### 1 · Workshop floor — read the opening

**Retry at C, Low.** Mark the dry landing under the drain steps before the player enters the flat lane. Keep the west exit to D beyond the fight.

1. **Two mites, 6–10 s.** Start them on opposite sides of the open floor. Back toward one patrol limit, stun the nearer mite and finish it before turning. Leave room to jump out of the pinch.
2. **One sentry, 10–14 s.** Approach on level ground to draw the charge. A clang signals a blocked slash. Jump past the helmet, turn and attack the exposed heart during the 1.4-second recovery.
3. **One sentry and one mite, 8–10 s.** Place the mite near the end of the charge lane. Clear that landing first or jump back across the sentry to punish from the other side.

### 2 · Mill race — choose where to land

**Retry at the D/E boundary, Low.** Keep the last service shelf clear. Use E’s continuous floor and low planks. The tide pool is confined to G, so changing tide would have no effect here.

1. **One moth and two mites, 10–14 s.** Mites patrol separate stretches of floor. Draw the moth’s shiver on a low plank, move off its dive line, then slash down into the clear end of a patrol. The floor catches missed jumps.
2. **Two moths and one mite, 12–18 s.** Offset the moths horizontally and vertically so the player can approach one at a time. The mite occupies the floor below the climb. Step down to draw a dive away from the next plank or attack upward before ascending. Keep both moths reachable from the low shelves.

The last kill drops the shackle on the chain traced through D. Show the loose log still sitting low. Open the climb to F immediately.

### 3 · Basin to Market stair — choose when to commit

**Retry on the fixed west bank of G, High**, after the anchor and before the first gap. Only start with the log raised and settled. Keep a walk back to F.

1. **Two moths, 10–15 s.** One hovers over the west half of the raised log, the other near the east bank. Use the 204 px deck between the two 170 px gaps as a place to stand and bait the second dive. Attack upward or step aside before jumping. At Low the deck sits below the crossing. No ground patrols on the log.
2. **One moth and one mite, 10–14 s.** The moth covers H’s second loading stage. Bait it from the first. The mite patrols the broad foot of I, leaving the arrival edge clear. Advance once both are down.
3. **One sentry and one moth, 18–25 s.** Keep the charge entirely on I’s broad lower landing. Use the first switchback plank to draw the moth above the charge lane, then drop to floor level to trigger the sentry. Staying high avoids the charge but gives no opening. Clear both to light the door.

## Gate changes and one optional puzzle

| Existing gate or action | Proposed role |
|---|---|
| [Playable workshop](scripts/rooms/r3_flooded_street.gd) box, maintenance chest, brass handle and [socket](scripts/interactables/r3_tide_socket.gd) | Move the chest and handle to the side path. Use D’s existing shelves in place of the box. Move the socket function to the shortcut bolt. The anchor works without the handle. |
| Draft C grille and D chain winch | Keep C’s clear gate. Remove the manual winch and its gate into E. Fight 2 grants the persistent release independently of the handle. |
| F west bolt | Side reward only. Never blocks the climb, anchor, log or Market. |
| F anchor and G rising platform | Keep one visible traversal action. Raise at F and cross at High after release. Retain safe refusal if the log path is obstructed. |
| I Market door | Keep release and settled High. Add all three session clears. Jumping past a trigger cannot open the door. |

**Optional puzzle · D to F · 12–20 s extra.** From D’s high shelf, spot the maintenance chest below through the gap between supports. Work out which side to drop down, use the lower planks to reach the chest, then climb back to the direct line with the brass handle. Match its square end to the empty socket on the west face of F’s bolt. Fit and turn it to open **F ↔ A for the session**. A player who falls from H to B outside combat can now return via A directly to the anchor, skipping the workshop and mill climb. The same shortcut helps on later visits. Keep the handle through defeat or departure. A missed chest remains reachable from F by descending the stair.

## Retry and return rules

Record each local retry before the player starts that fight. On defeat, arena fall or manual reset during an attempt, remove that fight’s enemies and return to its marked point at the listed tide. Restart from wave one only on interaction. Allow retreat without aggro. A fall to H’s catch during fight 3 uses the G retry. Outside combat the catch still leads to B and A.

Keep earlier victories, release, handle and shortcut independently through recovery and travel. Award the clear and its unlock together even on a simultaneous knockout. Local retries expire on clear or retreat and never replace CP1–CP3. Outside attempts use normal checkpoint recovery, including R1 if CP1 was missed.

Return from R4 at I at High with no repeat fights. Cross west or drop from H to B. With the bolt shut or the log lowered, B still leads back to A and the lower route to F remains open.

## Scope conflicts and timing check

- **[GDD](docs/GDD.md) §§2, 4–5, 7, 9–11 and 15.** Combat becomes the main loop and three victories gate progress. The GDD protects a combat-free route and teaches manual release → raise → cross. The release now comes from a fight. High traversal and both arrival tides stay.
- **[MVP scope](docs/MVP_SCOPE.md) §§1–5, M05 and M09.** Mandatory wins contradict the PM’s optional-combat decisions. Moving the lever puzzle off the required route changes the Rising Platform outcome protected in every room-count option. Keeping the platform alone does not preserve that requirement.
- **GDD §§12–14 and MVP M06/M08.** Three local retries override active-checkpoint recovery during fights. Session clears and the shortcut also need persistence beyond the graybox. These changes need scope review under MVP §8 before implementation.

For a future timing check, time five unassisted first visits from control at A to using the R4 door. Split at each retry point and victory. Report the median required time alongside raw elapsed time, incomplete runs and hints. Separate side trips, failed attempts, repeated travel, loading and idle time. Check a no-handle clear and both returns. If the median stays below 3:00, report the gap. Do not count retries or the puzzle toward the target.
