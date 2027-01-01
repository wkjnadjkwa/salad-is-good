-- Tung Tung Wildlife Sahur: deer, bears, ducks, raccoons, wild boars, capybaras, squirrels and elephants.
-- Each one is one of the game's own animals made invisible, with a body of display pieces riding on it (see build.js), so friends without mods see them too.
-- Whoever runs the world does the work, with commands. With the mods off, tools/wildlife-off turns them back into normal animals. With the mods on again they are wildlife again.
local B, K = require("bodies"), require("kit")
local KINDS, LEAD, BYNAME, CALLS = { "deer", "bear", "duck", "raccoon", "boar", "capybara", "squirrel", "elephant" }, {}, {}, {}
for id, a in pairs(B) do BYNAME[a.name] = a if a.weight then LEAD[a.kind] = id a.lives = {} for _, b in ipairs(a.live) do a.lives[b] = true end end if a.call then CALLS[#CALLS + 1] = id end end
local LABEL = { deer = "Deer", bear = "Brown bears", duck = "Ducks", raccoon = "Raccoons", boar = "Wild boars", capybara = "Capybaras", squirrel = "Squirrels", elephant = "Elephants" }
K.page("Wildlife", 6) K.slider("amount", "How many around you", 10, 0, 24, 1) K.toggle("calls", "Animal sounds", true) K.group("Animals")
for _, k in ipairs(KINDS) do K.toggle(k, LABEL[k], true) end
K.ready()

local function run(c, ...) if select("#", ...) > 0 then c = c:format(...) end pcall(commands.run, c) end
-- groups of animals, left open so more can be added before the "]"
local ANY, rnd = "@e[type=#tungwild:base,tag=tw", math.random
local ALL, NEAR, RIDE = ANY .. ".on", ANY .. ".near", "@e[type=minecraft:item_display,tag=tw."
local function pose(who, p) run("execute as " .. who .. "] on passengers if entity @s[tag=tw.m] run data modify entity @s {} merge from entity @s data." .. p) end
local function mark(who, t) run("tag " .. who .. "] add tw." .. t) end
local function unmark(who, t) run("tag " .. who .. "] remove tw." .. t) end

-- ---- putting a body on ----
local function body(a, young) local l = {} for i, p in ipairs(young and a.baby or a.adult) do if not (a.rare and a.rare[1] == i and rnd() > a.rare[2]) then l[#l + 1] = p end end return l end
local function dress(id, young) -- one that has none yet: a newborn, one that grew up, or one from before the mods were off
  local a, me = B[id], ANY .. ".me,limit=1]"
  run("execute as @p run tag @e[type=minecraft:%s,tag=tw.%s,tag=!tw.on,predicate=%stungwild:baby,limit=1,sort=nearest] add tw.me", a.base, id, young and "" or "!")
  for _, p in ipairs(body(a, young)) do run("execute at " .. me .. " run summon minecraft:item_display ~ ~ ~ {" .. p:gsub('Tags:%[', 'Tags:["tw.n",', 1) .. "}") end
  run("execute as " .. RIDE .. "n] run ride @s mount " .. me) unmark(RIDE .. "n", "n")
  run("execute as " .. me .. ' run data merge entity @s {CustomName:"' .. a.name .. '",' .. a.mob .. "}") run("effect give " .. me .. " minecraft:invisibility infinite 0 true")
  if young then run("tag " .. me .. " add tw.baby") end run("tag " .. me .. " add tw.on") run("tag " .. me .. " remove tw.me")
end
local function undress(who)
  mark(who, "u") local u = ANY .. ".u" run("execute as " .. u .. "] on passengers if entity @s[tag=tw.p] run kill @s") run("effect clear " .. u .. "] minecraft:invisibility") run("execute as " .. u .. "] run data remove entity @s CustomName")
  for _, t in ipairs({ "baby", "near", "w", "i", "on", "u" }) do unmark(u, t) end
end

-- ---- new ones, now and then, far enough away and never near a village ----
local OVER, SPOTS = " positioned over motion_blocking_no_leaves", { "~ ~ ~", "~2 ~ ~1", "~-1 ~ ~2", "~1 ~ ~-2", "~-2 ~ ~-1" }
local function tags(id, on) return 'Tags:["tw","tw.' .. id .. '","tw.k.' .. B[id].kind .. '"' .. (on and ',"tw.on"' or "") .. "]," end
local function whole(id, where) -- one with its body on, in one go
  local a = B[id] local l = body(a) for i, p in ipairs(l) do l[i] = '{id:"minecraft:item_display",' .. p .. "}" end
  run("execute " .. where .. " run summon minecraft:" .. a.base .. " ~ ~ ~ {" .. tags(id, true) .. 'CustomName:"' .. a.name .. '",' .. (a.health and "Health:" .. a.health .. "f," or "") .. a.mob .. ',active_effects:[{id:"minecraft:invisibility",duration:-1,show_particles:0b,show_icon:0b}],Passengers:[' .. table.concat(l, ",") .. "]}")
end
local function pick(here) -- a kind that lives there. here is nil for a friend, whose surroundings this game may not know
  local sum, l = 0, {} for _, k in ipairs(KINDS) do local a = B[LEAD[k]] if settings[k] and (not here or a.lives[here]) then sum = sum + a.weight l[#l + 1] = a end end
  local r = rnd() * sum for _, a in ipairs(l) do r = r - a.weight if r <= 0 then return a end end
end
local function spawn(count)
  local cap, here = math.floor(settings.amount or 10), nil if cap < 1 then return end
  local friends, turn, far = #world.players() > 1 and rnd() < .5, rnd() * 6.283, 22 + rnd() * 24 local dx, dz = math.floor(math.cos(turn) * far), math.floor(math.sin(turn) * far)
  if not friends then if count >= cap then return end local x, y, z = player.pos() here = world.biome(x + dx, y, z + dz) end
  local a = pick(here) if not a then return end local id = LEAD[a.kind]
  if friends then run("tag @r[name=!%s,gamemode=!spectator] add tw.pl", player.name()) else run("tag @a[name=%s,gamemode=!spectator] add tw.pl", player.name()) end
  run("scoreboard objectives add tw dummy") run("execute at @a[tag=tw.pl] store result score #n tw if entity " .. ANY .. ",distance=..80]")
  run("execute if score #n tw matches ..%d at @a[tag=tw.pl] if dimension minecraft:overworld positioned ~%d ~ ~%d if loaded ~ ~ ~" .. OVER .. " unless entity @a[distance=..20] unless entity @e[type=minecraft:villager,distance=..40] if biome ~ ~ ~ #tungwild:%s if block ~ ~-1 ~ #tungwild:%s run summon minecraft:marker ~ ~ ~ {Tags:[\"tw.spot\"]}", cap - 1, dx, dz, a.kind, a.wet and "wet" or "ground")
  run("tag @a remove tw.pl")
  local at = "at @e[type=minecraft:marker,tag=tw.spot,limit=1] positioned " for i = 1, rnd(a.group[1], a.group[2]) do whole(i == 2 and a.mate or id, at .. SPOTS[i] .. OVER) end
  if a.cub and rnd() < .5 then run("execute " .. at .. "~1 ~ ~1" .. OVER .. " run summon minecraft:" .. a.base .. " ~ ~ ~ {" .. tags(id) .. "Age:-24000," .. a.mob .. "}") end
  run("kill @e[type=minecraft:marker,tag=tw.spot]")
end
local function births() -- a young one next to its parents becomes one of them
  for _, k in ipairs(KINDS) do local id = LEAD[k] local a = B[id]
    local function new(as, when) run("execute as @e[type=minecraft:" .. a.base .. ",tag=!tw,tag=!tw.no,predicate=tungwild:baby" .. when .. "] at @s if entity @e[type=minecraft:" .. a.base .. ",tag=tw.k." .. k .. ",distance=..3] run data merge entity @s {" .. tags(as) .. B[as].mob .. "}") end
    if a.mate then new(a.mate, ",predicate=tungwild:half") end new(id, "")
  end
  run("tag @e[type=#tungwild:base,tag=!tw,tag=!tw.no] add tw.no")
end

-- ---- keeping them alive ----
local ticks, hearts, count = 0, {}, 0
local function look() -- what this game can see around: ones without a body, and ones that were just hit
  count = 0 local bare, now = nil, {}
  for _, e in ipairs(world.entities(80)) do local raw = e.name:gsub("_baby$", "")
    if B[raw] then bare = bare or e count = count + 1
    elseif BYNAME[e.name] and not e.isPlayer then count = count + 1 now[e.id] = e.health if hearts[e.id] and e.health < hearts[e.id] - .1 then run("execute at %s run particle minecraft:damage_indicator ~ ~.9 ~ .25 .25 .25 .05 3", e.uuid) end end end
  hearts = now if bare then dress((bare.name:gsub("_baby$", "")), bare.name:find("_baby$") ~= nil) end
end
local function step()
  local go = ANY .. ".mv" mark(NEAR .. ",predicate=tungwild:moving", "mv") pose(go, ticks % 10 < 5 and "w0" or "w1") pose(NEAR .. ",tag=tw.w,tag=!tw.mv", "stand")
  unmark(NEAR .. ",tag=tw.w,tag=!tw.mv", "w") mark(go, "w") unmark(go, "i") unmark(go, "mv")
end
local function bored() -- standing around: eating, looking, calling
  local some, go, sits = NEAR .. ",tag=tw.c", NEAR .. ",tag=tw.go", NEAR .. ",tag=tw.raccoon,nbt={Sitting:1b}" mark(NEAR .. ",tag=!tw.w,predicate=tungwild:third", "c")
  pose(some .. ",tag=tw.i", "stand") mark(some .. ",tag=!tw.i", "go") unmark(some, "i") unmark(some, "c")
  pose(go, rnd() < .5 and "graze" or "look") mark(go, "i") unmark(go, "go") pose(sits, "sit") mark(sits, "i")
  run("execute at " .. NEAR .. ",tag=tw.capybara] run effect give @a[distance=..4] minecraft:regeneration 5 0 true")
  run("execute as " .. NEAR .. ",tag=tw.raccoon,predicate=tungwild:gift] if data entity @s Owner at @s run loot spawn ~ ~.5 ~ loot tungwild:gift")
  if settings.calls and rnd() < .3 then local id = CALLS[rnd(#CALLS)] local c = B[id].call run("execute at %s,tag=tw.%s,limit=1,sort=random] run playsound minecraft:%s neutral @a ~ ~ ~ %s %s", NEAR, id, c[1], c[2], c[3]) end
end
on("world_join", function() ticks, hearts, count = 0, {}, 0 end)
on("tick", function()
  if not player.exists() or not game.isSingleplayer() or game.isPaused() then return end -- only whoever runs the world
  ticks = ticks + 1 if ticks < 40 then return end
  if ticks % 2 == 0 then run("execute as " .. NEAR .. "] at @s rotated ~ 0 on passengers run rotate @s ~ ~") end
  if ticks % 5 == 1 then step() elseif ticks % 5 == 3 then look() end
  if ticks % 20 == 2 then
    unmark(NEAR, "near") run("execute at @a run tag " .. ALL .. ",distance=..40] add tw.near") run("kill " .. RIDE .. "p,predicate=!tungwild:riding]")
    undress(ALL .. ",tag=tw.baby,predicate=!tungwild:baby")
    for _, l in ipairs({ { "", "raw" }, { ",predicate=tungwild:baby", "young" } }) do run("execute as " .. ANY .. ",tag=!tw.on" .. l[1] .. "] run data modify entity @s CustomName set from entity @s data." .. l[2]) end
  elseif ticks % 40 == 7 then bored() elseif ticks % 60 == 12 then births() elseif ticks % 80 == 27 then spawn(count) end
end)
