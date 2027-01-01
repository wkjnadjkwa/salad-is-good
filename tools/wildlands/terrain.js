// The shape of the land. Every height below is in blocks; sea level is 63.
"use strict";
const N = "wildlands:land2/", add = (...a) => a.reduceRight((b, x) => ({ type: "minecraft:add", argument1: x, argument2: b })), mul = (...a) => a.reduceRight((b, x) => ({ type: "minecraft:mul", argument1: x, argument2: b }));
const min = (a, b) => ({ type: "minecraft:min", argument1: a, argument2: b }), max = (a, b) => ({ type: "minecraft:max", argument1: a, argument2: b });
const one = t => a => ({ type: "minecraft:" + t, argument: a }), abs = one("abs"), flat = a => one("flat_cache")(one("cache_2d")(a));
/** A smooth curve through points [where, value]. It flattens at each turning point, so there are no bumps between the points. */
const curve = (c, pts) => { const S = pts.map((p, i) => i && typeof p[1] === "number" && typeof pts[i - 1][1] === "number" ? (p[1] - pts[i - 1][1]) / (p[0] - pts[i - 1][0]) : 0);
  return { coordinate: N + c, points: pts.map((p, i) => { const a = S[i], b = S[i + 1]; return { location: p[0], value: p[1], derivative: i && i < pts.length - 1 && a * b > 0 ? 2 * a * b / (a + b) : 0 }; }) }; };
const on = (c, ...pts) => ({ type: "minecraft:spline", spline: curve(c, pts) });
const noise2 = (id, blocks) => ({ type: "minecraft:shifted_noise", noise: N + id, shift_x: "minecraft:shift_x", shift_y: 0, shift_z: "minecraft:shift_z", xz_scale: 1, y_scale: 0 });
const sharp = (id, k) => flat(max(0, add(1, mul(-k, abs(noise2(id))))));
const climate = (id, size = .25) => ({ type: "minecraft:flat_cache", argument: { type: "minecraft:shifted_noise", noise: "minecraft:" + id, shift_x: "minecraft:shift_x", shift_y: 0, shift_z: "minecraft:shift_z", xz_scale: size, y_scale: 0 } });

const noises = { // how big the shapes are: 2^-firstOctave blocks
  range: { firstOctave: -9, amplitudes: [1, .45, .15] },     // the long crest that a whole mountain range follows
  spur: { firstOctave: -7, amplitudes: [1, .4, .15] },       // side ridges that run down from the crest
  rib: { firstOctave: -6, amplitudes: [1, .5] },             // small ribs and gullies between them
  hills: { firstOctave: -7, amplitudes: [1, .5, .25] },
  karst: { firstOctave: -6, amplitudes: [1, .35] },          // jungle towers
  mesa: { firstOctave: -8, amplitudes: [1, .6, .5, .2] },    // badlands steps
  dune: { firstOctave: -6, amplitudes: [1, .3] },
  lake: { firstOctave: -8, amplitudes: [1, .5] },
  bend: { firstOctave: -7, amplitudes: [1, .5] },            // makes rivers wider and narrower
  rock: { firstOctave: -5, amplitudes: [1, .6, .3] }         // ledges and overhangs on cliffs
};
const fn = {
  cont: climate("continentalness"), ero: climate("erosion"), temp: climate("temperature"), wet: climate("vegetation"), ridges: climate("ridge", .15),
  aridge: { type: "minecraft:flat_cache", argument: abs(N + "ridges") },
  // -1 in a valley, 1 on top of a range
  peak: { type: "minecraft:flat_cache", argument: mul(-3, add(-1 / 3, abs(add(-2 / 3, N + "aridge")))) },
  // 1 on a knife-sharp crest, falling away to 0 on both sides
  crest: sharp("range", 2.1), spurs: sharp("spur", 2), ribs: sharp("rib", 1.9),
  hilln: flat(noise2("hills")), karstn: flat(noise2("karst")), mesan: flat(noise2("mesa")), dunen: { type: "minecraft:flat_cache", argument: abs(noise2("dune")) }, laken: flat(noise2("lake")),
  // 0 to 1: how much of a mountain range this is
  mount: flat(mul(on("ero", [-1, 1], [-.4, 1], [-.24, .9], [-.08, .62], [.08, .32], [.24, .12], [.44, 0]), on("cont", [-.12, 0], [-.04, .3], [.04, .7], [.14, .95], [.3, 1]))),
  plainland: on("cont", [-1.1, 78], [-1.06, 70], [-1.02, 34], [-.6, 28], [-.455, 33], [-.36, 44], [-.24, 52], [-.19, 58], [-.14, 64], [-.1, 66], [0, 70], [.3, 78], [.7, 90], [1, 98]),
  // the river: 0 on its bed, 1 away from it. The valley is wide, so mountain rivers run at the foot of tall walls.
  riverline: { type: "minecraft:flat_cache", argument: add(N + "aridge", mul(.018, noise2("bend"))) },
  valley: flat(max(on("cont", [-.24, 1], [-.17, 0]), on("riverline", [.03, 0], [.055, .04], [.085, .14], [.14, .4], [.22, .76], [.34, 1]))),
  bed: on("riverline", [0, 52], [.02, 53.5], [.04, 58], [.055, 62.5], [.075, 64.5], [.12, 66]),
  lakes: flat(mul(on("laken", [.5, 0], [.62, .6], [.74, 1]), on("ero", [-.3, 0], [-.1, 1]), on("cont", [-.05, 0], [.05, 1]))),
  rough: flat(add(
    // a broad rise, then the crest of the range, then spurs that are tallest near the crest, then ribs on the spurs
    mul(N + "mount", add(on("peak", [-1, 8], [-.4, 20], [.2, 38], [1, 54]), mul(N + "crest", add(44, mul(66, N + "crest"))),
      mul(add(-.3, N + "spurs"), add(22, mul(58, N + "crest"))), mul(add(-.4, N + "ribs"), add(7, mul(20, N + "spurs"))))),
    mul(N + "hilln", on("ero", [-1, 8], [-.3, 16], [.05, 18], [.3, 10], [.5, 4], [.7, 7]), on("cont", [-.15, 0], [.05, 1])),
    // jungle: steep green towers
    mul(on("karstn", [.16, 0], [.3, 34], [.42, 50], [.8, 66]), on("temp", [.16, 0], [.24, 1], [.52, 1], [.58, 0]), on("wet", [.1, 0], [.22, 1]), on("ero", [-.1, 0], [.05, 1], [.3, 1], [.4, 0]), on("cont", [-.12, 0], [.02, 1])),
    // badlands: flat steps and canyons
    mul(on("mesan", [-.3, 0], [-.2, 22], [-.02, 24], [.03, 44], [.2, 46], [.25, 66], [.5, 68], [.55, 84]), on("temp", [.53, 0], [.58, 1]), on("ero", [-.9, .5], [-.3, 1], [.02, 1], [.1, 0]), on("cont", [-.02, 0], [.08, 1])),
    // desert: dunes
    mul(on("dunen", [0, 15], [.15, 9], [.4, 2], [.7, 0]), on("temp", [.53, 0], [.6, 1]), on("ero", [.05, 0], [.14, 1]), on("cont", [-.1, 0], [.02, 1])))),
  dry: flat(add(N + "plainland", mul(N + "rough", on("cont", [-.19, 0], [-.05, 1])))),
  // the tallest peaks are eased in, so they stay under the top of the world
  tall: on("dry", [0, 0], [30, 30], [180, 180], [225, 225], [270, 256], [320, 278], [380, 296]),
  carved: flat(add(N + "bed", mul(N + "valley", add(N + "tall", mul(-1, N + "bed"))))),
  ground: flat(add(mul(N + "carved", add(1, mul(-1, N + "lakes"))), mul(N + "lakes", 55)))
};
// ---- from height to solid rock ----
const C = "minecraft:cache_once", above = { type: "minecraft:y_clamped_gradient", from_y: -64, to_y: 384, from_value: 64 / 32, to_value: -384 / 32 };
// how far under the ground a place is, 1 for every 32 blocks
fn.under = add(above, mul(1 / 32, N + "ground"));
fn.cliff = flat(add(.06, mul(.95, N + "mount"), mul(.5, on("karstn", [.16, 0], [.3, 1]), on("temp", [.16, 0], [.24, 1], [.52, 1], [.58, 0]), on("wet", [.1, 0], [.22, 1]))));
// rock noise only matters near the surface, so it is not worked out anywhere else
fn.solid = { type: "minecraft:range_choice", input: N + "under", min_inclusive: -1, max_exclusive: 1.2, when_in_range: add(N + "under", mul(.32, N + "cliff", { type: "minecraft:noise", noise: N + "rock", xz_scale: 1, y_scale: 1.5 })), when_out_of_range: N + "under" };
// ---- what decides the biome, besides temperature and wetness ----
// height above the sea, 1 for every 128 blocks
fn.alt = { type: "minecraft:flat_cache", argument: mul(1 / 128, add(-63, N + "ground")) };
// 1.5 in swampy flats, -1.5 in badlands, otherwise it picks between two versions of a biome
fn.kind = { type: "minecraft:flat_cache", argument: { type: "minecraft:range_choice", input: N + "ero", min_inclusive: .55, max_exclusive: 9, when_in_range: 1.5,
  when_out_of_range: { type: "minecraft:range_choice", input: N + "temp", min_inclusive: .55, max_exclusive: 9, when_out_of_range: { type: "minecraft:clamp", input: N + "ridges", min: -1, max: 1 },
    when_in_range: { type: "minecraft:range_choice", input: N + "ero", min_inclusive: -9, max_exclusive: .05, when_in_range: -1.5, when_out_of_range: 0 } } } };
// Land near big mountains is marked with 1.8, so it gets the "foothills" kind of each biome. Villages only start on the flat kind.
const choose = (input, lo, hi, a, b) => ({ type: "minecraft:range_choice", input: N + input, min_inclusive: lo, max_exclusive: hi, when_in_range: a, when_out_of_range: b }), beside = choose("cont", -.1, 9, 1.8, N + "cont");
fn.place = { type: "minecraft:flat_cache", argument: choose("ero", -9, .27, beside, choose("ero", .27, .41, choose("temp", .14, .6, choose("wet", .08, 9, beside, N + "cont"), N + "cont"), N + "cont")) };
fn.depth = add({ type: "minecraft:y_clamped_gradient", from_value: 1.5, from_y: -64, to_value: -1.5, to_y: 320 }, mul(1 / 128, add(-128, N + "ground")));
// ---- caves, with fewer layers than the normal game so weak computers keep up ----
const cheese = add({ type: "minecraft:clamp", input: add(.27, { type: "minecraft:noise", noise: "minecraft:cave_cheese", xz_scale: 1, y_scale: 2 / 3 }), min: -1, max: 1 }, { type: "minecraft:clamp", input: add(1.5, mul(-.32, N + "under")), min: 0, max: .5 });
const layers = mul(4, one("square")({ type: "minecraft:noise", noise: "minecraft:cave_layer", xz_scale: 1, y_scale: 8 }));
fn.caves = min(add(layers, cheese), add("minecraft:overworld/caves/spaghetti_2d", .02));
fn.rocky = { type: "minecraft:range_choice", input: N + "under", min_inclusive: -1000, max_exclusive: .9, when_out_of_range: N + "caves",
  when_in_range: { type: "minecraft:range_choice", input: N + "under", min_inclusive: -.4, max_exclusive: 9, when_in_range: min(N + "solid", mul(5, "minecraft:overworld/caves/entrances")), when_out_of_range: N + "solid" } };
const fade = (fv, fy, tv, ty) => ({ type: "minecraft:y_clamped_gradient", from_value: fv, from_y: fy, to_value: tv, to_y: ty });
fn.final = one("squeeze")({ type: "minecraft:interpolated", argument: mul(.64, { type: "minecraft:blend_density", argument: add(.1171875, mul(fade(0, -64, 1, -40), add(-.1171875, add(-.078125, mul(fade(1, 304, 0, 318), add(.078125, N + "rocky")))))) }) });
exports.noises = noises; exports.fn = fn; exports.h = { add, mul, min, max, abs, on, N, one };
