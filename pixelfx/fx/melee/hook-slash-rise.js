import * as slash from "./hook-slash.js";

export const meta = {
  ...slash.meta,
  name: "Hook slash, rising",
  desc: "The answering cut: the same crescent swept upward.",
  size: [160, 128],
  origin: [56, 84],
  options: { ...slash.meta.options, tilt: 0.22, from: 2.5, to: -0.9, seed: 5 },
};
export const create = slash.create;
