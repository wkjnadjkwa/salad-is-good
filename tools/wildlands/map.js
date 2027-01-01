// node map.js <vanilla data folder> <out.png> [seed] [blocks per pixel] [x] [z] : draws the land from above
"use strict";
const fs = require("fs"), { World, png } = require("./sim.js"), T = require("./terrain.js"), [, , van, out, seed = "12345", step = "8", cx = "0", cz = "0", size = "900"] = process.argv;
const data = (kind, id) => { const [ns, p] = id.split(":"); if (ns === "wildlands") return (kind === "noise" ? T.noises : T.fn)[p.replace("land2/", "")]; return JSON.parse(fs.readFileSync(van + "/data/minecraft/worldgen/" + kind + "/" + p + ".json")); };
const w = new World(seed, data), S = +size, K = +step, g = w.fn("wildlands:land2/ground"), t = w.fn("wildlands:land2/temp"), v = w.fn("wildlands:land2/wet"), R = w.fn("wildlands:land2/riverline"), H = new Float32Array(S * S), rgb = Buffer.alloc(S * S * 3); let hist = {}, top = 0, at;
for (let j = 0; j < S; j++) for (let i = 0; i < S; i++) { const x = +cx + (i - S / 2) * K, z = +cz + (j - S / 2) * K, h = g(x, 0, z); H[j * S + i] = h; const b = Math.floor(h / 20) * 20; hist[b] = (hist[b] || 0) + 1; if (h > top) { top = h; at = [x, z]; } }
for (let j = 0; j < S; j++) for (let i = 0; i < S; i++) {
  const x = +cx + (i - S / 2) * K, z = +cz + (j - S / 2) * K, h = H[j * S + i], k = j * S + i, T0 = t(x, 0, z), W = v(x, 0, z); let c;
  if (h < 63) { const d = Math.min(1, (63 - h) / 30); c = [60 - 40 * d, 130 - 70 * d, 210 - 60 * d]; }
  else { c = T0 < -.45 ? [225, 232, 238] : T0 < -.15 ? (W > .1 ? [62, 104, 70] : [120, 160, 90]) : T0 < .2 ? (W > .1 ? [70, 130, 55] : [125, 175, 80]) : T0 < .55 ? (W > .1 ? [40, 135, 35] : [175, 170, 85]) : (h > 82 ? [200, 110, 60] : [225, 205, 145]);
    if (h > 150) { const a = Math.min(1, (h - 150) / 30); c = c.map((q, n) => q + a * ([135, 135, 138][n] - q)); } if (h > 205) { const a = Math.min(1, (h - 205) / 20); c = c.map(q => q + a * (245 - q)); }
    const l = i && j ? (h - H[k - 1]) + (h - H[k - S]) : 0, s = Math.max(.35, Math.min(1.5, 1 + l / K * .35)); c = c.map(q => Math.min(255, q * s)); }
  for (let n = 0; n < 3; n++) rgb[k * 3 + n] = c[n];
}
fs.writeFileSync(out, png(S, S, rgb)); const n = S * S; console.log("top", Math.round(top), at, Object.entries(hist).sort((a, b) => a[0] - b[0]).map(([k, c]) => k + ":" + (c / n * 100).toFixed(1) + "%").join("  "));
