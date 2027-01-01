// node unpack.js <game.html> <folder> : takes the normal world data out of the game file, for build.js and map.js to read
"use strict";
const fs = require("fs"), path = require("path"), zlib = require("zlib"), [, , game, out] = process.argv, html = fs.readFileSync(game, "latin1");
const i = html.indexOf('id="eag-inline-assets-br"'), a = html.indexOf(">", i) + 1, b = zlib.brotliDecompressSync(Buffer.from(html.slice(a, html.indexOf("</script>", a)).replace(/\s+/g, ""), "base64"));
let p = 8; p += 1 + b[p]; p += 1 + b[p]; p += 2 + b.readUInt16BE(p); p += 13; let n = 0;
while (b.toString("latin1", p, p + 4) !== "END$") {
  const file = b.toString("latin1", p, p + 4) === "FILE", l = b[p + 4], name = b.toString("latin1", p + 5, p + 5 + l); p += 5 + l; const size = b.readInt32BE(p);
  if (file && /^data\/minecraft\/(worldgen|structure|tags\/worldgen)|^assets\/minecraft\/(models\/block\/grass_block|blockstates\/grass_block|lang\/en_us)|^assets\/(eagler|iris)\/lang\/en_us/.test(name)) { const f = path.join(out, name); fs.mkdirSync(path.dirname(f), { recursive: true }); fs.writeFileSync(f, b.subarray(p + 8, p + 3 + size)); n++; }
  p += 5 + size;
}
console.log(n, "files");
