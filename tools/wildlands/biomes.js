// The biomes: which land gets which, what grows there, what lives there.
"use strict";
const N = "wildlands:", mc = s => s.includes(":") ? s : "minecraft:" + s;
const P = { leaf: { distance: "7", persistent: "false", waterlogged: "false" }, log: { axis: "y" } };
const st = (n, p) => p ? { Name: mc(n), Properties: p } : { Name: mc(n) }, sp = s => ({ type: "minecraft:simple_state_provider", state: s });
const mixed = (...l) => ({ type: "minecraft:weighted_state_provider", entries: l.map(([w, n, p]) => ({ data: st(n, p), weight: w })) });
const uni = (a, b) => ({ type: "minecraft:uniform", min_inclusive: a, max_inclusive: b });
const soil = { type: "minecraft:rule_based_state_provider", rules: [{ if_true: { type: "minecraft:not", predicate: { type: "minecraft:matching_block_tag", tag: "minecraft:cannot_replace_below_tree_trunk" } }, then: sp(st("dirt")) }] };
const podzol = { type: "minecraft:alter_ground", provider: { type: "minecraft:rule_based_state_provider", rules: [{ if_true: { type: "minecraft:matching_block_tag", tag: "minecraft:beneath_tree_podzol_replaceable" }, then: sp(st("podzol", { snowy: "false" })) }] } };
const two = (o = {}) => ({ type: "minecraft:two_layers_feature_size", ...o });
const tree = (log, leaf, trunk, [base, a, b], foliage, size, deco = [], extra = {}) => ({ type: "minecraft:tree", config: { below_trunk_provider: soil, decorators: deco, foliage_placer: foliage, ignore_vines: true, minimum_size: size,
  foliage_provider: typeof leaf === "string" ? sp(st(leaf, P.leaf)) : mixed(...leaf.map(([w, n]) => [w, n, P.leaf])), trunk_provider: sp(st(log, P.log)), trunk_placer: { type: "minecraft:" + trunk, base_height: base, height_rand_a: a, height_rand_b: b, ...extra } } });
const blob = (r, h, o = 0) => ({ type: "minecraft:blob_foliage_placer", radius: r, height: h, offset: o }), fancy = { type: "minecraft:fancy_foliage_placer", height: 4, offset: 4, radius: 2 }, fancySize = two({ limit: 0, min_clipped_height: 4, upper_size: 0 });
const spruce = (r0, r1, t0, t1) => ({ type: "minecraft:spruce_foliage_placer", offset: uni(0, 2), radius: uni(r0, r1), trunk_height: uni(t0, t1) });
const vines = p => ({ type: "minecraft:leave_vine", probability: p }), hive = { type: "minecraft:beehive", probability: .02 };

/** Every new kind of tree, rock and flower. */
const things = {
  redwood: tree("spruce_log", "spruce_leaves", "giant_trunk_placer", [24, 5, 9], { type: "minecraft:mega_pine_foliage_placer", crown_height: uni(15, 22), offset: 0, radius: 1 }, two({ lower_size: 1, upper_size: 2 }), [podzol]),
  tall_spruce: tree("spruce_log", "spruce_leaves", "straight_trunk_placer", [11, 4, 5], spruce(2, 3, 2, 4), two({ limit: 2, upper_size: 2 })),
  slim_spruce: tree("spruce_log", "spruce_leaves", "straight_trunk_placer", [8, 3, 3], spruce(2, 2, 1, 2), two({ limit: 2, upper_size: 2 })),
  great_oak: tree("oak_log", "oak_leaves", "fancy_trunk_placer", [10, 8, 0], fancy, fancySize, [hive]),
  round_oak: tree("oak_log", "oak_leaves", "straight_trunk_placer", [6, 2, 1], blob(3, 4), two(), [hive]),
  gold_birch: tree("birch_log", "oak_leaves", "straight_trunk_placer", [8, 3, 3], blob(2, 4), two()),
  tall_birch: tree("birch_log", "birch_leaves", "straight_trunk_placer", [9, 3, 5], blob(2, 4), two(), [hive]),
  cypress: tree("dark_oak_log", "dark_oak_leaves", "straight_trunk_placer", [9, 3, 2], { type: "minecraft:pine_foliage_placer", height: uni(8, 10), offset: 1, radius: 1 }, two({ limit: 2, upper_size: 1 })),
  palm: tree("jungle_log", "jungle_leaves", "bending_trunk_placer", [7, 2, 2], { type: "minecraft:acacia_foliage_placer", offset: 0, radius: 2 }, two(), [], { bend_length: uni(1, 2), min_height_for_leaves: 7 }),
  willow: tree("oak_log", "oak_leaves", "straight_trunk_placer", [7, 2, 2], blob(4, 4), two(), [vines(.6)]),
  kapok: tree("jungle_log", "jungle_leaves", "mega_jungle_trunk_placer", [18, 4, 14], { type: "minecraft:jungle_foliage_placer", height: 2, offset: 0, radius: 3 }, two({ lower_size: 1, upper_size: 2 }), [{ type: "minecraft:trunk_vine" }, vines(.2)]),
  baobab: tree("acacia_log", "acacia_leaves", "mega_jungle_trunk_placer", [10, 2, 4], { type: "minecraft:jungle_foliage_placer", height: 1, offset: 0, radius: 3 }, two({ lower_size: 1, upper_size: 2 })),
  wide_acacia: tree("acacia_log", "acacia_leaves", "forking_trunk_placer", [7, 2, 3], { type: "minecraft:acacia_foliage_placer", offset: 0, radius: 3 }, two({ upper_size: 2 })),
  red_spruce: tree("spruce_log", "oak_leaves", "straight_trunk_placer", [10, 4, 4], spruce(2, 3, 2, 3), two({ limit: 2, upper_size: 2 })), // takes the biome's leaf colour
  elder_oak: tree("oak_log", "oak_leaves", "mega_jungle_trunk_placer", [15, 4, 7], { type: "minecraft:jungle_foliage_placer", height: 3, offset: 0, radius: 3 }, two({ lower_size: 1, upper_size: 2 }), [vines(.3)]),
  dead_tree: tree("pale_oak_log", "air", "fancy_trunk_placer", [5, 4, 0], fancy, fancySize)
};
const rock = (...n) => ({ type: "minecraft:block_blob", config: { can_place_on: { type: "minecraft:matching_block_tag", tag: "wildlands:rocks_sit_on" }, state: st(n[0]) } });
Object.assign(things, { stone_rock: rock("stone"), moss_rock: rock("mossy_cobblestone"), dark_rock: rock("andesite"), red_rock: rock("red_sandstone"), sand_rock: rock("sandstone"), ice_rock: rock("packed_ice"), pale_rock: rock("calcite") });
const plants = (...l) => ({ type: "minecraft:simple_block", config: { to_place: mixed(...l) } }), low = { half: "lower" }, petals = n => [1, 2, 3, 4].map(a => [1, n, { facing: ["north", "east", "south", "west"][a - 1], flower_amount: String(a) }]);
Object.assign(things, {
  lavender: plants([8, "allium"], [3, "lilac", low], [2, "short_grass"], [1, "cornflower"]),
  lupines: plants([5, "cornflower"], [4, "allium"], [3, "oxeye_daisy"], [2, "tall_grass", low], [2, "lilac", low], [1, "azure_bluet"]),
  alpine_flowers: plants([4, "oxeye_daisy"], [4, "azure_bluet"], [3, "cornflower"], [3, "dandelion"], [5, "short_grass"], [2, "fern"]),
  tulips: plants([3, "red_tulip"], [3, "orange_tulip"], [3, "pink_tulip"], [3, "white_tulip"], [2, "short_grass"]),
  poppies: plants([6, "poppy"], [3, "short_grass"], [2, "dandelion"], [1, "peony", low], [1, "rose_bush", low]),
  ferns: plants([5, "fern"], [3, "large_fern", low], [2, "short_grass"]),
  wild_petals: plants(...petals("wildflowers")), pink_ground: plants(...petals("pink_petals")),
  steppe_grass: plants([5, "short_dry_grass"], [3, "tall_dry_grass"], [4, "short_grass"], [1, "bush"]),
  prairie_grass: plants([7, "short_grass"], [5, "tall_grass", low], [1, "dandelion"]),
  reeds: plants([4, "tall_grass", low], [3, "fern"], [2, "bush"], [2, "blue_orchid"]),
  jungle_floor: plants([4, "fern"], [3, "large_fern", low], [2, "bush"], [1, "blue_orchid"], [1, "peony", low])
});
const sapling = s => ({ type: "minecraft:block_predicate_filter", predicate: { type: "minecraft:would_survive", state: st(s, { stage: "0" }) } });
const one = id => ({ feature: id.includes(":") ? id : N + id, placement: [sapling("oak_sapling")] });
/** A wood: [chance, tree] pairs, then the most common tree. */
const wood = (main, ...rest) => ({ type: "minecraft:random_selector", config: { default: one(main), features: rest.map(([c, t]) => ({ chance: c, feature: t.startsWith("fallen") || t.startsWith("huge") ? { feature: mc(t), placement: [] } : one(t) })) } });
const sq = { type: "minecraft:in_square" }, here = { type: "minecraft:biome" }, top = h => ({ type: "minecraft:heightmap", heightmap: h });
// woods come in groves with clearings between them: n trees on average in each chunk
const grove = n => [{ type: "minecraft:noise_based_count", noise_to_count_ratio: Math.round(n * 1.4), noise_factor: 90, noise_offset: .55 }, sq, { type: "minecraft:surface_water_depth_filter", max_water_depth: 0 }, top("OCEAN_FLOOR"), here];
const some = n => [n < 1 ? { type: "minecraft:rarity_filter", chance: Math.round(1 / n) } : { type: "minecraft:count", count: n }, sq, { type: "minecraft:surface_water_depth_filter", max_water_depth: 0 }, top("OCEAN_FLOOR"), here];
const air = { type: "minecraft:block_predicate_filter", predicate: { type: "minecraft:matching_block_tag", tag: "minecraft:air" } }, tri = m => ({ type: "minecraft:trapezoid", min: -m, max: m, plateau: 0 });
const field = (n, patches = 1) => [patches < 1 ? { type: "minecraft:rarity_filter", chance: Math.round(1 / patches) } : { type: "minecraft:count", count: patches }, sq, top("MOTION_BLOCKING"), here, { type: "minecraft:count", count: n }, { type: "minecraft:random_offset", xz_spread: tri(7), y_spread: tri(3) }, air];
const rocks = n => [n < 1 ? { type: "minecraft:rarity_filter", chance: Math.round(1 / n) } : { type: "minecraft:count", count: n }, sq, top("MOTION_BLOCKING"), here];

/** What gets planted. The order here is the order the game uses in every biome. */
const plant = {
  woods_oak: [wood("round_oak", [.05, "elder_oak"], [.3, "great_oak"], [.12, "tall_birch"], [.01, "fallen_oak_tree"]), grove(8)],
  woods_light: [wood("great_oak", [.4, "round_oak"]), some(.35)],
  woods_birch: [wood("tall_birch", [.06, "round_oak"], [.015, "fallen_birch_tree"]), grove(9)],
  woods_autumn: [wood("round_oak", [.3, "great_oak"], [.25, "gold_birch"], [.01, "fallen_oak_tree"]), grove(9)],
  woods_gold_lone: [wood("great_oak", [.5, "gold_birch"]), some(.2)],
  woods_gold: [wood("gold_birch", [.15, "great_oak"], [.012, "fallen_birch_tree"]), grove(9)],
  woods_taiga: [wood("slim_spruce", [.35, "tall_spruce"], [.012, "fallen_spruce_tree"]), grove(10)],
  woods_redwood: [wood("tall_spruce", [.34, "redwood"], [.02, "fallen_spruce_tree"]), grove(8)],
  woods_crimson: [wood("slim_spruce", [.42, "red_spruce"], [.3, "tall_spruce"]), grove(7)],
  woods_frost: [wood("tall_spruce", [.25, "slim_spruce"], [.06, "redwood"]), grove(9)],
  woods_alpine: [wood("slim_spruce", [.25, "tall_spruce"]), grove(5)],
  woods_sparse: [wood("slim_spruce", [.3, "tall_spruce"]), some(.4)],
  woods_dark: [wood("minecraft:dark_oak", [.04, "huge_red_mushroom"], [.03, "huge_brown_mushroom"], [.25, "great_oak"]), grove(15)],
  woods_jungle: [wood("minecraft:jungle_tree", [.16, "kapok"], [.14, "minecraft:jungle_bush"], [.1, "great_oak"], [.08, "minecraft:mega_jungle_tree"]), grove(16)],
  woods_savanna: [wood("wide_acacia", [.3, "minecraft:acacia"], [.2, "baobab"]), some(1)],
  woods_cypress: [wood("cypress", [.2, "great_oak"]), some(1)],
  woods_willow: [wood("willow", [.25, "minecraft:swamp_oak"]), grove(5)],
  woods_palm: [wood("palm"), some(.5)],
  woods_oasis: [wood("palm"), some(.06)],
  woods_dead: [wood("dead_tree"), some(.12)],
  woods_cherry: [wood("minecraft:cherry"), grove(7)],
  woods_river: [wood("willow", [.3, "elder_oak"], [.4, "round_oak"]), some(.6)],
  field_lavender: ["lavender", field(90, 2)], field_lupines: ["lupines", field(90, 1)], field_alpine: ["alpine_flowers", field(80, 1)], field_tulips: ["tulips", field(70, .25)], field_poppies: ["poppies", field(80, .3)],
  field_ferns: ["ferns", field(60, 2)], field_petals: ["wild_petals", field(50, .5)], field_pink: ["pink_ground", field(70, 1)], field_steppe: ["steppe_grass", field(70, 2)], field_prairie: ["prairie_grass", field(90, 3)], field_reeds: ["reeds", field(50, 1)], field_jungle: ["jungle_floor", field(60, 2)]
};
const stones = { rocks_stone: ["stone_rock", rocks(.25)], rocks_dark: ["dark_rock", rocks(.3)], rocks_moss: ["moss_rock", rocks(1)], rocks_red: ["red_rock", rocks(.2)], rocks_sand: ["sand_rock", rocks(.15)], rocks_ice: ["ice_rock", rocks(.3)], rocks_pale: ["pale_rock", rocks(.25)] };
// water that bursts out of cliffs
const falls = { waterfalls: [{ type: "minecraft:spring_feature", config: { state: st("water", { falling: "true" }), valid_blocks: ["stone", "granite", "diorite", "andesite", "tuff", "calcite", "dirt", "grass_block", "gravel", "snow_block", "packed_ice", "terracotta", "moss_block"].map(mc) } },
  [{ type: "minecraft:count", count: 40 }, sq, { type: "minecraft:height_range", height: { type: "minecraft:uniform", min_inclusive: { absolute: 72 }, max_inclusive: { absolute: 230 } } }, here]] };

const beast = (type, weight, a, b = a) => ({ type: "minecraft:" + type, weight, minCount: a, maxCount: b });
const B = {}; // name: [copied from, { plants, rocks, without, colours, animals }]
const biome = (name, from, o = {}) => { B[name] = { from, ...o }; };
const TREES = /^minecraft:(trees_|birch_tall|dark_forest_vegetation)/;
biome("plains", "plains", { plant: ["woods_light", "field_poppies", "field_petals", "field_tulips"], rocks: ["rocks_stone"], animals: [beast("horse", 8, 3, 6), beast("rabbit", 5, 2, 4), beast("fox", 2, 1, 2)] });
biome("golden_prairie", "plains", { plant: ["woods_gold_lone", "field_steppe", "field_prairie"], rocks: ["rocks_stone"], grass: "#dfc367", leaves: "#dba32a", animals: [beast("cow", 20, 4, 8), beast("horse", 10, 3, 6), beast("rabbit", 6, 2, 4)] });
biome("flower_valley", "sunflower_plains", { plant: ["woods_light", "field_lupines", "field_tulips", "field_poppies"], grass: "#7fc653", animals: [beast("rabbit", 8, 2, 4), beast("horse", 6, 2, 5)] });
biome("oak_woods", "forest", { plant: ["woods_oak", "field_ferns", "field_petals"], rocks: ["rocks_moss"], animals: [beast("fox", 5, 1, 3), beast("rabbit", 6, 2, 3)] });
biome("bloom_forest", "flower_forest", { plant: ["woods_oak", "field_tulips", "field_petals"], grass: "#7cc95a" });
biome("birch_woods", "old_growth_birch_forest", { plant: ["woods_birch", "field_petals"], grass: "#8ac766", animals: [beast("rabbit", 6, 2, 3), beast("fox", 4, 1, 2)] });
biome("dark_woods", "dark_forest", { plant: ["woods_dark", "field_ferns"], rocks: ["rocks_moss"], animals: [beast("wolf", 6, 2, 4), beast("fox", 4, 1, 2)] });
biome("pale_woods", "pale_garden", {});
biome("autumn_forest", "forest", { plant: ["woods_autumn", "field_ferns"], rocks: ["rocks_moss"], grass: "#a8a04a", leaves: "#d2691e", temp: .5, animals: [beast("fox", 9, 2, 3), beast("rabbit", 6, 2, 3)], add: ["minecraft:patch_leaf_litter"] });
biome("golden_woods", "birch_forest", { plant: ["woods_gold", "field_petals"], grass: "#b3ae52", leaves: "#e3b02c", temp: .5, animals: [beast("fox", 6, 1, 3)], add: ["minecraft:patch_leaf_litter"] });
biome("highland_steppe", "plains", { plant: ["woods_sparse", "field_steppe", "field_prairie"], rocks: ["rocks_stone", "rocks_dark"], grass: "#b5ad5c", temp: .4, animals: [beast("horse", 10, 3, 6), beast("llama", 5, 3, 5), beast("wolf", 4, 2, 4)] });
biome("lupine_meadow", "meadow", { plant: ["woods_sparse", "field_lupines"], rocks: ["rocks_stone"], animals: [beast("llama", 4, 2, 4), beast("fox", 4, 1, 2)] });
biome("taiga", "taiga", { plant: ["woods_taiga", "field_ferns"], rocks: ["rocks_dark"], animals: [beast("wolf", 8, 3, 4), beast("fox", 8, 2, 3)] });
biome("redwood_forest", "old_growth_spruce_taiga", { plant: ["woods_redwood", "field_ferns"], rocks: ["rocks_moss"], grass: "#6f9e4f", animals: [beast("wolf", 8, 3, 4), beast("fox", 8, 2, 3)] });
biome("crimson_highlands", "taiga", { plant: ["woods_crimson", "field_ferns", "field_alpine"], rocks: ["rocks_pale", "rocks_stone"], grass: "#93a85a", leaves: "#c0302a", animals: [beast("fox", 8, 2, 3), beast("wolf", 5, 2, 4)] });
biome("snowfields", "snowy_plains", { plant: ["woods_sparse"], rocks: ["rocks_ice", "rocks_stone"], animals: [beast("polar_bear", 2, 1, 2), beast("fox", 5, 1, 3), beast("wolf", 4, 2, 3)] });
biome("ice_spires", "ice_spikes", { plant: [], rocks: ["rocks_ice"] });
biome("frost_forest", "snowy_taiga", { plant: ["woods_frost"], rocks: ["rocks_dark"], animals: [beast("wolf", 9, 3, 4), beast("fox", 9, 2, 3)] });
biome("cherry_hills", "cherry_grove", { plant: ["woods_cherry", "field_pink"], rocks: ["rocks_pale"], animals: [beast("rabbit", 6, 2, 3)] });
biome("alpine_meadow", "meadow", { plant: ["woods_alpine", "field_alpine"], rocks: ["rocks_stone", "rocks_dark"], grass: "#83bb6d", animals: [beast("goat", 6, 1, 3), beast("llama", 4, 2, 4)] });
biome("alpine_forest", "grove", { plant: ["woods_frost"], rocks: ["rocks_dark"], animals: [beast("goat", 4, 1, 3)] });
biome("windy_heights", "windswept_hills", { plant: ["woods_alpine", "field_alpine"], rocks: ["rocks_stone", "rocks_dark"], animals: [beast("goat", 6, 2, 3)] });
biome("snowy_slopes", "snowy_slopes", { rocks: ["rocks_ice"] });
biome("sharp_peaks", "jagged_peaks", {});
biome("ice_peaks", "frozen_peaks", {});
biome("bare_peaks", "stony_peaks", { rocks: ["rocks_pale"] });
biome("savanna", "savanna", { plant: ["woods_savanna", "field_steppe"], rocks: ["rocks_sand"], animals: [beast("armadillo", 10, 2, 3), beast("llama", 6, 3, 4), beast("horse", 5, 3, 6)] });
biome("savanna_heights", "savanna_plateau", { plant: ["woods_savanna", "field_steppe"], rocks: ["rocks_red"], animals: [beast("llama", 8, 3, 4)] });
biome("lavender_fields", "sunflower_plains", { plant: ["woods_cypress", "field_lavender"], without: /patch_sunflower/, rocks: ["rocks_pale"], grass: "#9bbf5b", animals: [beast("rabbit", 8, 2, 4), beast("donkey", 5, 1, 3)], temp: .9 });
biome("rainforest", "jungle", { plant: ["woods_jungle", "field_jungle"], rocks: ["rocks_moss"], animals: [beast("parrot", 40, 1, 3), beast("ocelot", 4, 1, 3), beast("panda", 2, 1, 2)], add: ["minecraft:bamboo_light"] });
biome("bamboo_valley", "bamboo_jungle", { plant: ["field_jungle"], rocks: ["rocks_moss"] });
biome("desert", "desert", { plant: ["woods_oasis"], rocks: ["rocks_sand"], animals: [beast("camel", 4, 1, 2), beast("rabbit", 8, 2, 4)] });
biome("canyon_lands", "badlands", { plant: ["woods_dead"], rocks: ["rocks_red"], animals: [beast("armadillo", 8, 1, 2)] });
biome("wooded_canyon", "wooded_badlands", { keep: true, rocks: ["rocks_red"] });
biome("willow_swamp", "swamp", { plant: ["woods_willow", "field_reeds"], water: "#4f7a5b", animals: [beast("frog", 10, 2, 5)] });
biome("mangrove", "mangrove_swamp", { keep: true, plant: ["field_reeds"] });
biome("river", "river", { plant: ["woods_river", "field_reeds"], water: "#2fa8c9", animals: [] });
biome("palm_beach", "beach", { plant: ["woods_palm"], water: "#45c5e8" });

/** Which biome goes where: [temperature][wetness], dry to wet, for each height. Two names: which one depends on the side of the river. */
const LOW = [["ice_spires|snowfields", "snowfields", "snowfields", "frost_forest", "frost_forest"], ["highland_steppe", "lupine_meadow|cherry_hills", "golden_woods|autumn_forest", "taiga", "redwood_forest"],
  ["golden_prairie|flower_valley", "plains|golden_prairie", "oak_woods", "birch_woods|bloom_forest", "dark_woods|pale_woods"], ["savanna", "savanna", "lavender_fields", "rainforest", "rainforest|bamboo_valley"], ["desert", "desert", "desert", "desert", "desert"]];
const HILL = [["snowfields", "snowfields", "frost_forest", "frost_forest", "frost_forest"], ["lupine_meadow", "cherry_hills|lupine_meadow", "crimson_highlands|autumn_forest", "crimson_highlands|taiga", "redwood_forest"],
  ["alpine_meadow|cherry_hills", "crimson_highlands|alpine_meadow", "oak_woods|autumn_forest", "birch_woods|taiga", "dark_woods|redwood_forest"], ["savanna_heights", "savanna_heights", "lavender_fields|oak_woods", "rainforest", "rainforest"], ["savanna_heights", "savanna_heights", "savanna_heights", "savanna_heights", "savanna_heights"]];
const HIGH = [["snowy_slopes", "snowy_slopes", "snowy_slopes", "alpine_forest", "alpine_forest"], ["alpine_meadow|windy_heights", "alpine_meadow|cherry_hills", "crimson_highlands|alpine_meadow", "alpine_forest", "alpine_forest"],
  ["windy_heights|alpine_meadow", "taiga|alpine_meadow", "taiga", "taiga|windy_heights", "alpine_forest"], ["bare_peaks", "windy_heights", "windy_heights", "rainforest", "rainforest"], ["bare_peaks", "bare_peaks", "bare_peaks", "bare_peaks", "bare_peaks"]];
const PEAK = ["ice_peaks", "sharp_peaks", "sharp_peaks", "sharp_peaks", "bare_peaks"];
const OCEAN = ["frozen_ocean", "cold_ocean", "ocean", "lukewarm_ocean", "warm_ocean"], DEEP = ["deep_frozen_ocean", "deep_cold_ocean", "deep_ocean", "deep_lukewarm_ocean", "warm_ocean"];
// The same biome beside mountains. Villages need flat land, so they stay out of these.
const lows = new Set(LOW.flat().join("|").split("|")), foot = names => names.split("|").map(n => lows.has(n) ? n + "_foothills" : n).join("|");
for (const n of lows) B[n + "_foothills"] = { ...B[n] };
function layout() {
  const out = [], T = [[-2, -.45], [-.45, -.15], [-.15, .2], [.2, .55], [.55, 2]], W = [[-2, -.35], [-.35, -.1], [-.1, .1], [.1, .3], [.3, 2]], all = [-2, 2];
  const put = (b, t, w, c, a, k) => { if (b in B) b = N + b; for (const depth of [0, 1]) out.push({ biome: mc(b), parameters: { temperature: t, humidity: w, continentalness: c, erosion: a, weirdness: k, depth, offset: 0 } }); };
  put("mushroom_fields", all, all, [-2, -1.05], all, all);
  const SEA = -.004, land = [-.19, 2];
  T.forEach((t, i) => {
    put(DEEP[i], t, all, [-1.05, -.455], all, all); put(OCEAN[i], t, all, [-.455, -.19], all, all); put(OCEAN[i], t, all, [-.19, -.13], [-2, SEA], all);
    put(i ? "river" : "frozen_river", t, all, [-.13, 2], [-2, SEA], [-2, 1.2]);
    if (i < 2) put(i ? "river" : "frozen_river", t, all, [-.13, 2], [-2, SEA], [1.2, 2]); else if (i < 4) put(i === 2 ? "willow_swamp" : "mangrove", t, all, [-.13, 2], [-2, .08], [1.2, 2]); else put("river", t, all, [-.13, 2], [-2, SEA], [1.2, 2]);
    const swamp = i === 2 || i === 3;
    put(["snowy_beach", "beach", "beach", "palm_beach", "palm_beach"][i], t, all, [-.19, -.1], [SEA, .05], swamp ? [-2, 1.2] : all); // beaches
    if (swamp) put("beach", t, all, [-.19, -.13], [SEA, .05], [1.2, 2]);
    W.forEach((w, j) => {
      const two = (names, c, a) => { const [x, y] = names.split("|"); if (i === 4) { put(x, t, w, c, a, [-1.2, 2]); return; } if (!y) put(x, t, w, c, a, [-2, a[0] < .08 && swamp ? 1.2 : 2]); else { put(x, t, w, c, a, [-2, 0]); put(y, t, w, c, a, [0, a[0] < .08 && swamp ? 1.2 : 2]); } };
      two(LOW[i][j], [-.19, -.1], [.05, .08]); two(LOW[i][j], [-.1, 1.5], [SEA, .08]); two(LOW[i][j], [-.19, 1.5], [.0800001, .36]); two(foot(LOW[i][j]), [1.5001, 2], [SEA, .08]); two(foot(LOW[i][j]), [1.5001, 2], [.0800001, .36]); two(foot(HILL[i][j]), land, [.36, .7]); two(foot(HIGH[i][j]), land, [.7, 1.08]);
      if (i === 4) { const dry = j < 3; put(dry ? "canyon_lands" : "wooded_canyon", t, w, land, [.05, .5], [-2, -1.2]); put(j < 2 ? "eroded_badlands" : "canyon_lands", t, w, [-.1, 2], [SEA, .05], [-2, -1.2]); put(j < 2 ? "canyon_lands" : "wooded_canyon", t, w, land, [.5, 1.08], [-2, -1.2]); }
    });
    put(PEAK[i], t, all, land, [1.08, 3].map(v => Math.min(2, v)), all);
  });
  const deep = (b, p) => out.push({ biome: mc(b), parameters: { temperature: all, humidity: all, continentalness: all, erosion: all, weirdness: all, depth: [.2, .9], offset: 0, ...p } });
  deep("dripstone_caves", { continentalness: [.8, 1.5] }); deep("lush_caves", { humidity: [.7, 2] }); deep("sulfur_caves", { temperature: [.55, 2], humidity: [-2, -.35] }); deep("deep_dark", { erosion: [.3, 2], depth: 1.1 });
  return out;
}
Object.assign(exports, { B, things, plant, stones, falls, layout, TREES, N, mc, st, sp });
