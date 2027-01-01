# LowTide · 60-minute combat expansion

**Proposal · pending approval** — Target a first-time player reaching the lighthouse ending in **60 minutes of required play**. Start with one ten-minute test in Flooded Street. Each room becomes a connected zone. A screen is a playable camera view with a distinct decision, fight or traversal problem. Screen labels below describe layout, without prescribing Godot scenes.

**Unvalidated timing targets · pending approval** — Every screen time, zone subtotal, return leg and cumulative split is a planning allowance. The 60-minute total is arithmetic. First-time player runs must establish the actual pace. Times in the route tables use minutes and seconds.

The [GDD](docs/GDD.md) supplies the tide puzzles, Bell route and ending. The [MVP scope](docs/MVP_SCOPE.md) keeps combat optional and excludes additional bosses. This proposal builds on the [combat map draft](MAP_DRAFT.md), uses the [combat design](docs/COMBAT_DESIGN.md) for enemy behavior and the Snuffer, and applies the [level design rules](docs/LEVEL_DESIGN.md) to all seven zones. All new layouts, encounters, gates, timing targets, retry rules and assignments below need approval.

## R3 · Flooded Street · test slice first · 10:00

**What to learn** — Can a new player read a sentry’s opening, understand why the log is chained and use the tide to cross without a hint? R3 tests the transition from a sealed fight to a puzzle. It uses existing enemy types and requires neither Dash nor the Diving Bell.

```mermaid
flowchart LR
    Hub["R2 gallery"] <--> A["A · Street overlook"]
    A <--> B["B · Drain steps"]
    B <--> C["C · Workshop arena"]
    C <-->|Clear| D["D · Chain winch"]
    D <--> E["E · Mill race"]
    E <--> F["F · West anchor"]
    F <--> G["G · Log basin"]
    G <-->|Released + High| H["H · East staging"]
    H <--> I["I · Market stair"]
    I -->|Clear + release + High| Market["R4 · Low arrival"]
    Market -->|High arrival| I
    F <-->|Unbolt from F| A
    H -->|Catch ledge| B
```

| Screen | Required challenge and visible result | Enemies | Target (unvalidated) |
|---|---|---|---:|
| A · Street overlook | Descend through broken shopfronts. Use the view through the arch to identify the chained log, opposite door and west control. | None | 1:00 |
| B · Drain steps | Cross the staggered drain covers, then take the lower stair beneath the blocked upper path. A dry landing shows the workshop lamp and the stair back. | One patrolling Soot Mite to cross or evade | 1:00 |
| C · Workshop arena | Commit at the lamp. Clear two Soot Mites from opposite ends, then jump one Drowned Sentry’s charge and slash during its recovery. The winch grille lifts. | Two mites, then one sentry | 1:15 |
| D · Chain winch | Follow the chain over supported shelves to the release lever. Pull it and watch the shackle fall while the loose log stays below the crossing. The open shackle frees the way into E. | None | 1:00 |
| E · Mill race | Cross low service ledges under the mill, bait a dive away from the landing and climb the spillway back toward the west control. | Lamp Moth | 1:15 |
| F · West anchor | Climb the counterweighted west stair, release its upper landing to connect A, then use the exposed anchor. At High, return across the floating lower deck to the log. | None | 1:30 |
| G · Log basin | Descend to the new waterline, transfer from fixed posts onto the raised log and jump to the east lip. | None on the takeoff or landing | 1:00 |
| H · East staging | Climb braced loading stages under a moth’s dive. A missed jump drops to the drain stair, clear of enemy patrols. | Lamp Moth | 1:00 |
| I · Market stair | Pass a charging sentry on the final switchback. Read the lit Market doorway and leave at High. Arrive in R4 at Low. | Drowned Sentry | 1:00 |
| **R3 total** | **First crossing from R2 to R4** | | **10:00** |

**Lamp and shortcut.** Put a temporary retry lamp on the dry west lip of C at Low. A lost fight returns there with the way to B open. After the win, the lever stays accessible. Releasing the F ↔ A landing from F creates a permanent route from the R2 entrance to the anchor. A fall from H lands on a separate shelf at B with a stair to A. The descent cannot be climbed from B. On return from R4, I arrives at High. Cross the raised log west or use the catch route, even if the log lowers.

**Build and test order if approved**

1. **Prove the geometry.** Graybox A–I and both external landings. Follow the chain from A to D. Test B’s stair, the west control, every miss and both waterlines with normal jumps. Check that A cannot open F early and that standing in the raft’s path safely refuses a change.
2. **Prove the fight and its reward.** Add the existing enemies, seal, local lamp and visible winch release. Test defeat and manual reset in both waves, a simultaneous last hit, missed CP1, and retreat to R2. Reset after the clear, after release and after opening the shortcut. Each earned change survives independently.
3. **Time five first-time players.** Give everyone the same movement and basic slash introduction as R1–R2. Start timing when control begins at A and stop at the R4 door. Record screen splits, first sight of the log, first successful sentry punish, wrong turns, hints, falls and retries. Ask players what raised the log after the run.
4. **Decision to expand.** Proposed acceptance is at least four of five unassisted clears, a median of 9–11 minutes of required play, and zero unresolved traps, bypasses or lost clears in either direction. If C takes seconds or F is obvious, replace excess budget with a distinct playable problem and retest. If players stall, fix the cue or route. Recheck the return with Dash before approving the remaining zones.

### R3 slice only · preliminary effort estimate · pending approval

Allow **24–36 person-hours** for a playable A–I graybox and one evaluation round. This is a bottom-up estimate of team labor. The ten-minute target describes player time. Proposed owners need to confirm hours and availability before scheduling.

| Work limited to Flooded Street | Proposed lead | Person-hours |
|---|---|---:|
| Lay out nine views, both external landings, the H → B catch and F ↔ A shortcut | TAK TOEK | 6–9 |
| Stage the two workshop waves and patrols using existing enemies. Handle the seal and encounter restart. | SOK SANA | 4–6 |
| Connect local retry, session clears, release, tide, shortcut and R4 departure checks | SRENG SOPHEAKANHA | 4–6 |
| Make the chain, winch, lamp and tide states readable with existing assets | TEK CHANSETHA | 2–3 |
| Check jumps, both waterlines, reset, reverse travel and Dash bypasses independently | TANG NAKRY | 3–5 |
| Observe five first runs, review splits, make one tuning pass and recheck affected paths | SRENG SOPHEAKANHA with the relevant owners | 5–7 |
| **Total for R3** | **Combined team effort** | **24–36** |

Assume the existing movement, enemies, tide platform, room transitions and checkpoint system can be reused, with five testers available. The range covers local integration and minor fixes. New combat systems, production art, recruiting time, further test rounds and work in other zones are excluded. Re-estimate if the retry rules require a wider checkpoint redesign.

## Route and timing

**R1 → R2 gallery → R3 → R4 → R5 → R4 dock → R2 dive → R6 → R7 → lighthouse**

| Zone | First visit | Required return | Total | Cumulative time at first departure |
|---|---:|---:|---:|---:|
| R1 Shallows Tutorial | 4:00 | — | 4:00 | 4:00 |
| R2 Ferry Hall | 4:30 | 1:30 | 6:00 | 8:30 |
| R3 Flooded Street | 10:00 | — | 10:00 | 18:30 |
| R4 Sunken Market | 12:15 | 0:45 | 13:00 | 30:45 |
| R5 Sunken Archive | 6:00 | — | 6:00 | 36:45 |
| R6 Drowned Graveyard | 12:00 | — | 12:00 | 51:00 |
| R7 Lighthouse Engine | 9:00 | — | 9:00 | 60:00 |
| **Total** | **57:45** | **2:15** | **60:00** | |

R5 → R4 → R2 puts the player at the R6 entrance at **39:00**. Arrows in the following screen lists show the intended first route. Outside sealed encounters, routes support retreat unless a drop has a separate recovery path. Only enemies named in clear conditions have to die. Elsewhere the time covers navigating the threat even if the player never attacks it.

## R1 · Shallows Tutorial · 4:00

**Screens** — Strand ↔ Broken Pier ↔ Lamp Walk ↔ Gatehouse → R2.

| Screen | Required challenge | Enemies | Target (unvalidated) |
|---|---|---|---:|
| Strand | Climb out of the shallows and use short and held jumps to ascend the rock shelves. | None | 0:50 |
| Broken Pier | Cross broken planks over a basin and choose the landing that leads to the upper deck. | None | 1:00 |
| Lamp Walk | Pass one slow patrol, then slash a frayed mooring to lower the gangway. Killing the mite is optional. | One Soot Mite | 1:00 |
| Gatehouse | Cross the lowered gangway, climb behind the counterweight and operate the exit latch. | None | 1:10 |
| **Total** | | | **4:00** |

**Retry and shortcut.** Use the R1 start at Low until CP1. No combat lamp. The lowered gangway stays down and connects the pier directly to the gatehouse on return. Dry steps lead back from both sides of the basin.

## R2 · Ferry Hall · 6:00

**Screens** — Lower Hall ↔ Hoist Well ↔ Upper Gallery ↔ Broken Bridge → R3. On return, R4 dock → Return Quay ↔ Lower Hall ↔ Dive Lock → R6.

| Screen | Required challenge | Enemies | Target (unvalidated) |
|---|---|---|---:|
| Lower Hall | Trace the blocked dive past the CP1 lamp. Read the missing Bell and tide cues and climb to the hoist controls. | One Soot Mite outside the lamp landing | 1:00 |
| Hoist Well | Raise a cargo deck and use the opposing counterweight as a step to reach the gallery. | None | 1:20 |
| Upper Gallery | Draw a diving moth away from a narrow landing, then cross the window bays overlooking the lighthouse. | Lamp Moth | 1:00 |
| Broken Bridge | Cross staggered bridge supports and release the return ladder on the safe side. | None | 1:10 |
| Return Quay | After R5, follow the dock steps to the lower anchor and raise Ferry Hall from Low to High. | None | 0:45 |
| Dive Lock | Use the Bell to descend beneath the marked lintel and enter R6 while R2 is High. | None | 0:45 |
| **Total** | | | **6:00** |

**Retry and shortcuts.** CP1 at Low on the lower floor. No combat lamp. A bridge miss lands by the hoist. The ladder shortens the gallery return. The permanent Market dock bypasses R3 after R4. Keep the dock, normal exits and anchor connected at both tides. R6 returns freely to a safe High landing.

## R4 · Sunken Market · 13:00

**Screens** — R3 ↔ Fish Quay ↔ Auction Hall ↔ Sluice Court. The lower stalls and upper booth loop back to the court. Both switches open the Forecourt ↔ Toll Hall. Victory links the court to the Archive and ferry.

| Screen | Required challenge | Enemies | Target (unvalidated) |
|---|---|---|---:|
| Fish Quay | Read a projectile lane, cross behind cover and climb to the auction threshold. | New Cinder Skipper | 1:00 |
| Auction Hall | Clear the sentry and moth together. Draw the dive away from the sentry’s recovery lane. | Drowned Sentry and Lamp Moth | 1:30 |
| Lower Stalls | Follow the lower auction walk under the balcony to SW1 at Low. | Soot Mites | 1:15 |
| Sluice Court | Trace the crate guides, operate the sluice and climb to the takeoff above the new waterline. | None | 1:30 |
| Crate Lift | Cross the raised fish crate to the auction balcony and climb the hanging platforms. | None within the jump | 1:15 |
| Cashier Catwalk | Pass the ranged lane behind the beams, cross the break and enter the roof hatch. | Cinder Skipper | 1:15 |
| Booth | Activate SW2 at High, read the two lit locks and descend to the court. | None | 1:00 |
| Forecourt | Follow the released counterweight along the service passage to the hall lamp and read the warden’s reach. | One Drowned Sentry before the lamp | 1:15 |
| Toll Hall | Defeat the Tollkeeper with ordinary jumps and slashes. Evade marked blows, attack the open lantern and adapt to the second phase. | Tollkeeper | 1:30 |
| Archive Steps | Take the newly opened lower route back to the Floodgate and enter R5 at Low. | None | 0:45 |
| Ferry Dock | After R5, cross from the dry Floodgate landing to the unlocked ferry and depart for R2. | None | 0:45 |
| **Total** | | | **13:00** |

**Retry and shortcuts.** Place temporary Low lamps at the auction entrance and directly outside the Tollkeeper hall. The approach must be reachable on the Market side of the closed Floodgate. The auction unlocks both puzzle branches. Either switch can come first. Keep a safe booth descent and fixed steps from the catch basin to a takeoff that reaches the raised crate. R3 stays accessible at either tide.

**Reward and timing.** Auction clear, both switches and victory open the Floodgate and two-way dock at either departure tide. All four directions arrive at Low. Victory grants Lantern Dash. The 90-second boss budget sits within the map’s 50–100 second model. Reported successful bot runs with delayed responses span 38–92 seconds. Human first-time timing remains unmeasured. [Combat measurements](docs/COMBAT_DESIGN.md#measured-2026-12-31-bot-fights)

## R5 · Sunken Archive · 6:00

**Screens** — R4 ↔ Reading Room ↔ Stack Well ↔ Index Bridge ↔ Vault Desk ↔ Bell Gallery. A released lift connects the gallery back to the Reading Room. **No enemies, damaging patrols, arena seals or combat triggers anywhere in R5.**

| Screen | Required challenge | Enemies | Target (unvalidated) |
|---|---|---|---:|
| Reading Room | Match two shelf silhouettes to the missing spans on the vault approach. Reach the first handwheel. | None | 1:00 |
| Stack Well | Shift the lower shelf into a stair and ascend its supported platforms to the upper control. | None | 1:15 |
| Index Bridge | Move the second shelf across the well, then use its exposed brackets to cross to the vault side. | None | 1:15 |
| Vault Desk | Align the shelves with the pedestal sightline and release the dry gallery bridge. | None | 1:00 |
| Bell Gallery | Cross to CP2, take the Diving Bell and release the lift from beside the pedestal. | None | 0:45 |
| Reading Room return | Ride down, follow the newly visible dock marker and pass through the dry doorway to R4. | None | 0:45 |
| **Total** | | | **6:00** |

**Retry and shortcut.** Put CP2 at Low on the dry pedestal landing. Each shelf alignment and the lift latch persist independently of Bell ownership. Give each movable shelf a fixed stair back to its control and refuse unsafe shifts. Provide a dry return before and after pickup. A shallow demonstration pool with a stepped exit is available for practice outside the six minutes.

## R6 · Drowned Graveyard · 12:00

**Screens** — R2 ↔ Iron Gate ↔ Headstone Walk ↔ Crypt Roofs ↔ Mausoleum Porch ↔ Bell Court ↔ Sunken Nave ↔ Reliquary ↔ Outfall → R7. A flooded aisle below the roofs catches falls. Before the porch clear, the last basin returns to the near side of the seal.

| Screen | Required challenge | Enemies | Target (unvalidated) |
|---|---|---|---:|
| Iron Gate | Arrive beside CP3 at High. Read the broken dome through the mist and climb out of the flooded entry. | None | 1:00 |
| Headstone Walk | Cross headstones, bait a low sweep and climb the exposed crypt stair. | New Chain Bearer | 1:15 |
| Crypt Roofs | Change height between ranged volleys. Follow the moonlit roofline over the flooded aisle. | Cinder Skipper | 1:00 |
| West Porch | Cross alternating stone screens with openings for the moth’s dive. Reach the dry arena threshold. | Lamp Moth | 1:15 |
| Mausoleum Porch | Clear two diving moths in sequence, then a Drowned Sentry. Open the gate to the bell ropes. | Two Lamp Moths and a Drowned Sentry | 1:30 |
| Bell Court approach | Cross the bell frame, release the aisle stair and reach the second threshold. | Chain Bearer | 1:00 |
| Bell Court | Defeat the Sexton on a dry floor. The fallen bell raises the underwater grille. | Sexton mini-boss | 1:30 |
| Sunken Nave | Dive beneath the raised grille with the Bell. Read the current from drifting ash and surface behind the broken altar. | None | 1:30 |
| Reliquary | Climb from the water to rotate a sluice, then follow the calmer channel under the crypt. | None | 1:00 |
| Outfall | Alternate depth through the last two submerged arches and surface at the R7 door. | None | 1:00 |
| **Total** | | | **12:00** |

**Retry and shortcuts.** CP3 sits at High beside the free R2 return. Put separate temporary High lamps on the west porch and outside Bell Court. The porch clear persists through mini-boss defeat. Open the aisle stair from the court approach to bypass the roofs on return. Fixed recovery steps below missed jumps lead back to the last accessible section. Keep the far stair locked from below until released. Before release, split the aisle into catch basins with steps back to the same roof section so swimming cannot skip the route. Both victories and the Bell are required for R7. From R7, land at High with a reversible swim to CP3. The sluice must be passable in reverse and cannot seal either end.

### The Sexton · R6 mini-boss

A drowned bell ringer drags a cracked bronze bell across the court. The chain rattles and draws a low line before a sweep. Jump it. When the Sexton raises the bell overhead, leave the marked impact square, then strike the exposed hands while the bell is stuck. Below half health a returning sweep follows the slam. Keep a safe landing between the two marks. A successful cycle should teach the player to read floor cues before R7. Test every pattern with basic movement, no Flare and no Dash. A defeat resets only the Sexton and its loose attacks.

## R7 · Lighthouse Engine · 9:00

**Screens** — R6 ↔ Engine Rotunda. Three independent loops return to the rotunda from the Lower Flywheel, Upper Gantry and Intake. ABC opens the Lens Walk. Lighting both approach lamps unlocks the Beacon Dais challenge. Victory opens the bridge to the Engine control.

| Screen | Required challenge | Enemies | Target (unvalidated) |
|---|---|---|---:|
| Engine Rotunda | Read the three dark mechanisms, find the anchor and identify the route back to R6. | None | 0:45 |
| Lower Flywheel | At Low, jump the chain sweep in a dry bay and engage A under the axle. | Chain Bearer | 1:15 |
| Upper Gantry | At High, use the lifted platform and cross the overhead firing lane to B. | Cinder Skipper | 1:30 |
| Intake | Dive with the Bell at either tide, trace the submerged pipe and activate C from the dry service pocket. | None | 1:15 |
| Lens Walk | After ABC, cross the lens supports and light two approach lamps to learn the relight interaction. | Lamp Moth | 1:00 |
| Beacon Dais | Defeat the Snuffer through light and blackout phases. | Snuffer | 2:30 |
| Engine control | Cross the released bridge, seat the lens and interact with the Engine to relight the lighthouse once. | None | 0:45 |
| **Total** | | | **9:00** |

**Retry and shortcuts.** Each switch opens its own return to the rotunda. All orders work. Keep an anchor route and the R6 exit reachable at either tide outside combat. Place a temporary Low lamp outside the dry dais, beyond the lesson. Keep each approach lamp lit across retreats and resets. A retry preserves A/B/C and the lesson, restores both arena lamps to their initial lit state and resets the fight. Retain victory on reset or re-entry before Engine use.

### The Snuffer · R7 final boss

The Snuffer is the soot moth from the combat proposal and the only final boss. The player operates the Engine separately after victory.

1. **Lit phase.** A folded wing marks a swoop. Move beneath its high arc toward the takeoff, then jump the low return. Leave the shadow before a slam. Slash falling soot or sidestep it, then strike the grounded moth.
2. **Blackout at half health.** The moth snuffs two arena lamps and shields itself. Keep outlines, floor marks, lamp handles and the player’s lantern visible. Relight both with ordinary interaction while avoiding slower swoops. A lit lamp stays lit for this attempt. No oil cost, timer or simultaneous activation. A missed interaction can be retried indefinitely.
3. **Final opening.** Both lamps break the shield for the rest of the attempt. Combine swoops and marked slams with a safe lane and a grounded opening after each sequence. Victory clears the soot, releases the bridge and enables the Engine. Only Engine use fires the ending.

## Two new regular enemies

| Enemy and introduction | Tell and response | Placement limits and reuse |
|---|---|---|
| **Cinder Skipper** · R4 Fish Quay | A soot-coated furnace tender raises a glowing scoop, fixes a straight firing lane and spits one ember. Step behind a beam or jump the shot, then close in during the reload. | First show it beside solid cover. Shots stop at walls. Reuse on R4 catwalks, R6 roofs and the R7 gantry. Keep recovery ledges and mandatory landing spots out of the firing lane. |
| **Chain Bearer** · R6 Headstone Walk | A crypt attendant drags a slack chain, pulls it taut and sweeps low. Jump the chain, then slash while it reels in. The same tell previews the Sexton. | Introduce alone on a broad dry ledge. Reuse before Bell Court and beside A. The sweep ends before the nearest stair or lamp. Keep all underwater routes enemy-free. |

## Shared rules and evidence

- **Attempts.** A marked interaction starts a sealed encounter. Record its temporary retry lamp before closing the gate. Start each attempt with five flames and three oil, including retries. This allowance changes the current death economy and needs approval. Death, an arena fall or manual reset clears the attempt and projectiles, opens the retreat and returns the player outside the seal. Only a fresh interaction restarts that encounter. Keep manual reset available if an enemy becomes unreachable.
- **Persistence.** Temporary lamps never replace CP1, CP2 or CP3. Outside attempts use the last active checkpoint, or R1 Low before the first lamp. Record a victory with its reward and unlocks together, including on a simultaneous defeat. Session clears, switches, shortcuts, Bell, Dash and completion survive travel and recovery. Ordinary patrols may return. New Game clears session progress.
- **Traversal.** Follow the proposed 90 px maximum rise and 180 px maximum gap for ordinary jumps. Give solid edges brighter caps than scenery, support platforms visibly and light routes from real fixtures. Give every surface basin a Bell-free exit. Keep retry landings outside aggro and leave enough clearance for knockback. Deep swimming starts after the Bell. Use floor shapes and motion alongside color for combat tells.
- **Gate checks.** Run without pressing Dash or casting Flare. Then try late aerial bursts and damage protection at every seal, ledge, switch and door. Verify that skipped triggers cannot award clears. Entering water cancels Dash. Check the R2 dive with all four Bell/tide combinations, early dock use before Bell pickup, all eight ABC states, blackout resets, and a second Engine interaction. Record both directions of every shortcut.
- **Timing method.** Time from first control to the ending trigger. Keep first-time route reading, puzzle reasoning, ordinary misses recovered in place, one successful attempt per required fight and the two planned return legs. Log optional exploration, extra kills, practice, idle time, loading, pauses, death screens, failed attempts and repeated travel separately. For a failed traversal count only unique progress and one successful pass. Report raw elapsed and required time side by side, plus deaths, hints and incomplete runs. No minimum fight length, forced waiting or inflated health.
- **Full-run decision.** After the R3 test, validate R4 and its shortcut first, then R6 and R7, then the complete route with fresh players. Proposed target is a 55–65 minute median required time across at least five unassisted first completions. Record non-completions separately. Compare each zone with its budget. If a shortfall persists, test a distinct route choice or enemy combination before revising the estimate. If a section runs long, separate confusion from combat difficulty before adjusting it.

## Approvals and owners needed

All assignments below are proposals based on current responsibilities. The [project plan](plan.md) covers existing tasks. LT-080 budgets a single simple enemy. Bosses, additional screens and the expansion playtests need explicit estimates and assignments.

| Decision or work | Proposed owner and reviewers | Evidence needed |
|---|---|---|
| Scope, budget and schedule | TEK CHANSETHA, PM, with the five team members and instructor | Decide whether this is a separately scheduled expansion or a revised course scope. Approve mandatory wins, new enemies, two added boss encounters, revised gates and the hour target. Record instructor decision or outstanding blocker. |
| R3 slice and zone geometry | TAK TOEK, level design and integration. TANG NAKRY independently checks landings and hazards. | Screen layouts, real jump and drop recovery, shortcuts, lamps, dry retreats and two-way travel. Approve R3 against its test criteria before scaling. |
| Combat, AI and boss tuning | SOK SANA for combat and enemy behavior. TEK CHANSETHA to confirm individual boss owners and capacity. | Estimates for both enemies, Tollkeeper integration, Sexton and Snuffer. Successful basic-attack clears, tell readability, oil and damage tuning. |
| State, gates and recovery | SRENG SOPHEAKANHA with TEK CHANSETHA for puzzle and ending rules | Confirm local lamp precedence, oil allowance, victory persistence, Market conditions, R6 clears, ABC and once-only ending. Test interruption at each boundary. |
| Art, lighting, feedback and accessibility | TANG NAKRY for visual direction and hazard cues, TEK CHANSETHA for HUD. PM to assign animation and audio production. | Approve the Graveyard theme, silhouettes, lamp distinction, blackout visibility, sound cues and asset effort. |
| First-run tests and release decision | SRENG SOPHEAKANHA coordinates first runs, TANG NAKRY reviews soft locks, TAK TOEK verifies the complete route, TEK CHANSETHA chairs the decision. | Screen and zone splits, raw time, required time, failures, observations and Windows evidence. Confirm each owner’s hours and remaining risks. |

The existing seven-room forecast already uses **406 engineering hours against 382.5 hours of conservative capacity**. The 23.5-hour gap precedes this expansion. Follow the [scope change process](docs/MVP_SCOPE.md#8-change-control) with affected requirements and tasks, named owners, effort, dependencies, verification and schedule impact. Confirm the separate R3 estimate above before scheduling the trial. Use the slice results to decide whether to fund the remaining six zones.
