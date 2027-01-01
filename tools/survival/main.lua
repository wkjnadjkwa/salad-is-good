-- Tung Tung Survival Sahur: whole trees, whole ore veins, harvest and replant, refill, sorting, graves, a map, waypoints and zoom.
-- Changes to the world go through the game's own commands, so they only happen in your own worlds. The rest works everywhere.
local PNG, K = require("png"), require("kit") local L = K.look
local floor, max, min, abs = math.floor, math.max, math.min, math.abs
local function try(f, ...) local ok, a, b, c = pcall(f, ...) if ok then return a, b, c end end
local opt = K.toggle
K.page("Survival", 3) K.group("Work")
opt("trees", "Axe cuts the whole tree", true)
opt("veins", "Pickaxe mines the whole ore vein", true)
opt("harvest", "Right-click harvests and replants", true)
opt("refill", "Refill an empty hand from the inventory", true)
opt("decay", "Leaves fall quickly after a tree is cut", true)
opt("doors", "Double doors open together", true)
opt("glow", "Torches shine in your hand", true)
opt("grave", "Dropped items never vanish when you die", true)
K.group("Screen")
opt("map", "Map", true)
K.slider("mapSize", "Map size", 72, 40, 160, 4)
opt("mapMobs", "Animals and monsters on the map", true)
opt("marks", "Waypoints in the world", true)
opt("place", "Where you are", true)
opt("clock", "Day, time and land", true)
opt("target", "Name of what you look at", true)
opt("targetLife", "Its health", true)
opt("food", "What food gives", true)
opt("worn", "Warn when a tool is almost broken", true)
K.spot("map", "Map", 74, 74, 0, 0, 3, 15) K.spot("info", "Place and time", 120, 19, 0, 0, 4, 92) K.spot("target", "Target", 90, 16, .5, 0, 0, 3) K.spot("food", "Food", 40, 9, .5, 1, 114, -29) K.spot("worn", "Tool", 46, 9, .5, 1, 117, -7)

local function mine() return try(game.isSingleplayer) end
local function cmd(c) return (pcall(commands.run, c)) end
local function playing() return player.exists() and try(player.gamemode) == "survival" end
local function short(id) return (id or ""):gsub("^.-:", "") end
local function pretty(id) return (short(id):gsub("_", " "):gsub("(%a)(%w*)", function(a, b) return a:upper() .. b end)) end
local function spot(x, y, z) return x .. " " .. y .. " " .. z end

-- ---- work that is spread over several ticks, so nothing ever freezes ----
local jobs = {}
local function later(f) jobs[#jobs + 1] = coroutine.create(f) end
local function work() for i = #jobs, 1, -1 do local ok, err = coroutine.resume(jobs[i]) if not ok then mod.warn(tostring(err)) end if not ok or coroutine.status(jobs[i]) == "dead" then table.remove(jobs, i) end end end

-- ---- trees and veins ----
local NEAR = {} for x = -1, 1 do for y = -1, 1 do for z = -1, 1 do if x ~= 0 or y ~= 0 or z ~= 0 then NEAR[#NEAR + 1] = { x, y, z } end end end end
local taken = {} -- blocks another cut is already working on, so they are never counted twice
--- Every block joined to this place that fits, nearest first.
local function joined(x, y, z, fits, limit, lowest)
  local seen, list, at = { [spot(x, y, z)] = true }, { { x, y, z } }, 1
  while list[at] and #list <= limit do local p = list[at] at = at + 1
    for _, d in ipairs(NEAR) do local a, b, c = p[1] + d[1], p[2] + d[2], p[3] + d[3] local k = spot(a, b, c)
      if not seen[k] and (not lowest or b >= lowest) then seen[k] = true if not taken[k] and fits(world.block(a, b, c)) and #list <= limit then list[#list + 1] = { a, b, c } end end end end
  table.remove(list, 1) return list
end
local function claim(list, v) for _, p in ipairs(list) do taken[spot(p[1], p[2], p[3])] = v end end
local function wear(n, item, kind) if n > 0 and item.maxDamage > 0 then cmd(('execute if items entity @s weapon.mainhand %s run item modify entity @s weapon.mainhand {function:"minecraft:set_damage",damage:%.5f,add:true}'):format(kind, -n / item.maxDamage)) end end
local function left(item) return item.maxDamage > 0 and item.maxDamage - item.damage - 2 or 999 end
local function fell(x, y, z, id, item)
  local logs, leaves = joined(x, y, z, function(b) return b == id end, min(180, left(item)), y), 0
  for i = 1, #logs, max(1, #logs // 12) do local p = logs[i] for _, d in ipairs(NEAR) do if world.block(p[1] + d[1], p[2] + d[2], p[3] + d[3]):find("leaves") or world.block(p[1] + d[1], p[2] + d[2], p[3] + d[3]):find("wart_block") then leaves = leaves + 1 end end end
  if #logs == 0 or leaves < 3 then return end -- a log wall is not a tree
  table.sort(logs, function(a, b) return a[2] < b[2] end)
  claim(logs, true) local cut = 0
  later(function() for i, p in ipairs(logs) do if world.block(p[1], p[2], p[3]) == id then cut = cut + 1 cmd(("execute if block %s %s run setblock %s air destroy"):format(spot(p[1], p[2], p[3]), id, spot(p[1], p[2], p[3]))) end if i % 5 == 0 then coroutine.yield() end end wear(cut, item, "#minecraft:axes") for _ = 1, 24 do coroutine.yield() end claim(logs, nil)
    if settings.decay then local leaf, seen = {}, {} -- only leaves the game itself says have no tree left, and never ones a player placed
      for _, p in ipairs(logs) do for a = -3, 3 do for b = -1, 3 do for q = -3, 3 do local k = spot(p[1] + a, p[2] + b, p[3] + q) if not seen[k] then seen[k] = true local b2 = world.block(p[1] + a, p[2] + b, p[3] + q) if b2:find("_leaves$") then leaf[#leaf + 1] = { k, b2 } end end end end end coroutine.yield() end
      for i, l in ipairs(leaf) do cmd(("execute if block %s %s[persistent=false,distance=7] run setblock %s air destroy"):format(l[1], l[2], l[1])) if i % 12 == 0 then coroutine.yield() end end end
  end)
end
-- how good a pickaxe each ore needs, and the experience it gives
local ORE = { coal = { 1, 1 }, nether_quartz = { 1, 3 }, nether_gold = { 1, 1 }, iron = { 2, 0 }, copper = { 2, 0 }, lapis = { 2, 3 }, gold = { 3, 0 }, redstone = { 3, 3 }, diamond = { 3, 5 }, emerald = { 3, 5 } }
local PICK = { wooden = 1, golden = 1, stone = 2, copper = 2, iron = 3, diamond = 4, netherite = 4 }
local SILK = '*[minecraft:enchantments~[{enchantments:"minecraft:silk_touch"}]]'
local function vein(x, y, z, id, item)
  local name = short(id):gsub("^deepslate_", ""):gsub("_ore$", "") local o = ORE[name] if not o or (PICK[short(item.id):match("^(%a+)_")] or 0) < o[1] then return end
  local a, b = "minecraft:" .. name .. "_ore", "minecraft:deepslate_" .. name .. "_ore"
  local list = joined(x, y, z, function(k) return k == a or k == b end, min(48, left(item)))
  if #list == 0 then return end
  claim(list, true) local cut = 0
  later(function() for i, p in ipairs(list) do local at, is = spot(p[1], p[2], p[3]), world.block(p[1], p[2], p[3])
      if is == a or is == b then cut = cut + 1 local when = ("execute if block %s %s run "):format(at, is)
        cmd(when .. ("loot spawn %s mine %s mainhand"):format(at, at))
        if o[2] > 0 then cmd(when .. ("execute unless items entity @s weapon.mainhand %s run summon minecraft:experience_orb %s {Value:%d}"):format(SILK, at, o[2])) end
        cmd(when .. ("setblock %s air"):format(at)) end
      if i % 3 == 0 then coroutine.yield() end end wear(cut, item, "#minecraft:pickaxes") for _ = 1, 10 do coroutine.yield() end claim(list, nil) end)
end
on("block_break", function(e)
  if not e.x or not mine() or not playing() or player.isSneaking() then return end
  local item, id = player.heldItem(), e.block or e.id if not item or not id then return end
  if settings.trees and item.id:find("_axe$") and (id:find("_log$") or id:find("_stem$")) then fell(e.x, e.y, e.z, id, item)
  elseif settings.veins and item.id:find("_pickaxe$") and id:find("_ore$") then vein(e.x, e.y, e.z, id, item) end
end)

-- ---- harvest and replant ----
local CROP = { wheat = 7, carrots = 7, potatoes = 7, beetroots = 3, nether_wart = 3 }
on("block_use", function(e)
  if not settings.harvest or not e.x or not mine() or not player.exists() then return end
  local id = world.block(e.x, e.y, e.z) local ripe = CROP[short(id)] if not ripe then return end local at = spot(e.x, e.y, e.z)
  cmd(("execute if block %s %s[age=%d] run loot spawn %s mine %s mainhand"):format(at, id, ripe, at, at))
  cmd(("execute if block %s %s[age=%d] run playsound minecraft:block.crop.break block @s %s"):format(at, id, ripe, at))
  cmd(("execute if block %s %s[age=%d] run setblock %s %s[age=0]"):format(at, id, ripe, at, id))
end)

-- ---- double doors ----
local RIGHT = { north = { 1, 0 }, east = { 0, 1 }, south = { -1, 0 }, west = { 0, -1 } }
on("block_use", function(e)
  if not settings.doors or not e.x or e.sneaking or not mine() or not player.exists() then return end
  local id = world.block(e.x, e.y, e.z) if not id:find("_door$") or id:find("iron_door") then return end
  later(function() for _ = 1, 3 do coroutine.yield() end local at = spot(e.x, e.y, e.z)
    for face, r in pairs(RIGHT) do for _, s in ipairs({ { "left", "right", 1 }, { "right", "left", -1 } }) do local x, z = e.x + r[1] * s[3], e.z + r[2] * s[3]
      if world.block(x, e.y, z) == id then local to = spot(x, e.y, z) for _, half in ipairs({ "lower", "upper" }) do for _, o in ipairs({ { "true", "false" }, { "false", "true" } }) do
        cmd(("execute if block %s %s[facing=%s,hinge=%s,half=%s,open=%s] if block %s %s[facing=%s,hinge=%s,half=%s,open=%s,powered=false] run setblock %s %s[facing=%s,hinge=%s,half=%s,open=%s]"):format(at, id, face, s[1], half, o[1], to, id, face, s[2], half, o[2], to, id, face, s[2], half, o[1])) end end end end end end)
end)

-- ---- light from what you hold ----
local GLOW = { torch = 14, lantern = 14, soul_torch = 10, soul_lantern = 10, copper_torch = 14, copper_lantern = 14, glowstone = 14, sea_lantern = 14, shroomlight = 14, jack_o_lantern = 14, lava_bucket = 14, campfire = 14, blaze_rod = 10, glow_berries = 8, redstone_torch = 7, end_rod = 14, magma_block = 5 }
local function dark() local l = storage.light if l then cmd(("execute in %s if block %s light run setblock %s air"):format(l.d, l.at, l.at)) storage.light = nil end end
local function glow(x, y, z)
  if not mine() then return end local item, off = player.heldItem(), try(player.offhandItem)
  local n = settings.glow and player.health() > 0 and max(item and GLOW[short(item.id)] or 0, off and GLOW[short(off.id)] or 0) or 0
  if n == 0 then return dark() end
  local a, b, c = floor(x), floor(y) + 1, floor(z) local at, d, l = spot(a, b, c), player.dimension(), storage.light
  if l and l.at == at and l.n == n and l.d == d then return end
  local free = world.block(a, b, c):find("air$") or l and l.at == at if not free then return dark() end -- never replaces anything but air
  dark() if world.light(a, b, c) >= 14 and not l then return end
  cmd(("execute if block %s #minecraft:air run setblock %s light[level=%d]"):format(at, at, n)) storage.light = { at = at, n = n, d = d }
end

-- ---- the inventory ----
local function slotName(n) return n <= 9 and "hotbar." .. (n - 1) or "inventory." .. (n - 10) end
local function bag() local t = {} for _, i in pairs(player.inventory()) do t[i.slot] = i end return t end
local hand
local function refill()
  local s, i = player.selectedSlot(), player.heldItem() if game.screen() then hand = nil return end
  if hand and hand.slot == s and not i and settings.refill and mine() and playing() and not keys.isDown("q") and not keys.isDown("f") then
    local from for n, v in pairs(bag()) do if n >= 10 and n <= 36 and v.id == hand.id and (not from or v.count < from.count) then from = v end end
    if from then local to, src = slotName(s), slotName(from.slot)
      -- each step only runs if the one before it worked, so nothing can be lost or doubled
      cmd("data modify storage survival:bag ok set value 0b")
      cmd(("execute unless items entity @s %s * if items entity @s %s %s run data modify storage survival:bag ok set value 1b"):format(to, src, from.id))
      cmd(("execute if data storage survival:bag {ok:1b} run item replace entity @s %s from entity @s %s"):format(to, src))
      cmd(("execute if data storage survival:bag {ok:1b} run item replace entity @s %s with air"):format(src)) end
  end
  hand = i and { slot = s, id = i.id } or nil
end
local KINDS = { "_sword$", "_axe$", "_pickaxe$", "_shovel$", "_hoe$", "bow$", "shield", "_helmet$", "_chestplate$", "_leggings$", "_boots$", "bucket", "torch", "_ingot$", "^raw_", "diamond", "emerald", "redstone", "coal" }
local function rank(i) local n = short(i.id) for k, p in ipairs(KINDS) do if n:find(p) then return k end end return 50 end
local function sort()
  if not mine() or not player.exists() then return ui.notify("Sorting works in your own worlds") end
  local b, list, check = bag(), {}, {} for n = 10, 36 do local i = b[n] if i then list[#list + 1] = i check[#check + 1] = ("if items entity @s %s %s"):format(slotName(n), i.id) else check[#check + 1] = ("unless items entity @s %s *"):format(slotName(n)) end end
  table.sort(list, function(x, y) local p, q = rank(x), rank(y) if p ~= q then return p < q end if x.id ~= y.id then return x.id < y.id end if x.count ~= y.count then return x.count > y.count end return x.slot < y.slot end)
  local moved, go = false, "execute if data storage survival:bag {ok:1b} run " for k, i in ipairs(list) do if i.slot ~= 9 + k then moved = true end end if not moved then return end
  cmd("data modify storage survival:bag ok set value 0b")
  cmd("execute " .. table.concat(check, " ") .. " run data modify storage survival:bag ok set value 1b") -- only if the bag is still as we saw it
  cmd(go .. "summon minecraft:chest_minecart ~ -60 ~ {Tags:[survival_sort],NoGravity:1b,Invulnerable:1b,Silent:1b}")
  cmd("execute unless entity @e[tag=survival_sort] run data modify storage survival:bag ok set value 0b")
  for k, i in ipairs(list) do cmd(go .. ("item replace entity @e[tag=survival_sort,limit=1] container.%d from entity @s %s"):format(k - 1, slotName(i.slot))) end
  for n = 10, 36 do cmd(go .. (n - 9 <= #list and ("item replace entity @s %s from entity @e[tag=survival_sort,limit=1] container.%d"):format(slotName(n), n - 10) or ("item replace entity @s %s with air"):format(slotName(n)))) end
  for k = 1, #list do cmd(("item replace entity @e[tag=survival_sort] container.%d with air"):format(k - 1)) end cmd("kill @e[tag=survival_sort]")
  try(sound.play, "minecraft:item.armor.equip_leather", .6, 1.2)
end
K.group("Keys") K.key("sort", "Sort the inventory", "r", sort)

-- ---- places ----
storage.places = storage.places or {}
local here, worldId -- the list for this world, and the name the world carries in its own save
local function places() if mine() and not worldId then return {} end local k = mine() and "own:" .. worldId or "server:" .. tostring(try(game.server)) storage.places[k] = storage.places[k] or {} return storage.places[k] end
local function keep(list) local all = storage.places storage.places = all return list end
local function mark()
  if not player.exists() then return end local x, y, z = player.pos() local l, d = places(), player.dimension()
  for i, p in ipairs(l) do if p.d == d and abs(p.x - x) < 6 and abs(p.z - z) < 6 then table.remove(l, i) keep(l) return ui.notify("Waypoint removed") end end
  l[#l + 1] = { x = floor(x), y = floor(y), z = floor(z), d = d, n = tostring(#l + 1) } keep(l) ui.notify("Waypoint " .. #l .. " placed")
end
K.key("mark", "Waypoint: place or remove", "n", mark)

local dead
local function life()
  local hp = player.health() if hp > 0 then dead = false return end if dead then return end dead = true
  local x, y, z = player.pos() local l, d = places(), player.dimension() for i = #l, 1, -1 do if l[i].grave then table.remove(l, i) end end
  l[#l + 1] = { x = floor(x), y = max(-60, floor(y)), z = floor(z), d = d, n = "Your items", grave = true } keep(l)
  if settings.grave and mine() then for _, t in ipairs({ .2, 1 }) do timer.after(t, function()
    cmd(("execute in %s positioned %.1f %.1f %.1f as @e[type=minecraft:item,distance=..12] run data merge entity @s {Age:-32768,Invulnerable:1b}"):format(d, x, y, z)) end) end end
end
local function found() local l, d = places(), player.dimension() local x, y, z = player.pos() for i = #l, 1, -1 do local p = l[i] if p.grave and not dead and p.d == d and abs(p.x - x) < 3 and abs(p.y - y) < 4 and abs(p.z - z) < 3 then table.remove(l, i) keep(l) end end end

-- ---- zoom ----
local fov, zoom = nil, 0 if storage.fov then try(game.setOption, "fov", storage.fov) storage.fov = nil end
K.key("zoomKey", "Zoom (hold)", "c") K.slider("zoomTo", "Zoom strength", 30, 10, 60, 5)
on("frame", function()
  local want = player.exists() and K.down("zoomKey")
  if want and not fov then fov = game.option("fov") storage.fov = fov zoom = fov end if not fov then return end
  local to = want and max(8, 60 - (settings.zoomTo or 30)) or fov zoom = zoom + (to - zoom) * .35 if abs(zoom - to) < .6 then zoom = to end game.setOption("fov", floor(zoom + .5)) if not want and zoom == fov then fov = nil storage.fov = nil end
end)
on("unload", function() if fov then game.setOption("fov", fov) storage.fov = nil end end)

-- ---- the map ----
local W, H, tint, map, mapX, mapZ, rows, row, hue = 64, 64, {}, nil, 0, 0, {}, 0, {}
local COLOUR = { { "water", 52, 98, 190 }, { "ice", 160, 196, 240 }, { "lava", 235, 110, 20 }, { "snow", 240, 246, 250 }, { "powder", 240, 246, 250 }, { "cherry_leaves", 240, 170, 200 }, { "spruce_leaves", 56, 92, 60 }, { "pale_oak", 150, 156, 150 }, { "jungle_leaves", 40, 130, 32 }, { "acacia_leaves", 110, 140, 46 }, { "leaves", 60, 120, 44 }, { "grass_block", 112, 168, 72 }, { "moss", 92, 122, 44 }, { "mycelium", 120, 104, 116 }, { "podzol", 112, 78, 36 },
  { "red_sand", 192, 102, 38 }, { "sand", 220, 208, 160 }, { "farmland", 110, 72, 42 }, { "path", 150, 124, 68 }, { "wheat", 212, 186, 70 }, { "hay", 200, 168, 30 }, { "dirt", 134, 96, 66 }, { "mud", 84, 78, 82 }, { "gravel", 134, 128, 126 }, { "clay", 158, 164, 176 }, { "brick", 150, 88, 72 }, { "deepslate", 78, 78, 84 }, { "blackstone", 44, 38, 46 }, { "nether", 104, 38, 38 }, { "warped", 30, 120, 118 }, { "crimson", 124, 26, 42 }, { "basalt", 76, 74, 80 }, { "end_stone", 220, 222, 160 }, { "obsidian", 24, 18, 36 }, { "calcite", 224, 224, 220 }, { "diorite", 196, 196, 198 }, { "granite", 154, 108, 88 }, { "terracotta", 158, 96, 66 }, { "white", 232, 234, 234 }, { "red", 160, 40, 36 }, { "blue", 54, 60, 160 }, { "dark_oak", 70, 46, 24 }, { "log", 110, 84, 50 }, { "wood", 110, 84, 50 }, { "plank", 160, 128, 76 }, { "stone", 126, 126, 128 }, { "andesite", 126, 126, 128 }, { "tuff", 106, 108, 100 } }
local function colour(id) local c = hue[id] if c == nil then c = { 118, 118, 112 } for _, k in ipairs(COLOUR) do if id:find(k[1], 1, true) then c = { k[2], k[3], k[4] } break end end hue[id] = c end return c end
local THIN = {} local function seeThrough(id) local t = THIN[id] if t == nil then local n = short(id) t = (n:find("air$") or n == "light") and 1 or (n == "short_grass" or n == "tall_grass" or n == "fern" or n:find("flower") or n:find("tulip") or n:find("bush") or n:find("torch") or n:find("glass") or n:find("dead") or n:find("dry_grass") or n:find("petals") or n:find("litter") or n:find("vine")) and 2 or 0 THIN[id] = t end return t end
local function top(x, z, near, roof) -- the highest block here, starting from how high the last one was
  local y = near + 3 if seeThrough(world.block(x, y, z)) == 0 then repeat y = y + 2 until y > roof or seeThrough(world.block(x, y, z)) == 1 end
  for q = y, max(-62, y - 90), -1 do local id = world.block(x, q, z) if seeThrough(id) == 0 then return q, id end end return y - 90, "minecraft:air"
end
local heights = {}
local PAL, SIGN, INK = {}, {}, {} do local n = 35 local function add(c) local k = c[1] .. "," .. c[2] .. "," .. c[3] if SIGN[k] then return end SIGN[k] = {} for s = 1, 2 do if n == 92 then n = 93 end SIGN[k][s] = string.char(n) local m = s == 1 and 1 or .84 INK[string.char(n)] = string.char(floor(c[1] * m), floor(c[2] * m), floor(c[3] * m)) n = n + 1 end end for _, k in ipairs(COLOUR) do add({ k[2], k[3], k[4] }) end add({ 118, 118, 112 }) end
local tiles, tilesKey, changed, tileCount = {}, nil, {}, 0
local function mapKey() if mine() and not worldId then return end return (mine() and worldId or "server:" .. tostring(try(game.server))) .. ":" .. player.dimension() end
local function saveMap() if not tilesKey or not next(changed) then return end local all = storage.maps or {} local m = all[tilesKey] or {} for k in pairs(changed) do m[k] = table.concat(tiles[k]) end all[tilesKey] = m storage.maps = all changed = {} end
local function openMap() local k = mapKey() if k == tilesKey then return k end saveMap() tiles, tilesKey, changed, tileCount = {}, k, {}, 0 for q, s in pairs(k and storage.maps and storage.maps[k] or {}) do local t = {} for i = 1, #s do t[i] = s:sub(i, i) end tiles[q] = t tileCount = tileCount + 1 end return k end
local function ink(x, z, c, low) if not tilesKey then return end local k = (x >> 6) .. "," .. (z >> 6) local t = tiles[k]
  if not t then if tileCount >= 500 then return end t = {} for i = 1, 1024 do t[i] = " " end tiles[k] = t tileCount = tileCount + 1 end
  local i, s = ((z & 63) >> 1) * 32 + ((x & 63) >> 1) + 1, SIGN[c[1] .. "," .. c[2] .. "," .. c[3]][low and 2 or 1] if t[i] ~= s then t[i] = s changed[k] = true end end
local function drawMap(px, py, pz)
  if row == 0 then mapX, mapZ, rows = floor(px) - W // 2, floor(pz) - H // 2, {} local id = world.block(floor(px), floor(py), floor(pz)) end
  local under = world.light(floor(px), floor(py) + 1, floor(pz)) < 5 and try(player.dimension) ~= "minecraft:overworld" local roof = under and py + 6 or 318
  for _ = 1, 2 do if row < H then local z, line, near = mapZ + row, { "\0" }, heights[0] or floor(py)
      for i = 0, W - 1 do local y, id = top(mapX + i, z, near, roof) local c, north = colour(id), heights[i] or y local s = id:find("water") and 1 or y > north and 1.14 or y < north and .82 or 1 heights[i] = y near = y if not under and id ~= "minecraft:air" and (mapX + i) % 2 == 0 and z % 2 == 0 then ink(mapX + i, z, c, s < 1) end
        line[#line + 1] = string.char(min(255, floor(c[1] * s)), min(255, floor(c[2] * s)), min(255, floor(c[3] * s))) end
      rows[#rows + 1] = table.concat(line) row = row + 1 end end
  if row >= H then row = 0 heights = {} local t = try(textures.fromData, PNG.make(W, H, table.concat(rows))) if t then if map then try(textures.release, map.t) end map = { t = t, x = mapX, z = mapZ } end end
end

local GRAVE = 0xFFC9867A
local view -- the big map: { x, z, zoom, tex, old }
local function paper(k) local t, rows = tiles[k], {} for z = 0, 31 do rows[#rows + 1] = "\0" for x = 1, 32 do rows[#rows + 1] = INK[t[z * 32 + x]] or "\24\26\32" end end return try(textures.fromData, PNG.make(32, 32, table.concat(rows))) end
local function button(ctx, s, x, y, mx, my) local over = mx >= x and mx < x + 18 and my >= y and my < y + 18 ctx:fill(x, y, x + 18, y + 18, over and L.accent or L.panel) ctx:text(s, x + 7, y + 5, over and 0xFF17181A or L.text, false) end
local atlas = ui.screen({ title = "", pause = false, closeOnEsc = true,
  render = function(_, ctx, mx, my) if not view then return end local w, h, s = ctx.width, ctx.height, view.zoom ctx:fill(0, 0, w, h, 0xFF181A20) local made = 0
    local size = 64 * s for tx = floor((view.x - w / 2 / s) / 64), floor((view.x + w / 2 / s) / 64) do for tz = floor((view.z - h / 2 / s) / 64), floor((view.z + h / 2 / s) / 64) do local k = tx .. "," .. tz
      if tiles[k] and not view.tex[k] and made < 3 then view.tex[k] = paper(k) made = made + 1 end
      if view.tex[k] then local x0, y0 = floor(w / 2 + (tx * 64 - view.x) * s), floor(h / 2 + (tz * 64 - view.z) * s) ctx:image(view.tex[k], x0, y0, floor(w / 2 + (tx * 64 + 64 - view.x) * s) - x0, floor(h / 2 + (tz * 64 + 64 - view.z) * s) - y0) end end end
    local function at(x, z) return floor(w / 2 + (x - view.x) * s), floor(h / 2 + (z - view.z) * s) end
    for _, p in ipairs(here or {}) do if p.d == player.dimension() then local a, b = at(p.x, p.z) local c = p.grave and GRAVE or L.accent ctx:fill(a - 2, b - 2, a + 3, b + 3, 0xFF000000) ctx:fill(a - 1, b - 1, a + 2, b + 2, c) ctx:text(p.n, a + 5, b - 3, c, true) end end
    local px, _, pz = player.pos() local a, b = at(px, pz) local yaw = math.rad(player.yaw()) ctx:fill(a - 2, b - 2, a + 3, b + 3, 0xFF000000) ctx:fill(a - 1, b - 1, a + 2, b + 2, 0xFFFFFFFF) local u, v = floor(a - math.sin(yaw) * 6), floor(b + math.cos(yaw) * 6) ctx:fill(u, v, u + 2, v + 2, L.accent)
    ctx:text(floor(view.x + (mx - w / 2) / s) .. "  " .. floor(view.z + (my - h / 2) / s), 6, h - 13, 0xFFD0D0D0, true) button(ctx, "+", w - 24, h - 46, mx, my) button(ctx, "-", w - 24, h - 24, mx, my) view.w, view.h = w, h end,
  onClick = function(_, x, y) if not view or not view.w then return end local w, h = view.w, view.h
    if x >= w - 24 and y >= h - 46 then if y < h - 26 then view.zoom = min(4, view.zoom * 2) else view.zoom = max(.25, view.zoom / 2) end else view.x, view.z = view.x + (x - w / 2) / view.zoom, view.z + (y - h / 2) / view.zoom end return true end })
local function fold() if view then for _, t in pairs(view.tex) do try(textures.release, t) end view = nil end end
K.key("worldmap", "World map", "k", function() fold() openMap() local x, _, z = player.pos() view = { x = x, z = z, zoom = 1, tex = {} } ui.open(atlas) end)

-- ---- what is on the screen ----
local FOOD = { apple = 4, baked_potato = 5, beetroot = 1, beetroot_soup = 6, bread = 5, carrot = 3, chorus_fruit = 4, cooked_beef = 8, cooked_chicken = 6, cooked_cod = 5, cooked_mutton = 6, cooked_porkchop = 8, cooked_rabbit = 5, cooked_salmon = 6, cookie = 2, dried_kelp = 1, enchanted_golden_apple = 4, glow_berries = 2, golden_apple = 4, golden_carrot = 6, honey_bottle = 6, melon_slice = 2, mushroom_stew = 6, potato = 1, pumpkin_pie = 8, rabbit_stew = 10, beef = 3, chicken = 2, cod = 2, mutton = 2, porkchop = 3, rabbit = 3, salmon = 2, rotten_flesh = 4, suspicious_stew = 6, sweet_berries = 2, tropical_fish = 1 }
local WHITE = 0xFFFFFFFF
local state, look, mobs, line1, line2, warned = {}, nil, {}, "", "", nil
local function label(ctx, s, x, y, c) local w = ctx:textWidth(s) ctx:fill(x - w // 2 - 3, y - 3, x + w // 2 + 4, y + 10, L.back) ctx:text(s, x - w // 2, y, c or L.text, false) end
hud.add("survival", function(ctx)
  if not state.on or game.screen() and not K.editing then return end local w, h = ctx.width, ctx.height local x, y, z = player.pos()
  -- waypoints in the world
  for _, p in ipairs(settings.marks and not K.editing and here or {}) do if p.d == state.d then local a, b, q = camera.project(p.x + .5, p.y + 1.5, p.z + .5) if a and b and a > 0 and a < w and b > 0 and b < h then local far = floor(math.sqrt((p.x - x) ^ 2 + (p.y - y) ^ 2 + (p.z - z) ^ 2)) if far > 3 then label(ctx, p.n .. "  " .. far .. "m", floor(a), floor(b), p.grave and GRAVE or L.accent) end end end end
  if settings.map and map then local size, x0, my = settings.mapSize or 72, 1, 1 K.draw(ctx, "map", size + 2, size + 2, function(ctx) local k = size / W ctx:fill(0, 0, size + 2, size + 2, L.panel) ctx:image(map.t, x0, my, size, size)
    local function dot(wx, wz, c, r, edge) local a, b = (wx - map.x) * k, (wz - map.z) * k if edge then a, b = max(1, min(size - 2, a)), max(1, min(size - 2, b)) elseif a < 1 or b < 1 or a > size - 1 or b > size - 1 then return end a, b = floor(x0 + a), floor(my + b) ctx:fill(a - r, b - r, a + r + 1, b + r + 1, c) end
    for _, m in ipairs(mobs) do dot(m.x, m.z, m.c, 0) end for _, p in ipairs(here or {}) do if p.d == state.d then dot(p.x, p.z, p.grave and GRAVE or L.accent, 1, true) end end
    local yaw = math.rad(player.yaw()) dot(x - math.sin(yaw) * 4, z + math.cos(yaw) * 4, L.accent, 0) dot(x, z, WHITE, 1) end) end
  local two = settings.place and settings.clock if settings.place or settings.clock then K.draw(ctx, "info", max(settings.place and ctx:textWidth(line1) or 0, settings.clock and ctx:textWidth(line2) or 0), two and 19 or 9, function(ctx) if settings.place then K.text(ctx, line1, 0, 0) end if settings.clock then K.text(ctx, line2, 0, two and 10 or 0, L.dim) end end) end
  if settings.target and (look or K.editing) then local t = look or { t = "Oak Log" } local r = ctx:textWidth(t.t) + 8 K.draw(ctx, "target", r, t.hp and 16 or 13, function(ctx) label(ctx, t.t, r // 2, 3) if t.hp and settings.targetLife then ctx:fill(0, 14, r, 15, 0x50000000) ctx:fill(0, 14, floor(r * t.hp), 15, GRAVE) end end) end
  if state.survival and not K.editing then local i = state.item
    if settings.food and i and FOOD[short(i.id)] then K.draw(ctx, "food", 40, 9, function(ctx) K.text(ctx, "+" .. FOOD[short(i.id)] .. " food", 0, 0, L.accent) end) end
    if settings.worn and i and i.maxDamage > 0 and i.damage / i.maxDamage > .75 then local n = i.maxDamage - i.damage K.draw(ctx, "worn", 46, 9, function(ctx) K.text(ctx, n .. " left", 0, 0, n / i.maxDamage < .1 and GRAVE or L.accent) end) end end
end)
local HOSTILE = {} for n in ("zombie husk drowned skeleton stray bogged creeper spider cave_spider witch enderman slime phantom pillager vindicator evoker ravager vex blaze ghast magma_cube wither_skeleton hoglin piglin_brute zoglin guardian elder_guardian shulker silverfish endermite warden breeze zombie_villager parched"):gmatch("%S+") do HOSTILE["minecraft:" .. n] = true end

local ticks = 0
on("tick", function()
  if not player.exists() then state.on = false return end ticks = ticks + 1 state.on = true
  local x, y, z = player.pos() work() refill() life()
  if settings.map then if ticks % 20 == 0 then openMap() end drawMap(x, y, z) end if ticks % 3 == 0 then glow(x, y, z) end if view and not game.screen() then fold() end if ticks % 1200 == 0 then saveMap() end
  if ticks % 4 == 0 then state.item, state.survival, state.d = player.heldItem(), playing(), player.dimension() here = places() found()
    local l = settings.target and player.lookingAt() look = nil
    if l and l.type == "block" then look = { t = pretty(l.id) } elseif l and l.entity then local e = l.entity local hp, top = l.health, l.maxHealth if type(e) == "table" then hp, top = e.health, e.maxHealth end look = { t = l.name or pretty(l.id) } if hp and top and top > 0 then look.hp = max(0, min(1, hp / top)) if settings.targetLife then look.t = look.t .. "  " .. math.ceil(hp) .. "/" .. math.ceil(top) end end end end
  if ticks % 10 == 0 then mobs = {} if settings.map and settings.mapMobs then for _, e in pairs(world.entities(40)) do if e.health and abs(e.y - y) < 20 then mobs[#mobs + 1] = { x = e.x, z = e.z, c = e.isPlayer and WHITE or HOSTILE[e.type] and 0xFFCF7466 or 0xFFC4D2B4 } end end end
    local t = world.timeOfDay() local mins = floor((t / 1000 + 6) % 24 * 60) line1 = ("%d %d %d  %s"):format(floor(x), floor(y), floor(z), player.facing()) line2 = ("Day %d  %02d:%02d  %s"):format(world.day() + 1, mins // 60, mins % 60, pretty((player.biome() or ""):gsub("_foothills", "")))
    local i = state.item if settings.worn and state.survival and i and i.maxDamage > 0 and i.maxDamage - i.damage <= max(5, i.maxDamage * .05) then if warned ~= i.id then warned = i.id ui.notify(i.name .. " is almost broken") try(sound.play, "minecraft:block.note_block.bass", 1, .7) end elseif not i or warned ~= i.id then warned = nil end end
end)
local function askWorld() cmd(("execute unless data storage survival:world id run data modify storage survival:world id set value \"%d%04d\""):format(os.time(), math.random(0, 9999))) cmd('tellraw @s ["SURVIVALWORLD ",{nbt:"id",storage:"survival:world"}]') end
on("chat_receive", function(e) local id = tostring(e.message):match("^SURVIVALWORLD%s*%p*(%d+)%p*$") if id then worldId = id e:cancel() end end)
on("tick", function() if not worldId and ticks % 40 == 10 and player.exists() and mine() then askWorld() end end)
on("world_leave", function() saveMap() end)
on("unload", function() saveMap() fold() end)
on("world_join", function() tiles, tilesKey, changed, tileCount = {}, nil, {}, 0 if mine() then dark() end worldId = nil jobs, taken, hand, dead, map, row, heights = {}, {}, nil, false, nil, 0, {} end)

-- ---- recipes that save time ----
local function r(kind, t) local ok, err = pcall(recipes[kind], t) if not ok then mod.warn(tostring(err)) end end
for _, k in ipairs({ "oak", "spruce", "birch", "jungle", "acacia", "dark_oak", "mangrove", "cherry", "pale_oak" }) do
  r("shaped", { id = k .. "_logs_to_chests", pattern = { "LLL", "L L", "LLL" }, key = { L = "minecraft:" .. k .. "_log" }, result = "minecraft:chest", count = 4 })
  r("shaped", { id = k .. "_logs_to_sticks", pattern = { "L", "L" }, key = { L = "minecraft:" .. k .. "_log" }, result = "minecraft:stick", count = 16 })
end
r("smelting", { id = "flesh_to_leather", input = "minecraft:rotten_flesh", result = "minecraft:leather" })
r("shapeless", { id = "wool_to_string", ingredients = { "minecraft:white_wool" }, result = "minecraft:string", count = 4 })
r("shapeless", { id = "gravel_to_flint", ingredients = { "minecraft:gravel", "minecraft:gravel", "minecraft:gravel" }, result = "minecraft:flint", count = 3 })
K.ready()
