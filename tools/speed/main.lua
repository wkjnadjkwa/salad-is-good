-- Tung Tung Turbo Potato. Watches the frame rate and trades sharpness and distance for speed, only as much as it has to. B opens the menu.
local min, max, floor = math.min, math.max, math.floor
local function try(f, ...) if not f then return end local r = table.pack(pcall(f, ...)); if r[1] then return table.unpack(r, 2, r.n) end end
local HOST = "https://blockphone.invalid/boost/"
local function ask(path, fn) if http then try(http.get, HOST .. path, { timeout = 5 }, function(b) if fn then fn(b) end end) end end
-- From prettiest to fastest: { sharpness, chunks }. Sharpness needs the page on your site. Without it only the chunks change.
local STEPS = { { 1, 4 }, { .85, 4 }, { .72, 4 }, { .62, 4 }, { .62, 3 }, { .52, 3 }, { .45, 3 }, { .45, 2 }, { .38, 2 }, { .32, 2 } }
local MODES = { max = { name = "Max speed", goal = 50, from = 3 }, even = { name = "Balanced", goal = 32, from = 1 }, off = { name = "Off" } }
local B = { mode = "max", step = 3, page = false, fast = false, low = 0, high = 0, wait = 0, show = false, fps = 0, limit = 0 }
if type(storage) == "table" then B.mode = MODES[storage.mode] and storage.mode or "max"; B.show = storage.show == true; B.step = tonumber(storage.step) or 3 end
local function keep() if type(storage) == "table" then pcall(function() storage.mode, storage.show, storage.step = B.mode, B.show, B.step end) end end

local sent, chunks
-- The game tells a world how far you can see only when you join it. So join with the most we use, or distance taken away never comes back.
local function apply()
  if B.mode == "off" then return end
  local s = STEPS[B.step]; if not try(game.inWorld) then s = { s[1], STEPS[1][2] } end
  if B.page and s[1] ~= sent then sent = s[1]; ask("scale?v=" .. s[1]) end
  if s[2] ~= chunks then chunks = s[2]; try(game.setOption, "renderDistance", s[2]) end
  keep()
end
local function setMode(m)
  B.mode = m; B.low, B.high, B.wait, B.limit = 0, 0, 3, 0; ask("mode?v=" .. m)
  if m == "off" then sent, chunks = nil, nil; try(game.setOption, "framerateLimit", 120); try(game.setOption, "renderDistance", 4)
  else try(game.setOption, "framerateLimit", 60); B.step = MODES[m].from; sent, chunks = nil, nil; apply() end
  keep()
end
--- Once a second: too slow goes one step down, plenty of room for a while goes one step back up.
local function watch()
  local f = try(game.fps) or 0; B.fps = f
  if B.mode == "off" or f <= 0 or try(game.screen) or try(game.isPaused) then B.low, B.high = 0, 0 return end
  if B.wait > 0 then B.wait = B.wait - 1 return end
  local goal = MODES[B.mode].goal
  if f < goal * .9 then B.low, B.high = B.low + (f < goal * .6 and 2 or 1), 0 elseif f >= min(57, goal * 1.5) then B.low, B.high = 0, B.high + 1 else B.low, B.high = 0, 0 end
  B.limit = max(0, B.limit - 1)
  if B.low >= 4 and B.step < #STEPS then
    if B.tried then B.limit = 240 end -- going up did not work out, so leave it for a few minutes
    B.step, B.low, B.wait, B.tried = B.step + 1, 0, 2, nil; apply()
  elseif B.high >= 20 and B.step > 1 and B.limit == 0 then B.step, B.high, B.wait, B.tried = B.step - 1, 0, 2, true; apply()
  elseif B.high >= 10 then B.tried = nil end
end
local n, asked, inside = 0, false, nil
on("tick", function()
  local here = try(game.inWorld) == true; if here ~= inside then inside = here; apply() end
  if not asked then asked = true
    ask("hello", function(b) local m, s, f = tostring(b):match("^(%a+) ([%d%.]+) (%d)"); if not m then return end
      B.page, B.fast = true, f == "1"; s = tonumber(s); if MODES[m] then B.mode = m end
      for i, v in ipairs(STEPS) do if B.mode ~= "off" and v[1] == s and (STEPS[B.step] or {})[1] ~= s then B.step = i end end; sent = s; apply() end)
    apply()
  end
  n = n + 1; if n >= 20 then n = 0; watch() end
end)

-- ---- in the menu ----
local K = require("kit")
K.page("Speed", 4)
K.choice("Mode", { { "max", "Max speed" }, { "even", "Balanced" }, { "off", "Off" } }, "max", function() return B.mode end, setMode)
K.live("Now", function() return B.fps .. " fps" end)
K.live("Picture", function() local st = STEPS[B.step] return B.mode == "off" and "Your own settings" or (B.page and floor(st[1] * 100) .. "%, " or "") .. st[2] .. " chunks" end)
K.switch("Show fps", false, function() return B.show end, function(v) B.show = v keep() end)
K.spot("fps", "Fps", 30, 9, 0, 0, 42, 4)
K.group("Keys") K.key("menu", "Open this page", "b", function() events.emit("tung:open", mod.id) end)
commands.register("boost", function() timer.after(.05, function() events.emit("tung:open", mod.id) end) end, "Open Tung Tung Turbo Potato")
hud.add("fps", function(ctx)
  if B.show and (not try(game.screen) or K.editing) then local s = B.fps .. " fps" K.draw(ctx, "fps", ctx:textWidth(s), 9, function(ctx) K.text(ctx, s, 0, 0) end) end
end)
K.ready()
