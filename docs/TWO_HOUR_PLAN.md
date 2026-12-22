# LowTide · Two-hour first playthrough

**Design proposal · 2026-12-13 · Target for the expanded game**

Aim for **at least 120 minutes** on a typical first playthrough from a fresh start to relighting the lighthouse. Plan for 140 minutes to leave room for faster puzzle solving. These are design targets. No human completion times have been recorded yet.

**First priority — measure R1–R3 and finish a complete playable route.** The [Sprint 1 rehearsal](LT-036.md) established that the route works with scripted keyboard input. It cannot tell us how long a new player needs to discover the solution.

The [course plan](../plan.md) and [MVP scope](MVP_SCOPE.md) still govern delivery. The seven-room forecast already exceeds the stress-adjusted effort budget. Keep the expansion separate from the course deadline. Before scheduling it, estimate level design, programming, art, testing and integration for each batch and record the scope decision under [change control](MVP_SCOPE.md#8-change-control).

## 1. What matters most

| Priority | Protect or add | Decision rule |
|---|---|---|
| **P0 · Essential** | A complete route, readable tide changes, safe jumps and returns, working checkpoints, persistent puzzle progress, the Diving Bell and a clear ending | Fix broken progression and unrecoverable traps before building another area. Every mandatory puzzle must work with the core abilities. |
| **P0 · Essential for the expansion** | A reason to reach the lighthouse, distinct challenges across the main route and a measured two-hour first playthrough | Players should understand the goal early and see the consequence of restoring the beacon. The main route must carry the playtime target without collecting secrets. |
| **P1 · Build next** | More connected spaces, puzzles that combine earlier lessons, shortcuts, environmental clues and quiet moments between difficult sections | Add one area at a time. Keep it if it introduces a new decision or changes how a familiar route works. |
| **P2 · Optional** | Tide Hook, Weighted Boots, secret rooms, collectible journals, extra animation, combat and decorative art | Defer first when capacity is tight. Prototype an ability only if it supports at least two distinct puzzles and a meaningful revisit. Reassess scope before making it mandatory. |

The expanded story could follow an apprentice lighthouse keeper guiding a rescue ship through the fog. The specific character, town name and cause of the flood are open creative choices. A simple version needs only three beats. Show the failed beacon and a waiting ship in Ferry Hall, reveal the submerged maintenance route in the Archive, then let the ship answer the restored light. The [Ferry Hall scene](../scenes/rooms/r2_shallows_hub.tscn) already draws a beam, so change its initial state if this story is adopted.

## 2. Build order

| Order | Work | Ready to move on when |
|---|---|---|
| **1 · Measure the existing build** | Use [LT-024](LT-024.md) and [LT-034](individual_tasks/SANA-SOK/LT-034_r3_playtest_report.md) with three first-time players. Time each room separately. Resolve whether the R3 workshop handle is required or optional. | The team has three observations, a decision on R3 and a ranked list of blockers with owners for LT-035. |
| **2 · Finish the core game** | Follow the approved room scope. In the seven-room version, finish the R4 floodgate and shortcut, R5 Bell, R2 revisit, R6 passage and R7 ending. Run LT-067 and LT-077. | A player can finish from R1 without debug assistance. Record baseline completion time, recovery failures and confusing steps. |
| **3 · Pilot one expansion** | Start with the Sunken Market. Add an auction floor and an upper machinery room around the existing sluice and floating cargo. Let players see the upper goal from below and open a quick return after solving it. | A fresh playtest shows how many minutes the new puzzle adds, whether players understand both tide states and how much team effort the area cost. Use those figures to size the next batch. |
| **4 · Expand in batches** | First deepen Flooded Street and the Archive. Next connect the Conduit and Lighthouse puzzles. Finally adjust the Shallows, Ferry Hall and return journeys using the timing results. | After each batch, test the whole route, compare it with the targets below and fix confusing or repetitive sections. Stop adding mandatory rooms once the duration and quality goals are met. |
| **5 · Validate and polish** | Run the final first-time playtest, resolve remaining progression and readability issues, then spend available time on optional discoveries and presentation. | The completion criteria below pass on the same build. |

## 3. Proposed world and pacing

Treat each of the seven existing locations as a district. The **21 rooms** below are a starting estimate for layout planning. Reuse the existing rooms within that count. Adjust the count after the Market pilot.

| District | Rooms | Target minutes | Main experience |
|---|---:|---:|---|
| R1 · The Shallows | 2 | 10 | Learn movement and restore access to the ferry. |
| R2 · Ferry Hall | 3 | 15 | Discover the lighthouse, inspect the blocked deep route and find the upper crossing. |
| R3 · Flooded Street | 3 | 20 | Raise the log, then redirect water to reach another part of the workshop. |
| R4 · Sunken Market | 4 | 25 | Use cargo at two water levels to reach separate controls, open the floodgate and unlock a shortcut. |
| R5 · Sunken Archive | 3 | 15 | Find the Diving Bell and learn submerged traversal in a safe space. |
| R6 · Drowned Conduit | 3 | 20 | Operate connected drainage chambers and find a safe passage beneath the lighthouse. |
| R7 · Lighthouse Engine | 3 | 20 | Combine low-water access, high-water platforming and diving to restore the beacon. |
| Required revisits and story beats | — | 15 | Return through the shortcut, use the Bell in Ferry Hall and see the ending. Count these minutes only once. |
| **Total** | **21** | **140** | **2 h 20 min** |

## 4. How to judge the two-hour goal

- **Measure a fresh first run.** Use at least five new players on the same revision. Record tester code, familiarity, room entry and exit times, hints, retries, optional detours, pauses, completion or stopping reason. Keep directed retries separate.
- **Count active main-route time.** Include exploration, puzzle solving, ordinary retries, required revisits and story beats. Exclude breaks, technical interruptions and optional side content. Report assisted and unfinished attempts separately.
- **Pass the proposed target** when at least 80% of participants finish unaided, at least five unaided finishes are recorded, and their median is at least 120 minutes. Report the range. Investigate runs over 150 minutes for unclear goals, repeated travel or difficult jumps.
- **If the game is short**, subtract the measured median from 120 minutes. Prioritize a new puzzle in the district that needs it most. If slow runs come from getting lost or repeating solved sections, improve cues or shortcuts before measuring again. Keep movement speed and reset times responsive.
