# R1 · Shallows Tutorial and R2 · Ferry Hall

**Expansion draft · pending approval.** Layouts and recovery checks are untested. All times are **unvalidated**. The [expansion plan](EXPANSION_PLAN.md) and [map draft](MAP_DRAFT.md) gate the dock on Market clear (auction, both switches and Tollkeeper). The [GDD](docs/GDD.md) requires both switches alone. Combat remains optional under [MVP scope](docs/MVP_SCOPE.md).

[Layout rules](docs/LEVEL_DESIGN.md) · Keep ordinary rises ≤90 px and gaps ≤180 px. Light worn edges from lamps or windows. Support decks on posts, brackets or chains. Sketches show footing (`=`), fixed steps (`/`), supports (`|`) and basin water (`~`), without scale.

Neither room seals for combat or adds a retry lamp. Check both routes without kills, Flare or Dash. Death or reset uses the last active lamp, or Strand at Low before the first lamp. Keep earned shortcuts through travel and recovery.

**Timing · unvalidated** (m:ss). Targets come from the expansion plan. Likely first-time ranges allow for reading the route and recovering ordinary misses, excluding deaths and repeated travel. Return Quay includes reaching and using the anchor on the return trip.

## R1 · Shallows Tutorial

**4:00 first visit · unvalidated.** Low throughout. Start on dry rock at Strand. From R2, arrive dry beside the Gatehouse latch at Low.

**One gangway** connects the lower landing of Broken Pier directly to Gatehouse. Take the upper route to Lamp Walk, cut the mooring there, then descend to the pier end of the span. On return, cross straight to Broken Pier and skip Lamp Walk.

```mermaid
flowchart LR
    S[Strand] <--> P[Broken Pier]
    P <-->|Upper route and steps back to pier| L[Lamp Walk]
    P <-->|Gangway after cut at Lamp Walk| G[Gatehouse]
    G <-->|Latch open| R2[R2 Lower Hall]
```

| Screen | Purpose | What's taught | Enemies | Exits | Target | Likely first-time (unvalidated) |
|---|---|---|---|---|---:|---:|
| Strand | Leave the shallows | Tap for the first shelf, hold for the higher one | None | Broken Pier | 0:50 | 0:20–0:40 |
| Broken Pier | Pick the upper landing | Read the lit plank edges over water | None | Strand, Lamp Walk, Gatehouse once lowered | 1:00 | 0:30–0:55 |
| Lamp Walk | Lower the gangway | Evade the patrol, slash the frayed line | One Soot Mite | Broken Pier via steps | 1:00 | 0:30–1:00 |
| Gatehouse | Open the hub | Climb behind the weight and use the latch | None | Broken Pier via gangway, R2 Low after latch | 1:10 | 0:25–0:45 |

### Layouts and missed jumps · pending approval

```text
Strand                          Broken Pier
                  ===> pier                      ===> walk
         ===     /              strand ==  ==  == |== pier end ==> gangway
start ==/~~~====/                       /~~|~~~|~~/
```

**Strand** · Either shelf miss lands on lower rock or in the shallows. Float to the steps and retry from the low shelf. **Broken Pier** · From any plank or the upper fork, float to either bank. Dry steps return to the nearest plank, below the shortcut.

```text
Lamp Walk                       Gatehouse
pier == mite == lamp == rope                 |weight|  == latch > R2
       |          |     /       pier == gangway ==  | /
                pier end                   ==========/
```

**Lamp Walk** · A missed hop lands on the walk. Cut the rope beyond patrol range and take the steps down to the span. **Gatehouse** · Walk across the gangway. A missed climb drops to the dry floor beside the first step, clear of the weight.

**Soft-lock checks** · At Low, try death and reset at each stage.

- **Rope intact** · From Strand or either basin bank, regain the upper route to the rope. The lower landing still allows retreat.
- **Cut, latch shut** · Descend from Lamp Walk to the pier end. After recovery, cross the still-lowered span from Broken Pier and reach the latch without another slash.
- **Latch open** · Walk R2 → Gatehouse → Broken Pier and back without visiting Lamp Walk. Both the latch and span stay open.

**Dash on return** · Cross the lowered span both ways. With the rope intact or latch shut in test states, try running jumps and late air Dashes from both sides. Dash must neither activate nor bypass either mechanism.

## R2 · Ferry Hall

**4:30 first visit + 1:30 return = 6:00 · unvalidated.** Arrive at Low from R1, R3 or R4. CP1 restores Low. R6 returns freely to the safe High landing.

**One Tide Anchor** stands on the dry Lower Hall floor between the Return Quay steps and Dive Lock. It toggles Low and High. **The raised hoist persists through death, manual reset and room changes for the session.** The deck stays up and the counterweight stays down at either tide.

```mermaid
flowchart LR
    R1[R1] <--> H["Lower Hall · CP1 and Tide Anchor"] <--> W[Hoist Well]
    W <-->|Hoist raised| G[Upper Gallery]
    G <--> B[Broken Bridge] <--> R3[R3]
    B <-->|Ladder released from far side| H
    B -->|Miss| W
    R4[R4 dock] <-->|Market clear| Q[Return Quay] <--> H
    H <--> D[Dive Lock]
    D -->|Bell + High in R2| R6[R6]
    R6 -->|Free return at High| D
```

| Screen | Purpose | What's taught | Enemies | Exits | Target | Likely first-time (unvalidated) |
|---|---|---|---|---|---:|---:|
| Lower Hall | Find CP1 and preview the dive | Read missing Bell and tide cues before climbing | One Soot Mite clear of CP1 and anchor | R1 Low, Hoist Well, Return Quay, Dive Lock, released ladder | 1:00 | 0:35–1:00 |
| Hoist Well | Raise the cargo deck | Use the opposing weight as a step | None | Lower Hall, Upper Gallery after hoist | 1:20 | 0:45–1:20 |
| Upper Gallery | Frame the lighthouse | Bait a dive away from the landing, then cross the bays | One Lamp Moth | Hoist Well, Broken Bridge | 1:00 | 0:30–0:55 |
| Broken Bridge | Reach R3 | Cross staggered supports and drop the ladder from the far bank | None | Upper Gallery, R3 Low, ladder to Lower Hall, fall to Hoist Well | 1:10 | 0:35–1:10 |
| Return Quay | Bypass R3 from the Market | Follow dock steps to Lower Hall and raise the tide there | None | R4 Low after Market clear, Lower Hall | 0:45 | 0:15–0:30 |
| Dive Lock | Enter R6 | Dive beneath the lintel with the Bell at High | None | Lower Hall, R6 High | 0:45 | 0:20–0:40 |

### Layouts and missed jumps · pending approval

```text
Lower Hall                      Hoist Well
                    ==> well                     |deck|  ==> gallery
R1 == CP1 == mite =/                    [weight] |====|
quay == anchor == dive lip      hall == control == catch =====
```

**Lower Hall** · A missed stair or mite hop lands on the lower floor beside the climb. **Hoist Well** · A miss from weight, deck or gallery lands on the fixed floor. Walk clear of the machinery to the control. The lowered weight must let a player remount the raised deck.

```text
Upper Gallery                   Broken Bridge
         moth   [lighthouse]                     == ladder > R3
well ==    ==    == > bridge    gallery ==   ==   |  |
     /=====catch=====                    |   |    |  v hall
                                      === to hoist ===
```

**Upper Gallery** · Every bay miss lands below the dive lane. Take fixed steps back to the first window. **Broken Bridge** · Any support miss, in either direction, lands by the hoist. Retry the climb or use the released ladder from the hall. A ladder slip lands on the hall floor.

```text
Return Quay                     Dive Lock
R4 dock ==                       hall ==/     [lintel]
          /==> Lower Hall          High ~~~~~~|    |
High ~~~~/                          Low ~~~~~~|    |
 Low ~~~/                               ===== dive ==> R6
```

**Return Quay** · Walk the steps. After a fall, float to either bank's steps at both tides. **Dive Lock** · No jump required. Float to the near steps after a blocked entry. With the Bell, reverse the swim under the lintel to the same steps.

**Soft-lock checks** · Repeat at both tides without Dash.

- **Hoist down** · Reach the control from Lower Hall and retreat to CP1 or R1. Death or reset before activation leaves the control reachable.
- **Hoist raised, ladder closed** · Die and reset separately, with CP1 active and with CP1 missed. From CP1 or Strand at Low, regain the well. Climb weight → raised deck → gallery without operating the hoist again. From R3, cross back or drop to the same safe floor.
- **Ladder released** · After recovery, verify both the ladder and raised hoist still reach Broken Bridge. Keep the cleared dock open in both directions.
- **Anchor access** · Without the Bell, reach the Lower Hall anchor from the dock, bridge catch and blocked dive. Toggle either way and retrace each path. From R6 at High, walk from the safe landing to that same anchor, CP1 and R1.

**Dash on return** · Try running jumps and late air Dashes both ways before and after each unlock. A burst must never skip the hoist, release the ladder from below or cross a locked dock. Water cancels Dash. Test the dive against the live R2 tide before applying the arrival tide.

| Diving Bell | Low in R2 | High in R2 |
|---|---|---|
| Missing | Block R6 | Block R6 |
| Owned | Block R6, return to anchor | Allow R6, arrive High |

If the player takes the ferry before collecting the Bell, return via Return Quay → R4 → R5. After pickup, take the ferry back at Low, raise the tide and dive.
