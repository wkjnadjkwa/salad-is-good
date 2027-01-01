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

-- ---- menu ----
local GREEN, WHITE, GREY, DARK = 0xFF3E8E4F, 0xFFFFFFFF, 0xFFB4B9C4, 0xFF2A2F3A
local rows, menu = {}, nil
local function box(ctx, x, y, w, h, c) ctx:fill(x, y, x + w, y + h, c) end
local function mid(ctx, s, x, y, c, k) ctx:push(); ctx:translate(x, y); ctx:scale(k or 1); ctx:text(s, -ctx:textWidth(s) / 2, 0, c, false); ctx:pop() end
local function button(ctx, s, x, y, w, on, mx, my, f)
  local hot = mx >= x and mx < x + w and my >= y and my < y + 20
  box(ctx, x, y, w, 20, on and GREEN or hot and 0xFF3B4252 or DARK); mid(ctx, s, x + w / 2, y + 6, WHITE); rows[#rows + 1] = { x, y, w, f }
end
menu = ui.screen({ title = "", pause = false, background = false, closeOnEsc = true,
  render = function(s, ctx, mx, my)
    rows = {}; local w, h = 220, 148; local x, y = floor((ctx.width - w) / 2), floor((ctx.height - h) / 2)
    box(ctx, x, y, w, h, 0xF2171A21); mid(ctx, "Tung Tung Turbo Potato", x + w / 2, y + 10, WHITE)
    mid(ctx, B.fps .. " FPS", x + w / 2, y + 28, WHITE, 2)
    for i, m in ipairs({ "max", "even", "off" }) do button(ctx, MODES[m].name, x + 8 + (i - 1) * 69, y + 54, 66, B.mode == m, mx, my, function() setMode(m) end) end
    local st = STEPS[B.step]
    mid(ctx, B.mode == "off" and "Your own settings" or (B.page and "Sharpness " .. floor(st[1] * 100) .. "%, " or "") .. st[2] .. " chunks", x + w / 2, y + 82, GREY)
    mid(ctx, not B.page and "Open the game from your site for more speed" or B.fast and "Fast start is on" or "Fast start is off in this browser", x + w / 2, y + 96, GREY)
    button(ctx, B.show and "FPS corner: on" or "FPS corner: off", x + 8, y + 118, 100, false, mx, my, function() B.show = not B.show; keep() end)
    button(ctx, "Done", x + 112, y + 118, 100, false, mx, my, function() ui.close(menu) end)
  end,
  onClick = function(s, x, y) for _, r in ipairs(rows) do if x >= r[1] and x < r[1] + r[3] and y >= r[2] and y < r[2] + 20 then r[4]() break end end return true end,
})
local function open() ui.open(menu) end
keys.bind({ id = "menu", label = "Tung Tung Turbo Potato menu", default = "b", onPress = open })
commands.register("boost", function() timer.after(.05, open) end, "Open Tung Tung Turbo Potato")
hud.add("fps", function(ctx)
  if B.show then box(ctx, 42, 3, 34, 11, 0x80000000); ctx:text(B.fps .. " fps", 44, 5, WHITE, false) end
end)
