// The animals: their shape, their colours, where they live and what they give. build.js turns this into files for the game.
// Sizes are in pixels (16 to a block). An animal stands at 0 0 0 and looks towards +z. Every shape and texture here is made for this mod.
"use strict";
/** One piece. block: what a friend without mods sees there. hinge: the point it turns around. more: small bits only seen with mods, placed from the middle of the piece. */
const part = (id, block, size, at, o = {}) => ({ id, block, size, at, hinge: o.hinge || at, rot: o.rot || [0, 0, 0], more: o.more || [], paint: o.paint, skin: o.skin || id, bare: o.bare, rare: o.rare });
const legs = (block, [w, h, d], x, front, back) => [["l0", x, front], ["l1", -x, front], ["l2", x, back], ["l3", -x, back]].map(([id, a, z]) => part(id, block, [w, h, d], [a, h / 2, z], { hinge: [a, h, z], skin: "leg" }));
const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t), lit = (c, n, k = 9) => c.map(v => v + n * k);
const eyes = (w, y, z, c = [24, 20, 20]) => part("eyes", "black_concrete", [w + .4, 1.3, 1.3], [0, y, z], { paint: (f, x, y) => x < .6 && y < .6 ? [236, 236, 240] : c });
const ears = (block, size, at, c, inside) => part("ears", block, size, at, { paint: (f, x, y, w, h, n) => f === "front" && y > .8 && (x < 2.2 && x > .6 || x > w - 2.2 && x < w - .6) ? inside : lit(c, n) });

const DEER = [156, 110, 70], DEER2 = [122, 82, 50], CREAM = [232, 214, 186], BEAR = [104, 68, 42], BEAR2 = [78, 50, 32], MUZZLE = [168, 124, 84];
const COON = [134, 130, 128], COON2 = [92, 88, 88], DARK = [38, 35, 36], PALE = [214, 208, 200], BOAR = [98, 72, 54], BOAR2 = [60, 44, 36], CAPY = [142, 98, 60], CAPY2 = [108, 72, 46];
const RED = [176, 92, 44], RED2 = [140, 66, 30], GREY = [136, 134, 136], GREY2 = [108, 106, 110];

const deer = buck => ({
  paint(p, f, x, y, w, h, n) {
    if (p === "body") { if (f === "bottom") return lit(CREAM, n); if (f === "back" && y > 2 && x > 2 && x < w - 2) return lit(CREAM, n, 6); const low = f === "top" ? 0 : y / h; let c = mix(DEER, DEER2, f === "top" ? .5 : 0); if (low > .72) c = mix(DEER, CREAM, .55);
      if (!buck && f !== "front" && f !== "back" && low < .6 && (Math.floor(x) * 7 + Math.floor(y) * 5) % 13 === 0) c = CREAM; return lit(c, n); }
    if (p === "neck") return lit(f === "front" && y > 3 ? mix(DEER, CREAM, .6) : DEER, n);
    if (p === "head") return lit(f === "bottom" ? CREAM : f === "top" && Math.abs(x - w / 2) < 1.2 ? DEER2 : DEER, n);
    if (p === "snout") return f === "front" && y < 1.6 ? [34, 28, 28] : lit(f === "bottom" || y > 2 && f !== "top" ? CREAM : DEER2, n);
    if (p === "leg") return y > h - 2 ? [46, 36, 32] : lit(mix(DEER, DEER2, y / h), n);
    if (p === "tail") return lit(f === "back" || f === "bottom" ? [244, 238, 228] : DEER2, n); return lit(DEER, n); },
  parts: [
    part("body", "packed_mud", [8, 8.5, 17], [0, 15.5, 0]), part("neck", "packed_mud", [4, 10, 4.5], [0, 21, 9], { rot: [24, 0, 0], hinge: [0, 17, 7] }),
    part("head", "packed_mud", [5, 5, 7], [0, 27, 12.5], { hinge: [0, 17, 7] }), part("snout", "brown_terracotta", [3.2, 3, 3.6], [0, 26, 17.4], { hinge: [0, 17, 7] }),
    { ...eyes(5, 28, 14), hinge: [0, 17, 7] }, { ...ears("packed_mud", [12, 2.4, 1.2], [0, 29.2, 10.2], DEER, [224, 180, 160]), hinge: [0, 17, 7] },
    ...(buck ? [part("antlers", "dead_bush", [14, 13, 14], [0, 35, 11], { hinge: [0, 17, 7], paint: (f, x, y, w, h, n) => lit([206, 184, 148], n), bare: true,
      more: [-1, 1].flatMap(s => [[[s * 2, -5, 0], [1.1, 4, 1.1]], [[s * 3.6, -2.4, 0], [3.4, 1.1, 1.1]], [[s * 5, 1.4, 0], [1.1, 7.6, 1.1]], [[s * 4.9, -1, 2], [1, 1, 3.2]], [[s * 4.9, .6, 3.2], [1, 3, 1]], [[s * 3.6, 2.4, -.4], [2.4, 1, 1]], [[s * 2.6, 4, -.4], [1, 3.4, 1]], [[s * 6, 4.2, -1.4], [1, 1, 3]], [[s * 6, 5.4, -2.6], [1, 2.6, 1]]]) })] : []),
    ...legs("packed_mud", [2.4, 11.5, 2.4], 2.7, 6.6, -6.6), part("tail", "white_terracotta", [3, 4.5, 1.8], [0, 17.5, -9], { rot: [-18, 0, 0], hinge: [0, 19.5, -8.5] })] });

const duck = drake => ({
  paint(p, f, x, y, w, h, n) { const G = [28, 104, 74], H = [150, 116, 78], body = drake ? [186, 184, 180] : H;
    if (p === "head") return f === "top" || y < 3.4 ? lit(drake ? G : mix(H, DARK, f === "top" ? .45 : .1), n, 12) : lit(drake ? G : H, n, 12);
    if (p === "neck") return drake ? (y > 2.6 ? [240, 240, 236] : lit(G, n, 12)) : lit(H, n);
    if (p === "body") { if (f === "front") return lit(drake ? [116, 66, 44] : H, n); if (f === "bottom") return lit([226, 220, 208], n); if (!drake && (Math.floor(x) + 2 * Math.floor(y)) % 4 === 0) return mix(H, DARK, .45); return lit(body, n); }
    if (p === "wing") return Math.floor(y) === 2 && x > 1 && x < 5 ? [64, 92, 190] : lit(drake ? [140, 134, 130] : mix(H, DARK, .25), n);
    if (p === "tail") return lit(drake ? (f === "top" ? [40, 42, 44] : [236, 236, 232]) : mix(H, DARK, .2), n); if (p === "bill") return lit(drake ? [226, 188, 56] : [214, 136, 58], n, 5); return lit([226, 126, 44], n, 5); },
  parts: [part("body", drake ? "light_gray_wool" : "packed_mud", [6, 5, 9.5], [0, 5.2, 0]), part("neck", drake ? "white_wool" : "packed_mud", [2.8, 4, 2.8], [0, 8.8, 3.8]),
    part("head", drake ? "dark_prismarine" : "packed_mud", [4, 4, 4.4], [0, 11.8, 4.4], { hinge: [0, 8, 3.8] }), part("bill", drake ? "yellow_concrete" : "orange_concrete", [3, 1.1, 3], [0, 11, 8], { hinge: [0, 8, 3.8] }), { ...eyes(4, 12.6, 5.4), hinge: [0, 8, 3.8] },
    part("w0", drake ? "gray_wool" : "brown_wool", [1, 3.6, 6.6], [3.5, 5.9, -.4], { hinge: [3.2, 7.6, -.4], skin: "wing" }), part("w1", drake ? "gray_wool" : "brown_wool", [1, 3.6, 6.6], [-3.5, 5.9, -.4], { hinge: [-3.2, 7.6, -.4], skin: "wing" }),
    part("tail", drake ? "white_wool" : "brown_wool", [3.6, 1.4, 3.4], [0, 7.4, -5.6], { rot: [20, 0, 0] }), part("l0", "orange_concrete", [1.6, 2.8, 1.6], [1.5, 1.4, 0], { hinge: [1.5, 2.8, 0], skin: "foot" }), part("l1", "orange_concrete", [1.6, 2.8, 1.6], [-1.5, 1.4, 0], { hinge: [-1.5, 2.8, 0], skin: "foot" })] });

exports.part = part;
/** base: the game's own animal inside, which does the thinking, the sounds and the breeding. mount: how high the pieces sit on it, in blocks. */
exports.ANIMALS = {
  buck: { name: "Deer", kind: "deer", base: "cow", mount: 1.36875, half: 1, silent: true, speed: .26, ...deer(true) },
  deer: { name: "Deer", kind: "deer", base: "cow", mount: 1.36875, half: 1, silent: true, speed: .26, ...deer(false), call: ["entity.goat.ambient", .25, 1.5], group: [2, 4], mate: "buck", weight: 9,
    live: ["plains", "sunflower_plains", "forest", "flower_forest", "birch_forest", "old_growth_birch_forest", "dark_forest", "taiga", "old_growth_spruce_taiga", "old_growth_pine_taiga", "meadow", "cherry_grove", "snowy_taiga", "grove", "windswept_forest"],
    loot: [["beef", 1, 3, "Venison"], ["leather", 0, 2], ["bone", 0, 2]] },
  bear: { name: "Brown Bear", kind: "bear", base: "polar_bear", mount: 1.4, half: 1.3, group: [1, 1], cub: .3, weight: 3,
    live: ["taiga", "old_growth_spruce_taiga", "old_growth_pine_taiga", "dark_forest", "grove", "windswept_forest", "windswept_hills", "snowy_taiga", "meadow"], loot: [["leather", 1, 3], ["salmon", 0, 2], ["honeycomb", 0, 1]],
    paint(p, f, x, y, w, h, n) { if (p === "snout") return f === "front" && y < 2 && Math.abs(x - w / 2) < 1.6 ? [30, 24, 24] : lit(MUZZLE, n); if (p === "leg") return y > h - 1.6 && (f === "front") && Math.floor(x) % 2 === 0 ? [214, 200, 176] : lit(mix(BEAR, BEAR2, y / h), n, 11);
      if (p === "body") return lit(mix(BEAR, BEAR2, f === "bottom" ? 1 : f === "top" ? .1 : y / h * .8), n, 13); return lit(f === "front" && y > 5 ? mix(BEAR, MUZZLE, .4) : BEAR, n, 12); },
    parts: [part("body", "brown_wool", [14, 13, 21], [0, 15, -1]), part("hump", "brown_wool", [10, 3, 8], [0, 22, 4], { paint: (f, x, y, w, h, n) => lit(mix(BEAR, [134, 92, 58], .4), n, 13) }), part("head", "brown_wool", [9.5, 8.5, 7.5], [0, 16.5, 13.2], { hinge: [0, 16, 9] }),
      part("snout", "packed_mud", [5, 4, 4.4], [0, 14.6, 18.6], { hinge: [0, 16, 9] }), { ...eyes(7, 18, 16.7), size: [6.4, 1.2, 1], at: [0, 17.8, 16.6], hinge: [0, 16, 9], paint: (f, x, y, w) => x < 1.3 || x > w - 1.3 ? (y < .5 && (x < .6 || x > w - .6) ? [220, 220, 224] : [22, 18, 18]) : BEAR },
      { ...ears("brown_terracotta", [11, 3, 1.6], [0, 21, 11.6], BEAR2, MUZZLE), hinge: [0, 16, 9] }, ...legs("brown_wool", [5, 9.4, 5.4], 4.4, 6.6, -8.4)] },
  drake: { name: "Duck", kind: "duck", base: "chicken", mount: .7, back: -1.6, half: .5, ...duck(true) },
  duck: { name: "Duck", kind: "duck", base: "chicken", mount: .7, back: -1.6, half: .5, ...duck(false), group: [2, 4], mate: "drake", weight: 8, wet: true,
    live: ["river", "swamp", "mangrove_swamp", "plains", "sunflower_plains", "flower_forest", "meadow", "forest", "cherry_grove", "beach"], loot: [["chicken", 1, 1, "Duck"], ["feather", 1, 3]] },
  raccoon: { name: "Raccoon", kind: "raccoon", base: "cat", mount: .5125, half: .6, silent: true, call: ["entity.fox.ambient", .35, 1.5], group: [1, 2], weight: 6, pet: true,
    live: ["forest", "birch_forest", "old_growth_birch_forest", "dark_forest", "flower_forest", "swamp", "river", "taiga", "cherry_grove", "old_growth_pine_taiga"], loot: [["string", 0, 1], ["iron_nugget", 0, 3], ["sweet_berries", 0, 2]],
    paint(p, f, x, y, w, h, n) { if (p === "tail") return lit(f === "back" || f !== "front" && Math.floor((f === "top" || f === "bottom" ? y : x) / 1.6) % 2 ? DARK : COON, n); if (p === "leg") return lit(y > h - 2 ? DARK : COON2, n); if (p === "snout") return f === "front" && y < 1.3 && Math.abs(x - w / 2) < 1 ? [20, 18, 20] : lit(PALE, n);
      if (p === "head") return lit(f === "front" ? (y < 1.6 ? COON : PALE) : f === "top" && Math.abs(x - w / 2) < 1 ? DARK : COON, n); return lit(f === "bottom" ? COON2 : f === "top" ? mix(COON, DARK, .25) : mix(COON, COON2, y / h), n, 13); },
    parts: [part("body", "light_gray_concrete", [6.4, 5.6, 10], [0, 6.6, 0], { rot: [3, 0, 0] }), part("head", "light_gray_concrete", [7, 5.4, 5], [0, 10, 6.8], { hinge: [0, 8, 4.6] }), part("mask", "black_concrete", [7.3, 1.9, 5.3], [0, 10.3, 6.9], { hinge: [0, 8, 4.6], paint: (f, x, y, w) => f === "front" ? (y > .4 && y < 1.5 && (x > 1.2 && x < 2.4 || x > w - 2.4 && x < w - 1.2) ? [236, 232, 226] : Math.abs(x - w / 2) < .7 ? PALE : DARK) : f === "top" || f === "bottom" ? DARK : x < 2.6 && f === "left" || x > 2.6 && f === "right" ? DARK : DARK }),
      part("snout", "white_terracotta", [3, 2.3, 2.6], [0, 8.6, 10.2], { hinge: [0, 8, 4.6] }), { ...ears("gray_concrete", [7.4, 2.2, 1.2], [0, 13.4, 6], COON2, PALE), hinge: [0, 8, 4.6] },
      ...legs("gray_concrete", [2, 4.2, 2.2], 2, 3.4, -3.4), part("tail", "gray_concrete", [3.4, 3.4, 9], [0, 8, -8.6], { rot: [-22, 0, 0], hinge: [0, 7.6, -4.6] })] },
  boar: { name: "Wild Boar", kind: "boar", base: "pig", mount: .86875, half: .9, group: [2, 4], weight: 7, live: ["forest", "dark_forest", "birch_forest", "old_growth_birch_forest", "taiga", "old_growth_spruce_taiga", "savanna", "savanna_plateau", "windswept_savanna", "wooded_badlands", "jungle", "sparse_jungle"],
    loot: [["porkchop", 1, 3, "Wild Boar"], ["leather", 0, 1]],
    paint(p, f, x, y, w, h, n) { if (p === "snout") return f === "front" ? (Math.floor(y) === 1 && (Math.floor(x) === 1 || Math.floor(x) === 3) ? [40, 26, 26] : [150, 106, 92]) : lit(mix(BOAR, [150, 106, 92], .4), n); if (p === "leg") return y > h - 1.6 ? [34, 28, 28] : lit(BOAR2, n); return lit(mix(BOAR, BOAR2, f === "top" ? .6 : f === "bottom" ? 1 : y / h * .7), n, 15); },
    parts: [part("body", "brown_terracotta", [9, 9.4, 15], [0, 10.6, -1]), part("mane", "black_wool", [2, 2.4, 13], [0, 16, .4], { paint: (f, x, y, w, h, n) => lit([44, 34, 30], n, 12) }), part("head", "brown_terracotta", [7.4, 7.4, 7], [0, 10.4, 9.4], { hinge: [0, 11, 6.4], rot: [6, 0, 0] }), part("snout", "granite", [4.4, 3.8, 4], [0, 8.6, 14.2], { hinge: [0, 11, 6.4] }),
      part("tusks", "quartz_block", [6.4, 2.6, 1], [0, 8.8, 14.2], { hinge: [0, 11, 6.4], paint: () => [238, 230, 208] }), { ...eyes(7.4, 12, 11), hinge: [0, 11, 6.4] }, { ...ears("brown_terracotta", [9, 2.8, 1.2], [0, 14.6, 7.6], BOAR2, [150, 106, 92]), hinge: [0, 11, 6.4] }, ...legs("black_terracotta", [3, 6.2, 3], 2.8, 4.4, -6)] },
  capybara: { name: "Capybara", kind: "capybara", base: "pig", mount: .86875, half: .9, silent: true, call: ["entity.sniffer.idle", .3, 1.9], speed: .2, group: [2, 5], weight: 9, wet: true, hat: .2, live: ["swamp", "mangrove_swamp", "river", "jungle", "sparse_jungle", "bamboo_jungle", "savanna", "beach"], loot: [["leather", 0, 1], ["melon_slice", 0, 2]],
    paint(p, f, x, y, w, h, n) { if (p === "head") { if (f === "front") return y < 2.4 ? [70, 48, 36] : y > 4.6 && Math.abs(x - w / 2) < 1.6 && y < 5.6 ? [50, 34, 28] : lit(CAPY2, n); return lit(mix(CAPY, CAPY2, f === "top" ? .5 : .1), n); } if (p === "leg") return y > h - 1.4 ? [70, 50, 38] : lit(CAPY2, n); return lit(mix(CAPY, CAPY2, f === "bottom" ? .8 : f === "top" ? 0 : y / h * .5), n, 13); },
    parts: [part("body", "brown_concrete_powder", [9.4, 9.4, 15], [0, 9.8, -1]), part("head", "brown_concrete_powder", [6.4, 7, 9.4], [0, 14.6, 9.4], { hinge: [0, 13, 6] }), { ...eyes(6.4, 16.6, 10.4), hinge: [0, 13, 6] }, { ...ears("brown_wool", [7.2, 2, 1.4], [0, 18.6, 6], CAPY2, [70, 48, 36]), hinge: [0, 13, 6] },
      part("hat", "orange_concrete", [3, 2.6, 3], [0, 19.4, 9], { hinge: [0, 13, 6], rare: true, paint: (f, x, y, w, h, n) => f === "top" && Math.abs(x - 1.5) < .6 && Math.abs(y - 1.5) < .6 ? [70, 128, 50] : lit([240, 142, 34], n, 7) }), ...legs("brown_wool", [3, 5.4, 3], 2.9, 4.4, -6)] },
  squirrel: { name: "Squirrel", kind: "squirrel", base: "rabbit", mount: .6, half: .4, group: [1, 3], weight: 8, live: ["forest", "birch_forest", "old_growth_birch_forest", "flower_forest", "dark_forest", "taiga", "old_growth_spruce_taiga", "old_growth_pine_taiga", "cherry_grove"], loot: [["wheat_seeds", 0, 2], ["sweet_berries", 0, 2]], keep: true,
    paint(p, f, x, y, w, h, n) { if (p === "head") return lit(f === "front" && y > 2 ? [240, 224, 204] : RED, n); if (p === "body") return lit(f === "bottom" || f === "front" ? [240, 224, 204] : mix(RED, RED2, f === "top" ? .3 : 0), n); if (p === "tail" || p === "curl") return lit(x > 1 && x < w - 1 ? mix(RED, [226, 156, 96], .5) : RED2, n, 14); return lit(RED2, n); },
    parts: [part("body", "terracotta", [3.4, 3.8, 5.6], [0, 3.6, 0], { rot: [-14, 0, 0] }), part("head", "terracotta", [3.4, 3.2, 3.6], [0, 6.6, 3.2], { hinge: [0, 5, 2] }), { ...eyes(3.4, 7, 3.9), size: [3.7, 1, 1], hinge: [0, 5, 2] }, { ...ears("terracotta", [3.4, 1.6, .8], [0, 8.8, 2.6], RED2, [240, 200, 180]), hinge: [0, 5, 2] },
      part("tail", "orange_terracotta", [3, 7.4, 2.6], [0, 7, -4], { rot: [-10, 0, 0], hinge: [0, 3.4, -3] }), part("curl", "orange_terracotta", [3, 2.6, 2.6], [0, 11, -5.4], { hinge: [0, 3.4, -3] }), part("l0", "terracotta", [3, 2.2, 1.4], [0, 1.1, 2], { hinge: [0, 2.2, 2], skin: "paws" }), part("l2", "terracotta", [3.8, 2.2, 2.6], [0, 1.1, -1.8], { hinge: [0, 2.2, -1.8], skin: "feet" })] },
  elephant: { name: "Elephant", kind: "elephant", base: "cow", mount: 1.36875, big: 2, half: 2.4, silent: true, call: ["entity.ravager.ambient", .25, 1.7], speed: .18, health: 50, group: [2, 3], cub: .5, weight: 3, live: ["savanna", "savanna_plateau", "windswept_savanna"], loot: [["leather", 3, 6]],
    paint(p, f, x, y, w, h, n) { if (p === "ear") return lit(f === "front" ? mix(GREY, [176, 146, 142], .35) : GREY2, n); if (p === "leg") return y > h - 2 && f === "front" && Math.floor(x) % 2 === 0 ? [206, 200, 190] : lit(mix(GREY, GREY2, y / h), n); if (p === "tusk") return [240, 234, 216];
      if (p === "trunk" || p === "tip") return lit(Math.floor(y) % 3 === 2 ? GREY2 : GREY, n, 6); return lit(mix(GREY, GREY2, f === "bottom" ? 1 : f === "top" ? 0 : y / h * .6), n, 8); },
    parts: [part("body", "light_gray_concrete", [22, 22, 31], [0, 31, -2]), part("head", "light_gray_concrete", [15, 16, 13], [0, 38, 19], { hinge: [0, 38, 12] }), { ...eyes(15, 41, 22), size: [15.4, 1.8, 1.8], hinge: [0, 38, 12] }, part("e0", "gray_concrete", [12, 15, 1.6], [12.6, 38, 15], { rot: [0, -24, 0], hinge: [7, 38, 15], skin: "ear" }), part("e1", "gray_concrete", [12, 15, 1.6], [-12.6, 38, 15], { rot: [0, 24, 0], hinge: [-7, 38, 15], skin: "ear" }),
      part("t0", "quartz_block", [1.8, 1.8, 8], [4.4, 29.4, 27], { rot: [-14, 0, 0], skin: "tusk" }), part("t1", "quartz_block", [1.8, 1.8, 8], [-4.4, 29.4, 27], { rot: [-14, 0, 0], skin: "tusk" }), part("trunk", "light_gray_concrete", [5, 15, 5], [0, 28, 26.6], { rot: [-8, 0, 0], hinge: [0, 35, 25] }), part("tip", "light_gray_concrete", [3.8, 12, 3.8], [0, 15.4, 26.8], { rot: [6, 0, 0], hinge: [0, 35, 25] }),
      ...legs("light_gray_concrete", [7, 20.4, 7], 6.6, 8.6, -13), part("tail", "gray_concrete", [1.6, 13, 1.6], [0, 30, -18.4], { rot: [-8, 0, 0], hinge: [0, 37, -17.6] })] }
};
