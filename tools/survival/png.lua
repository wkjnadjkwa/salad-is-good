-- Turns raw RGB rows (each starting with a 0 byte) into a PNG, the only way to hand this game new pictures.
local P = {}
local T = {}; for i = 0, 255 do local c = i; for _ = 1, 8 do c = c & 1 == 1 and 0xEDB88320 ~ c >> 1 or c >> 1 end; T[i] = c end
local function be(n) return string.char(n >> 24 & 255, n >> 16 & 255, n >> 8 & 255, n & 255) end
local function chunk(k, d) local s, c = k .. d, 0xFFFFFFFF; for i = 1, #s, 64 do for _, v in ipairs({ s:byte(i, i + 63) }) do c = T[(c ~ v) & 255] ~ c >> 8 end end; return be(#d) .. s .. be(c ~ 0xFFFFFFFF) end
function P.make(w, h, raw)
  local a, b = 1, 0; for i = 1, #raw, 64 do for _, v in ipairs({ raw:byte(i, i + 63) }) do a = a + v; b = b + a end; a, b = a % 65521, b % 65521 end
  local z = { "\x78\x01" }
  for i = 1, #raw, 65535 do local s = raw:sub(i, i + 65534); local n = #s; z[#z + 1] = string.char(i + n > #raw and 1 or 0, n & 255, n >> 8, ~n & 255, ~n >> 8 & 255) .. s end
  z[#z + 1] = be(b << 16 | a)
  return "\x89PNG\r\n\x1a\n" .. chunk("IHDR", be(w) .. be(h) .. "\8\2\0\0\0") .. chunk("IDAT", table.concat(z)) .. chunk("IEND", "")
end
return P
