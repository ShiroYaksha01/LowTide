# LT-034 · Review 03 · LowTide playtest

[Back to the R3 playtest report](../LT-034_r3_playtest_report.md) · 2026-12-20T12:43:33+07:00 · `07aa34f` · Windows Godot 4.7.2

**Automated review.** This document paraphrases the supplied review and its illustrated companion. The reviewer used scripted inputs at a fixed 60 FPS. This run contributes no human participants to LT-034.

**6/10 for the playable prototype.** The reviewer would keep playing to see what later tide puzzles do, but would hold off on recommending this build to friends. They rated the concept’s potential **8.5/10**. The highlight was watching a submerged log rise into a bridge that the player could cross.

![The player stands on the raised log between the tide control and the R4 exit.](elog.png)

## What changed the outcome

### The checkpoint can be missed

From the [Ferry Hall entrance](ahub.png), the route over the ticket counter and booth roof leads away from the checkpoint lamp below. The reviewer compared two runs through the workshop spikes after collecting the brass handle.

| Follow the climb without lighting CP1 | Activate CP1 before climbing |
|---|---|
| After [collecting the handle](fchest.png), the spikes sent the player back to the start of R1. | The same hazard returned the player to R2. The hood covered the lamp and part of its status label. On [re-entry to R3](jagain.png), the guide still asked the player to fit the collected handle. |
| ![Respawn at the start of Shallows Tutorial](fspikes.png) | ![Respawn in Ferry Hall with the checkpoint label partly hidden](jspikes.png) |

The reviewer suggested placing the lamp on the approach to the climb or near the R3 entrance, then moving the label above the character and adding a short activation effect.

### The socket gives conflicting feedback

1. Approach the [empty socket](gbefore.png) before collecting the handle and press E. The interaction animation plays, then [the same prompt returns](gafter.png). The [socket script](../../../../scripts/interactables/r3_tide_socket.gd) writes the clue to the hidden `TideSocket/Message` label in the [R3 scene](../../../../scenes/rooms/r3_flooded_street.tscn).
2. Fit the handle, raise the water and press E again during the rise. The second input is rejected correctly. The guide says to wait while the prompt offers to lower the water.

![The guide asks the player to wait while the prompt offers E to lower the tide.](jbusy.png)

The reviewer suggested showing the missing-handle clue after inspection and hiding the next action until the tide settles.

### The crate has a second solution

Jump onto the crate in its starting position, hold sprint, jump right from the crate towards the shelf and press E at the chest. The reviewer collected the handle twice without pushing the crate, once from a direct R3 start and once after entering from Ferry Hall.

![The guide requests the collected handle while the crate remains left of the marked destination.](qgrab.png)

The reviewer favoured keeping the sprint jump as an advanced route. It skips the push but still requires the handle. The independent lever and Tide Anchor specified in [LT-024](../../../LT-024.md) remain a separate design issue.

## Room observations

| Location | Score / 10 | Reviewer observations |
|---|---:|---|
| [Component test](pstart.png) | 6 | Normal launch showed debug controls and counters. The reviewer had to start R1 separately. The [slash](istrike.png) and [pogo rebound](mpogo.png) were easy to distinguish. |
| [Pump room](kend.png) | 7 | Combining crate movement, jumping and tide changes made this a satisfying practice challenge. |
| [R1 · Shallows Tutorial](tstart.png) | 5 | The character’s hood, eyes and lantern stood out. [Pit recovery](nwall.png) worked. [Two door instructions](adoor.png) competed for attention. The reviewer wanted a reason to start the journey. |
| [R2 · Ferry Hall](bbridge.png) | 7.5 | The lighthouse, booth and balcony gave the room a strong identity. The [R6 gate](clock.png) communicated future requirements. The [optional chest](copen.png) stayed open after reset, but its reward was unclear. |
| [R3 · Flooded Street](bstreet.png) | 7 | The opening guide gave away the first move before the box came into view. The [push prompt](don.png) covered the eyes. [Low-water recovery](gescape.png) worked, although the [submerged character](sdive.png) was hard to track while [swimming to safety](ssafe.png). |
| [R4 · Sunken Market entrance](hr4.png) | 3 | The reviewer tested the [reverse crossing through R3](hback.png) and [boat to R2](eferry.png). These trips confirm travel only. The lock conditions and reverse boat route raised in Review 02 remain separate checks. |

## Reviewer recommendations

The following priorities and control changes are proposals. See the [MVP scope](../../../MVP_SCOPE.md) for the team’s scope boundaries.

| Priority | Proposed work |
|---|---|
| P0 | Start the game in R1 before the next demonstration. |
| P1 | Make CP1 easy to reach and read. Correct socket and tide prompts. Complete the remaining route and ending. Add audible cues for water movement, landings, mechanisms and checkpoints. |
| P2 | Begin with “Find a way across Flooded Street.” Offer stronger hints if the player struggles. Give the lighthouse a story role, add weathering and harbour details, and preserve the glow of the lantern and eyes underwater. |
| P3 | Revisit combat and optional challenges such as pogo routes once the adventure is playable. |

**Puzzle ideas.** Let a tide change open one route while blocking another. Try floating puzzle components, hidden passages and new paths through familiar rooms.

**Keyboard proposal.** Move jump from Right Shift to Space, sprint from Space to Left Shift, attack from / to J and grab from F to held E. Keep A/D for movement, E for interaction, Q for the hook and R for reset. Consider rebinding after testing physical keyboard comfort.

## Subjective ratings

| Area | / 10 | Area | / 10 | Area | / 10 |
|---|---:|---|---:|---|---:|
| Character design | 8.5 | Movement | 8 | Character animation | 8 |
| Combat | 6.5 | Tide mechanic | 8 | Puzzle design | 5.5 |
| Level design | 6 | Environment art | 4.5 | UI and feedback | 5 |
| Controls | 6 | Sound and music | 1 | Story and atmosphere | 4 |
| Technical stability | 8 | First impression | 3 | Replayability | 4 |

## Reviewer-reported checks and limits

The reviewer used Windows Godot because Docker was unavailable. One continuous run reached the R4 entrance from R1 without teleporting or changing flags directly. Other scenarios began in individual rooms. This record includes the 28 referenced screenshots from 110 captures across 20 scenarios.

| Check | Reported result |
|---|---|
| Engine startup | Loaded successfully into the wrong scene. |
| Adventure route | R1 → R2 → R3 → R4 entrance, return through R3 and boat to R2 passed. |
| Movement and interaction | Walking, sprinting, jumping, landing, swimming, diving, crate movement, horizontal and upward attacks, pogo, hook animation and damage recovery worked. |
| Tide and recovery | Both tide directions, water recovery, hazard recovery, checkpoint persistence and pump room completion passed. |
| GUT | 4/4 tests, 16 assertions |
| Playable rooms and transitions | 62/62 and 46/46 |
| Respawn and switches/gates | 50/50 and 130/130 |
| World state | 102/102 |
| Movement and tide safety suites | Passed. Invalid-input checks produced expected warnings. |

The reviewer reported no gameplay audio assets or players in the inspected files. They did not evaluate an audio mix, physical keyboard or controller comfort, real-time frame rate or an exported build. The later rooms, Diving Bell progression and lighthouse ending were unavailable. The reviewer reported closing all instances and leaving the working tree clean.
