# LowTide Game Design Document v0.1

## 1. Document metadata and approval

| Field | Value |
|---|---|
| Task | LT-012 · S0-W2 · P0 |
| Owner | TEK CHANSETHA |
| Estimate | 3 story points · 5 hours primary effort |
| Predecessors | LT-002, LT-003, LT-007 |
| Acceptance criterion | Reviewable GDD reflects agreed MVP. |
| Status | Review draft. The seven-room hybrid is the working design for this document. Formal scope and design approval are pending. |
| Schedule | LT-012 scheduled for December 1, 2026. LT-014 and the Design Reviewed milestone are scheduled for December 4, 2026. |

The MVP scope defines the requirements used in this draft. The hybrid specifies proposed room layouts, connections, and puzzle sequences within those boundaries. LT-002 appears checked in the plan checklist, while the plan narrative and the scope approval record still indicate pending review. Resolve that discrepancy using decision evidence at LT-014. [Project plan](../plan.md) · [MVP scope and approval record](MVP_SCOPE.md) · [Project charter](PROJECT_CHARTER.md)

The [Godot project](../project.godot) opens the [title menu](../scenes/ui/title_menu.tscn). New Game starts in R1. Use the [midterm guide](LT-056.md) for the playable R1–R5 route. The [practice scene](../scenes/tests/animation_test.tscn) remains available for isolated movement and animation checks.

## 2. Game overview

LowTide is a single-player, puzzle-first 2D Metroidvania for Windows, built in Godot. The player explores a flood-damaged district, manipulates the tide to open routes, and acquires a Diving Bell that changes where they can travel. The lighthouse is visible early from Ferry Hall and becomes the destination of the final puzzle.

## 3. Design pillars

- **The tide changes what the player can reach.** Show both the obstacle and enough of the affected geometry for the player to predict the result of operating a control.
- **Returning through a familiar room reveals a new route.** Ferry Hall establishes the blocked underwater entrance before the player earns the shortcut and the Diving Bell.
- **Experimentation is recoverable.** Give the player a legible return path, access to necessary controls, and a checkpoint reset that preserves earned progress.

## 4. MVP scope and exclusions

The working MVP requires movement and jumping, interactions, safe tide switching, environmental puzzles, room transitions, a permanent traversal ability, session persistence, checkpoint recovery, essential feedback, one ending, and tested Windows delivery. The three-checkpoint layout and full lighthouse puzzle apply to the seven-room forecast.

| Contingency | Scope option for review |
|---|---|
| Five rooms | Merge the Archive into the Market and combine the Conduit with the Engine. Simplify the Floodgate, use two checkpoints and a single-switch ending. |
| Three rooms | Combine tutorial and hub, put the Bell with the tide puzzle, and combine underwater access with the ending. Omit the Floodgate, use one checkpoint and a completion trigger. |

Both contingencies preserve tide manipulation, ability acquisition, and a return to an ability-gated route. Realistic water simulation, multiplayer, disk save/load and mandatory combat progression remain excluded. Section 15 covers the optional R4 encounter and Dash in the seven-room design.

The seven-room core forecast is **406 engineering hours**, against **382.5 hours** of conservative engineering capacity and a **318.75-hour** stress budget. The gaps are **23.5 hours** and **87.25 hours**, respectively. These are project forecasts, including inherited effort estimates. LT-014 uses updated owner estimates, actual effort, prototype evidence, and the instructor response or outstanding approval blocker to decide the room count and feasible scope. The 22.5 hours of routine coordination and future unestimated review and weekend promotion work belong to the project plan. [Scope alternatives](scope-alternatives.md) · [Capacity and milestones](../plan.md)

## 5. Core gameplay loop

Explore a room → recognize a blocked route → use a tide control or mechanism → cross newly reachable terrain → unlock a route or gain the Bell → return through a familiar room and advance.

The early game teaches the effect of changing tide. The Market asks the player to combine two tide states across separate actions. The return through Ferry Hall shows how a permanent ability changes traversal. The Engine brings those rules together.

## 6. Player controls and abilities

| Action | Player-facing behavior |
|---|---|
| Move and jump | Traverse dry ground, stairs and gaps. Introduce both actions safely in R1. |
| Interact | Operate a nearby Tide Anchor, lever, or switch, or use a door or pickup. A small glint shows when an object is in reach. |
| Traverse deep water | With the Diving Bell, navigate the underwater route. R5 gives the player a safe place to learn the movement before R6. |
| Reset to checkpoint | Invoke the same recovery path as a hazard or out-of-bounds event using a player-accessible action. |

The room camera stays close to the player so a room is discovered piece by piece. It leads the way they face, and holding W or S while standing still looks up or down. It widens only where a machine or an arena must be read whole: the R2 hoists, R3 crossing, R4 sluice, R5 vault and the Tollkeeper fight.

Practice bindings are A/D for movement, Right Shift for jump (hold longer to jump higher), E for interact, and W/S for vertical swim in the practice pool. Press `/` to attack, or hold W or S while pressing `/` to attack up or down, respectively. R reloads the practice scene and triggers shared checkpoint recovery in the playable R1–R3 rooms. Release key bindings and the player-facing reset presentation are to be verified with the implemented controls and documented for delivery. [Project input map](../project.godot) · [LT-039 and LT-098](../plan.md)

## 7. Gameplay mechanics

These design classifications describe the working scope for this draft. Ticket priorities are defined in the project plan.

| Class | Mechanics |
|---|---|
| **P0 · Working MVP requirements** | Move, jump, interact, change between Low and High Tide at an anchor, use reusable two-position platforms, activate persistent switches, open conditional gates, acquire the Diving Bell, traverse deep water, move between rooms, unlock a permanent bidirectional shortcut, recover at checkpoints, and complete the lighthouse puzzle once. Include session persistence and essential visual and audio cues. |
| **P1 · Compatible design enhancements** | Ferry Hall storytelling and viewpoint, Market layout and landmarks, scripted boat presentation, and visual or audio detail beyond functional cues. Deterministic, predefined crate positions can support the Market layout using the required tide platform behavior. |
| **P2 · Optional mechanics** | Independently pushable boxes or crates, collectible/installable brass handle, local Tide Sigil, extra chest interactions, boat-hook interaction, or water-driven crate movement. |
| **Optional combat** | The existing encounters, health and Lantern Dash are optional under the [Sprint 2 PM decision](MVP_SCOPE.md#sprint-2-combat-decision). Further expansion requires separate review. |

## 8. Hybrid world map

**Canonical route** · R1 → R2 → R3 → R4 → R5 (acquire Diving Bell) → R4 → R2 → R6 → R7 → Ending.

```mermaid
flowchart LR
    R1["R1 Shallows Tutorial"] <--> R2["R2 Ferry Hall"]
    R2 <-->|"Upper gallery"| R3["R3 Flooded Street"]
    R3 -->|"Released log + High Tide crossing"| R4["R4 Sunken Market"]
    R4 -->|"Safe return to raised log"| R3
    R4 <-->|"Both R4 locks"| R5["R5 Sunken Archive · Diving Bell"]
    R4 <-->|"Permanent shortcut after both R4 locks"| R2
    R2 -->|"Diving Bell + High Tide in R2"| R6["R6 Drowned Conduit"]
    R6 -->|"Safe High Tide arrival"| R2
    R6 <-->|"Underwater passage"| R7["R7 Lighthouse Engine"]
    R7 -->|"All three mechanisms + completion interaction"| Ending["Relight the lighthouse once"]
```

## 9. Directional room connections

Arrival tides and landing locations are proposed graybox targets. Evaluate a departure requirement in the source room before applying the destination's `entry_tide`. Each listed room door has a physically reachable counterpart given the conditions shown.

| Direction | Departure condition | Arrival tide and safe landing |
|---|---|---|
| R1 → R2 | Reach the tutorial exit | Low · Ferry Hall lower entrance near CP1 and the climb. |
| R2 → R1 | Reach the tutorial doorway | Low · dry tutorial exit landing. |
| R2 → R3 | Traverse the upper gallery and bridge | Low · upper entrance with stairs to the workshop and access to the Tide Anchor. |
| R3 → R2 | Reach the Ferry Hall doorway | Low · upper gallery on the safe side of the bridge gap, with a descent to the hub. |
| R3 → R4 | Release the log and cross via the High Tide position | Low · Market entrance with a dry route to SW1 and the sluice. |
| R4 → R3 | Reach the Market exit to Flooded Street | High · elevated east landing. The released log is raised. A safe descent leads to the workshop stairs and the west-side anchor if the crossing is missed. |
| R4 → R5 | Both R4 locks active | Low · dry Archive entrance with access to the pedestal and return doorway. |
| R5 → R4 | Both R4 locks active, as established on entry | Low · dry market-side Floodgate landing with a route to the dock and the sluice. |
| R4 → R2 | Both R4 locks active | Low · Ferry Hall return dock with steps to the hub and a reachable anchor. |
| R2 → R4 | Both R4 locks active | Low · Market dock with dry access to the Floodgate and the sluice. |
| R2 → R6 | Diving Bell owned and current tide in R2 is High | High · safe Conduit entrance landing near CP3 and the return exit. |
| R6 → R2 | Reach the return exit. Entry conditions are checked only on the R2 departure. | High · safe Ferry Hall landing with a route to the hub and its anchor. |
| R6 → R7 | Traverse the Bell-accessible underwater passage | Low · safe Engine approach with access to the return and anchor. |
| R7 → R6 | Reach the return exit before completion | High · safe Conduit landing with a route to the R2 exit. |

## 10. Individual room designs

### R1 · Shallows Tutorial

Teach horizontal movement, jumping, and basic interaction with a short, safe path. Give missed practice jumps stable ground for a retry. The player can reach the Ferry Hall exit after using the basic actions. R1 has the initial recovery spawn. The route uses environmental navigation throughout.

### R2 · Ferry Hall

Use Toek's lower entrance, broken stone platforms, upper gallery, lighthouse viewpoint, broken bridge, lamp, and return dock. Propose CP1 on the lower floor. The first visit shows the deep-water passage and why it is blocked. The upper climb and bridge lead to R3; a missed bridge jump lands on the lower floor near the climb. On return with the Bell, use the accessible Tide Anchor if the player arrives at Low Tide. Show which requirement still blocks R6. Both tide states must allow access from the dock to the anchor and from the hub to the normal room exits.

### R3 · Flooded Street

Teach the tide puzzle in Toek's workshop and basin. The Low Tide entry exposes the lower workshop, stairs, and maintenance chest. The upper control and elevated exit make the intended crossing visible. Use a release lever to free the log, then raise the tide at the nearby Tide Anchor. The log moves to its raised position so the player can cross to R4. The Low Tide position leaves it below the crossing. The box, brass handle, and socket are optional variations on the release interaction.

The repeatable R3 playtest procedure and observation template are in [LT-024](LT-024.md).

The return from R4 lands on the east ledge at High Tide. The release flag persists from the initial crossing, so the log is already raised. Cross it back to the west walkway and the R2 door. A missed crossing must offer a dry landing or catch ledge leading down to the workshop stairs, back to the west walkway and anchor. The same recovery route lets the player leave the east side if the log is lowered. Graybox validation under LT-020, LT-037, and LT-042 must prove the reverse jump, catch ledge, stair clearance at both waterlines, and anchor access. Keep the east-side recovery descent from providing an early climb to the R4 exit before the required puzzle.

### R4 · Sunken Market

Show the inaccessible cashier chest from the entrance. At Low Tide, take the lower walkway through the Fish Auction Hall and activate SW1. Use the **sluice lever as a standard Tide Anchor** to raise the water. The wooden fish crate is the required reusable two-position tide platform. Its High Tide position lets the player climb to the auction balcony, cross the broken upper catwalk, and reach the cashier's roof hatch. Activate SW2 in the booth at High Tide.

Both switches together permanently open the Floodgate to R5 and the bidirectional R2 shortcut. Either switch can persist on its own. The gate and shortcut stay open after subsequent tide changes. If the player misses the crate or leaves the booth early, the balcony and booth must have a safe descent to the walkway and sluice. If the sluice returns the room to Low Tide, the player can raise it again with completed switches intact.

Use ordinary dock transitions in both directions. A scripted R4-to-R2 boat ride can present the same transition using the same landing. The reverse transition from R2 remains usable when animation is disabled. Returning to R2 before collecting the Bell leaves the way back through the dock and Floodgate open. The required crossing uses the predefined platform positions. Independent crate manipulation, water-driven movement, a local Tide Sigil, boat-hook actions, and any enemy encounter are optional or conditional.

### R5 · Sunken Archive

Place the Diving Bell on a readable pedestal near CP2. The pickup grants the only traversal ability required for progression. Provide a short underwater demonstration with a safe exit back to dry ground. The dry doorway to R4 is reachable before and after collecting the Bell. Returning through R4 and the dock lets the player apply the new ability to the passage seen in Ferry Hall. On respawn or revisit, reflect Bell ownership and keep the return route available.

### R6 · Drowned Conduit

Begin at a safe landing near proposed CP3. Introduce deeper underwater passages, readable hazards, and environmental mechanisms using the Bell. Keep the approach to R7 navigable from the entrance and checkpoint. Provide a reachable R2 return from each valid landing. Preserve the dry or safe-depth landing in R2 at High Tide. Hazards and reset use the active checkpoint. R6 introduces no additional permanent ability.

| Diving Bell | Current tide in R2 | R2 → R6 |
|---|---|---|
| Unowned | Low | Blocked |
| Unowned | High | Blocked |
| Owned | Low | Blocked |
| Owned | High | Allowed |

### R7 · Lighthouse Engine

Give the player a safe approach to the Engine, a visible blocked completion interaction, and a reachable anchor. The proposed mechanisms use Low Tide exploration, High Tide platforming, and a Bell-accessible route. Preserve the return to R6 during the puzzle. Keep a route back to the anchor and the return exit from every switch area at its usable tide. Check the full reachability rule in section 16 before accepting the graybox.

## 11. Puzzle progression and recovery

- **R3:** release → raise → cross. On re-entry the release remains set and the log is reconstructed from the arrival tide. A missed jump allows a retry via the west walkway or checkpoint reset.
- **R4:** activate the Low Tide switch → raise the tide → use the crate crossing and activate the High Tide switch. Either flag can be earned first if the player reaches its mechanism. A return or reset keeps that flag. Both flags permanently open both routes.
- **R5 and R6:** gain the Bell and return through the Market to Ferry Hall. Only the last entrance condition requires High Tide in R2. The R6 exit remains available without repeating the entrance check.
- **R7:** activate the three mechanisms and use the Engine. Changing tides or visiting another room preserves each completed mechanism. At each incomplete stage the player can switch tide as needed, continue, retreat to R6, or reset.

Required puzzles must be solvable with optional mechanics disabled. If a future variant uses a carried item, its approved design must restore access to that item after leaving or resetting mid-puzzle. Detailed solutions, recovery acceptance, and graybox tests belong to LT-013 and LT-045.

## 12. Tide system rules

There is one current tide, Low or High, for the loaded room. Tide Anchors toggle it. The Market sluice uses the same contract. Platforms and water geometry use their configured positions for the active state. R3's platform is raised only at High Tide after release. R4's required crate uses its two configured tide positions. Changes must carry riders safely and refuse unsafe shifts that would trap or overlap the player. Refused changes preserve the current state and give feedback.

A room arrival sets the tide to the destination spawn's `entry_tide` before the player regains control. Respawn applies the active checkpoint's entry tide. The arriving scene reconstructs puzzle geometry, collision, and visual state from the resulting tide and session progress. Every arrival must leave a reachable exit and any anchor required to proceed. [LT-007 tide, transition, and state rules](STATE_MODEL.md)

## 13. Persistent world state

| LT-007 identifier or state | Design meaning |
|---|---|
| `R3_LEVER_RELEASED` | The log is released for this session. Its position is derived from this flag and the current tide. |
| `R4_SWITCH_LOW`, `R4_SWITCH_HIGH` | Independent permanent switches. Their conjunction determines both Floodgate completion and shortcut availability. |
| `DIVING_BELL` | Permanent session ability. R2 departure for R6 additionally requires the current tide to be High. |
| `R4_TOLLKEEPER_DEFEATED`, `LANTERN_DASH` | Defeating the optional boss grants Dash for the session. Neither state controls the Floodgate or ferry. |
| `R7_SWITCH_A`, `R7_SWITCH_B`, `R7_SWITCH_C` | Independent permanent Engine mechanisms. Their conjunction enables the completion interaction. |
| `ENDING_TRIGGERED` | Records that the ending has fired during this session. |
| Active checkpoint | Retains the last activated room and spawn selection. |

Flags, abilities, and the active checkpoint survive room changes and recovery. Current room, tide, player position, moving object positions, contact with hazards, and arrival conditions are temporary. A new game clears session progress and starts in R1 at Low Tide. Quitting ends the session. Reuse LT-007 identifiers and derive gate availability from the underlying conditions. Shared interfaces and signal behavior belong to LT-017 and LT-018. [State model](STATE_MODEL.md)

## 14. Checkpoint and respawn behavior

Use touch-activated lamps as the proposed default, pending review of LT-007's open interaction decision. Make the active lamp identifiable. A hazard, out-of-bounds fall, or player reset returns to the active checkpoint at its configured tide. Before any lamp is activated, use the R1 start. Test that each spawn gives the player stable footing and a route onward.

| Spawn | Proposed integration | Evidence required |
|---|---|---|
| R1 start | Low · safe tutorial start | Verify initial start and recovery before any lamp activation. |
| CP1 · R2 | Low · lower Ferry Hall lamp landing | Verify activation and recovery with a safe route to the upper gallery, anchor, and unlocked paths. |
| CP2 · R5 | Low · dry Archive landing near the pedestal | Verify recovery before and after acquiring the Bell, including the return to R4. |
| CP3 · R6 | High · safe Conduit entrance landing | LT-062 can verify checkpoint selection, tide, and recovery in a fixture. LT-073 must verify the real room landing and the paths to the R2 return and R7. Fixture results and room integration are separate evidence. |

## 15. Combat scope

On 2026-12-27 the PM approved keeping the [existing combat systems](COMBAT_DESIGN.md) optional. The player can take the auction stairs while the Tollkeeper is alive. Defeating it unlocks Lantern Dash (`.`). The tutorial, puzzles, traversal gates and ending must remain accessible without winning a fight or using Dash.

R4 has no checkpoint. Defeat and reset use the same recovery path. Before CP2, return to CP1 in Ferry Hall or to the R1 start if CP1 was missed. After touching CP2, return to the Archive until another lamp is activated. See [LT-018](LT-018.md#6-checkpoint-positions) and the [decision record](MVP_SCOPE.md#sprint-2-combat-decision).

## 16. Final puzzle and ending

| Mechanism | Proposed requirement |
|---|---|
| SW1 · `R7_SWITCH_A` | Explore the lower route at Low Tide. |
| SW2 · `R7_SWITCH_B` | Reach an upper mechanism by High Tide platforming. |
| SW3 · `R7_SWITCH_C` | Use the Diving Bell in the submerged route. Provide access at either tide or a safe route to the anchor to reach the usable state. |

For any incomplete combination, each unactivated switch must remain reachable at its required tide, with a safe path to an anchor wherever a tide change is needed. Activating a switch preserves the routes to the remaining switches and the return exit. The R6 return is available at either tide before completion. Confirm the exact switch placement, clearances, and access order in LT-072 and LT-074.

The Engine becomes usable when all three flags are set. The completion interaction sets `ENDING_TRIGGERED` and relights the lighthouse once per session. Repeated use or re-entry preserves the completed result without replaying the ending. The Engine's locked, ready, and completed states must be distinguishable. [Ending requirements](REQUIREMENTS.md) · [State model](STATE_MODEL.md)

## 17. Visual and audio feedback

Show the current tide with a label or distinct symbol and visible waterline. Use readable silhouettes and light for anchors, switches, hazards, and gates, with no permanent written directions in the rooms ([STORY.md](STORY.md), Look). At the R2 and R4 docks and tide mechanisms, show a single nearby HUD prompt for the available action and binding, missing locks, required tide or moving water. Hide it out of reach. Show the R2 requirements on the blocked passage, clearly mark both R4 switches and the open shortcut, identify the active lamp, and show Bell acquisition and the Engine's result. Use shape or motion alongside color when feedback communicates a required state.

Provide short functional cues for tide success or refusal, pickup, gate unlock, and ending. Keep the audiovisual feedback consistent with collision and available actions. Expanded sound, decoration, animation, and conditional health presentation remain subject to capacity. [Functional cues and delivery requirements](MVP_SCOPE.md) · [LT-003 requirements](REQUIREMENTS.md)

## 18. Open Design Decisions

| Decision for review | Working choice and trade-off |
|---|---|
| World graph and approval record | Adopt the hybrid graph in this draft. LT-008 and LT-009 route the player from the Market to R2 with the Tide Sigil, then through an R2 gate to R5, with the Bell obtained in R6. The hybrid retains the visible blocked route and return dock, makes the Bell an R5 pickup reached from R4, and gives R2 the Bell-and-High-Tide route to R6. LT-008's guardian and tutorial combat are outside the required route. Resolve the graph reference in FR-12 and record which scope is approved. |
| R3 interaction and reverse geometry | Use the release lever. Review the box/handle variant only if its recovery and effort are demonstrated. Validate the High Tide east landing and reverse catch route using actual jump distances and both waterlines. |
| Market platform and shortcut presentation | Use the anchor-driven crate and ordinary bidirectional transitions. Optional manipulation and boat animation add collision, interruption, and recovery cases and need an estimate before commitment. |
| R2 departure rules | LT-007's generic gate example reads flags and abilities. Apply the live High Tide requirement to the R2 entrance under LT-071. Keep the R6 return independent of the entry predicate. Confirm that the entrance feedback updates when the tide changes. |
| Arrival tide, checkpoint activation, and CP3 evidence | Use the spawn tides in section 9, propose touch activation, and verify CP3 in the LT-062 fixture before LT-073 checks its placement. Review whether the change in water level across rooms is clear to the player. |
| R7 assignments and reachability | Use the switch themes in section 16 and validate all incomplete combinations. Adjust geometry or approach order if access to the anchor, remaining mechanisms, or return is blocked. |
| Scope and capacity | At LT-014, use measured team estimates and prototype results to decide the room count and optional work. The draft assumes the seven-room sequence for evaluation. |

Use Toek's illustrations for layout and environmental storytelling. The map and dock annotations depict a one-way boat and Sigil gate, and the workshop drawing shows the optional box-and-handle variation. Follow sections 8–10 for the proposed progression. [Original world graph](LT-008.md) · [R2/R3 geometry and routes](LT-009.md) · [Original R1–R5 map](<Images/R1-R5 map.png>) · [R2 diagram](Images/R2.png) · [R2 sketch](Images/R2_sketch.png) · [R3 tide diagram](Images/R3.png) · [R3 sketch](Images/R3_sketch.png)

## 19. Backlog traceability

| Design area | Scope and LT-003 references | Existing tasks and review impact |
|---|---|---|
| Connected world and tutorial | M01–M02 · FR-01, FR-12, FR-22 · US-01/02/08 | LT-008/009 review adjacency and retained geometry. LT-019/020 place the hub and workshop routes. LT-030/031 and LT-084 carry the tutorial and world integration. |
| Tide and R3 platform | M03–M05 · FR-04–10 · US-03/04/06/07 | LT-007/017 retain existing state contracts. LT-028/037 cover the anchor, release and safe platform. LT-013/042 cover the paper solution and physical recovery. |
| R4 locks, R5 pickup and shortcut | M05–M07 · FR-08, FR-10–14 · US-07–10 | LT-045/052 clarify switch reachability at both tides. LT-050/051/061 retain independent flags and permanent gates. LT-063 verifies both dock directions. LT-064 defines the Archive and its dry return. |
| Entry, recovery and underwater route | M06–M08 · FR-02/03, FR-13–18 · US-08/09/11–15 | LT-018/039/040 own safe spawn and recovery behavior. LT-062 checks checkpoint behavior, including a CP3 fixture. LT-071 checks the live source tide and Bell predicate for entry and safe return. LT-073 validates CP3 placement and underwater connectivity. |
| Conditional combat and essential feedback | M09–M10 · FR-19/20, FR-23–26 · US-05/16/21 | LT-033/044/055/066/087/097 cover cues. LT-069/076/080 remain conditional. |
| Ending and Windows delivery | M11–M12 · FR-21/22, NFR-01/02 · US-17/18 | LT-072/074/082 cover the final puzzle and once-only ending. LT-057/067 track route milestones, LT-083/085/095 check recovery and complete traversal, and LT-098/099 cover instructions and final Windows build. |

Use the existing predecessor chain for the hybrid baseline. Optional box/handle work could increase effort under LT-020/028, independent crate behavior under LT-037/052, and scripted boat animation under LT-063. Formal scope changes, extra effort, or a dependency change are decisions for LT-014 and the existing change process. Preserve the current December 31 R1–R5 build evidence, January 8 graybox evidence, January 15 feature freeze, January 22 release candidate, and January 23 submission target against the provisional January 24 deadline. [Backlog, dependencies, and milestones](../plan.md)

## 20. LT-012 acceptance checklist

> Reviewable GDD reflects agreed MVP.

- [x] Overview, loop, rules, scope, room progression, and recovery are reviewable in the draft.
- [x] The paper route reaches the ending without optional mechanics. Taking the shortcut before the Bell still permits R2 → R4 → R5.
- [x] The written R4 gate, R6 entry and return, R3 reverse crossing, checkpoint recovery, and repeat-ending rules each have a defined result. Geometry assumptions are identified for graybox verification.
- [x] Draft requirements, implemented prototype evidence, scope discrepancies, and open decisions are identified.
- [ ] Record independent review and the agreed MVP evidence or outstanding approval blocker through the project process. Document readiness and formal design approval are distinct review outcomes.

The paper walkthrough used the directional connection table and assumed reachable anchors, safe spawn placement, and the prescribed recovery paths. Starting in R1, proceed through R2 to R3 at Low Tide, release and raise the log, enter R4 at Low Tide, activate SW1, raise the crate to reach SW2, and enter R5. Return with the Bell via R4 and the dock, raise R2 to High Tide, enter R6, and complete R7. Check departure against the R6 table and verify that returning from R6 assigns High Tide in R2. Reset at partial completion preserves switch or pickup progress and reapplies the checkpoint tide. Collision, jump distances, actual return landings, and reachability of all R7 mechanisms still require graybox evidence under LT-013, LT-018, LT-045, LT-071, LT-073, LT-074, and LT-085.

## 21. Related repository documents

- Project overview, governance, and scheduling. [README](../README.md) · [Project plan](../plan.md) · [Charter](PROJECT_CHARTER.md) · [Team working agreement](team-working-agreement.md)
- Scope boundaries and room-count options. [MVP scope](MVP_SCOPE.md) · [Scope alternatives](scope-alternatives.md)
- LT-003 player and project requirements. [Requirements](REQUIREMENTS.md) · [User stories](USER_STORIES.md) · [Project proposal](PROJECT_PROPOSAL.md)
- LT-007 interaction and session state, and Toek's original design references. [State model](STATE_MODEL.md) · [LT-008 world graph](LT-008.md) · [LT-009 room geometry](LT-009.md)
