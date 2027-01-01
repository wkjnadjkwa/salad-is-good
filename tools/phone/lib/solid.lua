-- The phone as a real solid thing in front of your eyes, drawn in 3D with the same camera as your own arm.
-- The screen is drawn flat first, picked up off the picture, and then put on the front of the phone.
local S = { ok = gl ~= nil and gl.mainFramebuffer ~= nil and gl.program ~= nil }
local floor, max, min, sin, cos, rad, tan, abs = math.floor, math.max, math.min, math.sin, math.cos, math.rad, math.tan, math.abs
local T = tan(rad(35)) -- your arm is always drawn with this much view, whatever your FOV is
local HW, HH, HD, U = 88, 168, 7, 1 / 336 -- half sizes in phone units, and one unit in blocks
local prog, loc, back, shot, fb, bw, bh, lw, lh
local VS = [[#version 300 es
precision highp float; uniform vec4 a,b,c,d; uniform vec3 size; out vec3 p; flat out vec3 n;
const vec2 Q[6]=vec2[6](vec2(-1,-1),vec2(1,-1),vec2(1,1),vec2(-1,-1),vec2(1,1),vec2(-1,1));
void main(){int f=gl_VertexID/6;vec2 q=Q[gl_VertexID%6];float s=f%2==0?1.:-1.;
 if(f<2){n=vec3(0,0,s);p=vec3(q.x*s,q.y,s);}else if(f<4){n=vec3(s,0,0);p=vec3(s,q.y,-q.x*s);}else{n=vec3(0,s,0);p=vec3(q.x,s,-q.y*s);}
 vec3 v=p*size;gl_Position=mat4(a,b,c,d)*vec4(v,1);}]]
local FS = [[#version 300 es
precision highp float; in vec3 p; flat in vec3 n; out vec4 o; uniform sampler2D t; uniform vec3 size,c1,c2; uniform float kind,light,sheen; uniform vec2 part,arm;
void main(){vec3 k;
 if(kind<.5){vec2 q=p.xy*size.xy/vec2(80,160);
  if(n.z>.5&&abs(q.x)<1.&&abs(q.y)<1.){vec3 g=texture(t,(q*.5+.5)*part).rgb;float a=q.x*.7+q.y*.5+sheen;g+=.07*smoothstep(.0,.25,a)*smoothstep(.55,.3,a);o=vec4(g,1);return;}
  vec2 e=abs(p.xy*size.xy);if(n.z>.5&&e.x<83.5&&e.y<163.5){o=vec4(vec3(.02),1);return;}
  k=c1*(n.z>.5?1.:n.y>.5?1.25:n.x>.5?.66:n.x<-.5?.82:.5);
 }else if(kind<1.5){float W=arm.y,v=4.+(.5-p.y*.5)*11.99;vec2 c=abs(n.y)>.5?vec2(4.+(p.x*.5+.5)*W+(n.y<0.?W:0.),(p.z*.5+.5)*3.99):n.z>.5?vec2(4.+(p.x*.5+.5)*W,v):n.z<-.5?vec2(8.+W+(.5-p.x*.5)*W,v):n.x>.5?vec2(4.+W+(.5-p.z*.5)*3.99,v):vec2((p.z*.5+.5)*3.99,v);
  k=texelFetch(t,ivec2(arm.x+clamp(c.x,0.,15.),clamp(c.y,0.,15.)),0).rgb*(abs(n.y)>.5?1.:abs(n.z)>.5?.95:.74);
 }else{k=texelFetch(t,ivec2(arm.x+4.+(p.x*.5+.5)*2.99,13.+(.5-p.y*.5)*2.99),0).rgb*(n.z>.5?1.06:n.y>.5?1.12:.78);}
 o=vec4(k*light,1);}]]

local pose, C, R
local function mat(yaw, pitch, roll)
  local a, b, c, d, e, f = cos(yaw), sin(yaw), cos(pitch), sin(pitch), cos(roll), sin(roll)
  -- turned around up, then tipped, then rolled. Columns: right, up, toward you.
  return { a * e + b * d * f, c * f, -b * e + a * d * f }, { -a * f + b * d * e, c * e, b * f + a * d * e }, { b * c, -d, a * c }
end
--- p: where it is (x, y, d away) and how it is turned (yaw, pitch, roll). flat: 1 turns it to face you dead on, for web pages. near: 1 when it is big in front of you.
function S.pose(p, flat, near)
  local k = 1 - flat; local d, x, y = p.d, p.x, p.y
  local r, u, z = mat(rad(p.yaw * k), rad(p.pitch * k), rad(p.roll * k))
  C = { x * d * T, y * d * T, -d }; R = { r, u, z }; pose = { near = near }
end
local function point(x, y, z) -- phone units to a place on the picture: -1 to 1, and how far
  x, y, z = (x - 80) * U, (160 - y) * U, (z or HD) * U; local r, u, f = R[1], R[2], R[3]
  local X, Y, Z = C[1] + r[1] * x + u[1] * y + f[1] * z, C[2] + r[2] * x + u[2] * y + f[2] * z, C[3] + r[3] * x + u[3] * y + f[3] * z
  return X / (-Z * T), Y / (-Z * T)
end
-- What the flat screen covers is gone from the picture, so while you carry the phone it keeps off the map, the hotbar and whatever else is on the screen.
local spot, looked = nil, 0
local function free(w, h, x0, y0)
  looked = looked + 1; if spot and spot.w == w and spot.h == h and looked % 45 > 0 then return spot.x, spot.y, spot.s end
  local taken = S.taken(w, h); local best, cost
  for _, k in ipairs({ .68, .56, .45 }) do local s = k * h / 320; local a, b = 160 * s, 320 * s
    for i = 0, 10 do for j = 0, 7 do
      local x, y = (w - a) * i / 10, (h - b) * j / 7; if i == 0 and j == 0 then x, y = min(x0, w - a), min(y0, h - b) end
      local c = (.68 - k) * 6000 + (abs(x - x0) + abs(y - y0)) * .5
      for _, t in ipairs(taken) do local p, q = min(x + a, t[1] + t[3]) - max(x, t[1]), min(y + b, t[2] + t[4]) - max(y, t[2]); if p > 0 and q > 0 then c = c + (40 + p * q) * t[5] * 20 end end
      if not cost or c < cost then best, cost = { x = x, y = y, s = s, w = w, h = h }, c end
    end end end
  spot = best; return best.x, best.y, best.s
end
--- Where the flat screen has to be drawn so the real one is as sharp as it can be: x, y, size, in the game's own units.
function S.flat(w, h)
  local _, y1 = point(80, 0); local _, y2 = point(80, 320); local cx, cy = point(80, 160)
  local s = min((h - 2) / 320, (y1 - y2) * h / 2 / 320); local x, y = w / 2 + cx * h / 2 - 80 * s, h / 2 - cy * h / 2 - 160 * s
  if pose.near > .5 then x = min(x, w - 162 - 160 * s); y = min(y, h - 24 - 320 * s) end -- clear of the pop-ups in the corner and of the hotbar
  if pose.near <= .5 then s = max(s, .68 * h / 320); x, y = min(x, w / 2 + .3675 * h - 160 * s), min(y, .2 * h); if S.taken then return free(w, h, max(0, x), max(0, y)) end end -- held low it is small, so draw it bigger, between the crosshair and your arm, and shrink it
  return max(0, min(w - 160 * s, x)), max(0, min(h - 320 * s, y)), s
end
--- The spot on the phone under the mouse.
function S.at(mx, my, w, h)
  local dx, dy, dz = (mx - w / 2) / (h / 2) * T, (h / 2 - my) / (h / 2) * T, -1; local r, u, n = R[1], R[2], R[3]; local o = HD * U
  local px, py, pz = C[1] + n[1] * o, C[2] + n[2] * o, C[3] + n[3] * o; local q = n[1] * dx + n[2] * dy + n[3] * dz; if q > -1e-4 then return -99, -99 end
  local t = (n[1] * px + n[2] * py + n[3] * pz) / q; local X, Y, Z = dx * t - px, dy * t - py, dz * t - pz
  return 80 + (X * r[1] + Y * r[2] + Z * r[3]) / U, 160 - (X * u[1] + Y * u[2] + Z * u[3]) / U
end
--- A piece of the screen as x, y, width, height in the game's units. Right only while it faces you.
function S.place(x, y, w, h, W, H)
  local a, b = point(x, y); local c, d = point(x + w, y + h); a, b, c, d = W / 2 + a * H / 2, H / 2 - b * H / 2, W / 2 + c * H / 2, H / 2 - d * H / 2
  return a, b, c - a, d - b
end
--- hands: 0 none, 1 your right one, 2 both. tap: 0 to 1, and where.
function S.show(x, y, s, hands, tap, tx, ty, sheen) if pose then pose.x, pose.y, pose.s, pose.hands, pose.on = x, y, s, hands, true; pose.tap, pose.tx, pose.ty, pose.sheen = tap, tx, ty, sheen end end
function S.hide() pose = nil end

local function texture(w, h)
  local t = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, t); gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA8 or 0x8058, w, h)
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR)
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE); return t
end
local function setup(w, h)
  if not prog then
    prog = gl.program(VS, FS); loc = {}; for _, n in ipairs({ "a", "b", "c", "d", "size", "t", "c1", "c2", "kind", "light", "part", "arm", "sheen" }) do loc[n] = gl.getUniformLocation(prog, n) end
  end
  if bw ~= w or bh ~= h then
    if back then gl.deleteTexture(back); gl.deleteTexture(shot); gl.deleteFramebuffer(fb.b); gl.deleteFramebuffer(fb.s) end
    back, shot, fb, bw, bh = texture(w, h), texture(w, h), {}, w, h
    for k, t in pairs({ b = back, s = shot }) do fb[k] = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, fb[k]); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, t, 0) end
  end
end
local function copy(from, to, x, y, w, h, X, Y)
  gl.bindFramebuffer(gl.READ_FRAMEBUFFER, from); gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, to)
  gl.blitFramebuffer(x, y, x + w, y + h, X, Y, X + w, Y + h, gl.COLOR_BUFFER_BIT, gl.NEAREST)
end
--- The world is done, the menus are not there yet: remember what is behind the flat screen.
function S.world(w, h)
  S.fresh = false; if not (pose and pose.on) then return end
  lw, lh = w, h; setup(w, h); gl.disable(gl.SCISSOR_TEST); copy(gl.mainFramebuffer(), fb.b, 0, 0, w, h, 0, 0); S.fresh = true
end
local function box(r, u, z, c, a, b, d, asp) -- a box in front of the camera: its three directions and middle, and half sizes
  local N, F = .05, 20; local A, B = -(F + N) / (F - N), -2 * F * N / (F - N)
  local function col(n, v, w) gl.uniform4f(loc[n], v[1] / (T * asp), v[2] / T, v[3] * A + w * B, -v[3]) end
  col("a", r, 0); col("b", u, 0); col("c", z, 0); col("d", c, 1); gl.uniform3f(loc.size, a, b, d); gl.drawArrays(gl.TRIANGLES, 0, 36)
end
local function scaled(v, k) return { v[1] * k, v[2] * k, v[3] * k } end
-- ---- your hands, in your own skin ----
local skin, arms, wide = nil, nil, 4
--- data: 32x16 pixels as hex, your right arm and then your left one. Without it, two plain colours.
function S.skin(data, slim, c1, c2)
  local px = {}; wide = slim and 3 or 4
  if data and #data == 4096 then for h in data:gmatch("%x%x") do px[#px + 1] = tonumber(h, 16) end
  else for y = 0, 15 do for x = 0, 31 do local c = (y > 11 or y < 4 and x % 16 > 7) and c1 or c2; local k = .94 + ((x * 7 + y * 13) % 5) * .03; for s = 16, 0, -8 do px[#px + 1] = min(255, floor((c >> s & 255) * k)) end; px[#px + 1] = 255 end end end
  skin = px
end
local function cross(a, b) return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] } end
local function unit(a) local l = math.sqrt(a[1] ^ 2 + a[2] ^ 2 + a[3] ^ 2); return { a[1] / l, a[2] / l, a[3] / l }, l end
--- A place on the phone, seen from your eyes.
local function on(x, y, z) x, y, z = (x - 80) * U, (160 - y) * U, z * U; local r, u, f = R[1], R[2], R[3]; return { C[1] + r[1] * x + u[1] * y + f[1] * z, C[2] + r[2] * x + u[2] * y + f[2] * z, C[3] + r[3] * x + u[3] * y + f[3] * z } end
--- A box from a to b, as wide as w and as deep as d.
local function stick(a, b, w, d, asp, face)
  local u, l = unit({ b[1] - a[1], b[2] - a[2], b[3] - a[3] }); local r = unit(cross(u, face)); local z = cross(r, u)
  box(r, u, z, { (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, (a[3] + b[3]) / 2 }, w, l / 2, d, asp)
end
local function upload()
  if not skin then return end
  if not arms then arms = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, arms); gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA8 or 0x8058, 32, 16); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.NEAREST); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.NEAREST) end
  -- the game leaves its own settings for the next upload behind
  if gl.bindBuffer then gl.bindBuffer(gl.PIXEL_UNPACK_BUFFER or 0x88EC, nil) end; for n, v in pairs({ [0x0CF2] = 0, [0x0CF3] = 0, [0x0CF4] = 0, [0x0CF5] = 4 }) do gl.pixelStorei(n, v) end
  gl.bindTexture(gl.TEXTURE_2D, arms); gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, 32, 16, gl.RGBA, gl.UNSIGNED_BYTE, gl.u8(skin)); skin = nil
end
-- The thumb rests on the edge and reaches over to what you press.
local function thumb(p, side, asp)
  local s = side; local t = s > 0 and (p.tap or 0) or 0; local x0, y0 = s > 0 and 172 or -12, 252; local rx, ry = s > 0 and 163 or -3, 205; local k = sin(min(1, t) * math.pi)
  if s > 0 and p.tx then local dx, dy = p.tx - x0, p.ty - y0; local l = math.sqrt(dx * dx + dy * dy); local m = min(1, 96 / max(1, l)); rx, ry = rx + (x0 + dx * m - rx) * k, ry + (y0 + dy * m - ry) * k end
  stick(on(rx, ry, HD + 7 - k * 3), on(x0, y0, HD + 1), 8 * U, 6 * U, asp, R[3])
end
--- Everything is on the picture: lift the flat screen off it and put the real phone there.
function S.overlay(v, light, case)
  local p = pose; if not (p and p.on) then return end; p.on = false
  local w, h = v.width, v.height; if not S.fresh or w ~= bw or h ~= bh then return end
  local q = w / (v.guiWidth or w); local x, y = max(0, floor(p.x * q + .5)), max(0, floor(p.y * q + .5)); local pw, ph = min(w - x, floor(160 * p.s * q + .5)), min(h - y, floor(320 * p.s * q + .5)); local Y = h - y - ph
  local main = gl.mainFramebuffer(); gl.disable(gl.SCISSOR_TEST)
  copy(main, fb.s, x, Y, pw, ph, 0, 0); local X1, Y1 = max(0, x - 3), max(0, Y - 3); copy(fb.b, main, X1, Y1, min(w, x + pw + 3) - X1, min(h, Y + ph + 3) - Y1, X1, Y1)
  gl.bindFramebuffer(gl.FRAMEBUFFER, main); gl.viewport(0, 0, w, h); gl.disable(gl.BLEND); gl.disable(gl.DEPTH_TEST); gl.enable(gl.CULL_FACE); gl.cullFace(gl.BACK); gl.frontFace(gl.CCW); gl.colorMask(true, true, true, true)
  gl.useProgram(prog); gl.activeTexture(gl.TEXTURE0); upload(); gl.uniform1i(loc.t, 0); gl.uniform1f(loc.light, light)
  local function rgb(n, c) gl.uniform3f(loc[n], (c >> 16 & 255) / 255, (c >> 8 & 255) / 255, (c & 255) / 255) end
  local asp, hands = w / h, arms and p.hands or 0
  local function hand(s) gl.uniform2f(loc.arm, s > 0 and 0 or 16, wide); gl.bindTexture(gl.TEXTURE_2D, arms) end
  for i = 1, hands do local s = i == 1 and 1 or -1; hand(s); gl.uniform1f(loc.kind, 1); local a = on(s > 0 and 152 or 8, 232, -HD - 34); stick(a, { a[1] + s * .34, a[2] - .74, a[3] + .3 }, .115 * wide / 4, .115, asp, R[3]) end
  gl.bindTexture(gl.TEXTURE_2D, shot); gl.uniform1f(loc.kind, 0); gl.uniform1f(loc.sheen, p.sheen or 0); rgb("c1", case or 0x202127); gl.uniform2f(loc.part, pw / w, ph / h)
  box(scaled(R[1], U), scaled(R[2], U), scaled(R[3], U), C, HW, HH, HD, asp)
  for i = 1, hands do local s = i == 1 and 1 or -1; hand(s); gl.uniform1f(loc.kind, 2); thumb(p, s, asp) end
end
return S
