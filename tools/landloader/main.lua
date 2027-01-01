-- Tung Tung Chunk Muncher: makes the land around you before you walk there, so exploring does not stutter. Works in your own worlds.
-- It asks the game for a few chunks at a time, waits until they are made and saved, then lets them go again.
local floor, max, min, abs = math.floor, math.max, math.min, math.abs
local function cmd(c) return (pcall(commands.run, c)) end
local K = require("kit") local L = K.look
K.page("Land", 5) K.toggle("auto", "Load land while you stand still", true, function(v) if not v and K.halt then K.halt() end end)
local SIZES, size = { 8, 16, 24, 32 }, storage.size or 2
local run, flight, waiting = nil, {}, 0 -- run: { list, at, done, total, quiet }
local now, still, px, pz, asked, lag, width = 0, 0, 0, 0, nil, 0, 1

--- Chunks from the middle outwards.
local function rings(cx, cz, from, to) local l = {} for r = from, to do for i = -r, r do for _, c in ipairs(r == 0 and { { 0, 0 } } or abs(i) == r and { { i, -r }, { i, r } } or { { i, -r }, { i, r }, { -r, i }, { r, i } }) do l[#l + 1] = { cx + c[1], cz + c[2] } end end end return l end
local function free(k) local f = flight[k] if not f then return end cmd(("execute in %s run forceload remove %d %d"):format(f.d, f.x * 16, f.z * 16)) flight[k] = nil waiting = waiting - 1 end
local function note() local l = {} for _, f in pairs(flight) do l[#l + 1] = { x = f.x, z = f.z, d = f.d } end storage.held = l end
local function stop() for k in pairs(flight) do free(k) end note() run = nil end
local function start(r, quiet) stop() local x, _, z = player.pos() run = { list = rings(floor(x / 16), floor(z / 16), 0, r), at = 1, done = 0, d = player.dimension(), quiet = quiet, t = now } run.total = #run.list end

on("chat_receive", function(e)
  local m = tostring(e.message) local k = m:match("^LANDLOADER (%-?%d+,%-?%d+)$") if not k then return end e:cancel()
  if flight[k] then lag = lag * .7 + (now - flight[k].t) * .3 free(k) if run then run.done = run.done + 1 end end
end)
on("tick", function()
  if not player.exists() or not game.isSingleplayer() then return end now = timer.time()
  local x, _, z = player.pos() if abs(x - px) + abs(z - pz) > .05 then still = now px, pz = x, z if run and run.quiet then stop() end end
  if not run then if settings.auto and now - still > 12 then local cx, cz = floor(x / 16), floor(z / 16) if asked ~= cx .. "," .. cz then asked = cx .. "," .. cz start(10, true) end end return end
  if run.d ~= player.dimension() then return stop() end
  -- one at a time on a slow computer, up to six when chunks come quickly and the picture is smooth
  local fps = game.fps() width = run.quiet and 1 or fps < 20 and 1 or lag > 2 and 2 or fps < 35 and 3 or 6
  local changed while waiting < width and run.at <= run.total do local c = run.list[run.at] run.at = run.at + 1 local k = c[1] .. "," .. c[2] changed = true
    flight[k] = { x = c[1], z = c[2], d = run.d, t = now } waiting = waiting + 1 cmd(("execute in %s run forceload add %d %d"):format(run.d, c[1] * 16, c[2] * 16)) end
  if changed then note() end
  if timer.ticks() % 5 == 0 then for k, f in pairs(flight) do cmd(('execute in %s if loaded %d 64 %d run tellraw @s "LANDLOADER %s"'):format(f.d, f.x * 16 + 8, f.z * 16 + 8, k)) if now - f.t > 60 then free(k) run.done = run.done + 1 end end end
  if run.done >= run.total then local quiet = run.quiet stop() if not quiet then ui.notify("The land is ready") end end
end)
on("world_join", function() run, flight, waiting, asked, still = nil, {}, 0, nil, timer.time() if game.isSingleplayer() then for _, f in pairs(storage.held or {}) do cmd(("execute in %s run forceload remove %d %d"):format(f.d, f.x * 16, f.z * 16)) end end storage.held = {} end)
on("unload", function() stop() end)
K.halt = function() if run and run.quiet then stop() end end

local function busy() return run and not run.quiet end
local function percent() return floor(run.done / run.total * 100) .. "%" end
K.spot("land", "Land", 90, 14, 1, 1, -6, -8)
K.choice("How far", { { 1, "128 blocks" }, { 2, "256 blocks" }, { 3, "384 blocks" }, { 4, "512 blocks" } }, 2, function() return size end, function(v) size = v storage.size = v end)
K.button("The land around you", function() return busy() and "Stop" or "Load" end, function() if not game.isSingleplayer() then return ui.notify("Works in your own worlds") end if busy() then stop() else start(SIZES[size]) end end)
K.live("Done", function() if not busy() then return "-" end local s = now - run.t local left = run.done > 3 and s / run.done * (run.total - run.done) or 0 return percent() .. (left > 0 and ("  %d:%02d"):format(left // 60, floor(left % 60)) or "") end)
K.group("Keys") K.key("open", "Open this page", "j", function() events.emit("tung:open", mod.id) end)
hud.add("land", function(ctx) if run and not run.quiet and not game.screen() then K.draw(ctx, "land", 90, 14, function(ctx) K.text(ctx, "Land " .. percent(), 0, 0) ctx:fill(0, 12, 90, 13, 0x40FFFFFF) ctx:fill(0, 12, floor(90 * run.done / run.total), 13, L.accent) end) end end)
K.ready()
