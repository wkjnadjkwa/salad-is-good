// node view.js <vanilla data folder> <out.png> [seed] [x] [z] [heading degrees] [how far] : draws the land from a hilltop, as you would see it
"use strict";
const fs = require("fs"), { World, png } = require("./sim.js"), T = require(process.env.TERRAIN || "./terrain.js"), [, , van, out, seed = "12345", cx = "0", cz = "0", dir = "0", far = "900"] = process.argv;
const data = (kind, id) => { const [ns, p] = id.split(":"); if (ns === "wildlands") return (kind === "noise" ? T.noises : T.fn)[p.replace("land2/", "")]; return JSON.parse(fs.readFileSync(van + "/data/minecraft/worldgen/" + kind + "/" + p + ".json")); };
const w = new World(seed, data), g = w.fn("wildlands:land2/ground"), tp = w.fn("wildlands:land2/temp"), W = 760, H = 420, F = +far, K = 2, rgb = Buffer.alloc(W * H * 3), a = +dir * Math.PI / 180, memo = new Map();
const h = (x, z) => { x = Math.floor(x / K); z = Math.floor(z / K); const k = x * 1e6 + z; let v = memo.get(k); if (v === undefined) memo.set(k, v = Math.floor(g(x * K, 0, z * K))); return v; };
const fx = Math.sin(a), fz = Math.cos(a), near = [0, 40, 80, 120, 160].map(d => h(+cx + fx * d, +cz + fz * d)), eye = Math.max(63, ...near) + 30, mid = H * .42, lens = W * .62, low = new Int32Array(W).fill(H);
for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) { const t = j / H; rgb.set([140 + 60 * t, 180 + 40 * t, 245], (j * W + i) * 3); }
for (let d = 6; d < F; d += Math.max(1, d * .004)) for (let i = 0; i < W; i++) {
  const s = (i - W / 2) / lens, x = +cx + fx * d + fz * s * d, z = +cz + fz * d - fx * s * d, y0 = h(x, z), y = Math.max(63, y0), sy = Math.round(mid - (y - eye) / d * lens); if (sy >= low[i]) continue;
  const dx = h(x + 3, z) - h(x - 3, z), dz = h(x, z + 3) - h(x, z - 3), sl = Math.hypot(dx, dz) / 6, n = ((Math.floor(x / 2) * 73 ^ Math.floor(z / 2) * 151) & 15) / 15; let c = y0 < 63 ? [52, 110, 190] : sl > 1.15 - .25 * n ? [128 + 20 * n, 126 + 20 * n, 124 + 18 * n] : y > 188 + 20 * n || tp(x, 0, z) < -.45 ? [238, 243, 248] : y > 150 + 25 * n ? [112, 140, 84] : [84 + 25 * n, 142 + 18 * n, 62];
  const l = y0 < 63 ? 1 : Math.max(.45, Math.min(1.3, 1 + (dx * .6 - dz * .4) * .07)), f = Math.min(.8, d / F * .8) ** 1.6; c = c.map((q, k) => Math.min(255, q * l) * (1 - f) + [185, 210, 245][k] * f);
  for (let j = Math.max(0, sy); j < low[i]; j++) rgb.set(c, (j * W + i) * 3); low[i] = Math.max(0, sy);
}
fs.writeFileSync(out, png(W, H, rgb));
