# The Last Lamplighter · Optional combat design

On 2026-12-27, TEK CHANSETHA approved retaining the existing enemies, combat, health, healing, Shade, Tollkeeper and Lantern Dash as optional features. Players must be able to complete the required puzzle route without winning a fight or using Dash. Developers can refine the encounter independently of this promotion. See the [PM decision and remaining approvals](MVP_SCOPE.md#sprint-2-combat-decision).

## Original proposal and alternatives

The original proposal called for enemies in every room and two bosses. The enemy names and art are original.

| Approach | Trade-off | Decision |
|---|---|---|
| One final boss | Rooms stay as they are; little combat before the end | Not chosen |
| Full action game | Fighting in every room | Original proposal only. The PM decision covers the existing optional encounters. |
| Puzzle boss with no health | Cheapest; not real fighting | Not chosen |

## Fighting

- **Standard moves:** side slash, up slash, down slash with bounce, run and jump.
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
- A gate drops behind the player. The auction stairs stay open throughout the encounter, so the
  player can reach the balcony and complete the market puzzle with the Tollkeeper alive.
- Anchor slam with shockwaves, anchor throw along the floor (jump it), leap onto the player (run under it).
- At half health it roars, speeds up, and its blows shake bells from the rafters.
- Four successful swings reach the stagger threshold. Ten damaging swings defeat it and win the
  Lantern Dash.

### The rhythm: read, dodge, punish

The fight is a loop, not a damage race. Each rule below is held by a check in `combat_test`.

- **Every blow is named before it lands.** Each wind-up paints the stretch of floor its blow will
  cover, with a bright line at the edge to get behind. The slam's band is tall (leave it); the
  thrown anchor's is low along the lane (jump it); the leap's is a square at the spot it has
  already committed to, so walking off it works. `marked_zone()` returns that span and is the same
  span the blow actually covers, so the marker cannot lie.
- **Slam and throw damage follow the floor markers.** The slam checks its marked band, then
  releases visible traveling shockwaves. The throw's marker includes the anchor's 30 px damage
  radius along its full path to the endpoint fixed during the wind-up. The leap can hurt on contact
  during flight and landing.
- **Every attack leaves it winded.** `RECOVER` (1.25 s, 0.9 s enraged) follows every blow. It is
  slumped over the anchor, dimmed, harmless to touch, and open to a slash or a pogo. Recovery is
  longer than a heal, so a clean dodge can be spent on a flame instead of damage.
- **It cannot be answered by counting.** The three openers are picked at random from those in
  range, and never the same one three times running.
- **The turn into the second phase cannot wound.** The roar throws the player clear instead of
  catching them where the fight just taught them to stand.
- **The arena platforms give the player height.** From the west crate, the west plank leads to the
  high perch or continues east to the east crate and plank. All five platforms are one-way. The
  walkable slope connects directly to the balcony and the route to SW2.
- **A plank is a refuge, not a hiding place.** Fighting from above shakes one bell loose overhead,
  in either phase.
- **Bells fall from where they hang.** Two bells fall from four fixed rafter positions in the
  second phase. The two posts are always separated by at least one lane.
- **The active checkpoint stays selected.** Entering the arena keeps the player's active lamp.
  Defeat or Reset returns the player to that lamp. Leaving the arena restores the warden's starting
  position, facing and health, clears hazards and attack history, and reopens the gate.

| One-way platform | World position (x, y) | Size (px) |
| --- | --- | --- |
| West crate | (1990, 368) | 70 × 37 |
| West plank | (2060, 300) | 100 × 14 |
| High perch | (2030, 214) | 80 × 14 |
| East crate | (2164, 226) | 64 × 30 |
| East plank | (2228, 178) | 80 × 14 |

**The Snuffer (unapproved proposal)** would be a soot moth at the lighthouse that ate its flame.
- Swoops, slams and drops soot that can be slashed.
- At half health it snuffs the arena lamps and cannot be hurt in the dark. Relight them while dodging.
- Defeating it relights the lighthouse and ends the game.

## Build order

Each stage leaves a playable game, so work can stop after any of them.

1. Health, damage, death and the soot mite, tried in R3. **Built**: two mites in R3; `scripts/state/health.gd`, `scripts/enemies/soot_mite.gd`, `combat_test`. Spikes still send the player straight to the lamp.
2. Lamp moth and drowned sentry, placed in R1–R4. **Built**: mites in R1–R3, moths in R2–R4, sentries in R3–R4; `scripts/enemies/`. `playable_respawn_test` removes enemies so it checks progression only.
3. The Tollkeeper. **Built** on the east floor of R4. Neither the Market entrance nor the arena sets a checkpoint. Before CP2, defeat and reset return to CP1 or to the R1 start if CP1 was missed.
4. The lighthouse arena and the Snuffer remain outside the current approval.

## Metroidvania feel (built)

- **Hit feel:** a split-second freeze, camera shake and sparks on every hit. Overlapping hits keep
  time slowed until the last outstanding freeze expires, even while paused. A side slash pushes
  the player back (`scripts/world/juice.gd`).
- **Lantern oil:** each wounding slash adds 1 of 9. Hold `,` (gamepad B) while standing still to spend 3 on a flame. Death empties it.
- **Lantern Dash:** beat the Tollkeeper to unlock one dash per jump on the keyboard period key (`.`).
  Entering water cancels an active burst and keeps its cooldown. Dash is optional throughout the required route.
- **Not built:** paths that need the dash, a map, enemies returning when resting at a lamp.

## Ownership

`plan.md` assigns attack and health (LT-069) and enemy AI (LT-080) to SOK SANA, and health UI (LT-076) to TEK CHANSETHA. Agree who builds what before coding. Bosses have no task yet.

### Historical tuning at one wound per swing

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

The player sprite scale changed from 2.0 to 1.25. The body collider changed from 34 × 76 px to
28 × 66 px to fit the sprite.

**You had to stand on top of an enemy to hit it.** Measured with
`scenes/tests/reach_probe.tscn` on Godot 4.8, increasing the distance from a stationary mite until
the side slash stops landing.

| | Before | After |
|---|---|---|
| Centre to centre | 116 px | 136 px |
| Clear air between bodies | 78 px | 101 px |
| `HookShape` | 79x65 at x=47.5 | 110x76 at x=63 |

The hitbox also drops lower (down to the player's feet) so short enemies like
the soot mite are hittable without aiming down. The slash streak is drawn at
`SLASH_STRETCH` 1.25 so the arc ends where the hitbox ends -- without it the
hitbox would reach past anything the player can see.

Note that the drowned sentry still forces close-quarters fighting by design:
it is invulnerable except while it pants after a charge, and a charge ends
next to you. Reach does not change that; its `RECOVER` window would.
