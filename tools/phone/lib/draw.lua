-- Drawing in phone units: the screen is 160 wide and 320 tall, whatever the size of the game window.
local D = { W = 160, H = 320 }
local ctx, S, gs, X0, Y0, rot, rs, rc = nil, 1, 3, 0, 0, 0, 0, 1
local tx, ty, sc, al = 0, 0, 1, 1
local stack, top = {}, 0
local cx1, cy1, cx2, cy2 = 0, 0, 160, 320
local floor, max, min, abs, sin, cos = math.floor, math.max, math.min, math.abs, math.sin, math.cos
local Q = 8 -- finer steps than one unit, because the game rounds to whole numbers

local tex = {}
function D.tex(name)
  local t = tex[name]
  if t == nil then
    local ok, r = pcall(textures.load, "assets/" .. name .. ".png")
    t = ok and r or false
    tex[name] = t
  end
  return t
end
function D.setTex(name, t) tex[name] = t end

local cols, count = {}, 0
local function col(c)
  local a = c >> 24 & 255
  if al < 1 then a = floor(a * al / 4 + 0.5) * 4; if a > 255 then a = 255 end end
  if a < 3 then return nil end
  c = a << 24 | c & 0xFFFFFF
  local s = cols[c]
  if not s then
    if count > 6000 then cols, count = {}, 0 end
    s = string.format("#%08X", c); cols[c] = s; count = count + 1
  end
  return s
end
function D.grey(l, a) local v = floor(255 * max(0, min(1, l))); return floor(255 * (a or 1)) << 24 | v << 16 | v << 8 | v end
function D.lit(c, l) local f = function(v) return floor(min(255, v * l)) end return 0xFF000000 | f(c >> 16 & 255) << 16 | f(c >> 8 & 255) << 8 | f(c & 255) end

local function enter() ctx:push(); ctx:translate(X0, Y0); if rot ~= 0 then ctx:rotate(rot) end; ctx:scale(S / Q) end
--- Where a point of the phone is, in the game's own screen units. The phone can be tilted.
function D.at(x, y) return X0 + (x * rc - y * rs) * S, Y0 + (x * rs + y * rc) * S end
--- Cuts drawing to part of the phone. When it is tilted, to the smallest upright box around that part.
local function cut(a, b, c, d)
  local x1, y1, x2, y2 = 1e9, 1e9, -1e9, -1e9
  for i = 0, 3 do local x, y = D.at(i % 2 == 0 and a or c, i < 2 and b or d); x1, y1, x2, y2 = min(x1, x), min(y1, y), max(x2, x), max(y2, y) end
  ctx:pushClip(floor(x1), floor(y1), math.ceil(x2), math.ceil(y2))
end
local started = false
function D.start(c, x, y, s, guiScale, tilt)
  rot = tilt or 0; rs, rc = sin(math.rad(rot)), cos(math.rad(rot))
  started = true
  ctx, X0, Y0, S, gs = c, x, y, s, guiScale
  tx, ty, sc, al, top = 0, 0, 1, 1, 0
  cx1, cy1, cx2, cy2 = 0, 0, 160, 320
  cut(0, 0, 160, 320); enter()
end
--- Where a part of the phone is, in the game's own screen units.
function D.place(x, y, w, h)
  local x1, y1, x2, y2 = 1e9, 1e9, -1e9, -1e9
  for i = 0, 3 do local a, b = D.at(x + (i % 2) * w, y + (i // 2) * h); x1, y1, x2, y2 = min(x1, a), min(y1, b), max(x2, a), max(y2, b) end
  return x1, y1, x2 - x1, y2 - y1
end
--- Draws around the phone instead of on its screen: nothing is cut off.
function D.around(c, x, y, s, guiScale, tilt, f)
  ctx, X0, Y0, S, gs = c, x, y, s, guiScale; rot = tilt or 0; rs, rc = sin(math.rad(rot)), cos(math.rad(rot))
  tx, ty, sc, al, top = 0, 0, 1, 1, 0; cx1, cy1, cx2, cy2 = -4000, -4000, 4000, 4000
  enter(); local ok, err = pcall(f); ctx:pop(); cx1, cy1, cx2, cy2 = 0, 0, 160, 320; if not ok then error(err, 0) end
end
function D.finish() if started then started = false; ctx:pop(); ctx:popClip() end end
--- The phone's shell, drawn last and outside the screen area.
function D.shell() if D.bare then return end; enter(); local t = D.tex("frame"); if t then ctx:image(t, -8 * Q, -8 * Q, 176 * Q, 336 * Q) end; ctx:pop() end

function D.push() top = top + 1; stack[top] = { tx, ty, sc, al } end
function D.pop() local s = stack[top]; top = top - 1; tx, ty, sc, al = s[1], s[2], s[3], s[4] end
function D.move(x, y) tx, ty = tx + x * sc, ty + y * sc end
function D.scaleAt(k, x, y) tx, ty, sc = tx + x * sc * (1 - k), ty + y * sc * (1 - k), sc * k end
function D.fade(a) al = al * max(0, min(1, a)) end
function D.clip(x, y, w, h)
  cx1, cy1, cx2, cy2 = max(0, tx + x * sc), max(0, ty + y * sc), min(160, tx + (x + w) * sc), min(320, ty + (y + h) * sc)
  ctx:pop(); cut(cx1, cy1, cx2, cy2); enter()
end
function D.unclip() ctx:pop(); ctx:popClip(); enter(); cx1, cy1, cx2, cy2 = 0, 0, 160, 320 end

local function r8(v) return floor(v * Q + 0.5) end
local function put(t, x, y, w, h, u0, v0, u1, v1, c)
  x, y, w, h = tx + x * sc, ty + y * sc, w * sc, h * sc
  local x2, y2 = x + w, y + h
  if x2 <= cx1 or y2 <= cy1 or x >= cx2 or y >= cy2 or w <= 0 or h <= 0 then return end
  local du, dv = (u1 - u0) / w, (v1 - v0) / h
  if x < cx1 then u0 = u0 + du * (cx1 - x); x = cx1 end
  if y < cy1 then v0 = v0 + dv * (cy1 - y); y = cy1 end
  if x2 > cx2 then u1 = u1 - du * (x2 - cx2); x2 = cx2 end
  if y2 > cy2 then v1 = v1 - dv * (y2 - cy2); y2 = cy2 end
  local a, b, c2, d = r8(x), r8(y), r8(x2), r8(y2)
  if c2 > a and d > b then ctx:image(t, a, b, c2 - a, d - b, u0, v0, u1, v1, c) end
end
function D.rect(x, y, w, h, c)
  c = col(c); if not c then return end
  x, y = tx + x * sc, ty + y * sc
  local a, b = r8(max(cx1, x)), r8(max(cy1, y))
  local e, f = r8(min(cx2, x + w * sc)), r8(min(cy2, y + h * sc))
  if e > a and f > b then ctx:fill(a, b, e, f, c) end
end
function D.gradient(x, y, w, h, c1, c2)
  local a, b = col(c1) or "#00000000", col(c2) or "#00000000"
  x, y = tx + x * sc, ty + y * sc
  local x1, y1, x2, y2 = r8(max(cx1, x)), r8(max(cy1, y)), r8(min(cx2, x + w * sc)), r8(min(cy2, y + h * sc))
  if x2 > x1 and y2 > y1 then ctx:gradient(x1, y1, x2, y2, a, b) end
end
--- Part of a picture, from u0,v0 to u1,v1 (0 to 1).
function D.part(t, x, y, w, h, u0, v0, u1, v1, c)
  if type(t) == "string" then t = D.tex(t) end
  c = col(c or 0xFFFFFFFF); if t and c then put(t, x, y, w, h, u0, v0, u1, v1, c) end
end
function D.img(t, x, y, w, h, c) D.part(t, x, y, w, h, 0, 0, 1, 1, c) end
function D.circle(x, y, r, c) D.part("circle", x - r, y - r, r * 2, r * 2, 0, 0, 1, 1, c) end
function D.round(x, y, w, h, r, c)
  r = min(r, w / 2, h / 2)
  local t, k = D.tex("circle"), col(c)
  if not k then return end
  if r * sc < 0.6 or not t then return D.rect(x, y, w, h, c) end
  -- snap the corners to the same grid as the middle so no seams show
  local q = Q * sc; local function sn(v) return floor(v * q + 0.5) / q end
  local x1, y1, x2, y2 = sn(x + r), sn(y + r), sn(x + w - r), sn(y + h - r)
  put(t, x, y, x1 - x, y1 - y, 0, 0, .5, .5, k); put(t, x2, y, x + w - x2, y1 - y, .5, 0, 1, .5, k)
  put(t, x, y2, x1 - x, y + h - y2, 0, .5, .5, 1, k); put(t, x2, y2, x + w - x2, y + h - y2, .5, .5, 1, 1, k)
  if x2 > x1 then D.rect(x1, y, x2 - x1, y1 - y, c); D.rect(x1, y2, x2 - x1, y + h - y2, c) end
  if y2 > y1 then D.rect(x, y1, w, y2 - y1, c) end
end

--- A picture on any parallelogram: corner o, side u (along the top), side v (down). Skips it when it faces away.
local function quad(t, ox, oy, ux, uy, vx, vy, u0, v0, u1, v1, c)
  local det = ux * vy - uy * vx
  if det <= 0.0004 then return end
  c = col(c); if not c or not t then return end
  local e, f, g, h = (ux + vy) / 2, (ux - vy) / 2, (uy + vx) / 2, (uy - vx) / 2
  local q, r = math.sqrt(e * e + h * h), math.sqrt(f * f + g * g)
  local a1, a2 = math.atan(g, f), math.atan(h, e)
  ctx:push()
  ctx:translate((tx + ox * sc) * Q, (ty + oy * sc) * Q)
  ctx:rotate(math.deg((a2 + a1) / 2)); ctx:scale((q + r) * sc * Q / 64, (q - r) * sc * Q / 64); ctx:rotate(math.deg((a2 - a1) / 2))
  ctx:image(t, 0, 0, 64, 64, u0, v0, u1, v1, c)
  ctx:pop()
end
function D.line(x1, y1, x2, y2, w, c)
  local dx, dy = x2 - x1, y2 - y1; local l = math.sqrt(dx * dx + dy * dy); if l < 0.01 then return end
  local nx, ny = -dy / l * w / 2, dx / l * w / 2
  quad(D.tex("px"), x1 - nx, y1 - ny, dx, dy, nx * 2, ny * 2, 0, 0, 1, 1, c)
end

-- ---- text: the game's own font, at sizes that land on whole screen pixels ----
local function size(s) local p = S * gs; return max(1, floor(s / 9 * 0.9 * p * sc + 0.45)) / (p * sc) end
function D.width(s, z) return (ctx:textWidth(s) - 1) * size(z) end
function D.text(s, x, y, z, c)
  c = col(c); if not c then return end
  local k = size(z) * sc
  local px, py = tx + x * sc, ty + y * sc + (z * sc * 0.9 - 8 * k) / 2
  if py + 8 * k < cy1 or py > cy2 or px > cx2 then return end
  ctx:push(); ctx:translate(floor(px * Q + 0.5), floor(py * Q + 0.5)); ctx:scale(k * Q); ctx:text(s, 0, 0, c, false); ctx:pop()
end
function D.center(s, x, y, z, c) D.text(s, x - D.width(s, z) / 2, y, z, c) end
function D.right(s, x, y, z, c) D.text(s, x - D.width(s, z), y, z, c) end
--- Cuts text that is too long, without splitting a letter in half.
function D.fit(s, z, w)
  if D.width(s, z) <= w then return s end
  local n = utf8.len(s); if not n then return "?" end
  while n > 1 do n = n - 1; local t = s:sub(1, utf8.offset(s, n + 1) - 1); if D.width(t .. "..", z) <= w then return t .. ".." end end
  return s:sub(1, utf8.offset(s, 2) - 1)
end
function D.wrap(s, z, w)
  local out, line = {}, ""
  for word in s:gmatch("%S+") do
    while D.width(word, z) > w and utf8.len(word) and utf8.len(word) > 1 do
      local n = utf8.len(word); while n > 1 and D.width(word:sub(1, utf8.offset(word, n + 1) - 1), z) > w do n = n - 1 end
      if line ~= "" then out[#out + 1] = line; line = "" end
      local cut = utf8.offset(word, n + 1); out[#out + 1] = word:sub(1, cut - 1); word = word:sub(cut)
    end
    local t = line == "" and word or line .. " " .. word
    if D.width(t, z) > w then out[#out + 1] = line; line = word else line = t end
  end
  if line ~= "" then out[#out + 1] = line end
  return out
end

-- ---- upright shapes seen in perspective, sliced into strips ----
--- A wall: its left edge is at xa from ya0 to ya1, its right edge at xb from yb0 to yb1.
function D.wall(t, xa, ya0, ya1, xb, yb0, yb1, u0, u1, c, n)
  if type(t) == "string" then t = D.tex(t) end
  c = col(c); if not t or not c or xb - xa < 0.15 then return end
  n = n or max(1, min(16, floor((xb - xa) / 3) + 1))
  local ha, hb = max(0.01, ya1 - ya0), max(0.01, yb1 - yb0)
  local px = xa
  for i = 1, n do
    local k = i / n
    local nx = xa + (xb - xa) * k
    local m = (px + nx) / 2; local f = (m - xa) / (xb - xa)
    local function at(q) return q * hb / (ha + q * (hb - ha)) end
    local fa, fb = at((px - xa) / (xb - xa)), at(k)
    put(t, px, ya0 + (yb0 - ya0) * f, nx - px + 0.15, (ya1 - ya0) + ((yb1 - yb0) - (ya1 - ya0)) * f, u0 + (u1 - u0) * fa, 0, u0 + (u1 - u0) * fb, 1, c)
    px = nx
  end
end
--- A floor or roof: far edge at ya from xa0 to xa1, near edge at yb from xb0 to xb1.
function D.floor(t, ya, xa0, xa1, yb, xb0, xb1, v0, v1, c, n)
  if type(t) == "string" then t = D.tex(t) end
  c = col(c); if not t or not c or yb - ya < 0.1 then return end
  n = n or max(1, min(20, floor((yb - ya) / 2) + 1))
  local wa, wb = max(0.01, xa1 - xa0), max(0.01, xb1 - xb0)
  local function at(q) return q * wb / (wa + q * (wb - wa)) end
  for i = 1, n do
    local a, b = (i - 1) / n, i / n; local m = (a + b) / 2
    put(t, xa0 + (xb0 - xa0) * m, ya + (yb - ya) * a, wa + (wb - wa) * m, (yb - ya) / n + 0.15, 0, v0 + (v1 - v0) * at(a), 1, v0 + (v1 - v0) * at(b), c)
  end
end

-- ---- solid boxes that turn: players, villagers and monsters ----
local function mul(m, rx, ry, rz)
  local a, b, c, d, e, f = cos(rx), sin(rx), cos(ry), sin(ry), cos(rz), sin(rz)
  local q = { c * e, -c * f, d, a * f + b * d * e, a * e - b * d * f, -b * c, b * f - a * d * e, b * e + a * d * f, a * c }
  local n = { m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8], m[9], m[10], m[11], m[12] }
  for i = 0, 2 do for j = 1, 3 do n[i * 3 + j] = m[i * 3 + 1] * q[j] + m[i * 3 + 2] * q[3 + j] + m[i * 3 + 3] * q[6 + j] end end
  return n
end
local function off(m, x, y, z)
  return { m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8], m[9], m[1] * x + m[2] * y + m[3] * z + m[10], m[4] * x + m[5] * y + m[6] * z + m[11], m[7] * x + m[8] * y + m[9] * z + m[12] }
end
D.mul, D.off = mul, off
function D.identity() return { 1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0 } end

local parts, pn = {}, 0
function D.begin3d() pn = 0 end
--- uv is {texture, u, v, texture width, texture height} laid out like a Minecraft skin, or a plain colour number.
function D.box(m, w, h, d, uv, light, bias, pw, ph, pd)
  pn = pn + 1; local p = parts[pn]; if not p then p = {}; parts[pn] = p end
  p.m, p.w, p.h, p.d, p.uv, p.l, p.z, p.pw, p.ph, p.pd = m, w, h, d, uv, light or 1, m[12] + (bias or 0), pw, ph, pd
end
--- px, py is where the origin lands. k is the size of one block. With persp, things closer to you are bigger.
-- mir: seen in a mirror.
function D.end3d(px, py, k, persp, alpha, mir)
  local quad = mir and function(t, x, y, ux, uy, vx, vy, u0, v0, u1, v1, c) quad(t, 2 * px - x - ux, y + uy, ux, -uy, -vx, vy, u1, v0, u0, v1, c) end or quad
  local list = {}
  for i = 1, pn do list[i] = parts[i] end
  table.sort(list, function(a, b) return a.z < b.z end)
  local white, A = D.tex("px"), floor(255 * (alpha or 1)) << 24
  for i = 1, pn do
    local p = list[i]; local m, w, h, d = p.m, p.w, p.h, p.d
    local s = k; if persp then local q = persp - m[12]; if q < 0.25 then goto skip end; s = k * persp / q end
    local ax, ay, bx, by, cx, cy = m[1] * w * s, -m[4] * w * s, -m[2] * h * s, m[5] * h * s, m[3] * d * s, -m[6] * d * s
    local ox, oy = px + m[10] * s, py - m[11] * s
    local uv, l = p.uv, p.l
    local function f(x, y, ux, uy, vx, vy, lt, u, v, uw, vh)
      if type(uv) == "number" then quad(white, x, y, ux, uy, vx, vy, 0, 0, 1, 1, D.lit(uv, l * lt) & 0xFFFFFF | A)
      else quad(uv[1], x, y, ux, uy, vx, vy, (uv[2] + u) / uv[4], (uv[3] + v) / uv[5], (uv[2] + u + uw) / uv[4], (uv[3] + v + vh) / uv[5], (uv[6] and D.lit(uv[6], l * lt) or D.grey(l * lt)) & 0xFFFFFF | A) end
    end
    local pw, ph, pd = p.pw or 1, p.ph or 1, p.pd or 1
    f(ox - ax / 2 - bx / 2 - cx / 2, oy - ay / 2 - by / 2 - cy / 2, ax, ay, cx, cy, 1, pd, 0, pw, pd) -- top
    f(ox - ax / 2 + bx / 2 + cx / 2, oy - ay / 2 + by / 2 + cy / 2, ax, ay, -cx, -cy, .55, pd + pw, 0, pw, pd) -- underneath
    f(ox - ax / 2 - bx / 2 - cx / 2, oy - ay / 2 - by / 2 - cy / 2, cx, cy, bx, by, .78, 0, pd, pd, ph) -- its right side
    f(ox + ax / 2 - bx / 2 + cx / 2, oy + ay / 2 - by / 2 + cy / 2, -cx, -cy, bx, by, .78, pd + pw, pd, pd, ph) -- its left side
    f(ox + ax / 2 - bx / 2 - cx / 2, oy + ay / 2 - by / 2 - cy / 2, -ax, -ay, bx, by, .9, pd * 2 + pw, pd, pw, ph) -- back
    f(ox - ax / 2 - bx / 2 + cx / 2, oy - ay / 2 - by / 2 + cy / 2, ax, ay, bx, by, .95, pd, pd, pw, ph) -- front
    ::skip::
  end
end

local rad = math.rad
local function limb(m, w, h, d, t, u, v, l, over, ou, ov, bias)
  D.box(m, w / 16, h / 16, d / 16, { t, u, v, 64, 64 }, l, bias or 0, w, h, d)
  if over then D.box(m, (w + .6) / 16, (h + .6) / 16, (d + .6) / 16, { t, ou, ov, 64, 64 }, l, (bias or 0) + .01, w, h, d) end
end
local METAL = { leather = 0xA06540, gold = 0xF2D64B, chainmail = 0x9A9AA0, iron = 0xDADADA, diamond = 0x4AE0D2, netherite = 0x4B4449, copper = 0xD07A52, turtle_scute = 0x47A04A }
local Real = require("lib.real")
--- One piece of armour around a part: the game's own picture, or its colour while that is not here.
local function armour(m, kind, legs, w, h, d, u, v, grow, l, bias)
  local t = Real.art((legs and "humanoid_leggings/" or "humanoid/") .. kind)
  if t then D.box(m, (w + grow) / 16, (h + grow) / 16, (d + grow) / 16, { t, u, v, 64, 32, kind == "leather" and METAL.leather or nil }, l, bias, w, h, d) end
  return t
end
--- A whole player. L: yaw, hy, hp (head), phase, amp (running), long (limbs), lean, tilt (degrees), up (arms raised), flip (head upside down), low (sliding), slim (thin arms), wear (armour).
-- near: seen by the phone in their own hand, that many blocks away. Then px, py is where their face is, the arm that holds the phone reaches out to you, and the legs are never in the picture. rise: how far the phone looks up at them. mirror: the way you see yourself.
function D.person(t, px, py, k, L, light, alpha)
  if type(t) == "string" then if t == "me" and D.slim then L.slim = true end; t = D.tex(t) end
  if not t then return end
  local l, long, a, am = light or 1, L.long or 1, L.phase or 0, L.amp or 0
  local w, aw = L.wear or {}, L.slim and 3 or 4
  k = k * 0.94
  D.begin3d()
  local m = mul(D.identity(), L.near and rad(-(L.rise or 0)) or rad(7), 0, rad(-(L.tilt or 0))); if L.near then m = off(m, 0, -1.72, 0) end
  if L.low then m = off(m, 0, .25, 0); m = mul(m, rad(-64), 0, 0); m = off(m, 0, -.3, 0) end
  m = mul(m, rad(-(L.lean or 0)), rad(L.yaw or 0), 0)
  local leg = .75 * long
  for e = -1, 1, 2 do
    if not L.near then
    local q = off(mul(off(m, e * 2 / 16, leg, 0), sin(a) * e * .9 * am, 0, 0), 0, -leg / 2, 0)
    limb(q, 4, 12 * long, 4, t, e < 0 and 0 or 16, e < 0 and 16 or 48, l, true, 0, e < 0 and 32 or 48)
    if w.leggings and not armour(q, w.leggings, true, 4, 12, 4, 0, 16, 1, l, .03) then D.box(off(q, 0, .09, 0), .28, leg * .76, .29, METAL[w.leggings], l, .03) end
    if w.boots and not armour(q, w.boots, false, 4, 12, 4, 0, 16, 2, l, .04) then D.box(off(q, 0, -.25, 0), .31, leg * .36, .32, METAL[w.boots], l, .04) end
    end
    local r = mul(off(m, e * (4 + aw / 2) / 16, leg + .68, 0), -sin(a) * e * (L.hold and e < 0 and .05 or .9) * am + (L.up and rad(-165) or L.hold and e < 0 and rad(-L.hold) or 0), 0, e * (L.up and .15 or .04))
    r = off(r, 0, -(12 * long / 2 - 1) / 16, 0)
    limb(r, aw, 12 * long, 4, t, e < 0 and 40 or 32, e < 0 and 16 or 48, l, true, e < 0 and 40 or 48, e < 0 and 32 or 48, .02)
    if w.chestplate and not armour(r, w.chestplate, false, 4, 12, 4, 40, 16, 2, l, .07) then D.box(off(r, 0, .23, 0), .31, .36, .31, METAL[w.chestplate], l * .93, .07) end
  end
  local body = off(m, 0, leg + .375, 0)
  limb(body, 8, 12, 4, t, 16, 16, l, true, 16, 32)
  if w.leggings then armour(body, w.leggings, true, 8, 12, 4, 16, 16, 1, l, .02) end
  if w.chestplate and not armour(body, w.chestplate, false, 8, 12, 4, 16, 16, 2, l, .05) then D.box(off(m, 0, leg + .4, 0), .56, .72, .32, METAL[w.chestplate], l, .05) end
  local h = mul(off(m, 0, leg + .75, 0), rad(-(L.hp or 0)), rad(L.hy or 0), L.flip and math.pi or 0)
  local skull = off(h, 0, L.flip and -.25 or .25, 0)
  limb(skull, 8, 8, 8, t, 0, 0, l, true, 32, 0, .1)
  if w.helmet and not armour(skull, w.helmet, false, 8, 8, 8, 0, 0, 2, l, .2) then local c = METAL[w.helmet]
    D.box(off(h, 0, .44, 0), .56, .2, .56, c, l, .2); for e = -1, 1, 2 do D.box(off(h, e * .262, .2, -.02), .04, .44, .52, c, l, .15); D.box(off(h, e * .2, .17, .268), .13, .22, .03, c, l * .96, .3) end; D.box(off(h, 0, .2, -.262), .56, .44, .04, c, l) end
  D.end3d(px, py, k, L.near, alpha, L.mirror)
end
--- A villager from the waist up. The game's own pictures when they are here, otherwise our own.
function D.villager(who, px, py, k, hy, hp, talk)
  local m = mul(D.identity(), rad(7), rad((hy or 0) * .3), 0); local real = Real.art("villager/villager"); local plains, job = Real.art("villager/type/plains"), who.job and Real.art("villager/profession/" .. who.job)
  D.begin3d()
  if real then
    local function part(q, w, h, d, u, v, grow, bias)
      D.box(q, (w + grow) / 16, (h + grow) / 16, (d + grow) / 16, { real, u, v, 64, 64 }, 1, bias, w, h, d)
      if plains then D.box(q, (w + grow + .15) / 16, (h + grow + .15) / 16, (d + grow + .15) / 16, { plains, u, v, 64, 64 }, 1, bias + .01, w, h, d) end
      if job then D.box(q, (w + grow + .3) / 16, (h + grow + .3) / 16, (d + grow + .3) / 16, { job, u, v, 64, 64 }, 1, bias + .02, w, h, d) end
    end
    for e = -1, 1, 2 do part(off(m, e * 2 / 16, -.345, 0), 4, 12, 4, 0, 22, 0, -.1) end
    part(off(m, 0, .405, 0), 8, 12, 6, 16, 20, 0, 0); part(off(m, 0, .155, 0), 8, 20, 6, 0, 38, 1, .01)
    local arms = mul(off(m, 0, .59, .06), -.75, 0, 0)
    for e = -1, 1, 2 do part(off(arms, e * 6 / 16, -.125, 0), 4, 8, 4, 44, 22, 0, .12) end; part(off(arms, 0, -.25, 0), 8, 4, 4, 40, 38, 0, .16)
    local h = mul(off(m, 0, .78, 0), rad(-(hp or 0) + (talk or 0) * 5), rad(hy or 0), 0)
    part(off(h, 0, 5 / 16, 0), 8, 10, 8, 0, 0, 0, .25); part(off(h, 0, 1 / 16, 5 / 16), 2, 4, 2, 24, 0, 0, .4)
    if job then D.box(off(h, 0, 5 / 16, 0), 9.1 / 16, 11.1 / 16, 9.1 / 16, { job, 32, 0, 64, 64 }, 1, .3, 8, 10, 8) -- the hat
      if who.job == "farmer" or who.job == "fisherman" or who.job == "shepherd" then D.box(mul(off(h, 0, 6.5 / 16, 0), -math.pi / 2, 0, 0), 1, 1, 1 / 16, { job, 30, 47, 64, 64 }, 1, .32, 16, 16, 1) end end
    return D.end3d(px, py, k)
  end
  local S1, cl = 0xC49074, ({ 0x6B4A33, 0x8A2F2F, 0x3F5F8A, 0x7A5A9A, 0x4D7A45, 0xA9834A })[(who.robe or 0) + 1]
  D.box(off(m, 0, .2, 0), .5, 1.15, .375, cl)
  for e = -1, 1, 2 do D.box(off(m, e * .125, -.465, 0), .24, .18, .25, 0x4A3A30) end
  for e = -1, 1, 2 do D.box(mul(off(m, e * .36, .5, .06), -.7, 0, 0), .24, .5, .25, cl, .95) end
  D.box(mul(off(m, 0, .28, .26), -.7, 0, 0), .5, .24, .25, cl, .9, .1)
  local h = mul(off(m, 0, .78, 0), rad(-(hp or 0) + (talk or 0) * 5), rad(hy or 0), 0)
  D.box(off(h, 0, .31, 0), .5, .625, .5, S1, 1, .2)
  D.box(off(h, 0, .31, .252), .5, .625, .004, { D.tex("vface"), 0, 0, 8, 10 }, 1, .1, 8, 10, 0)
  D.box(off(h, 0, .1, .31), .125, .25, .125, 0xB07C62, 1, .3)
  D.end3d(px, py, k)
end
--- Rounds the corners of a tile that is already drawn, by painting what is around it over them.
function D.corners(x, y, w, h, r, c)
  for i = 0, 3 do local a, b = i % 2, i // 2; D.part("corner", x + a * (w - r + .6) - .3, y + b * (h - r + .6) - .3, r, r, a, b, 1 - a, 1 - b, c) end
end
--- Just the face, flat.
function D.face(t, x, y, z)
  D.part(t, x, y, z, z, 8 / 64, 8 / 64, 16 / 64, 16 / 64); D.part(t, x, y, z, z, 40 / 64, 8 / 64, 48 / 64, 16 / 64)
end
return D
