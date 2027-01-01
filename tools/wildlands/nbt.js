// Reads and writes the game's building files (NBT).
"use strict";
const zlib = require("zlib");
class Typed { constructor(t, v) { this.t = t; this.v = v; } }
const byte = v => new Typed(1, v), dbl = v => new Typed(6, v), flt = v => new Typed(5, v), short = v => new Typed(2, v);
/** Whole numbers are written as int; use byte() and the others where the game wants something else. */
function write(root) {
  const out = []; const u8 = v => { const b = Buffer.alloc(1); b.writeUInt8(v & 255); out.push(b); }, i16 = v => { const b = Buffer.alloc(2); b.writeInt16BE(v); out.push(b); }, i32 = v => { const b = Buffer.alloc(4); b.writeInt32BE(v); out.push(b); }, str = s => { const b = Buffer.from(s, "utf8"); i16(b.length); out.push(b); };
  const kind = v => v instanceof Typed ? v.t : typeof v === "string" ? 8 : typeof v === "boolean" ? 1 : typeof v === "number" ? (Number.isInteger(v) ? 3 : 6) : Array.isArray(v) ? 9 : 10;
  const body = v => { const t = kind(v); if (v instanceof Typed) v = v.v;
    if (t === 1) u8(+v); else if (t === 2) i16(v); else if (t === 3) i32(v); else if (t === 5) { const b = Buffer.alloc(4); b.writeFloatBE(v); out.push(b); } else if (t === 6) { const b = Buffer.alloc(8); b.writeDoubleBE(v); out.push(b); }
    else if (t === 8) str(v); else if (t === 9) { u8(v.length ? kind(v[0]) : 0); i32(v.length); v.forEach(body); } else { for (const k in v) if (v[k] !== undefined) { u8(kind(v[k])); str(k); body(v[k]); } u8(0); } };
  u8(10); str(""); body(root); return zlib.gzipSync(Buffer.concat(out), { level: 9 });
}
function read(b) {
  if (b[0] === 31) b = zlib.gunzipSync(b); let p = 0; const str = () => { const l = b.readUInt16BE(p); p += 2 + l; return b.toString("utf8", p - l, p); };
  const body = t => { switch (t) { case 1: return b.readInt8(p++); case 2: p += 2; return b.readInt16BE(p - 2); case 3: p += 4; return b.readInt32BE(p - 4); case 4: p += 8; return Number(b.readBigInt64BE(p - 8)); case 5: p += 4; return b.readFloatBE(p - 4); case 6: p += 8; return b.readDoubleBE(p - 8); case 8: return str();
    case 7: case 11: case 12: { const n = b.readInt32BE(p), s = { 7: 1, 11: 4, 12: 8 }[t]; p += 4 + n * s; return { array: t, n }; }
    case 9: { const k = b[p], n = b.readInt32BE(p + 1); p += 5; return Array.from({ length: n }, () => body(k)); }
    case 10: { const o = {}; for (;;) { const k = b[p++]; if (!k) return o; const n = str(); o[n] = body(k); } } } };
  p = 1; str(); return body(10);
}
module.exports = { write, read, byte, dbl, flt, short };
