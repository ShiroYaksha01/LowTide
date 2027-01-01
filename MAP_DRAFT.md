# LowTide · Seven-room combat hybrid

**Design status · pending approval** — All proposed changes in this draft, including the diagram, encounter rules, retry points and balance assumptions, are pending approval. The [GDD](docs/GDD.md) and [MVP scope](docs/MVP_SCOPE.md) currently make combat optional. This map follows the [expansion plan](EXPANSION_PLAN.md) across seven connected zones. Six encounters require a win — three wave arenas, the Tollkeeper, the Sexton mini-boss and the Snuffer. R5 is a combat-free break between the Market and the Graveyard.

## Connections · pending approval

Labels describe departure. Apply the destination tide only after the gate passes. Each arena clear and boss victory lasts for the session. R5, R6 and R7 include internal objectives in the diagram.

```mermaid
flowchart LR
	R1["R1 · Shallows Tutorial"] <-->|Lowered gangway| R2["R2 · Ferry Hall"]
	R2 <-->|Hoist and upper gallery| R3["R3 · Flooded Street"]
	R3 -->|Arena clear + released log at High| R4["R4 · Sunken Market"]
	R4 -->|Either tide| R3
	R4 <-->|Market clear · Floodgate · either tide| R5["R5 · Sunken Archive"]
	R4 <-->|Market clear · dock · either tide| R2
	R5 <-->|Stack Well and Index Bridge| Desk["Vault Desk"]
	Desk <-->|Aligned shelves + released bridge| Gallery["Bell Gallery · CP2 and Bell"]
	Gallery -->|Release lift here for dry return| R5
	R2 -->|Bell + High in R2| R6["R6 · Drowned Graveyard"]
	R6 -->|Free return| R2
	R6 <-->|Porch clear| Court["Bell Court · Sexton"]
	Court <-->|Sexton defeated + Bell| Nave["Nave · Reliquary · Outfall"]
	Nave -->|Both R6 wins + Bell| R7["R7 · Lighthouse Engine"]
	R7 -->|Either tide outside combat before completion| Nave
	R7 <-->|A + B + C| Walk["Lens Walk"]
	Walk <-->|Two approach lamps lit| Boss["Beacon Dais · Snuffer"]
	Boss -->|Victory opens bridge| Engine["Seat lens at Engine"]
	Engine -->|Use Engine| Finish([Relight lighthouse once])
```

**Market clear** requires the auction arena, SW1 at Low, SW2 at High and Tollkeeper defeat. The two switches can be earned in either order. The arena and switches open the hall approach on the Market side of the Floodgate. Victory opens the Floodgate and dock permanently in both directions. Both routes accept either departure tide and land at Low. R7 returns to the R6 Outfall at High. The two-way routes through the Nave and Bell Court stay open after both victories. Outside the active Snuffer fight, retreat from the dais through Lens Walk remains available before completion.

## Room guide · pending approval

L and H indicate Low and High on arrival. The Bell remains the only required traversal ability. Every player earns Dash, but using it is optional.

| Room | Purpose | Exits and arrival tides | Required ability or gate | Reward | Shortcut |
|---|---|---|---|---|---|
| R1 Shallows Tutorial | Teach movement and a mooring slash | R2 L | Cut the mooring and operate the gatehouse latch | Start spawn and hub access | Lowered gangway |
| R2 Ferry Hall | Preview the dive and lighthouse | R1 L, R3 L, R4 L after Market clear, R6 H | Hoist and gallery to R3. Bell plus live High in R2 for R6 | CP1 and viewpoint | Gallery ladder and R4 dock |
| R3 Flooded Street | Learn the arena rules, then solve the log crossing | R2 L, R4 L | Clear workshop, release log, cross at High | Persistent clear and release | West anchor to overlook, opened from F |
| R4 Sunken Market | Fight through the auction, change tides and defeat the warden | R3 H from either tide, R5 L and R2 L after Market clear | Auction clear, SW1 Low, SW2 High, then Tollkeeper | Lantern Dash, Floodgate and dock | Dock to R2 |
| R5 Sunken Archive | Align shelves and reach the dry gallery | R4 L before or after pickup | Two shelves and vault bridge to the pedestal | Diving Bell and CP2 | Lift to Reading Room |
| R6 Drowned Graveyard | Reach the crypt and cross the flooded nave | R2 H freely, R7 L | Porch clear, Sexton defeat and Bell for R7 | CP3 and raised grille | Aisle stair from court approach |
| R7 Lighthouse Engine | Solve three loops, then relight the lighthouse | R6 H before completion, ending in place | A Low, B High, C Bell at either tide, two approach lamps, Snuffer, seat lens and use Engine | One relighting per session | Each switch opens a rotunda return |

## Combat and retreat · pending approval

The Cinder Skipper fires down a marked lane. The Chain Bearer telegraphs a low sweep. Both join the [existing enemies](scripts/enemies/) as proposed in the [expansion plan](EXPANSION_PLAN.md#two-new-regular-enemies). Only listed arena waves and bosses require kills. Each mandatory encounter starts by interaction from a marked safe threshold. Show the objective and retry location before sealing the arena. Outside active fights, retreat never requires another kill.

| Room | Combat role | Enemy types | Arena location and clear condition | Retreat and retry |
|---|---|---|---|---|
| R1 | Light slash practice, optional kill | One Soot Mite | Lamp Walk. Slash the mooring to lower the gangway. | Take fixed steps from either basin edge. R1 start at Low before CP1. |
| R2 | Practice dodging a dive | Soot Mite and Lamp Moth | Lower Hall and Upper Gallery, outside CP1 and the anchor. No seal. | Bridge misses land by the hoist. Return to CP1 or R1. |
| R3 | Mandatory workshop fight, then evade patrols | Soot Mites, Drowned Sentries and Lamp Moths | Workshop C. Two mites followed by a sentry guard the winch. | Retry at the west threshold at Low. Take B to A and R2. |
| R4 | Mandatory mixed arena, then separate boss | Cinder Skippers, Soot Mites, Drowned Sentries, Lamp Moth and Tollkeeper | Clear a sentry and moth together in Auction Hall. Defeat the Tollkeeper in Toll Hall after both switches. | Separate Low retries at the auction entrance and hall forecourt. Walk west to R3. |
| R5 | Combat-free shelf puzzle | None | Keep the entire Archive free of combat triggers and seals. | Dry return via bridge or unlocked lift. CP2 at Low beside the pedestal. |
| R6 | Mandatory porch waves and separate mini-boss | Chain Bearers, Cinder Skipper, Lamp Moths, Drowned Sentry and Sexton | Clear two successive moths and a sentry on the dry porch. Defeat the Sexton in Bell Court. | Separate High retries on the west porch and outside the court. Retreat by the roofs or released stair to CP3 and R2. |
| R7 | Independent switch routes, lamp lesson and mandatory boss | Chain Bearer at A, Cinder Skipper at B, Lamp Moth on Lens Walk and Snuffer on Beacon Dais | Finish the two-lamp lesson. Challenge the Snuffer on dry ground. | Retry at Low outside the dais beyond the lesson. Walk back to the rotunda and R6. |

### Retry rules · pending approval

- Entering a fight records its local retry point before the seal closes. These temporary points leave the last active lamp intact. Start every attempt with five flames and three oil, including retries. Every enemy must take basic slash damage during its opening.
- Death, a fall out of the arena or manual reset during combat cancels the attempt. Remove enemies, projectiles and temporary barriers, restore the listed tide and place the player outside the trigger. Restart the full encounter at wave one or full boss health only on fresh interaction. An unreachable enemy or failed wave spawn must allow the same reset.
- A win records the clear, grants its reward and opens the route together. If the last hit and player defeat coincide, preserve a recorded win and recover outside the open arena. Never replay cleared waves, bosses or rewards on re-entry. Preserve earned puzzle states, shortcuts, Bell, Dash and the ending across recovery.
- Leaving the threshold or winning ends local retry. Outside combat, reset uses the last active lamp, CP1 at Low, CP2 at Low or CP3 at High, with R1 Low before any lamp. New Game clears all progress. No disk save is assumed.

### R4 · Required Tollkeeper · pending approval

Move the hall approach west of the locked Archive crossing. Provide a dry path from the sluice to a **retry point immediately outside the portcullis**, at either tide. Retry at Low with both switches and the auction clear intact. Keep the path back to the sluice and R3 open. The portcullis seals only the fight.

1. **Read the floor.** Leave tall marks before slams, leaps and whirls. Jump the low anchor throw and shockwaves. Step out of coal targets. The player has no Dash yet.
2. **Hit the lantern.** A slash deals 1 against armour and 4 during recovery, stagger or ember casting. Four armour chips provoke a whirl. Use openings to attack or spend oil on healing. Flare is optional.
3. **At 120 of 240 health**, the warden roars and speeds up. Double slams, bell volleys and overhead drops test the same movement. Victory raises the portcullis, grants Dash and completes the Market requirements.

**Fight length estimate · pending approval** — The expansion budgets an unvalidated **90 seconds** within a modelled **50–100 seconds per successful attempt**, from wake-up through the death animation. This is a timing model, with no retries or approach time. [Tollkeeper states](scripts/enemies/tollkeeper.gd) · [Swing timing](scripts/player/player.gd) · [Side attack frames](sprite/player/player_frames.tres)

- At 4 damage per open slash, 240 health takes 60 clean hits. The side attack lasts (0.4 + 0.45 + 0.4 + 0.35) / 10 = 0.16 s. Normal and long recoveries last 1.3 and 1.9 s, reduced to 78% in phase two and halved again after a connecting whirl.
- Assume 3–5 effective hits per attack cycle after repositioning, or 12–20 cycles. A first-phase slam cycle takes 0.55 + 0.8 + 0.42 + 1.3 = 3.07 s. A throw takes 4.25 s. Using 3.5–4.5 s per cycle plus 2.8 s intro, 1.5 s roar and 3.2 s death gives 49.5–97.5 s. Staggers and Flare can shorten the fight. Healing, missed openings and repeated overhead drops can extend it.

### R5 · Sunken Archive · pending approval

From the Reading Room, match the two shelf silhouettes to the missing spans. Shift the lower shelf in Stack Well into a stair. Move the upper shelf across Index Bridge and use the brackets to reach the Vault Desk. Align both spans there and release the dry bridge to Bell Gallery. The pedestal and CP2 share a dry landing. Release the lift from the gallery to shorten the return to the Reading Room. The latch works before or after Bell pickup. The optional practice pool has a stepped exit.

### R6 · Drowned Graveyard · pending approval

Headstones break the water beside CP3. Follow the light through the cracked dome across Headstone Walk and the crypt roofs. Until the aisle stair opens, separate catch basins lead back to the same roof section. The porch clear opens the bell frame. Release the stair from the court approach for a faster retreat to the Iron Gate.

**The Sexton.** Jump the rattling chain sweep, leave the marked slam square and strike the bell ringer’s hands while the bell sticks. Below half health, leave room to land before the return sweep. Victory raises the grille to the Sunken Nave. Dive with the Bell, surface at the altar, rotate the Reliquary sluice and follow the Outfall to R7. Keep both swim directions enemy-free.

### R7 · Lens Walk and the Snuffer · pending approval

The Lower Flywheel, Upper Gantry and Intake each loop back to the Engine Rotunda. ABC opens Lens Walk. Light both approach lamps by ordinary interaction before challenging the Snuffer. Keep the lesson lamps, the temporary retry lamp and the two arena lamps visually distinct.

1. **Lit phase.** Move under the high swoop, jump the return and leave the slam shadow. Slash or sidestep falling soot, then strike the grounded moth.
2. **Blackout.** At half health the Snuffer extinguishes both arena lamps and shields itself. Keep floor marks, handles and the player’s lantern visible. Relight the two lamps in either order while dodging slower swoops. Each stays lit for this attempt. No oil, time limit or simultaneous activation is required.
3. **Final opening.** Both relights break the shield for the rest of the attempt. Leave a safe lane and a grounded opening after each attack sequence. Victory clears soot and opens the bridge. Seat the lens, then use the Engine to relight the lighthouse once.

## Critical path · pending approval

**R1 → R2 → R3 → R4 → R5 → R4 → R2 → R6 → R7 → ending**

1. Slash the R1 mooring, cross the gangway and open the gatehouse. Pass the blocked R2 dive, raise the hoist, cross the gallery and bridge and release the return ladder.
2. Clear the R3 workshop, free the log at Low and cross the mill race. Unbolt the overlook link from the west anchor, raise the tide and cross the log to the Market stair.
3. Clear the R4 auction. Activate SW1 on the lower walkway at Low. Raise the crate with the sluice, cross the balcony and catwalk, enter the booth through the roof hatch and activate SW2 at High. The reverse switch order also works.
4. Approach the hall from the Market, defeat the Tollkeeper and earn Dash. Enter R5 through the Floodgate.
5. Shift the lower and upper shelves, align the spans and open the vault bridge. Take the Bell, release the lift and return dry to R4. Take the dock to R2.
6. Raise Ferry Hall to High and dive into R6. Clear the porch, release the aisle stair and defeat the Sexton. Swim through the raised grille, operate the sluice and leave via the Outfall.
7. Activate A at Low, B at High and C from the Bell-accessible dry pocket at either tide, in any order. Light both Lens Walk lamps, defeat the Snuffer, cross the bridge, seat the lens and use the Engine once.

## Lantern Dash review · pending approval

The [player controller](scripts/player/player.gd) gives a nominal 112 px horizontal burst (620 px/s for 0.18 s), a 0.45 s cooldown and one aerial use before landing. [Damage protection](scripts/state/health.gd) extends 0.22 s past the burst. Water entry cancels both. The [current gate rules](scripts/state/rules.gd) check the two Market switches, Bell plus High for R6, and ABC for Engine readiness. The proposed combat checks still need implementation.

Check the full route without pressing Dash or casting Flare. Repeat with running jumps and late air Dashes from both sides. Use test states for pre-reward gates. Distance alone cannot enforce a clear.

| Boundary | Required outcome |
|---|---|
| R1 ↔ R2 and R2 ↔ R3 | Check the mooring, gatehouse latch and hoist before and after unlocking the return routes. A burst cannot trigger a latch or drop the player behind a closed door. |
| R3 workshop, log and east ledge | A burst cannot open the F shortcut from A or reach the lever before the workshop clear. Require clear, release and live High. Preserve the westward return. |
| R4 auction, crate and booth | Require auction clear before switches. Reaching the booth early cannot override SW1 Low or SW2 High. |
| Tollkeeper approach and portcullis | Require auction and both switches to start. No Dash before victory in normal play. Test sealed collision and a safe landing after victory. |
| Floodgate and dock, both directions | Check Market clear on departure even if the player crosses a prompt in one burst. Dash ownership alone opens neither route. |
| R5 shelves and bridge | Test a running air Dash from each shelf, bracket and fixed stair with zero, one and both shelves aligned. Require both alignments and Vault Desk release before crossing. A closed lift cannot bypass the puzzle from below. |
| R5 gallery and pool | A burst through the pedestal grants nothing. The gallery latch alone opens the lift. Verify a dry exit without Bell or Dash. Neither the pool nor water entry bypasses the Bell. |
| R2 → R6 | Test both tides with and without Bell. Only Bell plus live High passes. R6 → R2 remains free. |
| R6 roofs, porch and stair | A roof burst or swim through a catch basin cannot skip the porch. Open the stair only from the cleared court approach. Crossing the Sexton threshold cannot award victory. |
| R6 grille and Outfall | With only the porch clear, block the grille. Test both wins without Bell and Bell with each win missing. Require both wins and Bell to depart. Water entry cancels a burst. |
| R7 rotunda and Lens Walk | A requires Low, B High and C a Bell dive at either tide. Only ABC opens the walk. Bursting past either approach lamp cannot unlock the challenge or activate the retry lamp. |
| R7 blackout and Engine | No burst relights an arena lamp or breaks the shield. Require both relights in this attempt. Test a late jump toward the bridge before victory. Only victory opens it. Require lens seating and deliberate Engine use for completion. |
| All active arenas | Damage protection can evade a hit. It cannot pass the seal, bypass a wave, activate a door or award a clear. |

## Soft-lock review · pending approval

**Paper result** — The shelves can be solved before acquiring the Bell. The Sexton is reachable before the grille rises, and blackout recovery consumes no oil. These dependencies permit a complete route on paper. Verify the Tollkeeper approach with the Floodgate closed. All physical routes, fight difficulty and recovery cases below await graybox testing.

| Path or state | Escape or continuation to verify |
|---|---|
| R1 practice and R2 bridge | Misses land on stable ground near the climb. From the gallery, dock and both arrival tides, reach the hub, ordinary exits and anchor. |
| Every active fight | Reset mid-wave, during a boss phase change and during the final hit. Verify a safe unsealed retry with no residual attacks, automatic re-entry or duplicate rewards. Each retreat in the combat table must work before a retry. |
| R3 workshop and east descent | Before clearing, retreat to R2. After clearing, keep lever and anchor accessible. Return from R4 at High via the raised log. If missed or lowered, descend H → B, climb to A and use the persistent A ↔ F shortcut at either waterline. Prevent climbing the catch route to skip the puzzle. |
| R4 auction, crate and booth | Check neither switch, either alone and both. From a missed crate, use a shallow catch basin and fixed steps clear of crate travel. Regain the sluice and a fixed jump to the raised crate without riding it up. Descend safely from balcony or booth at either tide. Refuse unsafe shifts without moving the rider or losing progress. |
| R4 hall, Floodgate and dock | Reach the forecourt and R3 without Bell, Dash or boss victory. After victory, check all four travel directions from each tide with boat animation off. Taking the dock before the Bell leaves R2 → R4 → R5 open. |
| R5 shelf states | Leave and reset before either shift, after each shift and on both sides of bridge release. Restore each earned alignment and bridge state. From each shelf regain its control by fixed stairs. Refuse a shift that would trap a rider or block the last dry exit. |
| R5 CP2 and lift | Test the lift latched and released, each with and without Bell. CP2 must reach the pedestal and the dry bridge to R4 even with the lift unavailable. After release verify both landings, including a reset mid-ride. Leave without pickup and return for it. |
| R2 dive | With no Bell at either tide, take the dock back through R4 to R5. With Bell at Low, reach the anchor. Return from R6 at High to a safe landing. |
| R6 before porch clear | Drop from each roof and reach the same section via fixed steps. From the first High retry lamp return to CP3 and R2. The last catch basin stays on the near side of the seal. |
| R6 after porch clear | Before stair release, reverse the cleared porch. After release, verify the aisle shortcut back to CP3. Reset or lose to the Sexton at either phase. Restore the outside High court lamp, porch clear and earned shortcut. Remove loose attacks and leave a free retreat. |
| R6 after Sexton victory | Reset before diving and on either side of the sluice. Both wins and the raised grille persist. From R7 return at High through the Outfall, Reliquary and Nave to CP3. Either sluice position must allow retreat or access to its control from both sides. |
| R7 switch loops | Check ∅, A, B, C, AB, AC, BC and ABC at both tides, after reset and after re-entry at Low. Preserve each earned return. Reach the anchor, every missing switch and R6. Test the Intake dive and dry pocket at both waterlines. |
| R7 Lens Walk | With ABC and zero, either one or both approach lamps lit, retreat to the rotunda and R6 at either tide. Preserve earned lights through reset. With both lit, reach the dry dais and retry point without starting the fight automatically. |
| R7 blackout | At zero oil, test both orders and interrupted interactions. From each safe lane reach either handle. Reset or die with zero, one or both arena lamps relit. Recover outside the dais at Low with ABC and the lesson complete. A fresh attempt starts at full boss health with lit lamps and no leftover shield, soot or relight progress. |
| R7 victory and completion | Reset or leave before seating the lens, after seating it and after Engine use where travel is available. Preserve victory, open bridge, lens state and any completion. Reach the control without a refight. Repeated interaction or re-entry cannot replay the ending. |

Exact landing dimensions, permanent lamp activation and post-ending travel remain open. Verify each lamp and the R1 start independently of local retries.

## Required GDD changes · pending approval

The following is the proposed amendment list for [GDD v0.1](docs/GDD.md). The current scope excludes mandatory combat and additional bosses. Adoption requires a scope decision and revised estimates.

| GDD sections | Changes to make if approved |
|---|---|
| §§1–3 · Status, overview and pillars | Record the combat-focused seven-room proposal, replace the puzzle-first description and add readable attacks, recoverable fights and combat-earned progress to the pillars. |
| §4 · Scope and contingencies | Require combat, health, three wave arenas, two bosses, the Sexton mini-boss, local retries and the Dash reward. Keep Bell as the only mandatory traversal tool. Reassess capacity, exclusions and five- and three-room alternatives separately. |
| §§5–7 · Loop, controls and mechanics | Add encounter commitment, evasion, attack, healing, defeat, retry and permanent clears to the loop. Document attack, heal, optional Flare, sprint versus Dash and reset controls. Reclassify required combat systems and feedback. |
| §§8–9 · Graph and transitions | Rename R6 throughout. Add the workshop clear to R3 departure, Market clear to both directions of both Market links, shelf and bridge requirements in R5, porch and Sexton clears to the R6 dive, and the Lens Walk and Snuffer gates before Engine use. Retain arrival tides and free returns. Show the temporary R7 combat seal. |
| §10 · Room designs | Specify light R1 teaching, optional R2 threats, R3 workshop waves, R4 auction and accessible hall forecourt, crate catch and retry route, combat-free R5 shelf puzzle and lift, R6 roofs, aisle, porch, Bell Court and reversible sluice, and R7 rotunda loops, Lens Walk and Beacon Dais. Add the enemy, retreat and retry table. |
| §§11–12 · Progression and tide | Gate the lever, switches and boss approach in order. Allow either switch order, both departure tides after Market clear and early dock recovery. Keep fights on dry ground with stable tide. Define recovery tides, safe crate and shelf recovery, and independent shortcuts. |
| §13 · Session state | Record three arena clears, Sexton and Snuffer defeats, aligned shelves, bridge and lift releases, shortcuts, lesson lamps and seated lens. Keep blackout progress local to one attempt. Retain Tollkeeper defeat and Dash together. Derive hall access, Market clear, arch access, challenge availability and Engine readiness from their prerequisites. Clear attempt state on recovery and all progress on New Game. |
| §14 · Checkpoints | Keep the three lamps and R1 fallback. Add six temporary retries (R3 workshop, R4 auction and forecourt, R6 porch and court, R7 dais), with activation, exit, health, oil, wave reset and simultaneous defeat rules. |
| §15 · Combat | Replace the optional progression rule. Add the Cinder Skipper and Chain Bearer. Define seals, attack cues, Tollkeeper timing, Sexton patterns and Snuffer behavior. Preserve a basic-attack solution and optional Dash use. Record the new decision separately from earlier approvals. |
| §16 · Finale | C works at either tide with the Bell. ABC opens Lens Walk. Require two teaching lamps, the Snuffer fight with its separate blackout lamps, victory bridge, lens seating and once-only Engine interaction. Define retry and retreat for each stage. |
| §17 · Feedback | Show encounter start, closed exits, remaining waves, enemy tells, health, oil, retry and retreat, missing gate conditions, distinct lesson, retry and blackout lamps, Dash award and distinct puzzle, boss-ready, fighting, Engine-ready and completed states. |
| §18 · Open decisions | Record pending scope, encounter layouts, hall access, retry tuning, fight duration, R6 theme, boss balance and geometry validation. |
| §§19–20 · Traceability and acceptance | Reconcile combat, checkpoint, transition and finale requirements with the backlog and estimates. Replace the optional-combat walkthrough with this critical path. Require evidence for each retry, retreat, gate, Dash bypass check, Bell return, finale state and once-only completion. |
| §21 · References | Link the revised map and combat, checkpoint and finale specifications when aligned. |
