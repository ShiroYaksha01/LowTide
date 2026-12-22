"""LT-045 paper-model check for R4/R5. Run: python docs/LT-045_paths.py

Explores every state reachable with the zones and moves in docs/LT-045.md and reports
states that can no longer finish (Diving Bell owned, standing in R2). It checks the
written rules only, not collision, jump distances or landings in Godot.
"""
from collections import deque

LOW, HIGH = 0, 1
# state: (zone, tide, sw1, sw2, bell, checkpoint)
# A new game starts at R1 with no lamp lit. The CP1 lamp in R2 can be missed.
START = ("R1", LOW, False, False, False, "R1")


def moves(state, without=(), reset=True):
    zone, tide, sw1, sw2, bell, cp = state
    both = sw1 and sw2

    def go(name, **change):
        if name in without:
            return []
        new = dict(zone=zone, tide=tide, sw1=sw1, sw2=sw2, bell=bell, cp=cp)
        new.update(change)
        return [(name, tuple(new.values()))]

    out = []
    if zone == "R1":
        out += go("r1_to_r2", zone="R2", tide=LOW)
    elif zone == "R2":
        out += go("r2_to_r1", zone="R1", tide=LOW)
        out += go("cp1_lamp", cp="R2")
        out += go("route_via_r3", zone="W", tide=LOW)
        if both:
            out += go("dock_to_r4", zone="W", tide=LOW)
    elif zone == "W":  # walkway, both doors, sluice, SW1
        out += go("sluice", tide=1 - tide)
        out += go("leave_via_r3", zone="R2", tide=LOW)
        if tide == LOW:
            out += go("sw1", sw1=True)
        if tide == HIGH:
            out += go("board_crate", zone="C")
        if both:
            out += go("dock_to_r2", zone="R2", tide=LOW)
            out += go("floodgate_to_r5", zone="A", tide=LOW)
    elif zone == "C":  # crate top
        out += go("crate_down", zone="W")
        if tide == HIGH:
            out += go("crate_to_balcony", zone="B")
    elif zone == "B":  # auction balcony
        out += go("balcony_drop", zone="W")
        out += go("catwalk", zone="K")
    elif zone == "K":  # cashier booth
        out += go("booth_drop", zone="W")
        out += go("catwalk_back", zone="B")
        if tide == HIGH:
            out += go("sw2", sw2=True)
    elif zone == "A":  # R5 archive
        out += go("cp2_lamp", cp="A")
        if cp == "A":  # R5-REQ-05: the lamp is on the only path to the pedestal
            out += go("take_bell", bell=True)
        if both:
            out += go("return_to_r4", zone="W", tide=LOW)
    if reset:
        out += go("reset", zone=cp, tide=LOW)
    return out


def goal(state):
    return state[0] == "R2" and state[4]


def reachable(start, **rules):
    seen, queue = {start}, deque([start])
    while queue:
        for _, nxt in moves(queue.popleft(), **rules):
            if nxt not in seen:
                seen.add(nxt)
                queue.append(nxt)
    return seen


def stuck(**rules):
    """States the player can get into but can never finish from."""
    states = reachable(START, **rules)
    return states, [s for s in states if not any(goal(t) for t in reachable(s, **rules))]


if __name__ == "__main__":
    failed = False
    for label, rules in (("normal moves and reset", {}), ("normal moves only", {"reset": False})):
        states, bad = stuck(**rules)
        print(f"{label}: {len(states)} states, {len(bad)} stuck")
        failed |= bool(bad)

    print("Each rule removed, without reset (stuck > 0 means the rule is required):")
    for rule in ("booth_drop", "balcony_drop", "catwalk_back", "leave_via_r3", "sluice", "return_to_r4"):
        without = {rule, "booth_drop", "catwalk_back"} if rule == "catwalk_back" else {rule}
        _, bad = stuck(without=without, reset=False)
        print(f"  without {' + '.join(sorted(without))}: {len(bad)} stuck")

    order = reachable(START)
    print("Bell owned while CP2 was never lit:",
          any(s[4] for s in reachable(START, without=("cp2_lamp",))))
    print("SW1 only reachable:", any(s[2] and not s[3] for s in order))
    print("SW2 only reachable:", any(s[3] and not s[2] for s in order))
    print("R5 entered without both locks:", any(s[0] == "A" and not (s[2] and s[3]) for s in order))
    raise SystemExit(1 if failed else 0)
