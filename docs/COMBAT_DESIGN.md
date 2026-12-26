# The Last Lamplighter: action design (proposed, not approved)

LowTide becomes an action Metroidvania: enemies in every room and two bosses. Puzzles stay as short breaks between fights.

This changes `MVP_SCOPE.md`, which makes combat conditional and excludes bosses. It needs team and instructor approval. Enemy names and art are original.

## Approaches considered

| Approach | Trade-off | Decision |
|---|---|---|
| One final boss | Rooms stay as they are; little combat before the end | Not chosen |
| Full action game | Most work; fighting in every room | **Chosen** |
| Puzzle boss with no health | Cheapest; not real fighting | Not chosen |

## Fighting

- **Moves:** the existing side slash, up slash, down slash with bounce, run and jump. No new buttons.
- **Health:** 5 lantern flames, shown top left. A hit costs one and knocks the player back, followed by 1 second of safety.
- **Healing:** touching a checkpoint lamp refills all flames.
- **Death:** no flames left returns the player to the active lamp. Defeated bosses stay defeated; ordinary enemies return.

## Enemies

| Enemy | Behaviour | Slashes to defeat | Rooms |
|---|---|---|---|
| Soot mite | Walks a ledge and turns at the edges | 2 | R1, R2, R3 |
| Lamp moth | Hovers, then dives at the player; can be bounced on | 1 | R2, R3, R4 |
| Drowned sentry | Armoured while it waits and charges; open to attack while it pants afterwards | 4 | R3, R4 |

## Bosses

**The Tollkeeper** (Market, R4): the drowned warden, a towering figure in diving armour with a ship's anchor and a lantern caged in its chest.
- A gate drops behind the player and the auction stairs stay drawn up until it falls.
- Anchor slam with shockwaves, anchor throw along the floor (jump it), leap onto the player (run under it).
- At half health it roars, speeds up, and its blows shake bells from the rafters.
- 7 hits stagger it. 20 hits defeat it and win the Lantern Dash.

### The rhythm: read, dodge, punish

The fight is a loop, not a damage race. Each rule below is held by a check in `combat_test`.

- **Every blow is named before it lands.** Each wind-up paints the stretch of floor its blow will
  cover, with a bright line at the edge to get behind. The slam's band is tall (leave it); the
  thrown anchor's is low along the lane (jump it); the leap's is a square at the spot it has
  already committed to, so walking off it works. `marked_zone()` returns that span and is the same
  span the blow actually covers, so the marker cannot lie.
- **Touching it only hurts while a blow is landing.** A wind-up is a warning, not a punishment:
  the player is standing against it when one starts, and gets the whole wind-up to read and leave.
- **Every attack leaves it winded.** `RECOVER` (1.25 s, 0.9 s enraged) follows every blow. It is
  slumped over the anchor, dimmed, harmless to touch, and open to a slash or a pogo. Recovery is
  longer than a heal, so a clean dodge can be spent on a flame instead of damage.
- **It cannot be answered by counting.** The three openers are picked at random from those in
  range, and never the same one three times running.
- **The turn into the second phase cannot wound.** The roar throws the player clear instead of
  catching them where the fight just taught them to stand.
- **The arena gives the player somewhere to go.** It was a flat 835 px corridor: the only
  platform sat 200 px above the top of a jump, so the whole move set was walk left, walk right.
  It now has a climb on each side — a crate to step onto, a jump-through plank above it, and one
  high perch in the middle. The planks sit above the slam's reach, so they are a refuge from a
  ground blow and the height to come down on its head from; the crates do not, so they are a step
  and not a hiding place.
- **A plank is a refuge, not a hiding place.** Fighting from above shakes one bell loose overhead,
  in either phase.
- **Bells fall from where they hang.** They used to drop at the player's x and ±170 — a 370 px
  blanket on your head, every heavy blow. They now come down from six fixed posts in the rafters,
  two at a time, never from neighbouring posts, so there is always a lane to stand in and the
  hall is something the player learns.
- **A defeat costs seconds, not a room.** Stepping into the arena makes the gate the place a
  defeat returns to (`Ids.SPAWN_ARENA`): a 0.6 s walk back, not a trip from the R2 dock. It sets
  no lamp, so the three planned checkpoints are untouched.

Measured with a bot that reads the tells, over three fights: 19–40 s, 0–10 hits taken, 7–13
windows long enough to heal in. The harness lives in the scratchpad, not the repo.

**The Snuffer** (lighthouse top, new room): a soot moth that ate the lighthouse flame.
- Swoops, slams and drops soot that can be slashed.
- At half health it snuffs the arena lamps and cannot be hurt in the dark. Relight them while dodging.
- Defeating it relights the lighthouse and ends the game.

## Build order

Each stage leaves a playable game, so work can stop after any of them.

1. Health, damage, death and the soot mite, tried in R3. **Built**: two mites in R3; `scripts/state/health.gd`, `scripts/enemies/soot_mite.gd`, `combat_test`. Spikes still send the player straight to the lamp.
2. Lamp moth and drowned sentry, placed in R1–R4. **Built**: mites in R1–R3, moths in R2–R4, sentries in R3–R4; `scripts/enemies/`. `playable_respawn_test` removes enemies so it checks progression only.
3. The Tollkeeper. **Built**: east floor of R4, with the read-dodge-punish rhythm above. Adds a checkpoint lamp at the R4 entrance, a fourth beyond the three planned checkpoints.
4. The lighthouse arena and the Snuffer.

## Metroidvania feel (built)

- **Hit feel:** a split-second freeze, camera shake and sparks on every hit; a side slash pushes the player back (`scripts/world/juice.gd`).
- **Lantern oil:** each wounding slash adds 1 of 9. Hold `,` (gamepad B) while standing still to spend 3 on a flame. Death empties it.
- **Lantern Dash:** won by beating the Tollkeeper. Press `.` (gamepad LB); one dash per jump. A second traversal ability is outside `MVP_SCOPE.md` and needs approval.
- **Not built:** paths that need the dash, a map, enemies returning when resting at a lamp.

## Ownership

`plan.md` assigns attack and health (LT-069) and enemy AI (LT-080) to SOK SANA, and health UI (LT-076) to TEK CHANSETHA. Agree who builds what before coding. Bosses have no task yet.

### Why the warden still takes twenty hits

The fight felt long, so the obvious lever was to cut its health. Measured across 56 bot fights in
the 525 px hall, that lever is backwards.

| Health | Idle | Oil a wound | Won | Mean of won fights |
|---|---|---|---|---|
| 20 | 0.70 s | 1 | 5 / 8 | 30.0 s |
| 16 | 0.70 s | 1 + 1 every 4th | 4 / 8 | 30.9 s |
| 16 | 0.45 s | 1 + 1 every 4th | 8 / 18 | 26.9 s |
| 16 | 0.45 s | 1 + 1 every 2nd | 5 / 10 | 31.7 s |
| **20** | **0.45 s** | **1 + 1 every 4th** | **9 / 10** | **30.4 s** |

Two things the warden gives the player scale with its hit count: a stagger every seventh wound,
worth 2.2 s of free hitting, and one lantern oil a wound against a three-oil flame. Taking it from
twenty hits to sixteen removes a stagger's worth of safety and a flame's worth of healing, so the
fight gets *harder* while barely getting shorter — sixteen hits still took about as long, because
the length lives in the attack cycle, not the health pool.

What did work was paying for the same fight more generously and cutting the one timing the player
cannot use: the idle pause between blows, where there is nothing to read and nothing to answer.
Wind-ups were left alone, because they are the tells, and shortening a tell is how the fight became
unfair the first time.

So the fight is the same length and much more survivable, not shorter. Shortening it honestly means
giving the player more damage per window, which is a change to the player and not to the warden.

### Shortening it: two wounds a swing

Measured 2026-12-24. The swing itself was never the limit. A side slash is 0.16 s long and strikes
at 0.07 s, so a player who stands next to the warden could land six a second; at twenty wounds in
thirty seconds they were landing one wound every 1.5 s. The fight was paced by how many openings
the player had to wait through, not by how fast they could hit.

So an opening is now worth more: `SLASH_DAMAGE` is 2, and everything counted per swing is divided
by it, to keep the player's budget per *wound* exactly what it was.

| Counted per swing | One wound a swing | Two wounds a swing | Per wound |
| --- | --- | --- | --- |
| Swings to kill | 20 | 10 | — |
| `HITS_TO_STAGGER` | 7 | 4 | a stagger every 7-8 wounds, unchanged |
| Oil a swing | 1 | 2 | one oil a wound, unchanged |
| Bonus oil | every 4th wound | every 4th wound | unchanged |

Twenty bot fights: **20 won, mean 20.6 s**, against 9/10 and 30.4 s before. A third shorter at the
same survivability, because nothing the player relies on was taken away — only the waiting was.

This is why cutting `MAX_HEALTH` failed and this did not. Both reduce the number of swings, but
cutting health reduces the swings while leaving the per-swing budgets alone, which silently cuts
the player's healing and free damage with it. Dividing the per-swing numbers by the same figure
keeps the budget whole.

## Death has a price: the shade

Until now a defeat cost nothing. The lantern refilled to five at the checkpoint lamp and the
room reset, so dying was a short walk, not a loss. That is the one thing a Metroidvania cannot
afford to get wrong: if failure is free, nothing in the room is tense.

What a defeat costs now:

| | Before | After |
|---|---|---|
| Flames at respawn | 5 of 5 | 4 of 4 — the fifth slot is struck through |
| Oil | lost | left on the ground where you fell |
| To get them back | — | return to the spot and break the shade |

**The shade** (`scripts/enemies/shade.gd`) is what the lantern leaves behind: the player's own
silhouette drained of colour, with the same two points of light in the hood. It drifts toward
the player at 46 px/s, ignores the floor, costs a flame on contact like any other creature, and
takes three slashes. Breaking it calls `Health.reclaim()`, which mends the lantern, returns the
flame **lit**, and gives back every drop of oil it was holding.

There is only ever one shade, and it is always the newest death. Dying again before you reclaim
the last one forfeits that oil and moves the shade to where you just fell — but the lantern only
ever cracks once, so a bad run cannot spiral below four flames.

**Why the walk is the point.** The cost is not really the flame; it is that the room which just
beat you has to be crossed again while you are weaker than you were when it beat you. That is
the whole reason the shade waits where you died instead of following you to the lamp.

Tuning lives in `shade.gd` (`DRIFT`, `health`) and `health.gd` (`max_flames`). Covered by
`scripts/tests/shade_test.gd` — 21 checks.

## Smaller figure, longer nail

Two complaints, measured rather than guessed.

**He looked cute, and he looked as big as the things he fights.** The cuteness
was never the body: it was 195 pure-white round eye pixels and a warm ring of
trim around the hood opening, which together made the hood read as a face
instead of a void. Both are per-pixel properties, so a script reshaped every
eye into a slit and cooled every trim pixel across all 98 frames of all 21
sheets, leaving Nakry's silhouettes and animation untouched. Two earlier
attempts to change his proportions programmatically (scaling the hood block,
and cutting rows from the cloak) both wrecked the art and were abandoned;
changing his shape needs a real redraw, not surgery.

The size came off the scale instead: `AnimatedSprite2D` 1.5 -> 1.25, with the
body collider following it from 34x76 to 28x66 so the art still sits on the
collider. A smaller body only ever opens space up, never closes it, so no
room's traversal tightens; all 12 test scenes still pass.

**You had to stand on top of an enemy to hit it.** Measured with
`scenes/tests/reach_probe.tscn`, which walks an enemy away from the player
until the side slash stops landing:

| | Before | After |
|---|---|---|
| Centre to centre | 116 px | 144 px |
| Clear air between bodies | 78 px | 109 px |
| `HookShape` | 79x65 at x=47.5 | 110x76 at x=63 |

The hitbox also drops lower (down to the player's feet) so short enemies like
the soot mite are hittable without aiming down. The slash streak is drawn at
`SLASH_STRETCH` 1.25 so the arc ends where the hitbox ends -- without it the
hitbox would reach past anything the player can see.

Note that the drowned sentry still forces close-quarters fighting by design:
it is invulnerable except while it pants after a charge, and a charge ends
next to you. Reach does not change that; its `RECOVER` window would.
