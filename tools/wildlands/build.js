// node build.js <vanilla data folder> <out.pack> : makes the file the page adds to the game. Run unpack.js first to get the vanilla data.
"use strict";
const fs = require("fs"), path = require("path"), zlib = require("zlib"), T = require("./terrain.js"), X = require("./biomes.js"), [, , van, out] = process.argv, { N, mc, st } = X;
const V = van + "/data/minecraft/", read = f => JSON.parse(fs.readFileSync(V + f + ".json")), copy = o => JSON.parse(JSON.stringify(o)), files = new Map();
const save = (kind, id, j) => files.set("data/wildlands/" + kind + "/" + id + ".json", Buffer.from(JSON.stringify(j))), change = (f, j) => files.set("data/minecraft/" + f + ".json", Buffer.from(JSON.stringify(j)));

// ---- land ----
for (const k in T.noises) save("worldgen/noise", "land2/" + k, T.noises[k]);
for (const k in T.fn) save("worldgen/density_function", "land2/" + k, T.fn[k]);
// Worlds made with the first version keep its land, so no cliffs appear where they stopped.
const first = JSON.parse(fs.readFileSync(path.join(__dirname, "land1.json"))); for (const f in first) files.set(f, Buffer.from(JSON.stringify(first[f])));

// ---- plants ----
for (const k in X.things) save("worldgen/configured_feature", k, X.things[k]);
const placed = (group) => { for (const k in group) { let [what, placement] = group[k]; if (typeof what !== "string") { save("worldgen/configured_feature", k, what); what = k; } save("worldgen/placed_feature", k, { feature: N + what, placement }); } };
placed(X.plant); placed(X.stones); placed(X.falls);
save("tags/block", "rocks_sit_on", { values: ["grass_block", "dirt", "podzol", "coarse_dirt", "sand", "red_sand", "gravel", "stone", "snow_block", "moss_block", "terracotta", "andesite", "granite", "calcite"].map(mc) });

// ---- biomes ----
const order = [...Object.keys(X.stones), ...Object.keys(X.plant)];
for (const [name, o] of Object.entries(X.B)) {
  const b = read("worldgen/biome/" + o.from), sort = l => l.slice().sort((a, c) => order.indexOf(a) - order.indexOf(c)).map(x => N + x);
  b.features[2].push(...sort(o.rocks || [])); b.features[8].push(N + "waterfalls");
  let f = b.features[9]; if (o.plant && !o.keep) f = f.filter(x => !X.TREES.test(x)); if (o.without) f = f.filter(x => !o.without.test(x)); f.splice(1, 0, ...sort(o.plant || [])); for (const a of o.add || []) if (!f.includes(a)) f.push(a); b.features[9] = f;
  const e = b.effects; if (o.grass) e.grass_color = o.grass; if (o.leaves) e.foliage_color = o.leaves; if (o.water) e.water_color = o.water; if (o.temp) b.temperature = o.temp;
  const c = b.spawners.creature ||= []; for (const a of o.animals || []) { const i = c.findIndex(x => x.type === a.type); if (i < 0) c.push(a); else c[i] = a; } if (c.length) b.creature_spawn_probability = .13;
  X.B[name].json = b;
}
// The game needs every biome to plant things in one shared order, so the vanilla extras are sorted to fit.
const all = Object.values(X.B).map(o => o.json), others = fs.readdirSync(V + "worldgen/biome").map(f => read("worldgen/biome/" + f.replace(".json", "")));
for (let step = 0; step < 11; step++) {
  const after = new Map(), add = l => l.forEach((a, i) => { if (!after.has(a)) after.set(a, new Set()); if (i) after.get(l[i - 1]).add(a); });
  others.forEach(b => b.features[step] && add(b.features[step])); add(order.map(x => N + x).filter(x => all.some(b => (b.features[step] || []).includes(x))));
  const rank = new Map(), seen = new Set(), stack = []; const visit = a => { if (seen.has(a)) return; seen.add(a); for (const b of after.get(a) || []) visit(b); stack.push(a); };
  const mine = [...after.keys()].filter(a => a.startsWith(N)), rest = [...after.keys()].filter(a => !a.startsWith(N)); rest.slice().reverse().forEach(visit); stack.reverse();
  const at = stack.indexOf("minecraft:glow_lichen"); stack.splice(step === 9 ? at + 1 : stack.length, 0, ...mine); stack.forEach((a, i) => rank.set(a, i));
  for (const b of all) if (b.features[step]) b.features[step].sort((a, c) => (rank.get(a) ?? 1e9) - (rank.get(c) ?? 1e9));
  for (const b of [...all, ...others]) { const l = (b.features[step] || []).map(a => rank.get(a)); l.forEach((r, i) => { if (r !== undefined && i && l[i - 1] !== undefined && r < l[i - 1]) throw new Error("plant order, step " + step + ": " + b.features[step][i]); }); }
}
for (const [name, o] of Object.entries(X.B)) save("worldgen/biome", name, o.json);

// ---- every list that names a biome also gets its new versions ----
const names = {}; for (const [n, o] of Object.entries(X.B)) (names["minecraft:" + o.from] ||= []).push(N + n);
const OWN = /^(village_|igloo|desert_pyramid|jungle_temple|swamp_hut|pillager_outpost)/; // these get a new version of their own
const tags = dir => { for (const f of fs.readdirSync(V + dir)) { const p = dir + "/" + f; if (fs.statSync(V + p).isDirectory()) { tags(p); continue; }
  if (/has_structure$/.test(dir) && OWN.test(f) && exports.own) continue; const j = read(p.replace(".json", "")), more = j.values.flatMap(v => names[typeof v === "string" ? v : v.id] || []); if (more.length) { j.values.push(...more.filter(x => !j.values.includes(x))); change(p.replace(".json", ""), j); } } };
exports.own = true; tags("tags/worldgen/biome");

// ---- the ground ----
const set = copy(read("worldgen/noise_settings/overworld")), R = set.noise_router;
(function walk(o) { if (o && typeof o === "object") { if (o.biome_is) { const l = [].concat(o.biome_is); o.biome_is = l.concat(l.flatMap(b => names[b] || [])); } Object.values(o).forEach(walk); } })(set.surface_rule);
const when = (c, r) => ({ type: "minecraft:condition", if_true: c, then_run: r }), seq = (...l) => ({ type: "minecraft:sequence", sequence: l }), put = (n, p) => ({ type: "minecraft:block", result_state: st(n, p) });
const is = (...b) => ({ type: "minecraft:biome", biome_is: b.flatMap(x => x in X.B ? [N + x, ...(x + "_foothills" in X.B ? [N + x + "_foothills"] : [])] : [mc(x)]) }), not = c => ({ type: "minecraft:not", invert: c }), steep = { type: "minecraft:steep" };
const near = (noise, a, b) => ({ type: "minecraft:noise_threshold", noise: noise.includes(":") ? noise : "minecraft:" + noise, min_threshold: a, max_threshold: b }), up = (y, m = 0) => ({ type: "minecraft:y_above", anchor: { absolute: y }, surface_depth_multiplier: m, add_stone_depth: false });
const floor = (deep = false, offset = 0) => ({ type: "minecraft:stone_depth", offset, add_surface_depth: deep, secondary_depth_range: 0, surface_type: "floor" }), dry = { type: "minecraft:water", offset: 0, surface_depth_multiplier: 0, add_stone_depth: false };
save("worldgen/noise", "slabs", { firstOctave: -5, amplitudes: [1, .7, .4] }); save("worldgen/noise", "strata", { firstOctave: -6, amplitudes: [1, .5] });
const S = N + "slabs", L = N + "strata";
// pale granite, grey and dark stone in big patches, like real cliffs
const cliff = seq(when(near(L, .35, 9), put("calcite")), when(near(L, .12, .35), put("diorite")), when(near(L, -.12, .12), put("stone")), when(near(L, -.4, -.12), put("andesite")), put("tuff"));
const darkCliff = seq(when(near(L, .2, 9), put("andesite")), when(near(L, -.25, .2), put("stone")), put("tuff"));
const green = ["plains", "golden_prairie", "flower_valley", "oak_woods", "bloom_forest", "birch_woods", "dark_woods", "autumn_forest", "golden_woods", "highland_steppe", "lupine_meadow", "taiga", "redwood_forest", "crimson_highlands", "cherry_hills", "alpine_meadow", "windy_heights", "lavender_fields", "savanna", "savanna_heights", "alpine_forest", "snowfields", "frost_forest"];
const mine = when({ type: "minecraft:above_preliminary_surface" }, seq(
  // peaks: snow, with dark ribs of rock where it is too steep for snow to lie
  when(is("sharp_peaks", "ice_peaks", "snowy_slopes"), when(floor(true, 2), seq(when(steep, darkCliff), when(near(S, .5, 9), darkCliff), when(floor(false, 1), when(dry, put("snow_block")))))),
  // forested mountains: bare slabs break through the green, more of them higher up
  when(is(...green), when(floor(true, 1), seq(when({ ...steep }, when(up(72, 1), cliff)), when(near(S, .38, 9), when(up(112, 4), cliff)), when(near(S, .22, 9), when(up(165, 4), cliff)),
    when(not(floor()), when(up(76, 2), seq(when(is("alpine_forest", "snowfields", "frost_forest"), darkCliff), cliff)))))), // thin soil above the lowlands, so steps show rock and not stripes of dirt
  when(is("rainforest", "bamboo_valley"), when(floor(true, 1), seq(when(steep, when(up(80, 2), seq(when(near(S, .1, 9), put("moss_block")), when(near(L, 0, 9), put("stone")), put("mossy_cobblestone"))))))),
  when(floor(), seq(
    when(is("redwood_forest", "dark_woods"), when(dry, seq(when(near(S, .18, 9), put("moss_block")), when(near(S, -.9, -.25), put("podzol", { snowy: "false" }))))),
    when(is("rainforest"), when(dry, when(near(S, .3, 9), put("moss_block")))),
    when(is("autumn_forest", "golden_woods", "taiga"), when(dry, when(near(S, .3, 9), put("podzol", { snowy: "false" })))),
    when(is("highland_steppe", "golden_prairie", "savanna"), when(dry, when(near(S, .36, 9), put("coarse_dirt")))),
    // river beds and banks
    when(is("river"), seq(when(not(dry), seq(when(near(S, .25, 9), put("gravel")), when(near(S, -.05, .25), put("sand")), when(near(S, -.35, -.05), put("clay")), put("gravel"))))),
    when(is("willow_swamp", "mangrove"), when(near(S, .1, 9), put("mud"))))) ,
  when(is(...green, "river", "palm_beach", "beach"), when(not(up(65, 0)), when(up(61, 0), when(floor(true), seq(when(is("palm_beach", "beach"), when(near(S, -.1, 9), put("sand"))), when(near(S, .15, 9), put("gravel")), when(near(S, -.05, .15), put("sand")), when(near(S, -.6, -.3), put("gravel")))))))
));
set.surface_rule.sequence.splice(1, 0, mine);

// ---- put together ----
Object.assign(R, { continents: T.h.N + "place", erosion: T.h.N + "alt", ridges: T.h.N + "kind", depth: T.h.N + "depth", final_density: T.h.N + "final", preliminary_surface_level: T.h.add(-8, T.h.N + "ground"), vein_toggle: 0, vein_ridged: 0, vein_gap: 0 });
set.ore_veins_enabled = false; set.spawn_target = [{ temperature: [-.45, .5], humidity: [-1, 1], continentalness: [0, 1], erosion: [.06, .3], weirdness: [-1, 1], depth: 0, offset: 0 }];
save("worldgen/noise_settings", "land2", set);
const preset = read("worldgen/world_preset/normal"); preset.dimensions["minecraft:overworld"].generator = { type: "minecraft:noise", biome_source: { type: "minecraft:multi_noise", biomes: X.layout() }, settings: N + "land2" };
const extra = path.join(__dirname, "structures.js"); if (fs.existsSync(extra)) require(extra)({ files, save, change, read, van, X, names });

// ---- Moog's Voyager Structures (LGPL, see mods/CREDITS.md), changed to work without its Java part ----
const Packs = require("../../packs.js"), flat = {}; for (const [n, o] of Object.entries(X.B)) if (!n.endsWith("_foothills") && n + "_foothills" in X.B || ["palm_beach", "willow_swamp", "mangrove"].includes(n)) (flat["minecraft:" + o.from] ||= []).push(N + n);
const world = { flat, tags: {}, seas: [] }; { const walk = dir => { for (const f of fs.readdirSync(V + dir)) { const p = dir + "/" + f; if (fs.statSync(V + p).isDirectory()) { walk(p); continue; } world.tags["#minecraft:" + p.slice(20).replace(".json", "")] = read(p.replace(".json", "")).values; } }; walk("tags/worldgen/biome"); const open = (k, seen = []) => world.tags[k].flatMap(v => (v = v.id || v, v[0] === "#" ? seen.includes(v) || !world.tags[v] ? [] : open(v, [...seen, v]) : [v])); const done = {}; for (const k in world.tags) done[k] = [...new Set(open(k))]; world.tags = done; world.seas = done["#minecraft:is_ocean"]; }
(async () => {
const voyager = await Packs.convert(new Uint8Array(fs.readFileSync(path.join(__dirname, "voyager.jar"))), world, false); for (const [f, d] of voyager.files) files.set(f, Buffer.from(d));
const marks = [...require("./structures.js").marks, ...voyager.list]; files.set(Packs.LIST, Buffer.from(Packs.landmarks(marks))); fs.writeFileSync(path.join(path.dirname(out), "packs.json"), JSON.stringify({ world, marks })); console.log("Voyager:", voyager.list.length, "buildings,", voyager.files.size, "files");

// ---- only while mods are on ----
const on = new Map(), asset = f => JSON.parse(fs.readFileSync(van + "/assets/" + f)), only = (f, j) => on.set(f, Buffer.from(JSON.stringify(j)));
only("data/minecraft/worldgen/world_preset/normal.json", preset);
// grass and snow cover the sides of a block too, so slopes are green or white and not striped with dirt. Fewer faces to draw as well.
const face = (texture, dir, tint) => ({ uv: [0, 0, 16, 16], texture, cullface: dir, ...(tint ? { tintindex: 0 } : {}) });
only("assets/minecraft/models/block/grass_block.json", { parent: "block/block", textures: { particle: "block/dirt", bottom: "block/dirt", top: "block/grass_block_top" }, elements: [{ from: [0, 0, 0], to: [16, 16, 16], faces: { down: face("#bottom", "down"), up: face("#top", "up", 1), ...Object.fromEntries(["north", "south", "west", "east"].map(d => [d, face("#top", d, 1)])) } }] });
only("assets/minecraft/models/block/grass_block_snow.json", { ...asset("minecraft/models/block/grass_block_snow.json"), textures: { bottom: "minecraft:block/dirt", particle: "minecraft:block/dirt", side: "minecraft:block/snow", top: "minecraft:block/snow" } });
// the phone is one of the game's own items underneath, so friends without mods can join. This is what it looks like with the mods, and how to craft one.
const phone = path.join(__dirname, "../phone/assets/blockphone"); for (const f of ["models/item/phone.json", "textures/item/phone.png"]) on.set("assets/blockphone/" + f, fs.readFileSync(path.join(phone, f)));
only("assets/minecraft/items/black_stained_glass_pane.json", { model: { type: "minecraft:select", property: "minecraft:custom_model_data", cases: [{ when: "phone", model: { type: "minecraft:model", model: "blockphone:item/phone" } }], fallback: { type: "minecraft:model", model: "minecraft:item/black_stained_glass_pane" } } });
only("data/blockphone/recipe/phone.json", { type: "minecraft:crafting_shaped", category: "equipment", pattern: ["III", "IGI", "IRI"], key: { I: "minecraft:iron_ingot", G: "minecraft:glass_pane", R: "minecraft:redstone" }, result: { id: "minecraft:nautilus_shell", components: { "minecraft:custom_data": { tung: "phone" }, "minecraft:item_name": "Phone", "minecraft:item_model": "minecraft:black_stained_glass_pane", "minecraft:custom_model_data": { strings: ["phone"] }, "minecraft:max_stack_size": 1 } } });
// the game asks before opening a world with changed land: say what it is
const words = { "selectWorld.backupQuestion.experimental": "Open this Tung Tung Mega Mountains world?", "selectWorld.backupWarning.experimental": "Its land comes from the Tung Tung Mega Mountains mod, so the game asks first. You can make a backup copy or just open it.", "selectWorld.warning.experimental.title": "Create this Tung Tung Mega Mountains world?", "selectWorld.warning.experimental.question": "Its land comes from the Tung Tung Mega Mountains mod, so the game asks first." };
for (const n of ["eagler", "iris"]) files.set("assets/" + n + "/lang/en_us.json", Buffer.from(JSON.stringify({ ...asset(n + "/lang/en_us.json"), ...words })));

// ---- Tung Tung wildlife: the animals, see tools/wildlife ----
require("../wildlife/build.js").add({ files, on, png: require("./sim.js").png, biomes: X.B, vanilla: fs.readdirSync(V + "worldgen/biome").map(f => f.replace(".json", "")) });

// ---- one file: how many and how long (always used, then only while mods are on), then each in the game's own format ----
const record = (name, data) => { const n = Buffer.from(name, "latin1"), h = Buffer.alloc(13 + n.length); h.write("FILE", 0, "latin1"); h[4] = n.length; n.copy(h, 5); h.writeInt32BE(data.length + 5, 5 + n.length); h.writeUInt32BE(zlib.crc32(data) >>> 0, 9 + n.length); return Buffer.concat([h, data, Buffer.from(":>")]); };
const main = Buffer.concat([...files].map(([n, d]) => record(n, d))), last = Buffer.concat([...on].map(([n, d]) => record(n, d))), head = Buffer.alloc(16); [files.size, main.length, on.size, last.length].forEach((v, i) => head.writeUInt32BE(v, i * 4));
const pack = Buffer.concat([head, main, last]); fs.writeFileSync(out, zlib.gzipSync(pack, { level: 9 }));
if (process.env.PLAIN) { const c = Buffer.alloc(4); c.writeUInt32BE(files.size + on.size); fs.writeFileSync(process.env.PLAIN, Buffer.concat([c, main, last])); }
console.log(files.size + on.size, "files,", (pack.length / 1e6).toFixed(2), "MB, packed", (fs.statSync(out).size / 1024).toFixed(0), "KB,", X.layout().length, "biome places");
})();
