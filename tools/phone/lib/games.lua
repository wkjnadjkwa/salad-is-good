-- Snake, Merge, Hen Hop and Block Run.
local D, OS = require("lib.draw"), require("lib.os")
local max, min, abs, floor, sin, cos = math.max, math.min, math.abs, math.floor, math.sin, math.cos
local WHITE, rnd = 0xFFFFFFFF, math.random
local G = {}
function G.game(a)
  a.game, a.over, a.fresh, a.score = true, true, true, 0
  function a:opened() self.over, self.fresh, self.score = true, true, 0; self.best = OS.data.best[self.id] or 0; if self.start then self:start() end end
  function a:begin() self.over, self.fresh, self.score = false, false, 0; self:start() end
  function a:keep() if self.score > (self.best or 0) then self.best = self.score; OS.data.best[self.id] = self.best; OS.save() end end
  function a:lose() self.over = true; OS.sound("lose", .6); self:keep() end
  function a:overlay(y)
    if not self.over then return end
    D.round(26, y - 40, 108, 80, 14, 0xF2FFFFFF); D.center(self.fresh and self.name or self.win and "Out" or "Game over", 80, y - 30, 12, 0xFF15171C)
    D.center(self.fresh and "Best " .. (self.best or 0) or self.score .. " / best " .. self.best, 80, y - 12, 8.5, 0xFF5B606E); OS.pill(self.fresh and "Play" or "Again", 44, y + 6, 72, 22, OS.accent(), WHITE, function() self:begin() end)
  end
  OS.add(a); return a
end

-- Snake
local Snake = G.game({ id = "snake", name = "Snake", about = "Eat and grow", size = 18 })
local N, M = 15, 21
function Snake:on(x, y) for _, b in ipairs(self.body) do if b[1] == x and b[2] == y then return true end end end
function Snake:put() repeat self.food = { rnd(0, N - 1), rnd(0, M - 1) } until not self:on(self.food[1], self.food[2]) end
function Snake:start() self.body, self.turns, self.dir, self.time = { { 5, 10 }, { 4, 10 }, { 3, 10 } }, {}, { 1, 0 }, 0; self:put() end
function Snake:key(dx, dy) local l = self.turns[#self.turns] or self.dir; if not self.over and #self.turns < 2 and l[1] * dx + l[2] * dy == 0 then self.turns[#self.turns + 1] = { dx, dy } end end
function Snake:step()
  if self.turns[1] then self.dir = table.remove(self.turns, 1) end
  local x, y = self.body[1][1] + self.dir[1], self.body[1][2] + self.dir[2]; local eat = x == self.food[1] and y == self.food[2]; local tail = not eat and table.remove(self.body) or nil
  if x < 0 or y < 0 or x >= N or y >= M or self:on(x, y) then if tail then self.body[#self.body + 1] = tail end return self:lose() end
  table.insert(self.body, 1, { x, y }); if eat then self.score = self.score + 1; OS.sound("tick", 1.3 + min(.7, self.score * .03)); self:put() end
end
function Snake:draw(dt)
  OS.title("Snake"); D.right(tostring(self.score), 148, 27, 14, OS.accent()); local u, ox, oy = 9.75, 6.9, 52; D.round(ox - 3, oy - 3, N * u + 6, M * u + 6, 7, 0xFF22382B)
  for j = 0, M - 1 do for i = j % 2, N - 1, 2 do D.rect(ox + i * u, oy + j * u, u, u, 0xFF274132) end end
  if not self.over then self.time = self.time + dt; local w = max(.07, .16 - self.score * .002); while self.time > w and not self.over do self.time = self.time - w; self:step() end end
  if not self.fresh then D.circle(ox + (self.food[1] + .5) * u, oy + (self.food[2] + .5) * u, 4.2, 0xFFF0504F); for i, b in ipairs(self.body) do D.round(ox + b[1] * u + .4, oy + b[2] * u + .4, u - .8, u - .8, i == 1 and 3.6 or 2.4, i == 1 and 0xFFC9F27B or 0xFF8FD14F) end end
  self:overlay(150)
end

-- Merge
local Merge = G.game({ id = "merge", name = "Merge", about = "Slide, match", size = 22 })
local COL = { 0xFFEDE3D3, 0xFFE3C9A0, 0xFFE9A66B, 0xFFE8824F, 0xFFE0604A, 0xFFCF4458, 0xFFB24B8F, 0xFF7F56B8, 0xFF4F68C4, 0xFF2F8FC0, 0xFF22A594, 0xFF2FA35A }
function Merge:start() self.g = {}; for i = 0, 15 do self.g[i] = 0 end; self:put(); self:put() end
function Merge:put() local e = {}; for i = 0, 15 do if self.g[i] == 0 then e[#e + 1] = i end end; if #e > 0 then self.last = e[rnd(#e)]; self.g[self.last] = rnd(10) == 1 and 2 or 1; self.pop = 0 end end
local function slide(g, dx, dy)
  local moved, pts = false, 0
  for l = 0, 3 do
    local at, v, open = {}, {}, false
    for i = 0, 3 do local k = dx + dy > 0 and 3 - i or i; at[i + 1] = dx ~= 0 and l * 4 + k or k * 4 + l end
    for i = 1, 4 do local x = g[at[i]]; if x ~= 0 then if open and v[#v] == x then v[#v] = x + 1; pts = pts + (1 << (x + 1)); open = false else v[#v + 1] = x; open = true end end end
    for i = 1, 4 do if g[at[i]] ~= (v[i] or 0) then moved = true end; g[at[i]] = v[i] or 0 end
  end
  return moved, pts
end
function Merge:key(dx, dy)
  if self.over then return end; local ok, p = slide(self.g, dx, dy); if not ok then return end
  self.score = self.score + p; self:put(); OS.sound("tick", 1.2); self:keep()
  for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do local c = {}; for i = 0, 15 do c[i] = self.g[i] end; if slide(c, d[1], d[2]) then return end end
  self:lose()
end
function Merge:draw(dt)
  self.pop = min(1, self.pop + dt * 7); OS.title("Merge"); D.right(tostring(self.score), 148, 27, 14, OS.accent()); D.round(8, 78, 144, 144, 11, OS.hair())
  for i = 0, 15 do local x, y, v = 12.5 + i % 4 * 34.2, 82.5 + i // 4 * 34.2, self.g[i]; D.round(x, y, 31.5, 31.5, 7, OS.data.dark and 0xFF1A1D24 or 0xFFF3F4F7)
    if v > 0 then D.push(); if i == self.last then D.scaleAt(.3 + .7 * OS.ease(self.pop), x + 15.7, y + 15.7) end; D.round(x, y, 31.5, 31.5, 7, COL[min(v, 12)]); local s = tostring(1 << v); local z = #s > 3 and 9 or 13; D.center(s, x + 15.7, y + 15.7 - z / 2, z, v < 3 and 0xFF4A3F33 or WHITE); D.pop() end end
  self:overlay(150)
end

-- Hen Hop
local Hop = G.game({ id = "hop", name = "Hen Hop", about = "Flap", size = 31, dark = true })
function Hop:start() self.y, self.v, self.dist, self.pipes = 130, -95, 0, {}; for i = 0, 2 do self.pipes[i + 1] = { 200 + i * 82, 70 + rnd(0, 110), false } end end
function Hop:key(_, dy) if dy < 0 and not self.over then self.v = -112; OS.sound("tick", 1.7) end end
function Hop:draw(dt)
  D.gradient(0, 0, 160, 270, 0xFF4BA3E3, 0xFFBFE6F7)
  if not self.over then
    self.v = self.v + 330 * dt; self.y = self.y + self.v * dt; self.dist = self.dist + dt * 62
    for _, p in ipairs(self.pipes) do p[1] = p[1] - dt * 62; if p[1] < -26 then p[1], p[2], p[3] = p[1] + 246, 70 + rnd(0, 110), false end; if not p[3] and p[1] + 24 < 42 then p[3] = true; self.score = self.score + 1; OS.sound("tick", 1.2) end; if p[1] < 58 and p[1] + 24 > 44 and (self.y - 6 < p[2] - 31 or self.y + 6 > p[2] + 31) then self:lose() break end end
    if not self.over and (self.y > 256 or self.y < -20) then self:lose() end
  end
  for i = 0, 3 do D.round(170 - (i * 62 + self.dist * .25) % 230, 40 + i * 31 % 70, 34, 10, 4, 0x99FFFFFF) end
  local function pipe(x, y, h) if h > 0 then D.rect(x, y, 24, h, 0xFF7D7F86); D.rect(x + 2, y, 5, h, 0xFF9A9CA3); D.rect(x + 20, y, 4, h, 0xFF62646B) end end
  for _, p in ipairs(self.pipes) do pipe(p[1], 0, p[2] - 33); pipe(p[1], p[2] + 33, 229 - p[2]) end
  D.rect(0, 262, 160, 58, 0xFF8A5A3B); D.rect(0, 262, 160, 9, 0xFF62A844); for i = 0, 11 do D.rect(160 - (i * 15 + self.dist) % 180, 271, 6, 3, 0xFF62A844) end
  if not self.fresh then D.img("hop_bird", 41, self.y - 10, 20, 20) end
  if not self.over then D.center(tostring(self.score), 80, 34, 24, WHITE); OS.zone(0, 20, 160, 284, function() self:key(0, -1) end) end; self:overlay(150)
end

-- Block Run: a fixed, hand-built track. Each word is one step of 4 blocks: left, middle and right.
-- . empty, g gems, L fence (jump), H sign (slide), R ramp to a roof, T train, G train with gems on top
local MAP = {
  "... .g. .g. ... .L. g.g g.g ... L.L .g. .g. ...", "... T.g T.g T.. ..L g.T g.T H.T ... .R. .G. .G. .T. ... ...",
  ".H. .g. ... TLT TgT TgT T.T ... HLH .g. ... ...", "R.. G.L G.. GT. TGg .Gg .G. .TR ..G L.G ..T ... ...",
  "... HHL ..g ..g ... LHH g.. g.. ... TRT TGT TGT TTT ... ...", "g.T g.T L.T ..T .T. .Tg .TH .Tg ... T.. TL. Tg. TH. ... ...",
  "RRR GTT TGT TTG TGT GTT TTT ... ... ... LLL ggg ... HHH ggg ...", ".T. gTL gT. .TH ... R.T G.T GHT T.T TL. .gg ... LTL .T. ...",
}
local STEPS, PART = {}, {}
for i, m in ipairs(MAP) do for s in m:gmatch("%S+") do STEPS[#STEPS + 1] = s; PART[#PART + 1] = (i - 1) // 2 end end
local function at(s, l) if s < 3 or l < -1 or l > 1 then return "." end return STEPS[(s - 3) % #STEPS + 1]:sub(l + 2, l + 2) end
local function train(c) return c == "T" or c == "G" end
local function ground(l, z) local s = z // 4; local c = at(s, l); return train(c) and 2 or c == "R" and 2 * (z / 4 - s) or 0 end
G.at, G.ground, G.train = at, ground, train
local SKY = { [0] = { 0xFF5FA8F0, 0xFFCBE7FA }, { 0xFF4F9FE0, 0xFFF9E3B0 }, { 0xFF8F9BE8, 0xFFFAD6E6 }, { 0xFF2A0A0C, 0xFF8A2A18 } }
local EYE, F, HZ, FAR = 5.2, 112, 150, 50
local Run = G.game({ id = "dash", name = "Block Run", about = "Run, jump", size = 64, dark = true }); G.run = Run
function Run:start() self.taken = {}; self.lane, self.gems, self.x, self.y, self.v, self.slide, self.z, self.ph, self.bump, self.tip, self.early, self.cam, self.air = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, false; self.pts, self.paused = 0, false end
function Run:jump() self.v, self.air, self.slide, self.early = 8.6, true, 0, 0; OS.sound("tick", 1.8) end
function Run:key(dx, dy)
  if self.over then return end; if self.paused then self.paused = false return end
  if dx ~= 0 then local to = self.lane + dx; if to < -1 or to > 1 or ground(to, self.z) > self.y + .7 then self.bump = 1; OS.sound("lose", 1.2) else self.lane, self.tip = to, dx; OS.sound("tick", 1.5) end end
  if dy < 0 then if self.air then self.early = .16 else self:jump() end end
  if dy > 0 then self.slide = .62; if self.air then self.v = -14 end end
end
function Run:advance(dt)
  self.early = max(0, self.early - dt); local was, sp = self.z, min(17.5, 10.5 + self.z * .0045); self.z = was + sp * dt; self.mult = min(5, 1 + floor(self.z / 400)); self.pts = self.pts + sp * dt * self.mult; self.score = floor(self.pts) + self.gems * 5
  self.x = self.x + (self.lane * 2 - self.x) * min(1, dt * 14); self.tip = self.tip * max(0, 1 - dt * 7); self.bump = max(0, self.bump - dt * 4); self.slide = max(0, self.slide - dt); self.ph = self.ph + sp * dt
  local g = ground(self.lane, self.z); if g > self.y + .7 then self.bump = 1; return self:lose() end
  if self.air then self.v = self.v - 25 * dt; self.y = self.y + self.v * dt; if self.y <= g and self.v <= 0 then self.y, self.v, self.air = g, 0, false; if self.early > 0 then self:jump() end end
  elseif g < self.y - .3 then self.air, self.v = true, 0 else self.y = g end
  local s = self.z // 4; local c, mid = at(s, self.lane), s * 4 + 2
  if was < mid and self.z >= mid and (c == "L" and self.y < .75 or c == "H" and self.y < 1.9 and self.slide <= 0) then self.bump = 1; return self:lose() end
  if c == "g" or c == "G" then local id = floor((s * 3 + self.lane + 1) * 4 + self.z - s * 4); if abs(self.y - (c == "G" and 2 or 0)) < 1.3 and not self.taken[id] then self.taken[id] = true; self.gems = self.gems + 1; OS.sound("tick", 1.9) end end
  self.cam = self.cam + ((self.air and min(self.y, g + 1) or self.y) * .75 - self.cam) * min(1, dt * 7)
end
function Run:draw(dt)
  if self.paused then dt = 0 end; local left = self.over and 0 or dt; while left > 0 and not self.over do self:advance(min(left, .016)); left = left - .016 end
  local cz, cy = self.z - EYE, 3.5 + self.cam; local cx = self.x * .62 + sin(OS.t * 50) * self.bump * .12
  local function zone(s) return s < 3 and 0 or PART[(s - 3) % #PART + 1] end
  local function sx(x, z) return 80 + F * (x - cx) / (z - cz) end
  local function sy(y, z) return HZ + F * (cy - y) / (z - cz) end
  local s0 = floor(cz / 4); local here = zone(max(0, s0 + 2)); local sky = SKY[here]
  D.gradient(0, 0, 160, HZ, sky[1], sky[2]); D.rect(0, HZ - 1, 160, 320 - HZ, sky[2])
  local function fog(z, l) return D.grey(l or 1, min(1, (FAR - (z - cz)) / 14)) end
  local function near(z) return max(z, cz + .8) end
  -- ground first, far to near
  for s = s0 + 12, s0, -1 do local za, zb = near(s * 4), s * 4 + 4; if zb - cz > .9 then
    D.floor("run_ground" .. zone(max(0, s)), sy(0, zb), sx(-11, zb), sx(11, zb), sy(0, za), sx(-11, za), sx(11, za), 0, (zb - za) / 4, fog(zb), max(1, min(60, floor((sy(0, za) - sy(0, zb)) * 1.1)))) end end
  local function front(t, x0, x1, y0, y1, z, l) if z - cz > .8 then D.img(t, sx(x0, z), sy(y1, z), sx(x1, z) - sx(x0, z), sy(y0, z) - sy(y1, z), fog(z, l)) end end
  -- the side of a box that faces the middle of the screen
  local function side(t, x0, x1, y0, y1, z0, z1, l)
    local za = near(z0); local u = (za - z0) / (z1 - z0); if z1 <= za then return end
    if cx < x0 then D.wall(t, sx(x0, z1), sy(y1, z1), sy(y0, z1), sx(x0, za), sy(y1, za), sy(y0, za), 1, u, fog(za, l), max(1, min(36, floor((sx(x0, za) - sx(x0, z1)) / 1.3)))) end
    if cx > x1 then D.wall(t, sx(x1, za), sy(y1, za), sy(y0, za), sx(x1, z1), sy(y1, z1), sy(y0, z1), u, 1, fog(za, l), max(1, min(36, floor((sx(x1, z1) - sx(x1, za)) / 1.3)))) end
  end
  local function roof(t, x0, x1, y, z0, z1, y0) local za = near(z0); y0 = y0 or y; if z1 > za then D.floor(t, sy(y, z1), sx(x0, z1), sx(x1, z1), sy(y0, za), sx(x0, za), sx(x1, za), 0, 1, fog(za)) end end
  local function scenery(s, e)
    local k, z, p = zone(max(0, s)), s * 4, (s * 7 + e * 3 + s // 5) % 6
    if s % 2 == 0 and p < 4 then local h = 3 + p % 3; local x0, x1 = e < 0 and -9 or 5, e < 0 and -5 or 9; side("run_house" .. k, x0, x1, 0, h, z, z + 6, .8); front("run_house" .. k, x0, x1, 0, h, z)
    elseif s % 2 == 0 then local x = e * 5.5 - .5; side("run_trunk" .. k, x, x + 1, 0, 3, z + 1, z + 2, .7); front("run_trunk" .. k, x, x + 1, 0, 3, z + 1, .85); side("run_leaf" .. k, x - 1, x + 2, 3, 5, z, z + 3, .75); front("run_leaf" .. k, x - 1, x + 2, 3, 5, z, .95); front("run_leaf" .. k, x, x + 1, 5, 6, z + 1, .95)
    elseif p % 2 == 0 then local x = e * 3.6; front("run_trunk" .. k, x - .15, x + .15, 0, 3, z + 2, .8); if z + 2 - cz > .9 then local X, Y, u = sx(x, z + 2), sy(3.3, z + 2), F / (z + 2 - cz); D.circle(X, Y, u * .7, 0x40FFE08A); D.rect(X - u * .3, Y - u * .3, u * .6, u * .6, 0xFFFFE9A8) end end
  end
  local function lane(s, l)
    local c, z, x, k = at(s, l), s * 4, l * 2, zone(max(0, s))
    if train(c) then
      local box = (l == 1) ~= (k % 2 == 1) and l ~= 0; side((box and "run_boxside" or "run_side") .. k, x - .9, x + .9, .15, 2, z, z + 4, .82); roof(box and "run_boxside" .. k or "run_top", x - .9, x + .9, 2, z, z + 4); if not train(at(s - 1, l)) then front((box and "run_boxfront" or "run_front") .. k, x - .9, x + .9, .15, 2, z) end
    elseif c == "R" then
      for i = 7, 0, -1 do front("run_ramp", x - .9, x + .9, 0, .25 * (i + 1), z + i * .5, .7); roof("run_ramp", x - .9, x + .9, .25 * (i + 1), z + i * .5, z + i * .5 + .5) end
    elseif c == "L" then front("run_low", x - .9, x + .9, 0, .8, z + 2) elseif c == "H" then front("run_high", x - .95, x + .95, 0, 2.5, z + 2) end
    if c == "g" or c == "G" then for i = 3, 0, -1 do local q = z + i + .5; if not self.taken[(s * 3 + l + 1) * 4 + i] and q - cz > .8 then local u, y = F / (q - cz), (c == "G" and 2.55 or .55) + .08 * sin(OS.t * 6 + i); local w = .3 * max(.15, abs(cos(OS.t * 3.8 + i * .5))) * u; D.img("ingot", sx(x, q) - w, sy(y, q) - .32 * u, w * 2, .64 * u, fog(q)) end end end
  end
  local me = false
  local function hero()
    me = true; if self.fresh then return end
    local u, px, low = F / EYE, sx(self.x, self.z), self.slide > 0; local fl = ground(self.lane, self.z)
    D.round(px - .42 * u, sy(fl, self.z) - .1 * u, .84 * u, .22 * u, .11 * u, 0x59000000)
    D.person("me", px, sy(self.y, self.z), u, { yaw = 180 - self.tip * 28, phase = self.ph * 1.5, amp = self.over and 0 or self.air and .55 or 1, tilt = self.over and 75 or self.tip * 9, lean = 8, low = low and not self.over })
  end
  local cl = max(-1, min(1, floor(cx / 2 + .5))); local order = cl == 0 and { -1, 1, 0 } or cl < 0 and { 1, 0, -1 } or { -1, 0, 1 }
  for s = s0 + 11, s0, -1 do
    scenery(s, -1); scenery(s, 1)
    -- when you are inside this step, things in its far half go behind you
    for _, l in ipairs(order) do
      if not me and l == self.lane and self.z // 4 == s and (at(s, l) == "L" or at(s, l) == "H") and self.z > s * 4 + 2 then hero() end
      lane(s, l)
    end
    if not me and self.z // 4 >= s then hero() end
  end
  -- the bar along the top: stop, points, gold, and how much everything counts
  D.rect(6, 22, 148, 18, 0xE61A1D26); local function cell(x, w) D.rect(x, 24, w, 14, 0xFF343A48); D.rect(x + 1, 25, w - 2, 12, 0xFF10131A) end
  cell(8, 18); cell(28, 56); cell(86, 44); cell(132, 20); local Y = 0xFFFFD84A
  if self.paused then D.line(14.5, 27, 14.5, 35, 1.6, Y); D.line(14.5, 27, 20.5, 31, 1.6, Y); D.line(14.5, 35, 20.5, 31, 1.6, Y) else D.rect(13.5, 27.5, 2.4, 7, Y); D.rect(18, 27.5, 2.4, 7, Y) end
  D.center(string.format("%06d", self.score), 56, 27, 8.5, Y); D.img("ingot", 90, 27, 8, 8); D.right(tostring(self.gems), 126, 27, 8.5, Y); D.center("x" .. (self.mult or 1), 142, 27, 8.5, Y)
  if not self.over then OS.zone(4, 18, 26, 24, function() self.paused = not self.paused end) end
  if self.paused and not self.over then D.rect(0, 40, 160, 280, 0x80000000); OS.pill("Resume", 44, 150, 72, 24, 0xFF25B561, WHITE, function() self.paused = false end) end
  self:overlay(150)
end
return G
