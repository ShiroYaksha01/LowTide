# The Last Lamplighter · Optional combat design

On 2026-12-27, TEK CHANSETHA approved retaining the existing enemies, combat, health, healing, Shade, Tollkeeper and Lantern Dash as optional features. Players must be able to complete the required puzzle route without winning a fight or using Dash. Developers can refine the encounter independently of this promotion. See the [PM decision and remaining approvals](MVP_SCOPE.md#sprint-2-combat-decision).

## Approved changes in the pv2 integration

On 2027-01-01, TEK CHANSETHA approved both changes as project manager. See the [MVP scope decision](MVP_SCOPE.md#pv2-combat-decision).

| Change | Approved behavior | Acceptance check |
|---|---|---|
| Lantern Flare | Optional attack with a three-oil cost and three starting oil. | Reach the Archive without casting Flare, defeating the Tollkeeper or using Dash. |
| Shade removal | Replace Shade recovery with the death sequence below. | Defeat restores all five flames at the active checkpoint without requiring a Shade encounter. |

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
- **Death:** no flames left plays the death screen (see Dying) and returns the player to the active lamp. Defeated bosses stay defeated; ordinary enemies return.

## Enemies

| Enemy | Behaviour | Slashes to defeat | Rooms |
|---|---|---|---|
| Soot mite | Walks a ledge and turns at the edges | 2 | R1, R2, R3 |
| Lamp moth | Hovers, then dives at the player; can be bounced on | 1 | R2, R3, R4 |
| Drowned sentry | Armoured while it waits and charges; open to attack while it pants afterwards | 4 | R3, R4 |

## Bosses

**The Tollkeeper** (Market, R4): the drowned warden, a towering figure in diving armour, crowned with
a broken ship's wheel, with a ship's anchor on a chain and a shuttered lantern in its chest. Rebuilt
2026-12-31: a hall of its own, seven attacks, new art (`tools/make_boss_art.py`), and a fight that
cannot be won by mashing.

### The hall

The fight used to sit in 525 px of floor under the auction stairs. It now has the toll hall, 1360 px of
flat floor east of the Floodgate and the Archive door (`arena_left` 3420, `arena_right` 4780).

- **Still optional.** The market puzzle, the ferry, the lift and the way to R5 all lie on the near side
  of its gate. Deleting the `Tollkeeper` node leaves the route intact (LT-064 section 7).
- **Flat and empty.** Its attacks fill the floor, so nothing stands on it. The planks and crate of the
  old arena are gone. Height comes from jumping and from pogoing off the warden.
- **A low door, then a high room.** The passage past the Archive door is 160 px high; the hall opens to
  three windows over the harbour, with six toll bells hanging from one beam (`scripts/world/bell_rack.gd`).
- **The warden is seen first.** It kneels dark in mid-hall. Passing x 3640 drops the gate and wakes it.
- **The shot holds both of them.** The camera rests between player and warden and stops at the walls.

### Armour and opening

- While it acts its lantern is shuttered: a swing chips 1 of its 240 health and pays no oil.
- Winded, on its knees or spitting coals, the shutters hang open: a swing takes 4 and pays 1 oil. A
  flare is worth four swings (4 or 16) for 3 oil.
- Four swings at the shuttered armour are answered with the whirl. If the whirl lands, the opening after
  it is half as long, so standing there and mashing loses.
- Eighteen swings into the open lantern put it on its knees for 2.4 s.

### Attacks

| Attack | Phase | Tell | Answer |
| --- | --- | --- | --- |
| Slam | 1, 2 | Anchor overhead, tall band in front | Leave the band, jump the shockwave. Phase 2 follows with a second, 110 px on |
| Throw | 1, 2 | Anchor drawn back, low lane of 620 px | Jump it going out and coming back |
| Leap | 1, 2 | Deep crouch, square on the landing spot | Walk off the square or run under |
| Whirl | 1, 2 | Coils behind itself, band 200 px to both sides | Get out; it is too tall to jump |
| Coals | 1, 2 | Leans back, five marks 130 px apart (seven in phase 2) | Stand between them, or rush the open lantern |
| Toll | 2 | Anchor held upright | Three strokes: each sends shockwaves and drops two bells |
| Skyfall | 2 | Hauls itself up its chain | The mark follows the player, then locks for 0.5 s. Three falls |

### The rhythm: read, dodge, punish

The fight is a loop, not a damage race. Each rule below is held by a check in `combat_test`.

- **Every blow is named before it lands.** `marked_zone()` returns the painted span and is the same span
  the blow covers, so the marker cannot lie. Tall bands must be left, low ones jumped. Coals and bells
  carry their own marks. Each wind-up also reaches a pose of its own early and holds it, trembling.
- **A shockwave cannot hurt for its first 0.32 s.** Without this, a player just outside the slam's band
  had about 0.1 s to jump.
- **Every attack leaves it winded**: 1.3 s, or 1.9 s after coals, toll and skyfall (78% of that in phase
  2). Both are longer than a heal.
- **It cannot be answered by counting.** Attacks are weighted by range, never the same three times
  running, and the toll and skyfall never twice.
- **The turn into the second phase cannot wound.** The roar throws the player clear.
- **Bells fall from where they hang**, in pairs three posts apart, and new ones are let down after.
- **The active checkpoint stays selected.** A player taken out of the hall resets the fight.

### Measured (2026-12-31, bot fights)

| Player | Won | Length of won fights |
| --- | --- | --- |
| Mashes attack beside it, 60 presses a second | 1 of 32 | 24 s; otherwise dies after 10 to 23 s |
| Reads the tells 0.25 s late, misses 10% | 19 of 20 | 38 to 79 s |
| The same, misses 30% | 14 of 20 | 44 to 92 s |

Two batches with the final rules, the second after the warden's resting place moved.
The first build of this fight (90 health, armour worth half) lost 4 of 8 to the masher in 15 s. Bots
show the shape of the curve, not how hard it feels: tune with people.

### What it borrows

The structure follows Hollow Knight's bosses: armour that must break before the soft part shows, long
attacks that bring things down from the ceiling and are added after a stagger
([False Knight](https://hollowknight.wiki.fextralife.com/False+Knight), community wiki), wind-up and
recovery as the opening to punish ([pattern notes](https://saschb2b.github.io/game-mechanics/games/hollow-knight/patterns)),
and attacks picked by where the player stands
([Team Cherry, reported by GamesRadar](https://www.gamesradar.com/games/platformer/compared-to-hollow-knight-silksong-reworked-how-the-bosses-pick-their-attacks-and-suddenly-i-realize-why-i-got-crushed-so-often)).
Read 2026-12-31 through search summaries. No source gave arena sizes or frame counts; those are ours.

**The Snuffer (unapproved proposal)** would be a soot moth at the lighthouse that ate its flame.
- Swoops, slams and drops soot that can be slashed.
- At half health it snuffs the arena lamps and cannot be hurt in the dark. Relight them while dodging.
- Defeating it relights the lighthouse and ends the game.

## Build order

Each stage leaves a playable game, so work can stop after any of them.

1. Health, damage, death and the soot mite, tried in R3. **Built**: two mites in R3; `scripts/state/health.gd`, `scripts/enemies/soot_mite.gd`, `combat_test`. Spikes still send the player straight to the lamp.
2. Lamp moth and drowned sentry, placed in R1–R4. **Built**: mites in R1–R3, moths in R2–R4, sentries in R3–R4; `scripts/enemies/`. `playable_respawn_test` removes enemies so it checks progression only.
3. The Tollkeeper. **Built** in the toll hall at the east end of R4. Neither the Market entrance nor the arena sets a checkpoint. Before CP2, defeat and reset return to CP1 or to the R1 start if CP1 was missed.
4. The lighthouse arena and the Snuffer remain outside the current approval.

## Metroidvania feel (built)

- **Hit feel:** a split-second freeze, camera shake and sparks on every hit. Overlapping hits keep
  time slowed until the last outstanding freeze expires, even while paused. A side slash pushes
  the player back (`scripts/world/juice.gd`).
- **Lantern oil:** a new game starts with 3 of 9, and each wounding slash adds 1. Hold `,` (gamepad B) while standing still to spend 3 on a flame. Death empties it.
- **Lantern Flare (special, Q / gamepad RB):** spends 3 oil, the price of a flame, to throw a ball of
  fire 560 px. It does 2 wounds to every creature in line (four swings' worth on the Tollkeeper), burns through the
  drowned sentry's armour and pays no oil back. Walls stop it. A hit during the 0.13 s wind-up cancels
  it and keeps the oil. Without enough oil the measure flashes red. It cannot be cast while swimming.
- **Effects:** the slashes, hit sparks, kill burst and flare come from the Pixel Effects panel. Sources are in
  `pixelfx/fx/`, sheets in `pixelfx/exports/`. Re-export with `omg pixelfx export melee/hook-slash` and so on.
- **ELITE FELLED:** the moment the Tollkeeper is gone, huge white words cut in and stand in the hall behind
  the player (`scripts/world/big_title.gd`), hold 3.2 s and fade over 1.4 s. A small line names the dash and its key.
  The arena's wide shot holds until they are gone, then closes in over 1.1 s, so the words never slide.
- **Lantern Dash:** beat the Tollkeeper to unlock one dash per jump. Tap Space (gamepad RT) to dash; hold it
  to sprint. A press shorter than 0.2 s counts as a tap, so the dash starts when the button is let go.
  Nothing can take a flame during the dash or for 0.22 s after it, enough to pass right through a small enemy while moving. Spikes still send the player to the lamp.
  Entering water cancels an active burst and keeps its cooldown. Dash remains optional throughout the required route.
- **Not built:** paths that need the dash, a map, enemies returning when resting at a lamp.

## Ownership

`plan.md` assigns attack and health (LT-069) and enemy AI (LT-080) to SOK SANA, and health UI (LT-076) to TEK CHANSETHA. Agree who builds what before coding. Bosses have no task yet.

### Historical tuning at one wound per swing

This section and the next describe the old 525 px arena and are kept for their reasoning only.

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

### Shortening it: two wounds a swing (historical)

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

## Dying

The shade that used to wait where you fell, and the flame it held, are gone. A defeat costs the walk
back and the oil in the lantern; all five flames are lit again at the lamp.

Defeat, spikes and falling out of a room are deaths and play in full. The player's own reset (R, or
Back to lamp) has no death screen and wakes the player 2.8 times faster.

| Beat | Seconds | What happens |
|---|---|---|
| The fall | 1.25 | A hard freeze, then the `death` clip: down on the knees, the lantern set down, its flame and light out, the cloak left empty. No input counts |
| The dark | 1.15 | `death_transition.gdshader` closes from the edges of the screen to the body |
| Hush | 0.45 | Black |
| YOU DIED | 1.3 in, 1.2 held, 0.8 out | Grows 10% while it shows. Jump, attack or accept cuts the hold short |
| Hush | 0.45 | The room has changed behind the black |
| The lamp | 1.7 | The same shader backwards, from the player outward. The `respawn` clip starts 0.7 s in: embers gather, the player kneels, wakes and stands |

A player who is dying or waking cannot be hit. Timings are constants in `scripts/ui/death_screen.gd`
and `scripts/world/respawn.gd`; the clips are drawn by `tools/make_player_art.py`. Covered by
`scripts/tests/death_screen_test.gd`, 32 checks.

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

**Redrawn on 2026-12-30.** `tools/make_player_art.py` now draws him from scratch: 25 clips in
`assets/sprites/player/lamplighter/`, at the rooms' own pixel size (sprite scale 2.0, feet on row 56).
Walk, dash, look up, look down and heal are new clips. The strike timings and colliders did not change.
On 2026-12-31 he got a dark blue cloak and white eyes. The eyes are a separate sprite (`eyes.png`,
`scripts/player/player_eyes.gd`) that blinks at random every 1.8 to 5 seconds. The `jump` and `apex` frames are
picked by vertical speed, not time, so a tap and a full hold both stay in step. The swim clips are 8-frame
strokes joined by `swim_lean`, which tips the body between upright and level. 27 clips in total. The tint
`tide_pool.gd` draws over swimmers went from 74% to 40% opaque so the strokes can be seen.
The rest of this section describes the earlier sheets.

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
the soot mite are hittable without aiming down. The slash crescents are drawn to
fill the hitboxes, so nothing lands past what the player can see.

Note that the drowned sentry still forces close-quarters fighting by design:
it is invulnerable except while it pants after a charge, and a charge ends
next to you. Reach does not change that; its `RECOVER` window would.
