-- The real place someone is standing, for calls. Looks the blocks around them up in the world and draws what a camera held
-- in front of their face would see. The work is spread over many frames, so it never holds the game up.
local Png = require("lib.png")
local floor, abs, min, max, sin, cos, huge, char, byte = math.floor, math.abs, math.min, math.max, math.sin, math.cos, math.huge, string.char, string.byte
local S = {}
local FAR, WALL = 30, 75
local function try(f, ...) if not f then return end local ok, a, b, c = pcall(f, ...); if ok then return a, b, c end end

-- ---- what a block looks like ----
local faces, asked, waiting, online = {}, {}, 0, nil
-- Colours for when the page is not there to hand over the real pictures. The first word that fits wins.
local PLAIN = { "grass_block=7FA352", "podzol=6B4A26", "mycelium=70646B", "dirt=866043", "mud=3C3A3D", "farmland=6B4A2E", "leaves=4B7A2C", "sandstone=D8CB9B", "red_sand=BE6721", "sand=DBCFA3", "gravel=837F7E", "deepslate=505053", "blackstone=2A242A", "cobble=7F7F7F", "netherrack=612626",
  "snow=F2FBFB", "ice=9BBCF5", "water=3F63C4", "lava=D4651A", "obsidian=120E1B", "bedrock=555555", "dark_oak=43290F", "pale_oak=E0D6D3", "oak=A2824E", "spruce=72552F", "birch=C0AF79", "jungle=A07350", "acacia=A85A32", "mangrove=763630", "cherry=E2B2AC", "bamboo=C1AD50", "crimson=653147", "warped=2B6863",
  "hay=A68B0C", "bell=FCC732", "brick=96614F", "glowstone=AB8354", "quartz=EBE5DD", "end_stone=DBDE9E", "purpur=A97DA9", "prismarine=639C97", "terracotta=985E44", "white=E9ECEC", "orange=F07613", "magenta=BD44B3", "light_blue=3AAFD9", "yellow=F8C627", "lime=70B919", "pink=ED8DAC", "light_gray=8E8E86", "gray=3E4447",
  "cyan=158991", "purple=792AAC", "blue=35399D", "brown=724728", "green=546D1B", "red=A02722", "black=141519", "iron=DCDCDC", "gold=F6D03D", "diamond=62EDE4", "emerald=2ACB58", "chest=A2824E", "table=8B6A3E", "barrel=86643A", "furnace=6E6E6E", "stone=7D7D7D", "ore=7D7D7D", "andesite=888889", "granite=956755", "diorite=BCBCBC" }
local function plain(id)
  local hex = "8A8580"; for _, p in ipairs(PLAIN) do local w, c = p:match("(.+)=(.+)"); if id:find(w, 1, true) then hex = c break end end
  local r, g, b = tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16); local t, n = {}, 7
  for i = 1, 256 do n = (n * 73 + 41) % 251; local k = .88 + n / 251 * .2; t[i] = char(min(255, floor(r * k)), min(255, floor(g * k)), min(255, floor(b * k))) end
  local s = table.concat(t); return { s, s }
end
local GONE = { "air", "glass", "torch", "flower", "sapling", "rail", "button", "lever", "sign", "banner", "ladder", "vine", "door", "lantern", "redstone_wire", "tripwire", "barrier", "light", "short_grass", "tall_grass", "fern", "bush", "roots", "sprouts", "poppy", "dandelion", "orchid", "allium", "azure_bluet", "tulip", "daisy", "cornflower",
  "lily", "rose", "peony", "lilac", "sunflower", "wheat", "carrots", "potatoes", "beetroots", "stem", "cane", "web", "fire", "seagrass", "kelp", "candle", "pot", "head", "skull", "chain", "iron_bars", "rod", "petals", "litter", "coral_fan", "pickle", "dripleaf", "lichen", "mushroom", "wildflowers", "portal" }
local KEEP = { grass_block = 1, lily_pad = false, mushroom_stem = 1, glazed = 1 }
local BOX = { { "slab", 0, 0, 0, 1, .5, 1 }, { "carpet", 0, 0, 0, 1, .07, 1 }, { "fence", .37, 0, .37, .63, 1, .63 }, { "_wall", .25, 0, .25, .75, 1, .75 }, { "chest", .06, 0, .06, .94, .88, .94 }, { "_bed", 0, 0, 0, 1, .56, 1 }, { "farmland", 0, 0, 0, 1, .94, 1 }, { "dirt_path", 0, 0, 0, 1, .94, 1 }, { "stonecutter", 0, 0, 0, 1, .56, 1 },
  { "pressure_plate", .06, 0, .06, .94, .06, .94 }, { "bell", .25, .3, .25, .75, .9, .75 }, { "campfire", 0, 0, 0, 1, .44, 1 }, { "cactus", .06, 0, .06, .94, 1, .94 }, { "anvil", .1, 0, .1, .9, 1, .9 }, { "lectern", .1, 0, .1, .9, 1, .9 }, { "grindstone", .15, .2, .15, .85, 1, .85 } }
local kinds = {}
--- What a block is to a ray: false to go through it, or { id, box }.
local function kind(id)
  local k = kinds[id]; if k ~= nil then return k end
  local n = id:gsub("^minecraft:", ""); k = { id = id }
  if n == "snow" then k.box = { "", 0, 0, 0, 1, .13, 1 } elseif not KEEP[n] and not n:find("glazed") and not n:find("mushroom_block") and not n:find("_stem$") or n:find("melon_stem") or n:find("pumpkin_stem") then for _, g in ipairs(GONE) do if n:find(g, 1, true) and not (g == "light" and n:find("^light_")) and not (g == "fire" and n:find("campfire")) and not (g == "air" and n:find("stairs")) and not (g == "head" and n:find("bulkhead")) then k = false break end end end
  if k and not k.box then for _, b in ipairs(BOX) do if n:find(b[1], 1, true) then k.box = b break end end end
  kinds[id] = k; return k
end
local function unhex(s) return (s:gsub("%x%x", function(h) return char(tonumber(h, 16)) end)) end
--- Asks the page for the real pictures of these blocks.
local function fetch(ids)
  if not http or online == false or #ids == 0 then return end
  waiting = waiting + 1; for _, id in ipairs(ids) do asked[id] = true end
  local ok = pcall(http.get, "https://blockphone.invalid/tex?ids=" .. table.concat(ids, ","), { timeout = 8 }, function(body)
    waiting = max(0, waiting - 1); body = tostring(body or ""); if not body:find("=") then online = false return end; online = true
    for id, a, b in body:gmatch("([%w_:%.]+)=(%x+):(%x+)") do if #a == 1536 and #b == 1536 then faces[id] = { unhex(a), unhex(b), real = true } end end
  end)
  if not ok then waiting = max(0, waiting - 1); online = false end
end

-- ---- light ----
local function sky()
  local d = tostring(player and try(player.dimension) or "")
  if d:find("nether") then return .75, { 61, 12, 12 }, { 61, 12, 12 } elseif d:find("end") then return .8, { 24, 18, 32 }, { 14, 10, 22 } end
  local t = (try(world.timeOfDay) or 6000) % 24000; local k = t < 12000 and 1 or t < 13800 and 1 - (t - 12000) / 1800 or t < 22200 and 0 or (t - 22200) / 1800
  local w = tostring(try(world.weather) or ""); if w:find("rain") or w:find("thunder") then k = k * .7 end
  local function mix(a, b) return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k } end
  return .24 + .76 * k, mix({ 13, 18, 34 }, { 184, 210, 255 }), mix({ 4, 6, 14 }, { 120, 167, 255 }), t > 13000 and t < 23000
end

--- One picture. o = { x, y, z (feet), face = where they look in degrees, or nil to pick the best view, w, h }.
local function draw(o, w, h, rough)
  local cells, lights = {}, {}
  local ox, oy, oz = floor(o.x) - 40, floor(o.y) - 40, floor(o.z) - 40
  local get = world.block
  local function at(x, y, z)
    local i = (x - ox) + (z - oz) * 128 + (y - oy) * 16384; local c = cells[i]
    if c == nil then local id = try(get, x, y, z); if id == nil or id == "minecraft:void_air" then c = false; if y > -64 and y < 320 then o.void = (o.void or 0) + 1 end else c = kind(id) end; cells[i] = c end
    return c
  end
  -- where the camera goes
  local eye = o.y + 1.5
  local function open(a, dist) local sx, sz = -sin(a), cos(a); for i = 1, dist * 2 do local k = at(floor(o.x + sx * i / 2), floor(eye), floor(o.z + sz * i / 2)); if k and not k.box then return i / 2 - .5, true end end return dist, false end
  local a = o.face and math.rad(o.face)
  if not a then
    local best = -1
    for i = 0, 7 do local t = i * math.pi / 4 + .35; local f = open(t, 3); local b, hit = open(t + math.pi, 16); local v = min(f, 2.2) * 10 + (b < 2 and b or 4) + (hit and b > 2.5 and 4 - b * .1 or 0); if v > best then best, a = v, t end end
    o.face = math.deg(a)
  end
  local d = max(.5, min(2.1, open(a, 3) - .15))
  local px, py, pz = o.x - sin(a) * d, eye + .12, o.z + cos(a) * d
  local fx, fz = sin(a), -cos(a); local rx, rz = -fz, fx
  local tan = math.tan(math.rad(36)); local wide = tan * w / h; local tilt = -.1
  local day, low, high, night = sky()
  local rows, clock = {}, os.clock
  local lim = coroutine.yield
  for j = 0, h - 1 do
    local row, v = {}, (1 - 2 * (j + .5) / h) * tan + tilt
    for i = 0, w - 1 do
      local u = (2 * (i + .5) / w - 1) * wide
      local dx, dy, dz = fx + rx * u, v, fz + rz * u; local len = math.sqrt(dx * dx + dy * dy + dz * dz); dx, dy, dz = dx / len, dy / len, dz / len
      local x, y, z = floor(px), floor(py), floor(pz)
      local sx, sy, sz = dx < 0 and -1 or 1, dy < 0 and -1 or 1, dz < 0 and -1 or 1
      local ax, ay, az = dx == 0 and huge or abs(1 / dx), dy == 0 and huge or abs(1 / dy), dz == 0 and huge or abs(1 / dz)
      local tx, ty, tz = (dx < 0 and px - x or x + 1 - px) * ax, (dy < 0 and py - y or y + 1 - py) * ay, (dz < 0 and pz - z or z + 1 - pz) * az
      local t, side, hit = 0, 2, nil
      while t < FAR do
        local lx, ly, lz = x, y, z
        if tx < ty and tx < tz then t, x, tx, side = tx, x + sx, tx + ax, 1 elseif ty < tz then t, y, ty, side = ty, y + sy, ty + ay, 2 else t, z, tz, side = tz, z + sz, tz + az, 3 end
        local k = at(x, y, z)
        if k then
          local b = k.box
          if not b then hit = k else -- smaller than a whole block
            local n, f, s = 0, huge, side
            local function slab(p, q, lo, hi, which) if q == 0 then if p < lo or p > hi then f = -1 end return end; local m, e = (lo - p) / q, (hi - p) / q; if m > e then m, e = e, m end; if m > n then n, s = m, which end; if e < f then f = e end end
            slab(px, dx, x + b[2], x + b[5], 1); slab(py, dy, y + b[3], y + b[6], 2); slab(pz, dz, z + b[4], z + b[7], 3)
            if n < f and n > 0 then t, side, hit, lx, ly, lz = n, s, k, x, y, z end
          end
          if hit then
            if t >= FAR then hit = nil break end
            local face = faces[hit.id]; if not face then face = plain(hit.id); faces[hit.id] = face; o.want[#o.want + 1] = hit.id end
            local qx, qy, qz = px + dx * t, py + dy * t, pz + dz * t; qx, qy, qz = qx - floor(qx), qy - floor(qy), qz - floor(qz)
            local cu, cv, tex; if side == 2 then cu, cv, tex = qx, qz, face[1] elseif side == 1 then cu, cv, tex = qz, 1 - qy, face[2] else cu, cv, tex = qx, 1 - qy, face[2] end
            local p = (min(15, floor(cv * 16)) * 16 + min(15, floor(cu * 16))) * 3 + 1; local r, g, bl = byte(tex, p, p + 2)
            local li = (lx - ox) + (lz - oz) * 128 + (ly - oy) * 16384; local l = lights[li]; if not l then l = (try(world.light, lx, ly, lz) or 15) / 15; lights[li] = l end
            local s = (side == 2 and (dy < 0 and 1 or .5) or side == 1 and .6 or .8) * (.12 + .88 * l ^ 1.5) * (l > .9 and day or max(day, .55))
            local fog = max(0, t / FAR - .55) / .45 * l
            row[i + 1] = char(floor(r * s + (low[1] - r * s) * fog), floor(g * s + (low[2] - g * s) * fog), floor(bl * s + (low[3] - bl * s) * fog)); break
          end
        end
      end
      if not hit then
        local k = max(0, min(1, dy * 1.6)); local star = night and dy > .1 and (floor(dx * 90) * 7919 + floor(dy * 90) * 104729 + floor(dz * 90) * 1299709) % 211 == 0 and 130 or 0
        row[i + 1] = char(floor(low[1] + (high[1] - low[1]) * k) + star, floor(low[2] + (high[2] - low[2]) * k) + star, min(255, floor(low[3] + (high[3] - low[3]) * k) + star))
      end
      if i % 16 == 0 and clock() > S.till then lim() end
    end
    rows[j + 1] = "\0" .. table.concat(row)
  end
  lim()
  return Png.make(w, h, table.concat(rows))
end

local views = {}
--- The view for this key, kept fresh while it is on screen. find() gives x, y, z, face of the person, or nothing when they are out of reach.
-- Returns the picture (or nil while there is none yet) and true when the person cannot be reached.
function S.view(key, w, h, find, t)
  local o = views[key]; if not o then o = { at = -99, want = {} }; views[key] = o end
  o.seen = t
  if not o.co then
    local x, y, z, face = find(); o.away = x == nil
    if x then
      local moved = not o.x or abs(x - o.x) + abs(y - o.y) + abs(z - o.z) > .6 or face and abs((face - (o.turn or face) + 180) % 360 - 180) > 12
      if not o.tex or moved and t - o.at > .7 or t - o.at > 12 or o.again and waiting == 0 then
        local rough = not o.tex; local same = o.x and abs(x - o.x) + abs(z - o.z) < 3
        o.x, o.y, o.z, o.turn, o.at, o.again, o.want, o.void = x, y, z, face, t, false, {}, 0
        if face or not same then o.face = face end
        o.co = coroutine.create(function() local k = rough and 3 or 1; return draw(o, w // k, h // k) end); o.rough = rough
      end
    end
  end
  return o.tex, o.away, o
end
--- Runs every frame while a call is open. ms is how long it may take.
function S.work(ms, t)
  S.till = os.clock() + ms / 1000
  for key, o in pairs(views) do
    if o.co and t - o.seen < 1 then
      local ok, png = coroutine.resume(o.co)
      if not ok then if not S.err and mod and mod.warn then try(mod.warn, "call view: " .. tostring(png)) end; S.err = tostring(png); o.co = nil; o.at = t + 5 elseif coroutine.status(o.co) == "dead" then
        o.co = nil; local tex = try(textures.fromData, png)
        if tex then if o.tex and textures.release then try(textures.release, o.tex) end; o.tex, o.png = tex, png end
        local ids = {}; for _, id in ipairs(o.want) do if not asked[id] then ids[#ids + 1] = id end end; fetch(ids); if #ids > 0 or o.rough then o.again = true end
        if not tex then o.at = t + 5 end
      end
      if os.clock() > S.till then return end
    end
  end
end
--- The newest picture for this key as a file, to send to a friend.
function S.file(key) local o = views[key]; return o and o.png end
--- How bright it is on someone standing there, 0 to 1. The phone's own screen always lights them a little.
function S.light(x, y, z) local day = sky(); local l = (try(world.light, floor(x), floor(y + 1), floor(z)) or 15) / 15; return .5 + .5 * l ^ 1.3 * (l > .9 and day or 1) end
function S.clear() for k, o in pairs(views) do if k:sub(1, 7) ~= "them:v:" and o.tex and textures.release then try(textures.release, o.tex) end; if k:sub(1, 7) ~= "them:v:" then views[k] = nil end end end
return S
