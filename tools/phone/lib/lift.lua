-- Deep Lift. Fifteen floors down. Some of them are people.
local D, OS, G = require("lib.draw"), require("lib.os"), require("lib.games")
local max, min, abs, floor, sin, cos, pi = math.max, math.min, math.abs, math.floor, math.sin, math.cos, math.pi
local WHITE, rnd = 0xFFFFFFFF, math.random
local STOPS, SHUT = 15, 1.25
local LONG, GRIN, LEGS, HEAP, STILL = 0, 1, 2, 3, 4
local Lift = G.game({ id = "lift", name = "Deep Lift", about = "Horror", size = 55, dark = true }); G.lift = Lift

-- ---- monsters: boxes on joints ----
local BLACK, BONE, FLESH, RED, SKIN, MUD = 0xFF1A1A20, 0xFFD6D3C6, 0xFF7A0A0E, 0xFFA02422, 0xFFCF9B86, 0xFF7A5646
local mul, off = D.mul, D.off
local function thing(kind, px, py, k, persp, p, t, n, l)
  D.begin3d()
  local m, st = mul(D.identity(), .06, 0, 0), {}
  local function push(x, y, z) st[#st + 1] = m; m = off(m, x, y, z) end
  local function pop() m = table.remove(st) end
  local function turn(x, y, z) m = mul(m, x, y, z) end
  local function b(c, w, h, d, x, y, z, glow) D.box(off(m, x, y, z), w, h, d, c, glow or l, glow and .06 or 0) end
  local function eye(c, w, x, y, z) b(0xFF08080A, w, w * 1.15, .03, x, y, z, 1); D.box(off(m, x, y, z + .02), w * .38, w * .38, .03, c, 1.6, .1) end
  local function teeth(w, d, up) local q = max(3, floor(w / .1 + .5)); for i = 0, q - 1 do local a = .11 + (i * 7 % 5) * .02; b(BONE, .055, a, .05, (i + .5) / q * w - w / 2, up and -a / 2 or a / 2, d, 1) end end
  if kind == LONG then
    for e = -1, 1, 2 do local q = sin(p * .55 + e); push(e * .14, 1.45, 0); turn(q * .6, 0, 0); b(BLACK, .12, .75, .12, 0, -.37, 0); push(0, -.74, 0); turn(max(0, -q) * .9, 0, 0); b(BLACK, .1, .74, .1, 0, -.36, 0); pop(); pop() end
    push(0, 1.45, 0); turn(.42, 0, 0); b(BLACK, .42, 1, .2, 0, .5, 0)
    for e = -1, 1, 2 do push(e * .27, .95, 0); turn(-.5 - n + sin(p * .55 + e * 3) * .25, 0, 0); b(BLACK, .09, .95, .09, 0, -.46, 0); push(0, -.92, 0); turn(-.3 * n, 0, 0); b(BLACK, .08, .9, .08, 0, -.44, 0); for i = -1, 1 do b(BONE, .03, .3, .03, i * .045, -1, .02) end; pop(); pop() end
    push(0, 1.02, .08); turn(-.45, 0, sin(t * 1.3) * .25 + (sin(t * 23) > .97 and .7 or 0)); b(BONE, .3, .44, .28, 0, .2, .05); for e = -1, 1, 2 do eye(WHITE, .1, e * .075, .27, .2) end; b(0xFF08080A, .2, .05 + n * .25, .03, 0, .08 - n * .1, .2, 1); pop(); pop()
  elseif kind == GRIN then
    turn(0, 0, sin(p) * .07); local o = .05 + abs(sin(t * 3)) * .06 + n * .42
    for e = -1, 1, 2 do push(e * .35, .75, 0); turn(sin(p + e * 1.57) * .6, 0, 0); b(FLESH, .2, .75, .22, 0, -.37, 0); pop() end
    push(0, 1.15, -.35); push(0, 0, 0); turn(o, 0, 0); b(FLESH, 1.15, .46, .75, 0, -.23, .38); teeth(1.15, .78, false); pop()
    push(0, -.05, .2); turn(.2 + sin(t * 8) * .14, 0, 0); b(RED, .3, .08, .9, 0, 0, .4); pop()
    push(0, 0, 0); turn(-o, 0, 0); b(FLESH, 1.25, 1.1, .8, 0, .55, .38); teeth(1.15, .8, true); for i = 0, 6 do local x, y = (i * 37 % 100) / 100 - .5, .42 + (i * 53 % 30) / 75; b(WHITE, .12, .12, .03, x, y, .82, 1); D.box(off(m, x + .01, y, .85), .05, .06, .03, 0xFF08080A, 1, .1) end; pop()
    for e = -1, 1, 2 do push(e * .62, .1, .3); turn(sin(t * 16 + e) * .2, 0, 0); b(FLESH, .14, .14, .7, 0, 0, .3); for i = -1, 1 do b(BONE, .03, .03, .24, i * .05, 0, .75) end; pop() end; pop()
  elseif kind == LEGS then
    push(0, 2.5, 0); b(0xFF3A2618, .6, .34, .9, 0, 0, 0); b(0xFF3A2618, .44, .26, .5, 0, .02, -.65)
    for e = -1, 1, 2 do for i = 0, 3 do local q = p * 1.9 + i * 1.7 + (e > 0 and pi or 0); push(e * .28, 0, .36 - i * .24); turn(0, sin(q) * .45 - e * (i - 1.5) * .28, e * (.35 + max(0, cos(q)) * .3)); b(SKIN, .62, .07, .07, e * .3, 0, 0); b(SKIN, .07, .4, .07, e * .6, .14, 0); pop() end end
    push(0, -.1, .5); turn(0, sin(t * 6) * .15, sin(t * 17) > .95 and .9 or 0); b(SKIN, .42, .42, .4, 0, -.2, .1); for _, c in ipairs({ { -.11, -.27 }, { .11, -.27 }, { -.14, -.12 }, { .14, -.12 }, { 0, -.33 }, { 0, -.18 } }) do eye(0xFFFF2A1A, .085, c[1], c[2], .31) end
    push(0, 0, .3); turn(n * .5, 0, 0); teeth(.3, .02, true); pop(); pop(); pop()
  elseif kind == HEAP then
    push(0, abs(sin(p)) * .07, 0); turn(0, 0, sin(p * .5) * .09); b(MUD, 1.05, .85, .7, 0, .75, 0); b(MUD, .75, .6, .6, .08, 1.35, 0); for i = 0, 2 do b(MUD, .2, .45, .22, (i - 1) * .35, .2, sin(p + i * 2) * .22) end
    local c = { SKIN, 0xFFC4AD78, 0xFF7E5E3E }
    for i = 0, 8 do local a = i / 9 * 2 * pi; push(cos(a) * .5, .75 + sin(a) * .5, .15); turn(-sin(a) * .9 * (1 - n * .6) + sin(t * 5 + i) * .25, cos(a) * .9 * (1 - n * .6) + sin(t * 4 + i * 2) * .25, 0); b(c[i % 3 + 1], .14, .14, .7, 0, 0, .33); pop() end
    for i, h in ipairs({ { -.45, 1.35 }, { .42, 1.6 }, { 0, 1.85 }, { .55, .95 }, { -.2, 1 } }) do push(h[1], h[2], .36); turn(0, sin(t * (.7 + i * .3) + i) * .5, (i - 1) * 1.3); b(c[(i - 1) % 3 + 1], .38, .38, .38, 0, .1, 0); for e = -1, 1, 2 do b(0xFF08080A, .1, .14, .03, e * .09, .14, .2, 1) end; b(0xFF3A0A0A, .18, .06, .03, 0, -.02, .2, 1); pop() end; pop()
  else
    b(0xFFDADADA, .62, 1.15, .42, 0, .57, 0); b(0xFFDADADA, .5, .5, .3, 0, 1.3, 0); for e = -1, 1, 2 do push(e * .3, 1.48, 0); turn(-2.5 + n * .95, 0, -e * .3 * (1 - n)); b(BONE, .11, .62, .11, 0, -.3, 0); pop() end
    push(0, 1.56, 0); turn(0, 0, n * .35); b(BLACK, .46, .5, .3, 0, .24, -.1); b(BONE, .4, .44, .38, 0, .2, 0); for e = -1, 1, 2 do b(BLACK, .07, .85, .1, e * .19, -.02, .15); eye(WHITE, .11, e * .095, .24, .2) end; b(0xFF08080A, .15, .06 + n * .25, .03, 0, .08 - n * .1, .2, 1); pop()
  end
  D.end3d(px, py, k, persp)
end

-- ---- who comes down the hall ----
function Lift:start()
  self.stop, self.hearts, self.saved, self.door, self.wait, self.t, self.clock = -1, 3, 0, 0, 1.1, 0, 0; self.walk, self.crowd = {}, {}
  self.open, self.closing, self.bang, self.hold, self.win, self.peek, self.by, self.target = false, false, false, false, false, nil, nil, nil
  self.marks, self.event, self.thumps, self.fear, self.scare, self.next, self.kick, self.shake, self.calm, self.zk, self.pull, self.hits = 0, 9, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
end
function Lift:pace() return 5.5 + min(10, self.stop) * .29 end
local function who() return rnd(8) == 1 and "me" or "skin" .. rnd(0, 23) end
function Lift:put(tell, x, z) local w = { who = who(), tell = tell, x = x, x0 = x, z = z, v = self:pace(), ph = rnd() * 6, amp = 0, wait = 1.15, k = tell > 0 and 1 or 0, tm = 0, fell = 0, trip = tell == 0 and rnd(6) == 1 and 7 + rnd() * 6 or 0 }; self.walk[#self.walk + 1] = w; return w end
function Lift:beast(kind, z) local w = self:put(99, 0, z); w.kind, w.wait = kind, .8; if kind == LEGS then w.v = w.v * 1.2 elseif kind == HEAP then w.v = w.v * .9 end return w end
--- Looks like anybody, until it is close.
function Lift:mimic(x, z) local w = self:put(rnd(9), x, z); w.k, w.late, w.turn = 0, true, 8.5 + rnd() * 3.5; w.into = rnd() < min(.7, .12 + self.stop * .06) and rnd(0, 3) or nil; return w end
function Lift:crew(n, z) local x = { -.75, .7, -.1, .5 }; for i = 1, n do self:put(0, n == 1 and 0 or x[i], z + (i - 1) * 1.15).wait = 1.08 + i * .12 end end
function Lift:behind(z) local w = rnd() < .72 and self:mimic(0, z) or rnd(2) == 1 and self:beast(rnd(0, 3), z) or self:put(rnd(9), 0, z); w.wait = 1.3 end
function Lift:cast()
  local r, gap, s = rnd(), self:pace() * (2.2 - self.stop * .035), self.stop
  if s == 0 then self:crew(1, 20) elseif s == 1 then local w = self:mimic(0, 20); w.turn, w.wait = 12, 1.5 elseif s == 2 then self:crew(3, 20) elseif s == 3 then self:crew(1, 14); self:behind(14 + gap) elseif s == 4 then self:beast(GRIN, 20)
  elseif r < .1 then self:crew(1, 20) elseif r < .24 then self:crew(rnd(2, 4), 20) elseif r < .44 then local k = rnd(3); self:crew(k, 14); self:behind(14 + (k - 1) * 1.15 + gap)
  elseif r < .72 then local w = rnd(4) > 1 and self:mimic(0, 20) or self:put(rnd(9), 0, 20); w.wait = .7 + rnd() * 1.1 elseif r < .88 then self:beast(rnd(0, 3), 20) elseif r < .95 then local a = self:mimic(-.55, 20); self:mimic(.6, 21).turn = a.turn + 1 end
end
function Lift:first(bad) local f; for _, w in ipairs(self.walk) do if not w.inside and (w.tell > 0) == bad and (not f or w.z < f.z) then f = w end end return f end
function Lift:arrive()
  self.stop = self.stop + 1; if self.stop >= STOPS then self.win, self.score, self.over = true, self.saved, true; OS.sound("done"); return self:keep() end
  self.walk = {}; self:cast(); self.peek = self.stop > 3 and rnd(5) < 3 and { who = who(), e = rnd(2) == 1 and 1 or -1, z = 6 + rnd() * 5, t = 0 } or nil; self.open, self.closing, self.bang, self.t, self.calm = true, false, false, 0, 0; OS.sound("hangup", .5); OS.sound("dial", .6)
end
function Lift:ride() self.open, self.closing, self.bang, self.hold, self.target = false, false, false, false, nil; self.event = self.stop > 2 and rnd(0, 7) or 9; self.wait, self.thumps = self.event < 3 and 4.2 or 1.5, 0 end
function Lift:hurt() self.hearts = self.hearts - 1; if self.hearts <= 0 then self.score = self.saved; self:lose() else OS.sound("hangup", .5) end end
function Lift:shutDoors()
  if self.over or self.scare > 0 then return end
  if self.bang then if self.hold then self.door = max(0, self.door - .075); self.pull = 1; OS.sound("tick", .5) end return end
  if self.open and not self.closing then self.closing, self.pull = true, 1; OS.sound("hangup", .5) end
end
function Lift:key() self:shutDoors() end
function Lift:shutDone()
  self.closing, self.open, self.door, self.shake = false, false, 0, .35; OS.sound("knock", .5); local b, h = self:first(true), self:first(false)
  if h and (not b or h.z < b.z) then self:hurt() end; if self.over then return end
  local a = b or h; self.target = a; if not a then return self:ride() end
  self.bang, self.t, self.hits, self.next = true, 0, 0, 0; self.most = a.tell > 0 and 6 + rnd(0, 3) or 4; self.hold = a.tell > 0 and self.stop > 3 and rnd() < .6
end
local function change(self, w, dt)
  if not w.late or w.k >= 1 or w.z > w.turn then return true end
  if w.k == 0 then OS.sound("crack", .6); self.shake = .15 end
  local was = w.tm; w.tm = was + dt; w.k = w.tm < .95 and w.tm / .95 * .75 + .001 or min(1, w.k + dt * .9)
  if w.tm < .95 and floor(w.tm * 8) ~= floor(was * 8) then OS.sound("crack", .5 + rnd() * .7) end
  if w.into and not w.kind and w.k > .45 then w.kind, w.tell = w.into, 99; if w.kind == LEGS then w.v = w.v * 1.15 end; OS.sound("roar", .6) end
  return w.tm >= .95
end
local function run(self, w, dt, stopAt)
  local v = w.v * (w.tell > 0 and w.z < 11 and 1.3 or 1)
  if w.wait > 0 then w.wait = w.wait - dt; v = 0; if w.wait <= 0 and w.tell > 0 and not w.late then OS.sound("roar", .8) end end
  if w.wait <= 0 and not change(self, w, dt) then v = 0 end
  if w.trip > 0 and w.z < w.trip then w.fell = w.fell + dt; if w.fell < .5 then v = 0 else w.trip = 0 end end
  if w.z - v * dt < stopAt then v = 0; w.there = true end
  w.z = w.z - v * dt; w.x = w.x + ((w.z < 4.5 and w.x0 * .35 or w.x0) - w.x) * min(1, dt * 3)
  local was = w.ph; w.ph = was + v * dt * 2.35; w.amp = w.amp + ((v > 0 and 1 or 0) - w.amp) * min(1, dt * 6); if v > 0 and floor(was / pi) ~= floor(w.ph / pi) then OS.sound("step", w.tell > 0 and .6 or 1) end
end
function Lift:caught(w) self.by, w.k, self.scare = w, 1, 1.5; self.closing, self.hold, self.bang, self.open = false, false, false, false; OS.sound("scream", .6) end
function Lift:advance(dt)
  self.pull = max(0, self.pull - dt * 2); self.shake = max(0, self.shake - dt); self.kick = max(0, self.kick - dt * 6)
  if self.scare > 0 then self.scare = self.scare - dt; if self.scare <= 0 then self.walk = {}; self.door = 0; self:ride(); self:hurt() end return end
  self.t = self.t + dt; if self.peek then self.peek.t = self.peek.t + dt; if self.peek.t > 3.2 then self.peek = nil end end
  if self.open then
    if self.closing then self.door = self.door - dt / SHUT; if self.door <= 0 then return self:shutDone() end else self.door = min(1, self.door + dt / 1.15) end
    local all = #self.walk > 0
    for _, w in ipairs(self.walk) do
      if not w.inside and self.t >= .5 then
        run(self, w, dt, self.door < (w.tell > 0 and .4 or .42) and .5 or -9)
        if w.z < -.35 then if w.tell > 0 then return self:caught(w) end; w.inside = true; self.saved = self.saved + 1; self.score = self.saved; self.crowd[#self.crowd + 1] = w.who end
      end
      all = all and w.inside
    end
    if all and not self.closing then self.calm = self.calm + dt; if self.calm > 1.2 then self.calm = 0; self:shutDoors() end else self.calm = 0 end
    if #self.walk == 0 and not self.closing and self.t > 4.6 then local w = self:beast(GRIN, 20); w.wait, w.v = 0, 12; OS.sound("roar", .5) end
    return
  end
  if not self.bang then
    self.door = max(0, self.door - dt); self.wait = self.wait - dt
    if self.event == 0 and self.wait < 3.4 - self.thumps * .42 and self.thumps < 7 then self.thumps = self.thumps + 1; self.shake = .1; OS.sound("knock", .4) end
    if self.event == 1 and self.wait < 1.6 then self.event, self.marks, self.kick, self.shake = 9, self.marks + 2, 1, .4; OS.sound("knock", .5); OS.sound("crack", .5) end
    if self.wait <= 0 then self:arrive() end return
  end
  local a = self.target
  for _, w in ipairs(self.walk) do if not w.inside then run(self, w, dt, w ~= a and 2 or w.kind == LONG and 1.55 or w.kind and 1 or .45) end end
  if a.there then
    a.x0 = (self.hits % 2 == 0 and -1 or 1) * (a.kind and .3 or 1.2); a.x = a.x + (a.x0 * .35 - a.x) * min(1, dt * 9); self.next = self.next - dt
    if self.next < 0 and self.hits < self.most then self.hits = self.hits + 1; self.next = a.tell > 0 and .2 + rnd() * .28 or .42; self.kick, self.shake, self.marks = 1, .3, self.marks + 1; OS.sound("knock", .6 + rnd() * .3); if a.tell > 0 and self.hits % 3 == 1 then OS.sound("roar", .6) end; if self.hold then self.door = self.door + .145 end end
    if self.hold and self.door > .52 then return self:caught(a) end
  end
  if self.hits >= self.most and self.next < -.35 or self.t > 7 then self.door = 0; self:ride() end
end

-- ---- drawing ----
local function dice(seed) return function() seed = (seed * 1103515245 + 12345) % 2147483648; return (seed >> 8) % 10000 / 10000 end end
local CZ, EYE, HZ, FX = -2.2, 1.62, 140, 150
local function sx(x, z) return 80 + FX * x / (z - CZ) end
local function sy(y, z) return HZ + FX * (EYE - y) / (z - CZ) end
local function unit(z) return FX / (z - CZ) end
local function look(tell, k, ph, amp, tw)
  local flip = tell == 4 and k > .6
  return { hy = (tell == 1 and 180 * k or 0) + tw * 50, phase = ph, amp = tell == 8 and amp * (1 - k) or amp, long = (tell == 2 and 1 + .45 * k or 1) + tw * .08, flip = flip, lean = tell == 9 and 70 * k or 9 * amp, tilt = (tell == 6 and 26 * k or 0) + tw * 14, up = tell == 7 and k > .45 }
end
function Lift:gore(l)
  local q = dice(self.stop * 77 + 5); local red, dark = D.lit(0xFF8A0B10, l), D.lit(0xFF4A0609, l)
  for _ = 1, min(9, self.stop) do
    local z, wall, size, x, y = 1 + q() * 11, q() > .6, .8 + q() * .7, q() * 3 - 1.5, .7 + q() * 1.3; local e = q() < .5 and -2 or 2
    for i = 1, 15 do local a, d, w = q() * 6.28, (i < 7 and .16 or .5) * q() * size, (i < 7 and .34 or .1 + q() * .1) * size; local u, v, c = cos(a) * d, sin(a) * d, i % 3 == 0 and dark or red; local z0 = z + v
      if wall then local xa, xb = sx(e, z0 - w / 2), sx(e, z0 + w / 2); D.rect(min(xa, xb), sy(y + u + w / 2, z0), abs(xa - xb), w * unit(z0), c) else local ya = sy(0, z0 + w / 2); D.rect(sx(x + u - w / 2, z0), ya, w * unit(z0), sy(0, z0 - w / 2) - ya, c) end end
  end
  if self.stop > 2 and self.stop % 2 == 0 then local x = q() - .5; for i = 33, 0, -1 do local z = 1 + i * .25; for e = -1, 1, 2 do if q() > .25 then D.rect(sx(x + e * .16 + sin(i * .2) * .12, z), sy(0, z + .25), .13 * unit(z), sy(0, z) - sy(0, z + .25) + .2, red) end end end end
end
function Lift:body(w, dark)
  local u, g, x = unit(w.z), sy(0, w.z), sx(w.x, w.z); local l = (dark and .35 or 1) * max(.12, min(1, 1.1 - w.z / 22)); local n = max(0, min(1, 1 - (w.z - .5) / 6))
  if w.kind then local s = (w.late and min(1.05, .5 + (w.k - .4) * .9) or 1) * (w.kind == LONG and .78 or 1); local drop = w.kind == LEGS and max(0, min(1, (9 - w.z) / 6)) * 1.15 or 0; D.round(x - .5 * u, g - .1 * u, u, .24 * u, .12 * u, 0x8C000000); thing(w.kind, x, g + (w.kind == LEGS and (drop - (1 - s) * 2.6) * u or 0), u * s, (w.z - CZ) / s, w.ph, OS.t, n, l) return end
  local tw, k = w.late and w.tm > 0 and w.tm < .95 and sin(w.tm * 41) or 0, w.tell == 0 and 0 or w.k
  if not (w.tell == 3 and k > .45) then D.round(x - .42 * u, g - .1 * u, .84 * u, .22 * u, .11 * u, 0x8C000000) end
  D.person(w.who, x, g - (abs(sin(w.ph)) * .07 * w.amp + (w.tell == 5 and .35 * k or 0)) * u, u, look(w.tell, k, w.ph * 1.5, w.amp * 1.1, tw), l)
end
local DIG = { [0] = "111101101101111", "010110010010111", "111001111100111", "111001111001111", "101101111001001", "111100111001111", "111100111101111", "111001001001001", "111101111101111", "111101111001111" }
function Lift:draw(dt)
  local left = self.over and 0 or dt; while left > 0 and not self.over do self:advance(min(left, .02)); left = left - .02 end
  local a = OS.t; local held = not self.over and OS.held(112, 262, 44, 40); local riding = not self.open and not self.bang and self.scare <= 0
  D.rect(0, 0, 160, 320, 0xFF0B0A0C); self.zk = self.zk + ((held and not riding and 1 or 0) - self.zk) * .25
  if self.over and self.win and not self.fresh then
    D.img("lobby", 0, 0, 160, 320); for i = #self.crowd, 1, -1 do local e, z = i % 2 == 0 and -1 or 1, 3.2 + (i - 1) // 2 * 1.25; local u = 80 / (z + 1); if z < 17 then D.person(self.crowd[i], 80 + e * 1.75 * u, 150 + (1.9 - abs(sin(a * 5 + i)) * .22) * u, u, { yaw = -e * 40, phase = a * 16, amp = .5 }) end end
    for i = 0, 25 do D.rect((i * 47 + sin(a + i) * 9) % 160, (i * 61 + a * 55) % 250 + 20, 2.2, 2.2, ({ 0xFFFFD257, 0xFF5CE0C0, 0xFFF26D8F, 0xFF6EA8F5 })[i % 4 + 1]) end
  elseif held and riding and #self.crowd > 0 then
    D.img("inside", 0, 0, 160, 320); local n = min(15, #self.crowd); for i = 0, n - 1 do local r, c = i // 5, i % 5; local z = 3.2 - r * 1.1; local u = 75 / (z + 2.5); local f = min(4, n - 1 - r * 5) / 2; D.person(self.crowd[#self.crowd - i], 80 + (c - f) * .85 * u, 150 + 1.6 * u, u, {}) end
  else
    D.push(); D.move(sin(a * 67) * self.shake * 9, sin(a * 83) * self.shake * 7); D.scaleAt(1 + self.zk * 2, 80, HZ)
    local hall, dark = max(0, self.stop) // 3 % 4, self.stop > 2 and self.stop % 3 == 1 and sin(a * 3) + sin(a * 7.3) < -.4
    if self.door > 0 or self.bang then
      D.part("hall" .. hall, 10, 112, 140, 140, 0, 0, 1, 1, D.grey(dark and .35 or 1)); self:gore(dark and .35 or .9)
      if self.stop > 6 and self.door > .5 then for i = 0, self.stop - 6 do if sin(a * .9 + i * 2.3) > -.2 then local x, y = sx((i * 37 % 34) / 10 - 1.7, 22), sy(.5 + i * 53 % 20 / 10, 22); D.rect(x - 1.1, y, .8, .8, 0xE6FFE9C0); D.rect(x + .5, y, .8, .8, 0xE6FFE9C0) end end end
      local o = {}; if not self.fresh and self.scare <= 0 then for _, w in ipairs(self.walk) do if not w.inside then o[#o + 1] = w end end end
      local p = self.peek; if p and p.t > .8 and self.door > .4 then o[#o + 1] = { z = p.z, peek = true } end
      table.sort(o, function(x, y) return x.z > y.z end)
      for _, w in ipairs(o) do if w.peek then
          local out = min(1, (p.t - .8) * 4, (3.2 - p.t) * 4); local x0 = sx(-2, p.z); D.clip(x0, 0, sx(2, p.z) - x0, 320); D.person(p.who, sx(p.e * (2.5 - .95 * out), p.z), sy(0, p.z), unit(p.z), { yaw = -p.e * 20, tilt = -p.e * 14 }, .5); D.unclip()
        elseif w.z > .1 then self:body(w, dark) end end
    end
    -- doors swing on their outer edges, toward the hall
    local swing = self.bang and not self.hold and self.kick * .08 or self.door; local r = swing * pi / 2 * .96; local jolt = sin(a * 62) * self.kick * .8
    local zz = max(-.9, 0) + sin(r) * .95; local xe = 1 - cos(r); local top, bot = sy(2, 0), sy(0, 0); local t2, b2, x2 = sy(2, zz), sy(0, zz), FX / (zz - CZ) * (xe); local lt = D.grey(.95 - swing * .35)
    D.wall("leaf0", 12 + 0, top + jolt, bot + jolt, max(12.3, 80 - x2), t2 + jolt, b2 + jolt, 0, 1, lt, 8); D.wall("leaf1", min(147.7, 80 + x2), t2 + jolt, b2 + jolt, 148, top + jolt, bot + jolt, 0, 1, lt, 8)
    if swing < .3 then local q = dice(9); for _ = 1, min(16, self.marks) do local x, y, s, c = 18 + q() * 112, 132 + q() * 84, 62, 0xFF7A0A0E; for _, k in ipairs({ { 0, 0, .12, .1 }, { 0, -.09, .022, .09 }, { .033, -.11, .022, .11 }, { .066, -.1, .022, .1 }, { .098, -.07, .022, .07 }, { -.04, .04, .04, .022 }, { .03, .1, .016, .12 } }) do D.rect(x + k[1] * s, y + k[2] * s, k[3] * s, k[4] * s, c) end end end
    D.img("front", 0, 0, 160, 320); D.rect(0, 320, 160, 40, 0xFF2A2A2C)
    local n = tostring((self.fresh or self.stop < 0) and STOPS or max(1, STOPS - self.stop)); local q = 8; local lx = 80 - (#n * 4 - 1) * q / 2
    D.rect(lx - 8, 52, (#n * 4 - 1) * q + 16, 5 * q + 14, 0xFF0A0A0C); for i = 1, #n do local g = DIG[tonumber(n:sub(i, i))]; for k = 0, 14 do if g:sub(k + 1, k + 1) == "1" then D.rect(lx + ((i - 1) * 4 + k % 3) * q, 59 + k // 3 * q, q - .6, q - .6, dark and 0xFF7A1A14 or 0xFFFF5A3C) end end end
    D.pop()
    local near = 99; for _, w in ipairs(self.walk) do if not w.inside then near = min(near, w.z) end end
    self.fear = self.fear + ((self.bang and .8 or self.open and max(0, 1 - max(0, near) / 10) or 0) - self.fear) * .1; local edge = floor(150 + self.fear * 90) << 24 | floor(self.fear * 40) << 16
    D.gradient(0, 0, 160, 60 + self.fear * 50, edge, 0); D.gradient(0, 250 - self.fear * 40, 160, 70 + self.fear * 40, 0, edge); if self.stop > 9 then D.rect(0, 0, 160, 320, 0x22C00000) end
  end
  for i = 0, 2 do D.circle(17 + i * 11, 30, 4, i < self.hearts and not self.fresh and 0xFFE5484D or 0xFF3A3F4B) end
  if not self.over and self.scare <= 0 then
    local b, hot = OS.held(14, 262, 92, 40), self.hold and self.door > .1 and floor(a * 9) % 2 == 0
    D.round(14, 264, 92, 38, 12, 0xFF7A1F22); D.round(14, b and 263 or 259, 92, 38, 12, hot and 0xFFFFB03A or 0xFFE5383B); D.round(53, b and 275 or 271, 14, 14, 3, 0xFFFF9A8A); OS.zone(8, 250, 102, 54, function() self:shutDoors() end)
    D.round(112, 262, 40, 38, 12, held and 0xFFE0A445 or 0xCC1B1617); D.circle(130, 278, 8, WHITE); D.circle(130, 278, 5.4, held and 0xFFE0A445 or 0xFF1B1617); D.line(136, 284, 142, 290, 3, WHITE); OS.zone(112, 258, 44, 44, function() end)
  end
  if self.scare > 0 and self.by then
    D.rect(0, 0, 160, 320, 0xFF000000)
    if self.scare < 1.22 then
      D.rect(0, 0, 160, 320, 0xFF1E0507); local j, i, w = sin(a * 71) * 4, sin(a * 57) * 3, self.by
      if w.kind then local eye, k = ({ [0] = 2.95, 1.45, 2.75, 1.35, 1.7 })[w.kind], ({ [0] = 128, 92, 150, 88, 150 })[w.kind]; thing(w.kind, 80 + j, 150 + eye * k + i, k, 3.4, a * 9, a, 1, 1.05)
      else D.person(w.who, 80 + j, 455 + i, 185, { tilt = sin(a * 50) * 9, up = true, hp = 6 }, .8); D.gradient(0, 0, 160, 320, 0x88500000, 0x22000000) end
    end
  end
  if self.over and self.win and not self.fresh then D.round(30, 250, 100, 42, 14, 0xE6FFFFFF); D.center("Out", 80, 255, 10, 0xFF15171C); OS.pill("Again", 46, 270, 68, 18, OS.accent(), WHITE, function() self:begin() end) else self:overlay(150) end
end
return Lift
