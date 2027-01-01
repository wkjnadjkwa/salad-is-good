-- Tung Tung Chunk Muncher: makes the land around you before you walk there, so exploring does not stutter. Works in your own worlds.
-- It asks the game for a few chunks at a time, waits until they are made and saved, then lets them go again.
local floor, max, min, abs = math.floor, math.max, math.min, math.abs
local function cmd(c) return (pcall(commands.run, c)) end
settings.toggle("auto", { label = "Load land quietly while you stand still", default = true })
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

local WHITE, spots = 0xFFFFFFFF, {}
local function button(ctx, s, x, y, w, on, mx, my, f) local over = mx >= x and mx < x + w and my >= y and my < y + 18 ctx:fill(x, y, x + w, y + 18, on and 0xFF3F9150 or over and 0xFF4A5060 or 0xFF2C313C) ctx:text(s, x + (w - ctx:textWidth(s)) // 2, y + 5, WHITE, false) spots[#spots + 1] = { x, y, w, f } end
local function bar(ctx, x, y, w) local p = run.done / run.total ctx:fill(x, y, x + w, y + 4, 0xFF20242C) ctx:fill(x, y, x + floor(w * p), y + 4, 0xFF58C070) end
local screen = ui.screen({ title = "Tung Tung Chunk Muncher", pause = false, closeOnEsc = true,
  render = function(_, ctx, mx, my) spots = {} local x, y = ctx.width // 2 - 110, ctx.height // 2 - 60 ctx:fill(x, y, x + 220, y + 120, 0xF0161A22) ctx:text("Tung Tung Chunk Muncher", x + 10, y + 9, WHITE, false)
    if not game.isSingleplayer() then ctx:text("Works in your own worlds", x + 10, y + 30, 0xFFB0B6C2, false) return end
    for i, n in ipairs(SIZES) do button(ctx, tostring(n * 16), x + 10 + (i - 1) * 51, y + 26, 48, size == i, mx, my, function() size = i storage.size = i end) end
    if run and not run.quiet then bar(ctx, x + 10, y + 54, 200) local s = now - run.t local left = run.done > 3 and s / run.done * (run.total - run.done) or 0
      ctx:text(("%d of %d  %s"):format(run.done, run.total, left > 0 and ("%d:%02d left"):format(left // 60, floor(left % 60)) or ""), x + 10, y + 62, 0xFFB0B6C2, false) button(ctx, "Stop", x + 10, y + 78, 200, false, mx, my, stop)
    else button(ctx, "Load the land around me", x + 10, y + 52, 200, true, mx, my, function() start(SIZES[size]) end) button(ctx, settings.auto and "While standing still: on" or "While standing still: off", x + 10, y + 78, 200, false, mx, my, function() settings.auto = not settings.auto if run then stop() end end) end
  end,
  onClick = function(_, x, y) for _, s in ipairs(spots) do if x >= s[1] and x < s[1] + s[3] and y >= s[2] and y < s[2] + 18 then s[4]() return true end end end })
keys.bind({ id = "open", label = "Tung Tung Chunk Muncher", default = "j", onPress = function() if player.exists() then ui.open(screen) end end })
hud.add("land", function(ctx) if run and not run.quiet and not game.screen() then local w = 90 local x = ctx.width - w - 6 bar(ctx, x, ctx.height - 10, w) ctx:text("Loading land " .. floor(run.done / run.total * 100) .. "%", x, ctx.height - 21, WHITE, true) end end)
