import * as slash from "./hook-slash.js";

export const meta = {
  ...slash.meta,
  name: "Hook slash, downward",
  desc: "A crescent swept under the boots.",
  size: [112, 112],
  origin: [56, 48],
  options: { ...slash.meta.options, cx: 0, cy: -7, radius: 34, squash: 0.62, tilt: Math.PI / 2, from: 1.9, to: -1.5, width: 12, seed: 4 },
};
export const create = slash.create;
