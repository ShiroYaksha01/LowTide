// The fire, spark and ember particles are pixelfx's own; the recipe follows its explosions/small-explosion,
// cut down to a burst in mid-air with no ground, rocks or smoke column.
import { Particles, Lights, P, Rng, fit, ease, TAU, WHITE, rgb } from "../../core/index.js";

export const meta = {
  name: "Flare burst",
  desc: "The lantern flare breaking: a white-hot pop, two rings, a flower of flame that cools and falls apart into embers.",
  tags: ["fire", "explosion", "impact", "one-shot"],
  size: [128, 128],
  origin: [64, 64],
  duration: 0.7,
  loop: false,
  fps: 30,
  bg: "dark",
  options: { palette: ["#4a1712", "#c9281f", "#f2561d", "#ff8a2a", "#ffc23d", "#ffe26b", "#fff3a6", "#ffffff"], radius: 15, seed: 7 },
};

export function create(o) {
  const F = fit(o.palette, 8), R = new Rng(o.seed), RAD = o.radius, lights = new Lights();
  const ps = new Particles({ rng: R, ground: () => 9999, sparks: [F[6], F[5], F[3], F[2]] });
  lights.add(0, 0, RAD * 3, rgb(255, 176, 96), 0.55, 0.45);
  lights.add(0, 0, RAD * 1.6, WHITE, 0.5, 0.08);
  for (let i = 0; i < 26; i++) {
    const a = (i / 26) * TAU + R.range(-0.15, 0.15), sp = R.range(50, 170), d = R.range(0, RAD * 0.4);
    ps.spawn(P.FIRE, Math.cos(a) * d, Math.sin(a) * d, Math.cos(a) * sp, Math.sin(a) * sp, R.range(0.25, 0.5), 0, R.range(RAD * 0.2, RAD * 0.42));
  }
  for (let i = 0; i < 26; i++) {
    const a = R.range(0, TAU), sp = R.range(120, 270);
    ps.spawn(P.SPARK, 0, 0, Math.cos(a) * sp, Math.sin(a) * sp, R.range(0.15, 0.34));
  }
  for (let i = 0; i < 16; i++) {
    const a = R.range(0, TAU), sp = R.range(30, 90);
    ps.spawn(P.EMBER, Math.cos(a) * RAD * 0.5, Math.sin(a) * RAD * 0.5, Math.cos(a) * sp, Math.sin(a) * sp - 20, R.range(0.35, 0.62), F[4]);
  }
  let t = 0;
  return {
    update(dt) {
      t += dt;
      ps.update(dt);
      lights.update(dt);
    },
    draw(p) {
      ps.draw(p, "back");
      ps.draw(p, "front");
      for (const [r0, r1, life, thick, c] of [[6, RAD * 3, 0.26, 3, F[5]], [3, RAD * 1.9, 0.18, 2, F[3]]]) {
        const k = t / life;
        if (k < 1) p.ring(0, 0, r0 + (r1 - r0) * ease.outCubic(k), Math.max(1, thick * (1 - k)), c, Math.min(1, (1 - k) * 1.8));
      }
      if (t < 0.07) {
        const r = RAD * (1 - t * 3);
        p.circle(0, 0, r + 1.5, F[3]);
        p.circle(0, 0, r, F[6]);
        p.circle(0, 0, r * 0.65, WHITE);
      }
      lights.draw(p);
    },
  };
}
