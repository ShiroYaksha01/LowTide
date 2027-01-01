import * as slash from "./hook-slash.js";

export const meta = {
  ...slash.meta,
  name: "Hook slash, overhead",
  desc: "A tall crescent swept over the head.",
  size: [112, 112],
  origin: [56, 88],
  options: { ...slash.meta.options, cx: 0, cy: -23, radius: 34, squash: 0.66, tilt: -Math.PI / 2, from: -1.9, to: 1.5, width: 12, seed: 3 },
};
export const create = slash.create;
