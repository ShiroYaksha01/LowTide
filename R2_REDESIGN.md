# R2 · Ferry Hall — Hold the load

**Design proposal only · First visit from R1 to R3 · Target 2:00–3:00**

The player needs two steps to reach the gallery. One end of the hoist floats. As it sinks, it lifts the cargo deck on the other end. **How do you keep the deck up when you need the float to rise again?** The answer is hidden in plain sight under the cargo.

## What the measured runs allow

The two measured runs were **0:38 and 0:28**, averaging **0:33**. Reaching two minutes takes another **82 or 92 seconds** respectively. Treat both as full crossings of the [expansion graybox](scripts/tests/expansion_room.gd) from first control in Lower Hall to the R3 boundary. There are no measured splits.

The graybox has a one-use hoist control and a separate tide pool at Dive Lock. This proposal replaces that control. It also stands apart from the [main game's three-winch puzzle](scripts/interactables/hoist_puzzle.gd). The player solves **one** machine in the existing well.

## One well, three different crossings

Keep CP1, the gallery windows, Broken Bridge and the far-side ladder in place. Recess a shallow water channel under the hoist and move the single Lower Hall anchor to its dry west lip. The channel and Dive Lock share the room tide. Keep a dry walk behind the well from the quay to the dive.

The west counterweight is a hollow cargo float. The east deck hangs from the same pulley once hooked. Frame both, the anchor and the first gallery ledge together. Two worn white stripes on the posts show where the tops of the steps need to meet. A hinged iron brace lies flat beneath the east deck. Standing it up pulls a visible cable that arms the catch on the west post. Only then can the float lock on its next rise.

Keep the gallery beyond a normal jump from the raised float alone. From the dry floor, the raised cargo is one step too high. This lets players see why they need both surfaces at once.

| Pass through the well | West float | East deck | What the player can reach |
|---|---|---|---|
| Low on arrival | Pinned down | Resting on the floor stops | The shipping pin at the waterline |
| High after freeing the float | At the first stripe | Still down | The hanging hook above the well |
| Low after hooking the load | Below the first step | At the second stripe | The brace, previously covered by the deck |
| High after bracing the load | Back at the first stripe | Held at the second | Both steps together and the gallery beyond |

## First crossing and timing

Estimates cover reading the visible cues and one successful execution. The two ordinary travel rows share **25–33 s** of the measured route, allowing roughly 3–5 s for the old hoist interaction and approach that this puzzle replaces. That split is an assumption. The table is the entire crossing. Do not add the measured runs again.

| Step | What the player must figure out or do | Estimate |
|---|---|---:|
| 1 · Read the gap | Pass CP1 and look up from the well. Follow the stair-shaped wear marks from the missing first step to the gallery. | 6–8 s |
| 2 · Free the float at Low | Descend the short service steps. Find the pin passing through the float and its guide, then pull it. The float rocks free but sits too low to climb. | 8–12 s |
| 3 · Hook the load at High | Return to the anchor and raise the water. Jump onto the float. Its new height puts the loose hook within reach. Clip it to the cargo sling. The rope straightens over the pulley, but the gallery is still too high. | 12–18 s |
| 4 · Give up the first step | Trace the rope over the wheel. To raise the east deck, step back to the same anchor and lower the water. The float sinks and the cargo rises. The player can now see the folded brace through the opening under the deck. | 8–12 s |
| 5 · Keep the second step | Cross the exposed bottom of the well where the float carried the player earlier. Follow the deck’s load line to the floor hinge and swing the brace upright under the striped beam. Its fork seats around the beam. The load can now stay up with the rope slack. | 12–18 s |
| 6 · Build the stair | Climb back to the anchor and raise the water again. The float rises beside the supported deck. A catch holds the float at its stripe. Jump float → deck → first window. The R3 door lamps light when both steps lock. | 7–11 s |
| 7 · One short fight | On the broad gallery bay, draw one Lamp Moth’s dive away from one Soot Mite’s patrol. Sidestep the dive, slash upward, then finish the mite. One group, ordinary health, no reinforcements. | 6–10 s |
| 8 · Open the way back | Cross the remaining window bays and bridge supports, release the ladder from the far bank and use the R3 door. | 19–25 s |
| **Total with the fight** | **25–33 s retained travel + 47–71 s puzzle + 6–10 s combat** | **78–114 s** |

**The estimate falls short.** With the fight, **1:18–1:54** is **6–42 seconds below** the two-minute floor. Evading the enemies gives a conservative **1:12–1:44** without a combat allowance. The design adds no corridor length, mandatory pauses or extra health. The later Bell return, wrong turns, deaths and retries contribute nothing to these totals.

## What happens when the player experiments

- **High too soon.** The pin holds the float down. Show the taut pin and a submerged ring. The dry anchor remains usable. Lower the water to reach the ring.
- **Raise again without the brace.** The east deck drops as the float rises, covering the brace again. This demonstrates the missing support. Lower the water to expose it again. The hook stays attached.
- **Miss a jump.** Both banks have fixed steps out at either tide. Keep the anchor outside the moving parts and refuse any unsafe change without advancing the puzzle. Leave the gallery catch, bridge landing and ladder approach clear of enemies. No Bell, Dash or Flare is needed.
- **Leave or reset midway.** Keep the pin removal, hook, brace, completed stair, fight clear and ladder release as earned session progress. Rebuild the unsolved positions from the arrival tide. CP1 restores Low, or use the R1 start if missed. A hooked load at Low is already raised. A braced load needs only the final rise.
- **Return after solving.** The brace and catch hold at either tide. A bridge miss leads back to the finished stair. The released ladder links Lower Hall directly to the R3 bank in both directions. Keep R3 departure and ladder release locked until the stair is secured, even if a jump reaches the far bank early.

## GDD review

- **New first-visit requirement — [GDD §§5, 9–11](docs/GDD.md).** R2 currently describes a climb and bridge, with the release-and-raise lesson in R3. This proposal requires a High → Low → High sequence before R3. It moves the first substantial tide lesson into Ferry Hall and makes the hub’s puzzle more involved than Flooded Street’s introduction.
- **New session progress — GDD §§12–14.** Intermediate hoist progress and the ladder need explicit persistence rules. The solved stair stays fixed even as the tide changes. Checkpoint locations and arrival tides stay unchanged.
- **Combat boundary — GDD §§4, 7 and 15 and [MVP M09](docs/MVP_SCOPE.md).** The fight sits on the route, with room to jump past. A mandatory kill would conflict with both documents. Winning never controls the hoist, ladder or exit.
- **Keep the hub connections — GDD §§9–10.** R3 receives the player at Low. Both R4 switches alone open the two-way ferry, unlike the expansion draft’s extra combat conditions. From the dock, reach the anchor and R1 at either tide. Only the Bell plus live High permits departure for R6. Return freely from R6 at High.

For a future timing check, use the same R2 start and stop points for five unassisted first visits. Record the first hook, first reversal, brace, completed stair and R3 exit. Separate fights from evasions and report failed attempts separately. Compare the median clean crossing with 2:00–3:00 before assigning more time to this room.
