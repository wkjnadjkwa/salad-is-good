// Turns a building mod (a .jar or .zip) into files this game can use. Used by tools/wildlands/build.js and by the "Add mods" button.
// Only buildings are taken. Nothing may replace the game's own files or the land, so mods cannot break each other.
"use strict";
const Packs = {
  // The ones that were tested. key: a folder every copy of that mod has
  KNOWN: { towns_and_towers: { name: "Towns and Towers", own: ["towns_and_towers", "kaisyn"] }, structory: { name: "Structory", own: ["structory"] }, explorify: { name: "Explorify", own: ["explorify"] }, joshie: { name: "Tidal Towns", own: ["joshie"] }, mvs: { name: "Moog's Voyager Structures", own: ["mvs"] } },

  // ---- reading a zip ----
  async unzip(u, want) {
    const v = new DataView(u.buffer, u.byteOffset, u.length), out = new Map(); let e = u.length - 22; while (e >= 0 && v.getUint32(e, true) !== 0x06054b50) e--; if (e < 0) throw new Error("This is not a mod file");
    const text = new TextDecoder(); let at = v.getUint32(e + 16, true);
    for (let n = v.getUint16(e + 10, true); n--;) {
      const way = v.getUint16(at + 10, true), size = v.getUint32(at + 20, true), nl = v.getUint16(at + 28, true), from = v.getUint32(at + 42, true), name = text.decode(u.subarray(at + 46, at + 46 + nl)); at += 46 + nl + v.getUint16(at + 30, true) + v.getUint16(at + 32, true);
      if (name.endsWith("/") || !want(name)) continue; const s = from + 30 + v.getUint16(from + 26, true) + v.getUint16(from + 28, true), d = u.subarray(s, s + size);
      out.set(name, way ? new Uint8Array(await new Response(new Blob([d]).stream().pipeThrough(new DecompressionStream("deflate-raw"))).arrayBuffer()) : d.slice());
    }
    return out;
  },

  // ---- making it fit ----
  /** world: { flat: { vanilla biome: [the flat Wildlands ones made from it] }, tags: { "#minecraft:is_forest": [vanilla biomes] }, seas: [ocean biomes] } */
  async convert(jar, world, sea) {
    const raw = await this.unzip(jar, n => n === "pack.mcmeta" || /(^|\/)data\/[^/]+\/(structure|loot_table|worldgen|tags)\//.test(n)), text = new TextDecoder(), read = d => JSON.parse(text.decode(d));
    const key = Object.keys(this.KNOWN).find(k => [...raw.keys()].some(n => n.startsWith("data/" + k + "/"))); if (!key) throw new Error("This one cannot work here");
    const own = this.KNOWN[key].own, files = new Map(), put = (n, d) => { const m = n.match(/^data\/([^/]+)\/(.+)$/); if (m && own.includes(m[1])) files.set(n, d); };
    for (const [n, d] of raw) put(n, d);
    // newer versions of some files are kept in side folders
    const over = raw.has("pack.mcmeta") ? (read(raw.get("pack.mcmeta")).overlays || {}).entries || [] : [], top = x => Array.isArray(x) ? x[0] : x;
    for (const o of over) if (top(o.min_format) <= 107 && top(o.max_format) >= 107) for (const [n, d] of raw) if (n.startsWith(o.directory + "/")) put(n.slice(o.directory.length + 1), d);

    const id = n => { const m = n.match(/^data\/([^/]+)\/(.+)\.\w+$/); return [m[1], m[2]]; }, json = new Map(), out = new Map(), has = (kind, x) => { const [a, b] = x.includes(":") ? x.split(":") : ["minecraft", x]; return a === "minecraft" || files.has("data/" + a + "/" + kind + "/" + b + (kind === "structure" ? ".nbt" : ".json")); };
    for (const [n, d] of files) if (n.endsWith(".json")) json.set(n, read(d));
    const biomes = (x, seen = new Set()) => [].concat(x).flatMap(v => { v = typeof v === "string" ? v : v.id; if (!v.startsWith("#")) return [v.includes(":") ? v : "minecraft:" + v]; if (seen.has(v)) return []; seen.add(v); const [a, b] = v.slice(1).split(":"), t = json.get("data/" + a + "/tags/worldgen/biome/" + b + ".json"); return t ? biomes(t.values, seen) : world.tags[v] || []; });
    const fit = x => { const l = new Set(biomes(x)), r = new Set(); for (const b of l) { for (const f of world.flat[b] || []) r.add(f); if (sea && world.seas.includes(b)) r.add(b); } return [...r]; };
    const plainList = p => { p.processors = (p.processors || []).filter(q => (q.processor_type || "").startsWith("minecraft:")); return p; };
    const piece = el => { let t = el.element_type || ""; if (!t.startsWith("minecraft:")) { if (!/single_pool_element$/.test(t)) return null; el = { element_type: "minecraft:single_pool_element", location: el.location, processors: el.processors, projection: el.projection }; t = el.element_type; }
      if (t.endsWith("list_pool_element")) { el.elements = el.elements.map(piece).filter(Boolean); return el.elements.length ? el : null; }
      if (/single_pool_element$/.test(t)) { if (typeof el.location !== "string" || !has("structure", el.location)) return null; if (typeof el.processors === "string") { if (!has("worldgen/processor_list", el.processors)) el.processors = "minecraft:empty"; } else el.processors = plainList(Array.isArray(el.processors) ? { processors: el.processors } : el.processors || {}); }
      if (t.endsWith("feature_pool_element") && typeof el.feature === "string" && !has("worldgen/placed_feature", el.feature)) return null; return el; };
    const keep = (n, j) => out.set(n, new TextEncoder().encode(JSON.stringify(j))), good = new Set(), pools = new Set();
    for (const [n, j] of json) { const [a, p] = id(n);
      if (p.startsWith("worldgen/template_pool/")) { j.elements = j.elements.map(e => ({ weight: e.weight, element: piece(e.element) })).filter(e => e.element); if (!has("worldgen/template_pool", j.fallback || "")) j.fallback = "minecraft:empty"; pools.add(a + ":" + p.slice(23)); keep(n, j); }
      else if (p.startsWith("worldgen/processor_list/")) keep(n, plainList(Array.isArray(j) ? { processors: j } : j));
      else if (/^(loot_table|worldgen\/(placed_feature|configured_feature)|tags\/(block|item|entity_type))\//.test(p)) keep(n, j); }
    for (const [n, j] of json) { const [a, p] = id(n); if (!p.startsWith("worldgen/structure/")) continue; if (!/jigsaw/.test(j.type || "") || /nether/.test(j.type) || !pools.has(j.start_pool)) continue;
      const where = fit(j.biomes); if (!where.length) continue;
      let shape = j.terrain_adaptation || "none"; if (j.enhanced_terrain_adaptation) shape = "beard_thin"; const far = j.max_distance_from_center, most = shape === "none" ? 128 : 116;
      const s = { type: "minecraft:jigsaw", start_pool: j.start_pool, size: Math.min(20, j.size), biomes: where, step: j.step, terrain_adaptation: shape, start_height: j.start_height, spawn_overrides: j.spawn_overrides || {}, max_distance_from_center: typeof far === "object" ? far : Math.min(most, far || 80), use_expansion_hack: !!(j.use_expansion_hack || j.use_bounding_box_hack) };
      for (const k of ["project_start_to_heightmap", "liquid_settings", "start_jigsaw_name", "dimension_padding", "pool_aliases"]) if (j[k] !== undefined) s[k] = j[k];
      keep(n, s); good.add(a + ":" + p.slice(19)); }
    for (const [n, j] of json) { const [, p] = id(n); if (p.startsWith("tags/worldgen/structure/")) keep(n, { values: j.values.filter(v => good.has(typeof v === "string" ? v : v.id)) }); }
    const used = new Set(), look = x => { if (x && typeof x === "object") { if (typeof x.location === "string") used.add(x.location); Object.values(x).forEach(look); } }; for (const [n, j] of json) if (/\/worldgen\/template_pool\//.test(n)) look(j);
    for (const x of used) { const [a, b] = x.split(":"), n = "data/" + a + "/structure/" + b + ".nbt"; if (files.has(n)) out.set(n, await this.modern(files.get(n))); }
    // how often each one comes up, kept in proportion to how the mod had it
    const list = []; for (const [n, j] of json) if (/\/worldgen\/structure_set\//.test(n)) { const all = j.structures.reduce((s, x) => s + x.weight, 0), rate = 1e4 / (j.placement.spacing || 32) ** 2 * (j.placement.frequency || 1); for (const x of j.structures) if (good.has(x.structure)) list.push([x.structure, rate * x.weight / all]); }
    const sum = list.reduce((s, x) => s + x[1], 0) || 1; return { key, name: this.KNOWN[key].name, files: out, list: list.map(([s, r]) => ({ structure: s, weight: Math.max(1, Math.round(r / sum * 300)) })) };
  },

  // ---- buildings saved by older versions. This game cannot read those, so they are rewritten the way 26.2 saves them. ----
  VERSION: 4903,
  RENAMED: { "minecraft:chain": "minecraft:iron_chain", "minecraft:grass": "minecraft:short_grass", "minecraft:grass_path": "minecraft:dirt_path" },
  PATTERNS: Object.fromEntries("b:base bl:square_bottom_left br:square_bottom_right tl:square_top_left tr:square_top_right bs:stripe_bottom ts:stripe_top ls:stripe_left rs:stripe_right cs:stripe_center ms:stripe_middle drs:stripe_downright dls:stripe_downleft ss:small_stripes cr:cross sc:straight_cross bt:triangle_bottom tt:triangle_top bts:triangles_bottom tts:triangles_top ld:diagonal_left rd:diagonal_up_right lud:diagonal_up_left rud:diagonal_right mc:circle mr:rhombus vh:half_vertical hh:half_horizontal vhr:half_vertical_right hhb:half_horizontal_bottom bo:border cbo:curly_border gra:gradient gru:gradient_up bri:bricks glb:globe cre:creeper sku:skull flo:flower moj:mojang pig:piglin".split(" ").map(x => x.split(":"))),
  COLORS: "white orange magenta light_blue yellow lime pink gray light_gray cyan purple blue brown green red black".split(" "),
  async squeeze(d, way) { return new Uint8Array(await new Response(new Blob([d]).stream().pipeThrough(way)).arrayBuffer()); },
  /** A tag is { t: kind, v: value }. Compounds are Maps, lists also have k: the kind inside. */
  readTags(b) {
    const v = new DataView(b.buffer, b.byteOffset, b.length), text = new TextDecoder(); let p = 0; const str = () => { const n = v.getUint16(p); p += 2 + n; return text.decode(b.subarray(p - n, p)); }, raw = n => { p += n; return b.subarray(p - n, p); };
    const one = t => { switch (t) { case 1: case 2: case 3: case 4: case 5: case 6: return { t, v: raw([0, 1, 2, 4, 8, 4, 8][t]) }; case 7: case 11: case 12: { const n = v.getInt32(p); return { t, v: raw(4 + n * { 7: 1, 11: 4, 12: 8 }[t]) }; } case 8: return { t, v: str() };
      case 9: { const k = b[p++], n = v.getInt32(p), l = []; p += 4; for (let i = 0; i < n; i++) l.push(one(k)); return { t, k, v: l }; } case 10: { const m = new Map(); for (let k; (k = b[p++]);) { const n = str(); m.set(n, one(k)); } return { t, v: m }; } } throw new Error("not a building file"); };
    const t = b[p++]; str(); return one(t);
  },
  writeTags(root) {
    let b = new Uint8Array(1 << 16), p = 0; const text = new TextEncoder(), room = n => { if (p + n > b.length) { const c = new Uint8Array(Math.max(b.length * 2, p + n)); c.set(b); b = c; } }, byte = x => { room(1); b[p++] = x; }, raw = d => { room(d.length); b.set(d, p); p += d.length; }, str = s => { const d = text.encode(s); byte(d.length >> 8); byte(d.length & 255); raw(d); };
    const one = x => { if (x.t === 8) str(x.v); else if (x.t === 9) { const n = x.v.length; byte(n ? x.k : 0); raw([n >>> 24, n >> 16 & 255, n >> 8 & 255, n & 255]); x.v.forEach(one); } else if (x.t === 10) { for (const [k, y] of x.v) { byte(y.t); str(k); one(y); } byte(0); } else raw(x.v); };
    byte(10); str(""); one(root); return b.slice(0, p);
  },
  async modern(file) {
    const b = file[0] === 31 ? await this.squeeze(file, new DecompressionStream("gzip")) : file, root = this.readTags(b), num = x => { if (!x || !(x.v instanceof Uint8Array)) return 0; let n = x.v[0] << 24 >> 24; for (let i = 1; i < x.v.length; i++) n = n * 256 + x.v[i]; return n; }, int = n => ({ t: 3, v: new Uint8Array([n >>> 24, n >> 16 & 255, n >> 8 & 255, n & 255]) }), S = v => ({ t: 8, v }), C = o => ({ t: 10, v: new Map(Object.entries(o)) });
    const was = num(root.v.get("DataVersion")); if (was === this.VERSION) return file;
    const full = s => s.includes(":") ? s : "minecraft:" + s, name = s => this.RENAMED[s] || s, state = s => s.replace(/^[\w:]+/, name);
    const words = j => typeof j === "string" ? S(j) : Array.isArray(j) ? S(j.map(x => words(x).v).filter(x => typeof x === "string").join("")) : j && typeof j === "object" ? C(Object.fromEntries(Object.entries(j).filter(([, x]) => typeof x === "string").map(([k, x]) => [k, S(x)]))) : S(""), said = s => { if (was >= 4325) return S(s); let j; try { j = JSON.parse(s); } catch (e) { return S(s); } return words(j); }, plain = s => { const x = said(s); return typeof x.v === "string" ? x : x.v.get("text") || S(""); };
    const text = (m, k) => { const x = m.get(k); if (x && x.t === 8) m.set(k, said(x.v)); };
    const item = m => { // id, Count and tag became id, count and components
      const old = m.get("tag"), c = {}; m.set("count", int(Math.max(1, num(m.get("Count"))))); m.delete("Count"); m.delete("tag"); if (!old || old.t !== 10) return;
      const potion = old.v.get("Potion"), magic = old.v.get("Enchantments") || old.v.get("StoredEnchantments"); if (potion) c["minecraft:potion_contents"] = C({ potion: S(full(potion.v)) });
      if (magic && magic.v.length) c[old.v.has("Enchantments") ? "minecraft:enchantments" : "minecraft:stored_enchantments"] = C(Object.fromEntries(magic.v.map(e => [full(e.v.get("id").v), int(Math.max(1, num(e.v.get("lvl"))))]))); if (Object.keys(c).length) m.set("components", C(c)); };
    const walk = (x, key) => {
      if (x.t === 9) { if (key === "messages" && x.k === 8) x.v = x.v.map(y => plain(y.v)); else if (x.k > 8) x.v.forEach(y => walk(y, key)); return; } if (x.t !== 10) return; const m = x.v;
      if (m.has("id") && m.has("Count")) item(m); const id = m.get("id"); if (id && id.t === 8) id.v = name(id.v.replace(/^(minecraft:)?generic\./, "minecraft:"));
      for (const k of ["CustomName", "minecraft:custom_name", "minecraft:item_name"]) text(m, k); if (key === "pages") text(m, "raw");
      for (const k of ["minecraft:enchantments", "minecraft:stored_enchantments"]) { const l = m.get(k); if (l && l.t === 10 && l.v.has("levels")) m.set(k, l.v.get("levels")); }
      if (m.has("final_state")) m.get("final_state").v = state(m.get("final_state").v);
      const wear = {}; for (const [k, places] of [["ArmorItems", ["feet", "legs", "chest", "head"]], ["HandItems", ["mainhand", "offhand"]]]) { const l = m.get(k); if (l) { l.v.forEach((y, i) => { if (y.v.size && y.v.has("id")) wear[places[i]] = y; }); m.delete(k); } } if (Object.keys(wear).length) m.set("equipment", C(wear)); for (const k of ["ArmorDropChances", "HandDropChances", "Attributes", "Bees"]) m.delete(k);
      if (m.has("TileX")) { m.set("block_pos", { t: 11, v: new Uint8Array([0, 0, 0, 3, ...m.get("TileX").v, ...m.get("TileY").v, ...m.get("TileZ").v]) }); for (const k of ["TileX", "TileY", "TileZ"]) m.delete(k); }
      const head = m.get("SkullOwner"); if (head) { m.delete("SkullOwner"); try { m.set("profile", C({ properties: { t: 9, k: 10, v: [C({ name: S("textures"), value: S(head.v.get("Properties").v.get("textures").v[0].v.get("Value").v) })] } })); } catch (e) {} }
      const born = m.get("SpawnData"); if (born && !born.v.has("entity")) { m.set("SpawnData", C({ entity: born })); m.delete("SpawnPotentials"); }
      const flag = m.get("Patterns"); if (flag) { m.delete("Patterns"); const l = flag.v.filter(y => this.PATTERNS[y.v.get("Pattern").v]).map(y => C({ color: S(this.COLORS[num(y.v.get("Color"))] || "white"), pattern: S("minecraft:" + this.PATTERNS[y.v.get("Pattern").v]) })); if (l.length) m.set("patterns", { t: 9, k: 10, v: l }); }
      for (const [k, y] of m) walk(y, k);
    };
    const r = root.v, pal = l => { for (const p of l.v) { if (p.v.has("id") && !p.v.has("Name")) { p.v.set("Name", p.v.get("id")); p.v.delete("id"); if (p.v.has("properties")) { p.v.set("Properties", p.v.get("properties")); p.v.delete("properties"); } } p.v.get("Name").v = name(p.v.get("Name").v); } };
    if (r.has("palette")) pal(r.get("palette")); if (r.has("palettes")) r.get("palettes").v.forEach(pal);
    for (const y of r.get("blocks").v) { const n = y.v.get("nbt"); if (n) walk(n, "nbt"); } for (const y of (r.get("entities") || { v: [] }).v) { const n = y.v.get("nbt"); if (n) walk(n, "nbt"); }
    r.set("DataVersion", int(this.VERSION)); return await this.squeeze(this.writeTags(root), new CompressionStream("gzip"));
  },

  // ---- one list for every village and building: each place on the map gets one of them, 160 blocks or more from the next ----
  LIST: "data/wildlands/worldgen/structure_set/villages.json",
  landmarks(list) { return new TextEncoder().encode(JSON.stringify({ placement: { type: "minecraft:random_spread", spacing: 15, separation: 10, salt: 47720913 }, structures: list })); },

  // ---- the game's own way of packing files ----
  crc(d) { const t = this.table ||= Uint32Array.from({ length: 256 }, (_, n) => { for (let k = 8; k--;) n = n & 1 ? n >>> 1 ^ 0xEDB88320 : n >>> 1; return n; }); let c = -1; for (let i = 0; i < d.length; i++) c = t[(c ^ d[i]) & 255] ^ c >>> 8; return ~c >>> 0; },
  pack(files) { const parts = []; let size = 0; for (const [n, d] of files) { const h = new Uint8Array(13 + n.length), v = new DataView(h.buffer); h.set([70, 73, 76, 69, n.length]); for (let i = 0; i < n.length; i++) h[5 + i] = n.charCodeAt(i); v.setInt32(5 + n.length, d.length + 5); v.setUint32(9 + n.length, this.crc(d)); parts.push(h, d, new Uint8Array([58, 62])); size += h.length + d.length + 2; }
    const out = new Uint8Array(size); let at = 0; for (const p of parts) { out.set(p, at); at += p.length; } return out; },

  // ---- the mods someone added themselves. They stay in this browser and are never uploaded. ----
  db() { return new Promise((ok, no) => { const q = indexedDB.open("salad-own-mods", 1); q.onupgradeneeded = () => q.result.createObjectStore("mods", { keyPath: "key" }); q.onsuccess = () => ok(q.result); q.onerror = () => no(q.error); }); },
  async all() { const db = await this.db(); try { return await new Promise((ok, no) => { const q = db.transaction("mods").objectStore("mods").getAll(); q.onsuccess = () => ok(q.result); q.onerror = () => no(q.error); }); } finally { db.close(); } },
  async change(f) { const db = await this.db(); try { await new Promise((ok, no) => { const t = db.transaction("mods", "readwrite"); f(t.objectStore("mods")); t.oncomplete = ok; t.onerror = t.onabort = () => no(t.error); }); } finally { db.close(); } },
  async add(file, world) { const c = await this.convert(new Uint8Array(await file.arrayBuffer()), world, true); if (c.key === "mvs") throw new Error("Already in the game"); if (!c.list.length) throw new Error("Nothing in it fits"); await this.change(s => s.put({ key: c.key, name: c.name, list: c.list, n: c.files.size, data: this.pack(c.files), at: Date.now() })); return c.name; },
};
if (typeof module !== "undefined") module.exports = Packs;
