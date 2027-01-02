# R4–R7 · Sunken Market to Lighthouse Engine

**Expansion draft · pending approval.** This extends the [expansion plan](EXPANSION_PLAN.md) and [map draft](MAP_DRAFT.md). All new details are pending approval. Checks are untested design expectations.

**Scope conflicts** · The [MVP](docs/MVP_SCOPE.md) keeps combat optional and excludes extra bosses. The [GDD](docs/GDD.md) opens both Market links with two switches, gives dry access to the Bell, uses Drowned Conduit for R6 and allows Engine use at ABC. This draft requires five wins across R4–R7, adds shelf gates, replaces the Conduit with Drowned Graveyard and extends the route after ABC. The new enemies, local retries and oil refill also need approval.

**Timing · all unvalidated** (m:ss). Like [R1–R2](R1_R2_DRAFT.md), ranges estimate route reading, puzzle solving and ordinary misses. Count one successful attempt per required fight, Reading Room return and the later Ferry Dock leg once each. Exclude failures, repeated travel, optional kills, practice, pauses and loading. Shortfall is target minus the summed range. No extra play is assumed.

| Room | Target | Likely first-time | Shortfall |
|---|---:|---:|---:|
| R4 | 13:00 | 4:55–9:20 | 3:40–8:05 |
| R5 | 6:00 | 2:40–4:55 | 1:05–3:20 |
| R6 | 12:00 | 5:10–9:40 | 2:20–6:50 |
| R7 | 9:00 | 4:05–7:45 | 1:15–4:55 |
| **Total** | 40:00 | 16:50–31:40 | 8:20–23:10 |

[Layout rules](docs/LEVEL_DESIGN.md) · Bright supported edges, rises ≤90 px, gaps ≤180 px. Sketches use `=` footing, `/` steps, `|` supports and `~` water. Keep catches and retry lamps clear of attacks. Every surface basin has a stepped exit without the Bell. Refuse unsafe shifts without moving riders or changing state.

**Recovery** · Each room’s listed progress survives death, manual reset and room changes until New Game. Outside fights, use the last active checkpoint (CP1 or CP2 Low, CP3 High), otherwise R1 Low. Check gates before applying the destination tide.

**Fights** · Only the named arena and boss wins are required. Interact at a dry threshold to record its temporary lamp before sealing. Start each attempt with five flames and three oil. Death, an arena fall or reset clears enemies, attacks and seals. Return outside at the listed tide with retreat open. Only fresh interaction restarts wave one or a full-health boss. Keep the active checkpoint. Record victory, rewards and opened routes together even on simultaneous defeat. Never replay a win.

**Dash checks** · First clear with basic jumps and slashes, without Dash or Flare. Then try running jumps and late air Dashes both ways, using test states for early gates. Damage protection cannot cross seals or grant a win. Water cancels Dash.

## R4 · Sunken Market

**12:15 first visit + 0:45 return = 13:00 · unvalidated.** Arrive Low. The sole Tide Anchor is the sluice on the dry Sluice Court landing. Return to R3 from either tide at High. Both Market links accept either departure tide and arrive Low in both directions.

**Retry lamps** · Low at the west Auction Hall entrance and Low in Forecourt just outside Toll Hall. No R4 checkpoint. The approach stays on the Market side of the closed Floodgate, moving it from the optional hall beyond the Archive door in [combat design](docs/COMBAT_DESIGN.md).

```mermaid
flowchart LR
    R3 -->|Workshop clear, log released, High| Q[Fish Quay]
    Q -->|Either tide to High| R3
    Q <--> A[Auction Hall]
    A <-->|Auction clear| S[Sluice Court]
    S <--> L[Lower Stalls]
    S <--> C[Crate Lift] -->|High| K[Cashier Catwalk]
    K -->|Safe descent| C
    K -->|Roof hatch| B[Booth] -->|Descent| S
    S <-->|SW1 Low and SW2 High earned| F[Forecourt] <--> T[Toll Hall]
    S <-->|Market clear| X[Archive Steps]
    X <-->|Floodgate after Market clear| R5
    X <--> D[Ferry Dock] <-->|Market clear| R2
```

| Screen | Purpose | What's taught | Enemies | Exits | Target | Likely first-time (unvalidated) |
|---|---|---|---|---|---:|---:|
| Fish Quay | Reach the auction | Step behind a beam when the firing lane locks | Cinder Skipper | R3, Auction Hall | 1:00 | 0:25–0:45 |
| Auction Hall | Clear both enemies | Bait the dive, jump the charge, slash the winded sentry | Drowned Sentry and Lamp Moth | Fish Quay, Sluice Court after clear | 1:30 | 0:35–1:05 |
| Lower Stalls | Set SW1 | Follow the exposed path at Low | Soot Mites | Sluice Court | 1:15 | 0:20–0:40 |
| Sluice Court | Change tide | Trace the guides from sluice to crate | None | Auction Hall, stalls, lift, Forecourt after both switches, Archive Steps after victory | 1:30 | 0:30–1:00 |
| Crate Lift | Reach the balcony | Jump from fixed footing to the raised crate | None within the jump | Sluice Court, Cashier Catwalk at High | 1:15 | 0:35–1:05 |
| Cashier Catwalk | Find the roof hatch | Cross the break during reload | Cinder Skipper | Crate Lift, Booth | 1:15 | 0:30–0:55 |
| Booth | Set SW2 | Use High and check both lock lights | None | Sluice Court | 1:00 | 0:15–0:30 |
| Forecourt | Reach the warden | Pass the charge before the lamp | One Drowned Sentry before the lamp | Sluice Court, Toll Hall | 1:15 | 0:25–0:45 |
| Toll Hall | Win Dash and open both links | Jump low marks, leave tall ones, strike the open lantern | Tollkeeper | Forecourt back to court | 1:30 | 0:50–1:40 |
| Archive Steps | Enter the Archive | Follow the open Floodgate | None | Sluice Court, R5, Ferry Dock | 0:45 | 0:15–0:30 |
| Ferry Dock | Return after R5 | Use the two-way shortcut past R3 | None | Archive Steps, R2 | 0:45 | 0:15–0:25 |

### Layouts and missed jumps · pending approval

```text
Fish Quay                       Auction Hall
R3 == beam == shot /==> hall    retry | moth + sentry | court
       === catch ==/                  ===== dry =====

Lower Stalls                    Sluice Court
       | balcony |              stalls == sluice /== takeoff
court == mites == SW1                /== dry path to Forecourt

Crate Lift                      Cashier Catwalk
             |== |== balcony    lift == beam   == hatch
lip == [crate H] |                    |   gap  |    v
    /~~~crate L~~/                    == catch /  Booth

Booth                           Forecourt
hatch v                         court == weight == sentry
    == SW2 /==> court                    ===== retry > hall

Toll Hall                       Archive Steps
gate |   Tollkeeper   |         court ==/== Floodgate > R5
     ===== flat =====                    /==> dock

Ferry Dock
steps == dry landing == ferry > R2
```

**Misses** · Fish Quay drops behind cover. Stalls and Forecourt hops land on the dry walk. From the takeoff, crate or hanging decks, float to fixed steps clear of crate travel and regain the sluice or jump back onto the raised crate. Catwalk gaps drop below fire to the balcony stair. A missed hatch lands on the roof. Inside, descend to court. Both arenas have flat floors. Archive Steps and Ferry Dock have continuous footing.

**Tollkeeper** · Jump the returning throw and shockwaves. Clear whirl and leap marks, dodge coals and punish recovery. At half health, expect double slams, bells and overhead drops. The range uses the [map’s timing model](MAP_DRAFT.md), with no human validation.

**Persists** · Auction clear, SW1 and SW2 independently, then Tollkeeper victory with Dash. All four accomplishments constitute Market clear and permanently open the Floodgate and dock. Crate height follows the current tide.

**Soft-lock checks** · At both tides, test neither switch, each alone and both. Try both orders. Return from balcony or booth to the sluice and R3. Reach the hall before opening the Floodgate. Retry either fight and retreat west. After victory, test both links both ways without boat animation, including R2 → R4 → R5 if the Bell was missed.

**Dash bypass** · Test the crate and hatch before victory with Dash enabled. Require auction clear before either switch, Low for SW1 and High for SW2. Block the hall until both are set. Check Market clear at both ends of the ferry and Floodgate.

## R5 · Sunken Archive

**6:00 · unvalidated.** Low throughout. CP2 sits beside the dry Bell pedestal in Bell Gallery. No Tide Anchor, retry lamp, enemies, seals or combat triggers. The optional practice pool is outside the estimate.

```mermaid
flowchart LR
    R4 <-->|Market clear| R[Reading Room]
    R <--> S[Stack Well] <-->|Lower shelf| I[Index Bridge]
    I <-->|Upper shelf| D[Vault Desk]
    D <-->|Both aligned and bridge released| G[Bell Gallery]
    G <-->|Lift released from gallery| X[Reading Room return]
    X <-->|Same landing| R
```

| Screen | Purpose | What's taught | Enemies | Exits | Target | Likely first-time (unvalidated) |
|---|---|---|---|---|---:|---:|
| Reading Room | Locate the first wheel | Match two shelf outlines to the gaps | None | R4, Stack Well, released lift | 1:00 | 0:25–0:45 |
| Stack Well | Build a stair | Shift the lower shelf and climb to the upper wheel | None | Reading Room, Index Bridge | 1:15 | 0:35–1:05 |
| Index Bridge | Cross the well | Slide the upper shelf to expose brackets | None | Stack Well, Vault Desk | 1:15 | 0:40–1:10 |
| Vault Desk | Release the bridge | Check both alignments against the pedestal | None | Index Bridge, Bell Gallery after release | 1:00 | 0:25–0:50 |
| Bell Gallery | Acquire the Bell | Touch CP2, take the Bell and unlatch the lift | None | Vault Desk, Reading Room return | 0:45 | 0:20–0:40 |
| Reading Room return | Leave dry | Ride down and follow the dock marker | None | Bell Gallery by lift, R4 at Low | 0:45 | 0:15–0:25 |

### Layouts and missed jumps · pending approval

```text
Reading Room                    Stack Well
R4 == outlines == wheel         wheel == [lower]   == upper wheel
       | lift |                       /=== catch ===/

Index Bridge                    Vault Desk
wheel == [upper]  == brackets   brackets == desk | dry bridge
       /== catch ==/                       /=====| > gallery

Bell Gallery                    Reading Room return
bridge == CP2 == Bell == latch      |lift|
             /~~pool~~/          R4 == dock marker ==/
```

**Misses** · Under each shelf and bracket, fixed steps return to that shelf’s wheel. Keep catches on the approach side of each gap. The desk, released bridge, pedestal and doorway are continuous. Step out of the pool on either side. Reading Room return uses the original room.

**Persists** · Keep each shelf alignment, desk release, lift latch and Bell pickup independently. Release the lift from the gallery before or after pickup.

**Soft-lock checks** · Leave, die or reset before and after each shift and bridge release. Refuse a move that traps a rider or cuts off dry retreat. From CP2 with the lift shut, reach the Bell and reverse the dry bridge to R4. Test both lift ends with and without the Bell. Reset mid-ride, regain a dry landing and return for a skipped Bell.

**Dash bypass** · Try both wheels, brackets and stairs with zero, one or two shelves aligned. Require both alignments and desk release. Block lift entry from below until unlatched. Passing the pedestal grants nothing.

## R6 · Drowned Graveyard

**12:00 · unvalidated.** R2 requires the Bell and live High to depart. Arrive High beside CP3 at Iron Gate. Return freely to R2 at High. No Tide Anchor. The Reliquary sluice changes only the local current. High retry lamps stand at the dry end of West Porch and on Bell Court approach just outside the court.

```mermaid
flowchart LR
    R2 -->|Bell and High| I[Iron Gate]
    I -->|Free return| R2
    I <--> H[Headstone Walk] <--> K[Crypt Roofs] <--> W[West Porch]
    W <--> P[Mausoleum Porch] <-->|Porch clear| A[Bell Court approach]
    A <-->|Aisle stair released from approach| I
    A <--> B[Bell Court] <-->|Sexton defeated and Bell| N[Sunken Nave]
    N <--> Y[Reliquary] <-->|Reversible sluice| O[Outfall]
    O -->|Both wins and Bell| R7
    R7 -->|High arrival| O
```

| Screen | Purpose | What's taught | Enemies | Exits | Target | Likely first-time (unvalidated) |
|---|---|---|---|---|---:|---:|
| Iron Gate | Find CP3 | Follow the cracked dome out of the water | None | R2, Headstone Walk, released stair | 1:00 | 0:20–0:35 |
| Headstone Walk | Cross the graves | Jump the taut chain, strike on recoil | Chain Bearer | Iron Gate, Crypt Roofs | 1:15 | 0:30–0:55 |
| Crypt Roofs | Follow the roofline | Change height between shots | Cinder Skipper | Headstone Walk, West Porch | 1:00 | 0:30–0:55 |
| West Porch | Reach the dry threshold | Draw dives into gaps between screens | Lamp Moth | Crypt Roofs, Mausoleum Porch | 1:15 | 0:25–0:45 |
| Mausoleum Porch | Open the bell frame | Defeat one moth at a time, then the charging sentry | Two Lamp Moths and a Drowned Sentry | West Porch, Bell Court approach after clear | 1:30 | 0:40–1:20 |
| Bell Court approach | Release the aisle stair | Cross the frame beyond the sweep | Chain Bearer | Mausoleum Porch, Iron Gate after release, Bell Court | 1:00 | 0:25–0:45 |
| Bell Court | Raise the grille | Read sweep, slam and return sweep | Sexton mini-boss | Approach, Sunken Nave after win with Bell | 1:30 | 0:55–1:45 |
| Sunken Nave | Reach the altar | Follow drifting ash beneath the grille | None | Bell Court, Reliquary | 1:30 | 0:35–1:05 |
| Reliquary | Calm the channel | Surface and rotate the sluice | None | Sunken Nave, Outfall | 1:00 | 0:25–0:50 |
| Outfall | Reach the Engine | Change depth under two arches | None | Reliquary, R7 Low after both wins with Bell | 1:00 | 0:25–0:45 |

### Layouts and missed jumps · pending approval

```text
Iron Gate                       Headstone Walk
R2 == CP3 /==> graves           == stone   == sweep /== crypt
       /~~/   stair to frame       /~~~~~~/       |

Crypt Roofs                     West Porch
   == roof     == roof          roof == |  == |  == retry
  /~~bay~~/ | /~~bay~~/               /~~bay~~/ | seal

Mausoleum Porch                 Bell Court approach
retry | moth > moth > sentry |  porch == frame   == stair == retry
      ===== dry floor =====             /catch==/    v Iron Gate

Bell Court                      Sunken Nave
retry | sweep  slam  sweep |    court == |grille|   /altar
      ===== dry floor =====           ~~~ dive ~~~~/

Reliquary                       Outfall
       /== sluice ==/           ~~~|arch|~~~|arch|~~/== R7
nave ~~/~~ channel ~~/                dive     dive
```

**Misses** · Entry steps return to CP3. Each grave, roof and porch gap has a separate basin with steps to the same section. The last basin ends west of the seal. A frame miss returns to the cleared porch side. Arena jumps land on dry floors. Miss the altar, wheel or exit lip and swim back to its steps. Keep all dives enemy-free.

**Sexton** · Jump the rattling low chain, leave the slam square and slash the hands while the bell sticks. Below half health, land between the slam and returning sweep. Victory drops the bell and raises the grille.

**Persists** · Keep porch clear, released stair and Sexton victory with the raised grille. The Bell stays owned. Sluice persistence is unspecified, so both positions must allow retreat.

**Soft-lock checks** · From the first retry, reverse the roofs to CP3. From the second, reverse the cleared porch before stair release or take the stair afterward. Reset in each wave and either boss phase. From R7 at High, reverse both arches, reach the wheel from either side, then swim back through the grille to CP3 and R2.

**Dash bypass** · Neither roof bursts nor basin swims skip the porch or release the stair from below. Porch clear alone leaves the grille shut. Test Outfall with each victory missing and with both but no Bell. Block R7 in all three cases.

## R7 · Lighthouse Engine

**9:00 · unvalidated.** Enter Low. The only Tide Anchor stands on the dry Engine Rotunda floor beside the three routes. Return to R6 Outfall at High from either tide before completion, outside active combat. The Low retry lamp sits beyond the Lens Walk lesson, just outside Beacon Dais.

**[LT-072](docs/evidence/LT-072.md)** · Interact with A at settled Low, B at settled High and C with the Bell at either tide. Reject A and B while water moves. Any order works. ABC makes the Engine **Ready** at either tide. The expansion gates physical access beyond ABC. Only deliberate Engine use after seating the lens triggers completion, once. This differs from the earlier [Snuffer proposal](docs/COMBAT_DESIGN.md) where victory ended play.

```mermaid
flowchart LR
    R6 <--> R[Engine Rotunda]
    R <--> A[Lower Flywheel]
    A <-->|A opens shortcut| R
    R <--> B[Upper Gantry]
    B <-->|B opens shortcut| R
    R <--> C[Intake]
    C <-->|C opens shortcut| R
    R <-->|ABC| L[Lens Walk]
    L <-->|Both approach lamps| D[Beacon Dais]
    D <-->|Victory bridge| E[Engine control]
    E -->|Seat lens then use Engine| Finish([Relight once])
```

| Screen | Purpose | What's taught | Enemies | Exits | Target | Likely first-time (unvalidated) |
|---|---|---|---|---|---:|---:|
| Engine Rotunda | Choose a loop | Read switch states and locate the anchor | None | R6, three branches, Lens Walk at ABC | 0:45 | 0:20–0:35 |
| Lower Flywheel | Set A | Jump the chain under the axle at Low | Chain Bearer | Rotunda, A shortcut | 1:15 | 0:30–0:55 |
| Upper Gantry | Set B | Ride the High platform and cross between shots | Cinder Skipper | Rotunda, B shortcut | 1:30 | 0:40–1:15 |
| Intake | Set C | Dive with the Bell to the dry pocket at either tide | None | Rotunda, C shortcut | 1:15 | 0:30–1:05 |
| Lens Walk | Learn relighting | Light both approach lamps by interaction | Lamp Moth | Rotunda, Beacon Dais after both | 1:00 | 0:30–0:55 |
| Beacon Dais | Win the bridge | Relight two arena lamps during blackout | Snuffer | Lens Walk outside combat, Engine control after victory | 2:30 | 1:20–2:30 |
| Engine control | Relight the lighthouse | Seat the lens, then use the Engine | None | Beacon Dais before completion, ending once | 0:45 | 0:15–0:30 |

### Layouts and missed jumps · pending approval

```text
Engine Rotunda                  Lower Flywheel
        /== B                           | axle |
R6 == anchor == ABC > walk      hub == sweep == A > return
     / A    / C

Upper Gantry                    Intake
           |== cover == B       hub == |pipe|   /== C
hub == [lift H]     |              H ~~|    |~~/ pocket
    /~~~lift L~~~~~~/              L ~~~dive~~/

Lens Walk                       Beacon Dais
hub == lamp   == lamp == retry  gate | lamp  Snuffer  lamp | bridge
       /== catch ==/                 ===== dry lanes =====

Engine control
bridge == lens seat == Engine
```

**Misses** · Rotunda steps and the sweep bay have solid floors. A gantry miss drops below the shot lane to fixed steps back to the anchor and takeoff. Reverse the Intake swim to the entry steps. Miss either lens support and climb back from the shelf beneath it. Dais jumps land on flat ground. The released bridge is continuous.

**Snuffer** · Run under the high swoop, jump its return, leave the slam shadow and slash or dodge soot. Strike when grounded. At half health both arena lamps go dark and the shield rises. Relight in either order during slower swoops, with no oil cost or timer. Both lights break the shield for this attempt. Dodge the combined attacks and strike after landing. Victory clears soot and opens the bridge.

**Persists** · Keep each switch and its shortcut, each approach lamp, victory and bridge, seated lens and completion. Arena relights last only for the attempt. A fresh fight starts lit at full health.

**Soft-lock checks**

- Test none, A, B, C, AB, AC, BC and ABC at both tides, then reset and re-enter at Low. Incomplete sets stay Locked. ABC stays Ready until completion. Try all six orders. From each branch regain the anchor, every missing switch and R6. Test each earned shortcut both ways.
- With zero, either or both approach lamps lit, retreat to the rotunda. At zero oil, interrupt either arena relight. Reset or die after zero, one and two relights. Recover beyond the lesson with no stray attacks or automatic restart.
- Reset before and after lens seating. Reach the control without a refight. Repeated use or recovery after completion must never replay the ending.

**Dash bypass** · Try wrong tides, a missing Bell and each incomplete switch set. A burst cannot activate switches, enter Lens Walk early, light any lamp, break the shield, cross the closed bridge, seat the lens or fire the ending.
