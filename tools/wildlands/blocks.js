// A small drawing kit for buildings: put blocks anywhere, then save() works out the size and joins fences, panes and stairs up.
"use strict";
const { write, byte, dbl } = require("./nbt.js"), mc = s => s.includes(":") ? s : "minecraft:" + s;
const SIDE = { north: [0, -1], south: [0, 1], west: [-1, 0], east: [1, 0] }, BACK = { north: "south", south: "north", west: "east", east: "west" }, LEFT = { north: "west", west: "south", south: "east", east: "north" };
const thin = n => /glass_pane$|iron_bars$/.test(n), fence = n => /_fence$/.test(n), wall = n => /_wall$/.test(n), stair = n => /_stairs$/.test(n);
const loose = /air$|_stairs$|_slab$|_door$|trapdoor$|lantern|torch|carpet|bed$|banner|flower|potted|button|pressure|ladder|_fence|_wall$|pane$|bars$|leaves|grass$|water|lava|campfire|chain|sign|candle|rod$|vine|bamboo$|wheat|carrots|potatoes|beetroots|farmland|path|snow$|bush|poppy|dandelion|cornflower|allium|tulip|daisy|petals|cactus|dripstone|cobweb|azalea|fern|head$|skull$|void|jigsaw|rail|bell|lectern|stonecutter|grindstone|brewing|chest|web|composter|cauldron|anvil|hopper|sapling|lily/;
class Build {
  constructor(seed = 1) { this.b = new Map(); this.e = []; this.s = seed; }
  rnd() { this.s = (this.s * 1103515245 + 12345) & 0x7fffffff; return (this.s >>> 8) / 0x7fffff; }
  pick(l) { return Array.isArray(l) ? l[Math.floor(this.rnd() * l.length) % l.length] : l; }
  key(x, y, z) { return x + "," + y + "," + z; }
  get(x, y, z) { return this.b.get(this.key(x, y, z)); }
  /** n: a block, or a list to pick from at random */
  put(x, y, z, n, p, nbt) { n = this.pick(n); if (n === null) { this.b.delete(this.key(x, y, z)); return this; } this.b.set(this.key(x, y, z), { x, y, z, n, p: { ...(p || {}) }, nbt }); return this; }
  box(x0, y0, z0, x1, y1, z1, n, p) { for (let y = y0; y <= y1; y++) for (let z = z0; z <= z1; z++) for (let x = x0; x <= x1; x++) this.put(x, y, z, n, p); return this; }
  ring(x0, y0, z0, x1, y1, z1, n, p) { for (let y = y0; y <= y1; y++) for (let z = z0; z <= z1; z++) for (let x = x0; x <= x1; x++) if (x === x0 || x === x1 || z === z0 || z === z1) this.put(x, y, z, n, p); return this; }
  /** A round slab; hollow keeps only the rim. */
  disc(cx, y, cz, r, n, hollow, p) { for (let z = -Math.ceil(r); z <= r + 1; z++) for (let x = -Math.ceil(r); x <= r + 1; x++) { const d = Math.hypot(x, z); if (d <= r + .35 && (!hollow || d > r - .75 || [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([a, b]) => Math.hypot(x + a, z + b) > r + .35))) this.put(cx + x, y, cz + z, n, p); } return this; }
  tube(cx, y0, cz, r, y1, n) { for (let y = y0; y <= y1; y++) this.disc(cx, y, cz, r, n, true); return this; }
  cone(cx, y, cz, r, h, n) { for (let i = 0; i < h; i++) this.disc(cx, y + i, cz, r * (1 - i / h), n); return this; }
  stairs(x, y, z, n, facing, half = "bottom") { return this.put(x, y, z, n + "_stairs", { facing, half, shape: "straight", waterlogged: "false" }); }
  slab(x, y, z, n, type = "bottom") { return this.put(x, y, z, n + "_slab", { type, waterlogged: "false" }); }
  log(x, y, z, n, axis = "y") { return this.put(x, y, z, n, { axis }); }
  door(x, y, z, n, facing, hinge = "left") { for (const half of ["lower", "upper"]) this.put(x, y + (half === "upper"), z, n + "_door", { facing, half, hinge, open: "false", powered: "false" }); return this; }
  bed(x, y, z, colour, facing) { const [a, b] = SIDE[facing]; this.put(x, y, z, colour + "_bed", { facing, part: "foot", occupied: "false" }, { id: "minecraft:bed" }); return this.put(x + a, y, z + b, colour + "_bed", { facing, part: "head", occupied: "false" }, { id: "minecraft:bed" }); }
  chest(x, y, z, facing, loot) { return this.put(x, y, z, "chest", { facing, type: "single", waterlogged: "false" }, { id: "minecraft:chest", LootTable: mc("chests/" + loot) }); }
  hang(x, y, z, soul) { return this.put(x, y, z, soul ? "soul_lantern" : "lantern", { hanging: "true", waterlogged: "false" }); }
  lamp(x, y, z, soul) { return this.put(x, y, z, soul ? "soul_lantern" : "lantern", { hanging: "false", waterlogged: "false" }); }
  trap(x, y, z, n, facing, open = "true", half = "bottom") { return this.put(x, y, z, n + "_trapdoor", { facing, half, open, powered: "false", waterlogged: "false" }); }
  jig(x, y, z, orientation, pool, name, becomes = "minecraft:structure_void", joint = "aligned") { return this.put(x, y, z, "jigsaw", { orientation }, { id: "minecraft:jigsaw", name: mc(name), target: mc(name), pool: mc(pool), final_state: becomes, joint }); }
  who(x, y, z, id, nbt = {}) { this.e.push({ x, y, z, nbt: { id: mc(id), ...nbt } }); return this; }
  villager(x, y, z, type, job = "none") { return this.who(x, y, z, "villager", { VillagerData: { type: mc(type), profession: mc(job), level: 1 } }); }
  /** Draws another building inside this one, moved over. */
  paste(o, dx, dy, dz) { for (const c of o.b.values()) this.b.set(this.key(c.x + dx, c.y + dy, c.z + dz), { ...c, p: { ...c.p }, x: c.x + dx, y: c.y + dy, z: c.z + dz }); for (const e of o.e) this.e.push({ ...e, x: e.x + dx, y: e.y + dy, z: e.z + dz }); return this; }
  join() {
    const solid = c => c && !loose.test(c.n);
    for (const c of this.b.values()) {
      const near = d => this.get(c.x + SIDE[d][0], c.y, c.z + SIDE[d][1]);
      if (fence(c.n) || thin(c.n)) { for (const d in SIDE) { const o = near(d); c.p[d] = String(!!o && (solid(o) || (fence(c.n) ? fence(o.n) || /_fence_gate$/.test(o.n) : thin(o.n) || wall(o.n)))); } c.p.waterlogged = "false"; }
      else if (wall(c.n)) { const over = this.get(c.x, c.y + 1, c.z); let n = 0; for (const d in SIDE) { const o = near(d), on = !!o && (solid(o) || wall(o.n) || thin(o.n) || /_fence_gate$/.test(o.n)); c.p[d] = on ? (over && solid(over) ? "tall" : "low") : "none"; n += on; } c.p.up = String(!!over || !(n === 2 && (c.p.north !== "none") === (c.p.south !== "none"))); c.p.waterlogged = "false"; }
      else if (stair(c.n)) { const same = o => o && stair(o.n) && o.p.half === c.p.half, f = c.p.facing, front = near(f), back = near(BACK[f]), free = d => { const o = near(d); return !(same(o) && o.p.facing === f); }, cross = o => SIDE[o.p.facing][0] === 0 !== (SIDE[f][0] === 0);
        c.p.shape = same(front) && cross(front) && free(BACK[front.p.facing]) ? (front.p.facing === LEFT[f] ? "outer_left" : "outer_right") : same(back) && cross(back) && free(back.p.facing) ? (back.p.facing === LEFT[f] ? "inner_left" : "inner_right") : "straight"; }
    }
  }
  size() { const l = [...this.b.values()], r = k => [Math.min(...l.map(c => c[k])), Math.max(...l.map(c => c[k]))]; return [r("x"), r("y"), r("z")]; }
  save() {
    this.join(); const [[x0, x1], [y0, y1], [z0, z1]] = this.size(), palette = [], at = new Map(), blocks = [];
    for (const c of [...this.b.values()].sort((a, b) => a.y - b.y || a.z - b.z || a.x - b.x)) { const k = c.n + JSON.stringify(c.p); if (!at.has(k)) { at.set(k, palette.length); palette.push(Object.keys(c.p).length ? { Name: mc(c.n), Properties: c.p } : { Name: mc(c.n) }); } blocks.push({ pos: [c.x - x0, c.y - y0, c.z - z0], state: at.get(k), ...(c.nbt ? { nbt: c.nbt } : {}) }); }
    const entities = this.e.map(e => ({ pos: [e.x - x0 + .5, e.y - y0, e.z - z0 + .5].map(dbl), blockPos: [e.x - x0, e.y - y0, e.z - z0], nbt: e.nbt }));
    return write({ DataVersion: 4903, size: [x1 - x0 + 1, y1 - y0 + 1, z1 - z0 + 1], palette, blocks, entities });
  }
}
module.exports = { Build, SIDE, BACK, LEFT, mc, byte };
