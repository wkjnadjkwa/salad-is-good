// Turns animals.js into files for the game. tools/wildlands/build.js calls this, so the animals travel in mods/wildlands.pack.
// Each animal is one of the game's own animals, made invisible, with a body of display pieces riding on it. Every game can show those, so friends who join
// without mods see the same animals in plain colours. With mods the same pieces get real shapes and textures. Nothing here adds a new kind of creature.
// This game cannot load function files: a world with even one will not open. So tools/wildlife/main.lua does the work with commands. Each piece carries its own
// poses, so one short command moves every animal at once. The bodies go to tools/wildlife/bodies.lua.
"use strict";
const { ANIMALS } = require("./animals.js"), NS = "tungwild", ids = Object.keys(ANIMALS), HEAD = new Set(["neck", "head", "snout", "eyes", "ears", "antlers", "bill", "mask", "tusks", "hat"]);
const mul = (a, b) => [0, 1, 2].map(i => [0, 1, 2].map(j => a[i][0] * b[0][j] + a[i][1] * b[1][j] + a[i][2] * b[2][j])), put = (m, v) => m.map(r => r[0] * v[0] + r[1] * v[1] + r[2] * v[2]), D = Math.PI / 180;
const turn = ([x, y, z]) => { const [a, b, c, d, e, f] = [x, y, z].flatMap(v => [Math.cos(v * D), Math.sin(v * D)]); return mul([[c, 0, d], [0, 1, 0], [-d, 0, c]], mul([[1, 0, 0], [0, a, -b], [0, b, a]], [[e, -f, 0], [f, e, 0], [0, 0, 1]])); };
const quat = m => { const w = Math.sqrt(Math.max(0, 1 + m[0][0] + m[1][1] + m[2][2])) / 2, s = (v, k) => Math.sqrt(Math.max(0, v)) / 2 * (k < 0 ? -1 : 1); return [s(1 + m[0][0] - m[1][1] - m[2][2], m[2][1] - m[1][2]), s(1 - m[0][0] + m[1][1] - m[2][2], m[0][2] - m[2][0]), s(1 - m[0][0] - m[1][1] + m[2][2], m[1][0] - m[0][1]), w]; };
const num = v => { const s = v.toFixed(3).replace(/\.?0+$/, ""); return (s === "-0" ? "0" : s) + "f"; }, list = l => "[" + l.map(num).join(",") + "]";

/** Where one piece is, standing or in a pose. k: 1, or .5 for a young one. */
const place = (a, p, pose, k) => { const o = pose && pose[p.id] || {}, m = mul(turn(o.turn || [0, 0, 0]), turn(p.rot)), c = put(m, p.at.map((v, i) => v - p.hinge[i])).map((v, i) => v + p.hinge[i] + (o.move ? o.move[i] : 0));
  c[2] -= a.back || 0; return { at: c.map((v, i) => (v / 16 - (i === 1 ? a.mount * (a.big || 1) : 0)) * k), turn: quat(m) }; };
const poses = a => { const head = t => Object.fromEntries(a.parts.filter(p => HEAD.has(p.id) || p.id === "trunk" || p.id === "tip").map(p => [p.id, { turn: t }])), two = a.kind === "duck", s = a.kind === "elephant" ? 17 : a.kind === "bear" ? 24 : 32;
  const walk = d => a.kind === "squirrel" ? { l0: { turn: [d * 30, 0, 0] }, l2: { turn: [-d * 30, 0, 0] }, tail: { turn: [d * 6, 0, 0] }, curl: { turn: [d * 6, 0, 0] } } : two ? { l0: { turn: [d * 30, 0, 0] }, l1: { turn: [-d * 30, 0, 0] } } : { l0: { turn: [d * s, 0, 0] }, l3: { turn: [d * s, 0, 0] }, l1: { turn: [-d * s, 0, 0] }, l2: { turn: [-d * s, 0, 0] }, ...(a.kind === "elephant" ? { trunk: { turn: [d * 5, 0, 0] }, tip: { turn: [d * 5, 0, 0] } } : { tail: { turn: [0, d * 7, 0] } }) };
  const P = { stand: {}, w0: walk(1), w1: walk(-1), look: head([0, 28, 0]), graze: head([a.kind === "deer" ? 88 : a.kind === "duck" ? 50 : 24, 0, 0]) };
  if (a.kind === "elephant") { P.graze = { trunk: { turn: [-52, 0, 0] }, tip: { turn: [-64, 0, 0] }, e0: { turn: [0, -30, 0] }, e1: { turn: [0, 30, 0] } }; P.look = { e0: { turn: [0, -34, 0] }, e1: { turn: [0, 34, 0] }, trunk: { turn: [6, 0, 0] }, tip: { turn: [6, 0, 0] } }; }
  if (a.kind === "duck") { P.look = { w0: { turn: [0, 0, 62] }, w1: { turn: [0, 0, -62] }, ...head([-10, 0, 0]) }; }
  if (a.kind === "squirrel") P.look = { ...head([-12, 20, 0]), tail: { turn: [14, 0, 0] }, curl: { turn: [14, 0, 0] } };
  if (a.pet) P.sit = { body: { turn: [-30, 0, 0], move: [0, -.4, -.6] }, l0: { move: [0, .4, -1.2] }, l1: { move: [0, .4, -1.2] }, l2: { turn: [-70, 0, 0], move: [1, -3, 0] }, l3: { turn: [-70, 0, 0], move: [-1, -3, 0] }, tail: { turn: [20, 50, 0], move: [0, -3.6, 1] }, ...Object.fromEntries(a.parts.filter(p => HEAD.has(p.id)).map(p => [p.id, { move: [0, 1.6, -1.4] }])) };
  return P; };

/** Every face of every piece gets its own spot in one picture per animal, painted pixel by pixel. */
function paint(id, a, png) {
  const W = a.kind === "elephant" ? 256 : 128, spots = {}, todo = []; let x = 0, y = 0, tall = 0;
  const spot = (w, h) => { w = Math.max(1, Math.ceil(w)); h = Math.max(1, Math.ceil(h)); if (x + w > W) { x = 0; y += tall; tall = 0; } const s = [x, y, w, h]; x += w; tall = Math.max(tall, h); return s; };
  for (const p of a.parts) { if (spots[p.skin]) continue; const [w, h, d] = p.size; spots[p.skin] = {}; for (const [f, u, v] of [["front", w, h], ["back", w, h], ["left", d, h], ["right", d, h], ["top", w, d], ["bottom", w, d]]) { const s = spot(u, v); spots[p.skin][f] = s; todo.push([p, f, s, u, v]); } }
  let H = 16; while (H < y + tall) H *= 2; const px = Buffer.alloc(W * H * 3); let seed = 7; for (const c of id) seed = seed * 31 + c.charCodeAt(0) | 0;
  const rnd = () => { seed = Math.imul(seed ^ seed >>> 15, 0x2c1b3c6d) + 0x6d2b79f5 | 0; return ((seed ^ seed >>> 14) >>> 0) / 2147483648 - 1; };
  for (const [p, f, [sx, sy, w, h], u, v] of todo) for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) { const n = rnd(), c = p.paint ? p.paint(f, i + .5, j + .5, u, v, n) : a.paint(p.skin, f, i + .5, j + .5, u, v, n); for (let k = 0; k < 3; k++) px[((sy + j) * W + sx + i) * 3 + k] = Math.max(0, Math.min(255, Math.round(c[k]))); }
  const uv = (skin, f) => { const [sx, sy, w, h] = spots[skin][f]; return [sx / W * 16 + .01, sy / H * 16 + .01, (sx + w) / W * 16 - .01, (sy + h) / H * 16 - .01].map(v => +v.toFixed(3)); };
  return { file: png(W, H, px), uv };
}
// The game shows an item turned around, so front is north here and left is west.
const SIDE = { front: "north", back: "south", left: "west", right: "east", top: "up", bottom: "down" };
const box = (from, to, uv) => ({ from: from.map(v => +v.toFixed(3)), to: to.map(v => +v.toFixed(3)), faces: Object.fromEntries(Object.entries(SIDE).map(([f, d]) => [d, { uv: uv(f), texture: "#t" }])) });

exports.add = ({ files, on, png, biomes, vanilla }) => {
  const json = (m, f, j) => m.set(f, Buffer.from(JSON.stringify(j))), data = (f, j) => json(files, "data/" + NS + "/" + f + ".json", j), looks = {}, bodies = {};
  for (const id of ids) {
    const a = ANIMALS[id], P = poses(a), moving = new Set(Object.values(P).flatMap(o => Object.keys(o))), skin = paint(id, a, png); on.set("assets/" + NS + "/textures/item/" + id + ".png", skin.file);
    for (const p of a.parts) {
      const el = p.bare ? [] : [box([0, 0, 0], [16, 16, 16], f => skin.uv(p.skin, f))];
      for (const [at, size] of p.more) { const c = at.map((v, i) => 8 + (i === 1 ? 1 : -1) * v * 16 / p.size[i]), s = size.map((v, i) => v * 8 / p.size[i]); el.push(box(c.map((v, i) => v - s[i]), c.map((v, i) => v + s[i]), f => skin.uv(p.skin, f))); }
      json(on, "assets/" + NS + "/models/item/" + id + "_" + p.id + ".json", { textures: { t: NS + ":item/" + id, particle: NS + ":item/" + id }, elements: el }); (looks[p.block] ||= []).push(id + "_" + p.id);
    }
    const TIME = { w0: 5, w1: 5, stand: 5, look: 12, graze: 16, sit: 8 };
    const pieces = k => a.parts.map((p, i) => {
      const t = place(a, p, null, k), move = moving.has(p.id);
      const held = move ? ",data:{" + Object.entries(P).map(([f, pose]) => { const o = place(a, p, pose, k); return `${f}:{start_interpolation:0,interpolation_duration:${TIME[f]},transformation:{translation:${list(o.at)},left_rotation:${list(o.turn)}}}`; }).join(",") + "}" : "";
      return `Tags:["tw.p"${move ? ',"tw.m"' : ""}],teleport_duration:3,view_range:.9f${i ? "" : ",shadow_radius:" + num(a.half * .6 * k)},item:{id:"minecraft:${p.block}",count:1,components:{"minecraft:custom_model_data":{strings:["${id}_${p.id}"]}}},transformation:{translation:${list(t.at)},left_rotation:${list(t.turn)},right_rotation:[0f,0f,0f,1f],scale:${list(p.size.map(v => v / 16 * k))}}${held}`; });
    const extra = [["max_health", a.health], ["movement_speed", a.speed], ["scale", a.big], ["step_height", a.big && 1.1]].filter(([, v]) => v).map(([n, v]) => `{id:"minecraft:${n}",base:${v}d}`).join(",");
    bodies[id] = { name: a.name, kind: a.kind, base: a.base, adult: pieces(1), baby: pieces(.5), rare: a.hat ? [a.parts.findIndex(p => p.rare) + 1, a.hat] : undefined, mob: `PersistenceRequired:1b,DeathLootTable:"${NS}:${a.kind}"${a.silent ? ",Silent:1b" : ""}${extra ? ",attributes:[" + extra + "]" : ""},data:{raw:"${id}",young:"${id}_baby"}`, health: a.health || undefined,
      group: a.group, cub: a.cub, mate: a.mate, weight: a.weight, wet: a.wet, call: a.call };
    if (a.loot) data("loot_table/" + a.kind, { type: "minecraft:entity", pools: a.loot.map(([item, low, high, name]) => ({ rolls: 1, entries: [{ type: "minecraft:item", name: "minecraft:" + item, functions: [{ function: "minecraft:set_count", count: { type: "minecraft:uniform", min: low, max: high } }, { function: "minecraft:enchanted_count_increase", count: { type: "minecraft:uniform", min: 0, max: 1 }, enchantment: "minecraft:looting" }, ...(name ? [{ function: "minecraft:set_components", components: { "minecraft:item_name": name } }] : [])] }] })) });
  }
  // ---- what the blocks look like with mods: the game's own look, unless it is a piece of an animal ----
  for (const b in looks) json(on, "assets/minecraft/items/" + b + ".json", { model: { type: "minecraft:select", property: "minecraft:custom_model_data", cases: looks[b].map(n => ({ when: n, model: { type: "minecraft:model", model: NS + ":item/" + n } })), fallback: { type: "minecraft:model", model: "minecraft:" + (b === "dead_bush" ? "item/" : "block/") + b } } });

  // ---- what the game needs to know ----
  const block = b => "minecraft:" + b, self = predicate => ({ condition: "minecraft:entity_properties", entity: "this", predicate });
  data("tags/entity_type/base", { values: [...new Set(ids.map(i => block(ANIMALS[i].base)))] });
  data("tags/block/ground", { values: ["grass_block", "podzol", "moss_block", "coarse_dirt", "dirt", "snow_block", "mycelium", "rooted_dirt", "mud"].map(block) }); data("tags/block/wet", { values: ["#" + NS + ":ground", ...["water", "sand", "gravel", "clay"].map(block)] });
  for (const id of ids.filter(i => ANIMALS[i].weight)) { const a = ANIMALS[id]; for (const b of a.live) if (!vanilla.includes(b)) throw new Error("no biome " + b); const l = [...a.live.map(block), ...Object.entries(biomes).filter(([, o]) => a.live.includes(o.from)).map(([n]) => "wildlands:" + n)]; data("tags/worldgen/biome/" + a.kind, { values: l }); bodies[id].live = l; }
  data("predicate/baby", self({ "minecraft:flags": { is_baby: true } })); data("predicate/moving", self({ "minecraft:movement": { horizontal_speed: { min: .35 } } })); data("predicate/riding", self({ "minecraft:vehicle": {} }));
  for (const [n, chance] of [["half", .5], ["third", .3], ["gift", .004]]) data("predicate/" + n, { condition: "minecraft:random_chance", chance });
  data("loot_table/gift", { type: "minecraft:gift", pools: [{ rolls: 1, entries: [["sweet_berries", 20, 3], ["stick", 12, 2], ["iron_nugget", 14, 5], ["gold_nugget", 10, 5], ["cookie", 8, 2], ["glass_bottle", 6, 1], ["clay_ball", 6, 3], ["lapis_lazuli", 6, 2], ["emerald", 3, 1], ["name_tag", 1, 1], ["diamond", 1, 1]].map(([n, weight, max]) => ({ type: "minecraft:item", weight, name: block(n), functions: [{ function: "minecraft:set_count", count: { type: "minecraft:uniform", min: 1, max } }] })) }] });
  const lua = v => Array.isArray(v) ? "{" + v.map(lua).join(",") + "}" : v && typeof v === "object" ? "{" + Object.entries(v).filter(([, x]) => x !== undefined && x !== 0 && x !== false).map(([k, x]) => k + "=" + lua(x)).join(",") + "}" : typeof v === "string" ? "'" + v + "'" : String(v);
  require("fs").writeFileSync(require("path").join(__dirname, "bodies.lua"), "-- Made by tools/wildlands/build.js from animals.js. Don't edit this one.\nreturn {\n" + ids.map(i => i + "=" + lua(bodies[i])).join(",\n") + "\n}\n");
};
