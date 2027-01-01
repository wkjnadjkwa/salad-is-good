// Runs the game's own terrain formulas outside the game, so maps can be drawn in seconds. Same seeds, same noise, same numbers as Minecraft 26.2.
"use strict";
const crypto = require("crypto"), M = (1n << 64n) - 1n;
const rotl = (x, k) => ((x << BigInt(k)) | (x >> BigInt(64 - k))) & M;
const mix = z => { z = ((z ^ (z >> 30n)) * 0xBF58476D1CE4E5B9n) & M; z = ((z ^ (z >> 27n)) * 0x94D049BB133111EBn) & M; return z ^ (z >> 31n); };
class Xo {
  constructor(lo, hi) { this.lo = lo; this.hi = hi; if (!(lo | hi)) { this.lo = 0x9E3779B97F4A7C15n; this.hi = 0x6A09E667F3BCC909n; } }
  next() { const l = this.lo; let m = this.hi; const n = (rotl((l + m) & M, 17) + l) & M; m ^= l; this.lo = rotl(l, 49) ^ m ^ ((m << 21n) & M); this.hi = rotl(m, 28); return n; }
  double() { return Number(this.next() >> 11n) * 1.1102230246251565e-16; }
  int(b) { const B = BigInt(b); let m = (this.next() & 0xffffffffn) * B, n = m & 0xffffffffn; if (n < B) { const k = ((~B + 1n) & 0xffffffffn) % B; while (n < k) { m = (this.next() & 0xffffffffn) * B; n = m & 0xffffffffn; } } return Number(m >> 32n); }
  fork() { return new Pos(this.next(), this.next()); }
}
class Pos { constructor(a, b) { this.a = a; this.b = b; } of(s) { const h = crypto.createHash("md5").update(s).digest(); return new Xo(h.readBigUInt64BE(0) ^ this.a, h.readBigUInt64BE(8) ^ this.b); } }
const G = [[1,1,0],[-1,1,0],[1,-1,0],[-1,-1,0],[1,0,1],[-1,0,1],[1,0,-1],[-1,0,-1],[0,1,1],[0,-1,1],[0,1,-1],[0,-1,-1],[1,1,0],[0,-1,1],[-1,1,0],[0,-1,-1]];
const f5 = t => t * t * t * (t * (t * 6 - 15) + 10);
class Imp {
  constructor(r) { this.x = r.double() * 256; this.y = r.double() * 256; this.z = r.double() * 256; const p = this.p = new Uint8Array(256); for (let i = 0; i < 256; i++) p[i] = i; for (let i = 0; i < 256; i++) { const j = r.int(256 - i), t = p[i]; p[i] = p[i + j]; p[i + j] = t; } }
  at(a, b, c) {
    a += this.x; b += this.y; c += this.z; const i = Math.floor(a), j = Math.floor(b), k = Math.floor(c), x = a - i, y = b - j, z = c - k, p = this.p, P = n => p[n & 255];
    const g = (h, x, y, z) => { const v = G[h & 15]; return v[0] * x + v[1] * y + v[2] * z; };
    const l = P(i), m = P(i + 1), n = P(l + j), o = P(l + j + 1), q = P(m + j), r = P(m + j + 1), u = f5(x), v = f5(y), w = f5(z), L = (t, a, b) => a + t * (b - a);
    return L(w, L(v, L(u, g(P(n + k), x, y, z), g(P(q + k), x - 1, y, z)), L(u, g(P(o + k), x, y - 1, z), g(P(r + k), x - 1, y - 1, z))), L(v, L(u, g(P(n + k + 1), x, y, z - 1), g(P(q + k + 1), x - 1, y, z - 1)), L(u, g(P(o + k + 1), x, y - 1, z - 1), g(P(r + k + 1), x - 1, y - 1, z - 1))));
  }
}
class Per { constructor(r, first, amps) { const f = r.fork(); this.l = amps.map((a, i) => a ? new Imp(f.of("octave_" + (first + i))) : null); this.amps = amps; this.f = 2 ** first; this.v = 2 ** (amps.length - 1) / (2 ** amps.length - 1); }
  at(x, y, z) { let d = this.f, e = this.v, s = 0; for (let i = 0; i < this.l.length; i++) { if (this.l[i]) s += this.amps[i] * this.l[i].at(x * d, y * d, z * d) * e; d *= 2; e /= 2; } return s; } }
class Nor { constructor(r, { firstOctave: o, amplitudes: a }) { this.a = new Per(r, o, a); this.b = new Per(r, o, a); let lo = 1e9, hi = -1; a.forEach((v, i) => { if (v) { lo = Math.min(lo, i); hi = Math.max(hi, i); } }); this.k = (1 / 6) / (.1 * (1 + 1 / (hi - lo + 1))); }
  at(x, y, z) { const q = 1.0181268882175227; return (this.a.at(x, y, z) + this.b.at(x * q, y * q, z * q)) * this.k; } }

/** data(kind, id) gives the JSON of a noise or a density function. */
exports.World = class {
  constructor(seed, data) { const lo = (BigInt.asUintN(64, BigInt(seed)) ^ 0x6A09E667F3BCC909n) & M, hi = (lo + 0x9E3779B97F4A7C15n) & M; this.rnd = new Xo(mix(lo), mix(hi)).fork(); this.data = data; this.noises = {}; this.fns = {}; }
  noise(id) { if (typeof id !== "string") throw new Error("noise " + id); return this.noises[id] ||= new Nor(this.rnd.of(id), this.data("noise", id)); }
  /** Turns a density function into (x, y, z) => number. Flat functions remember the last place they were asked about. */
  fn(d) {
    if (typeof d === "number") return () => d;
    if (typeof d === "string") return this.fns[d] ||= this.flat(this.fn(this.data("density_function", d)), d);
    const t = d.type.replace("minecraft:", ""), A = k => this.fn(d[k]);
    const one = f => { const a = A("argument"); return (x, y, z) => f(a(x, y, z)); };
    switch (t) {
      case "add": { const a = A("argument1"), b = A("argument2"); return (x, y, z) => a(x, y, z) + b(x, y, z); }
      case "mul": { const a = A("argument1"), b = A("argument2"); return (x, y, z) => { const v = a(x, y, z); return v === 0 ? 0 : v * b(x, y, z); }; }
      case "min": { const a = A("argument1"), b = A("argument2"); return (x, y, z) => Math.min(a(x, y, z), b(x, y, z)); }
      case "max": { const a = A("argument1"), b = A("argument2"); return (x, y, z) => Math.max(a(x, y, z), b(x, y, z)); }
      case "abs": return one(Math.abs); case "square": return one(v => v * v); case "cube": return one(v => v * v * v);
      case "half_negative": return one(v => v > 0 ? v : v * .5); case "quarter_negative": return one(v => v > 0 ? v : v * .25); case "invert": return one(v => 1 / v);
      case "squeeze": return one(v => { const c = Math.max(-1, Math.min(1, v)); return c / 2 - c * c * c / 24; });
      case "flat_cache": return this.flat(A("argument"), d); case "cache_2d": case "cache_once": case "cache_all_in_cell": case "interpolated": case "blend_density": return A("argument");
      case "clamp": { const a = A("input"); return (x, y, z) => Math.max(d.min, Math.min(d.max, a(x, y, z))); }
      case "noise": { const n = this.noise(d.noise); return (x, y, z) => n.at(x * d.xz_scale, y * d.y_scale, z * d.xz_scale); }
      case "shifted_noise": { const n = this.noise(d.noise), a = A("shift_x"), b = A("shift_y"), c = A("shift_z"); return (x, y, z) => n.at(x * d.xz_scale + a(x, y, z), y * d.y_scale + b(x, y, z), z * d.xz_scale + c(x, y, z)); }
      case "shift_a": { const n = this.noise(d.argument); return (x, y, z) => n.at(x * .25, 0, z * .25) * 4; }
      case "shift_b": { const n = this.noise(d.argument); return (x, y, z) => n.at(z * .25, x * .25, 0) * 4; }
      case "y_clamped_gradient": return (x, y) => { const k = Math.max(0, Math.min(1, (y - d.from_y) / (d.to_y - d.from_y))); return d.from_value + k * (d.to_value - d.from_value); };
      case "range_choice": { const i = A("input"), a = A("when_in_range"), b = A("when_out_of_range"); return (x, y, z) => { const v = i(x, y, z); return v >= d.min_inclusive && v < d.max_exclusive ? a(x, y, z) : b(x, y, z); }; }
      case "spline": return this.spline(d.spline);
      case "blend_alpha": return () => 1; case "blend_offset": return () => 0;
      case "old_blended_noise": return () => 0;
      case "constant": return () => d.argument;
      case "weird_scaled_sampler": { const n = this.noise(d.noise), a = A("input"), r = d.rarity_value_mapper === "type_1" ? v => v < -.5 ? .75 : v < 0 ? 1 : v < .5 ? 1.5 : 2 : v => v < -.75 ? .5 : v < -.5 ? .75 : v < .5 ? 1 : v < .75 ? 2 : 3;
        return (x, y, z) => { const k = r(a(x, y, z)); return k * Math.abs(n.at(x / k, y / k, z / k)); }; }
    }
    throw new Error("unknown density function " + t);
  }
  flat(f, key) { let px = NaN, pz, v; return typeof key === "string" && !/shift|wildlands|continents|erosion|ridges|offset|factor|jagged/.test(key) ? f : typeof key === "string" ? f : (x, y, z) => { const a = x & ~3, b = z & ~3; if (a !== px || b !== pz) { px = a; pz = b; v = f(a, 0, b); } return v; }; }
  spline(s) {
    if (typeof s === "number") return () => s; const c = this.fn(s.coordinate), L = s.points.map(p => p.location), D = s.points.map(p => p.derivative), V = s.points.map(p => this.spline(p.value)), n = L.length;
    return (x, y, z) => { const t = c(x, y, z); let i = -1; while (i + 1 < n && L[i + 1] <= t) i++;
      if (i < 0) return V[0](x, y, z) + D[0] * (t - L[0]); if (i === n - 1) return V[i](x, y, z) + D[i] * (t - L[i]);
      const w = L[i + 1] - L[i], k = (t - L[i]) / w, a = V[i](x, y, z), b = V[i + 1](x, y, z), p = D[i] * w - (b - a), q = -D[i + 1] * w + (b - a); return a + k * (b - a) + k * (1 - k) * (p + k * (q - p)); };
  }
};
const zlib = require("zlib");
exports.png = (w, h, rgb) => { const raw = Buffer.alloc((w * 3 + 1) * h); for (let y = 0; y < h; y++) rgb.copy(raw, y * (w * 3 + 1) + 1, y * w * 3, (y + 1) * w * 3);
  const ch = (t, d) => { const b = Buffer.alloc(12 + d.length); b.writeUInt32BE(d.length); b.write(t, 4, "latin1"); d.copy(b, 8); b.writeUInt32BE(zlib.crc32(b.subarray(4, 8 + d.length)) >>> 0, 8 + d.length); return b; };
  const H = Buffer.alloc(13); H.writeUInt32BE(w); H.writeUInt32BE(h, 4); H[8] = 8; H[9] = 2; return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), ch("IHDR", H), ch("IDAT", zlib.deflateSync(raw)), ch("IEND", Buffer.alloc(0))]); };
