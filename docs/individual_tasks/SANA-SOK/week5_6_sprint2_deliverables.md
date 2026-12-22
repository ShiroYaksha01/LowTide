# LowTide — Weeks 5–6 Deliverables (SOK SANA)

**Sprint:** Sprint 2 (Weeks 5–6 / `2026-W52`–`2027-W01`: `2026-12-21` to `2027-01-04` · Dev ends Dec 31, Closeout Jan 4)<br>
**Owner:** SOK SANA<br>
**Tasks Covered:** `LT-048` (6 h, P0) + `LT-049` (3 h, P0) + `LT-059` (6 h, P0) + `LT-060` (3 h, P1) = **18 h engineering** (9 h/week average across 2 weeks)<br>
**Focus:** Underwater traversal, Diving Bell deep-water access gating, and R6 deep-water entrance physics.

---

## 1. LT-048: Implement Basic Underwater Movement (6 h · `2026-12-21` · P0 · 8 SP)

**Depends on:** `LT-026`, `LT-027`<br>
**Done when:** Stable deep-water movement in test chamber.

**Recorded evidence** — [LT-048 chamber results](../../LT-048.md) on Godot 4.7.2 (**10/10 passed**).

### Action Items
- [x] **Smooth underwater physics (`scripts/player/player.gd`)** — Added entry speed limiting, acceleration, drag, surface exit boost, `is_underwater()` and `get_water_depth()`.
- [x] **Build deep-water test chamber:** Created `scenes/tests/underwater_movement_test.tscn` & `scripts/tests/underwater_movement_test.gd` (`360 px` deep pool, dry decks, submerged ceiling, submerged wall pillar).
- [x] **Verify in Godot 4.7.2:** Verified water entry damping (`speed = 0.0`, no tunneling), normalized diagonal movement (`209.3 <= 235.0`), drag settling (`0.00`), submerged ceiling/wall collision, and clean surface breach onto dry `RightDeck`.
- [x] Opened [PR #53](https://github.com/ShiroYaksha01/LowTide/pull/53) from `LT-048` into `dev`.

---

## 2. LT-049: Implement Diving Bell Water Access Checks (3 h · `2026-12-22` · P0 · 2 SP)

**Depends on:** `LT-048`, `LT-017`<br>
**Done when:** Deep-water entry respects ability flag.

**Recorded evidence** — The Diving Bell chamber passed 9/9 checks on Godot 4.8 after resolving the dev conflicts in [PR #54](https://github.com/ShiroYaksha01/LowTide/pull/54). See the [LT-049 retest results](../../LT-049.md#pr-54-retest-on-2026-12-22).

### Action Items
- [x] **Create `DeepWaterBarrier` (`docs/STATE_MODEL.md` §7):** Added reusable `scenes/world/deep_water_barrier.tscn` + `scripts/world/deep_water_barrier.gd` reading `WorldState.has_ability(Ids.DIVING_BELL)` and reacting to `ability_gained`, `tide_changed`, and `state_reset`.
- [x] **Block deep-water entry before pickup:** Blocks diving past barrier (`y = 320.0`) with clear `Need Diving Bell` visual cue while unowned.
- [x] **Allow entry once owned:** Unlocks live on `DivingBellPedestal` pickup (`access_changed(true)`), supports optional `require_high_tide`, and re-locks on `WorldState.new_game()`.
- [ ] **Review [PR #54](https://github.com/ShiroYaksha01/LowTide/pull/54):** Review the conflict resolution and retest evidence before merging to dev.

---

## 3. LT-059: Connect Diving Bell to Underwater Movement (6 h · `2026-12-28` · P0 · 5 SP)

**Depends on:** `LT-048`, `LT-049`<br>
**Done when:** Pickup changes underwater traversal as designed.

### Action Items
- [ ] **Connect `Ids.DIVING_BELL` to `scripts/player/player.gd`:** Gate deep-dive traversal behavior on `WorldState.has_ability(Ids.DIVING_BELL)`:
  - Without Diving Bell: surface-only swimming / depth cap so the player cannot dive into deep conduits (`R6`).
  - With Diving Bell: full deep-water diving, stable underwater control, and unobstructed submerged traversal.
- [ ] **Live pickup transition:** Verify collecting `DivingBellPedestal` (`WorldState.gain_ability(Ids.DIVING_BELL)`) immediately enables deep-dive movement without requiring a room reload, and persists across room transitions/respawns (`LT-018`).
- [ ] **Verify in Godot 4.7.2 & PR:** Test before pickup, immediately after pickup, and after `WorldState.new_game()` in Godot 4.7.2; commit on branch `LT-059` and open PR to `dev`.

---

## 4. LT-060: Prototype R6 Deep-Water Entrance Physics (3 h · `2026-12-30` · P1 · 2 SP)

**Depends on:** `LT-059`<br>
**Done when:** Underwater entrance route works in test scene.

### Action Items
- [ ] **Build R6 entrance physics test scene:** Prototype the `R2 → R6` submerged entrance chute and `R6 → R2` safe High-Tide return landing (`docs/GDD.md` §10 & `docs/LT-018.md` §7).
- [ ] **Verify departure & arrival physics:**
  - `R2 → R6` requires `WorldState.has_ability(Ids.DIVING_BELL)` **and** `WorldState.tide == GameTypes.Tide.HIGH`.
  - Swimming through the underwater entrance route reaches the transition cleanly without snagging on conduit corners.
  - Returning `R6 → R2` arrives at a safe High-Tide landing with no repeated Bell/tide departure block and clear access to the hub & Tide Anchor.
- [ ] **Verify in Godot 4.7.2 & PR:** Run automated entrance & return traversal checks in Godot 4.7.2, commit on branch `LT-060`, and open PR to `dev`.

---

## Sprint 2 Git & Logging Workflow (`docs/team-working-agreement.md`)

Always branch each task cleanly (`LT-048` → `LT-049` → `LT-059` → `LT-060`):

- **Commit format:** `feat(LT-048): ...`, `feat(LT-049): ...`, `feat(LT-059): ...`, `feat(LT-060): ...`
- **PR target:** **`dev`**, using `.github/pull_request_template.md` with Godot 4.7.2 test steps and results.
- **Actual-hours log:** Record every completed session in `docs/individual_tasks/SOK-SANA.md` before Dev Freeze (Dec 31) and Sprint 2 Closeout (Jan 4).
