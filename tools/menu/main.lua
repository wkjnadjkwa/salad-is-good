-- Tung Tung Tweak Tweak: one menu for all the mods. Every key, every part of the screen, every setting. The mods hand in their pages through kit.lua.
local K = require("kit")
local floor, min, max, abs = math.floor, math.min, math.max, math.abs
local L = K.look
local function mix(a, b, t) return a + (b - a) * t end
local function alpha(c, a) -- never quite 0: the game draws that solid
  return max(1, floor(min(1, max(0, a)) * 255)) << 24 | c & 0xFFFFFF end

-- ---- how it looks ----
local ACCENT = { { "sand", "Sand", 0xFFD9CFBB }, { "sage", "Sage", 0xFFA9BBA3 }, { "mist", "Mist", 0xFFA6B6C4 }, { "clay", "Clay", 0xFFC9A292 }, { "plum", "Plum", 0xFFB3A6BF }, { "white", "White", 0xFFEDEDED } }
local TEXT = { { "soft", "Soft", 0xFFF1F0EC }, { "grey", "Grey", 0xFFC9CACC }, { "white", "White", 0xFFFFFFFF } }
local function of(list, id) for _, a in ipairs(list) do if a[1] == id then return a[3] end end return list[1][3] end
local function look()
  L.accent, L.text, L.shadow = of(ACCENT, storage.accent), of(TEXT, storage.text), settings.shadow ~= false
  L.back = alpha(0x0E0F11, (settings.back or 55) / 100) L.panel = alpha(0x111214, (settings.panel or 94) / 100) events.emit("tung:look", { accent = L.accent, text = L.text, shadow = L.shadow, back = L.back, panel = L.panel, dim = L.dim })
end
K.page("Look", 1)
K.choice("Colour", ACCENT, "sand", function() return storage.accent or "sand" end, function(v) storage.accent = v look() end)
K.choice("Text", TEXT, "soft", function() return storage.text or "soft" end, function(v) storage.text = v look() end)
K.slider("panel", "Menu background", 94, 40, 100, 2, "%", look)
K.slider("back", "Background on screen", 55, 0, 100, 5, "%", look)
K.slider("size", "Menu size", 100, 70, 150, 5, "%")
K.toggle("shadow", "Text shadow", true, look)
K.toggle("motion", "Smooth movement", true)
K.toggle("dim", "Darken the world behind", true)

-- ---- the game's own parts of the screen ----
local OWN = { hotbar = { "hotbar", "player_health", "vehicle_health", "experience_bar", "selected_item_name" }, boss = { "boss_bar" }, effects = { "effects" }, scores = { "scoreboard" }, action = { "action_bar" }, chat = { "chat" }, subtitles = { "subtitles" } }
K.spot("hotbar", "Hotbar", 182, 50, .5, 1, 0, 0) K.spot("boss", "Boss bar", 182, 20, .5, 0, 0, 0) K.spot("effects", "Effects", 76, 26, 1, 0, 0, 0) K.spot("scores", "Scores", 90, 80, 1, .5, 0, 0) K.spot("action", "Messages", 160, 12, .5, 1, 0, -60) K.spot("chat", "Chat", 200, 60, 0, 1, 2, -40) K.spot("subtitles", "Subtitles", 90, 30, 1, 1, -2, -35)
for id, parts in pairs(OWN) do local s = K.spots[id] for _, part in ipairs(parts) do
  hud.before(part, function(ctx) local W, H = ctx.width, ctx.height local x, y, k = s.place(W, H) local hx, hy = s.home(W, H) if id == "chat" and not K.editing and game.screen() then x, y, k = hx, hy, 1 end ctx:push() ctx:translate(x, y) if k ~= 1 then ctx:scale(k) end ctx:translate(-hx, -hy) end)
  hud.after(part, function(ctx) ctx:pop() end) end end
do local at = { hotbar = { .5, 1, 0, 0 }, boss = { .5, 0, 0, 0 }, effects = { 1, 0, 0, 0 }, scores = { 1, .5, 0, 0 }, action = { .5, 1, 0, -60 }, chat = { 0, 1, 2, -40 }, subtitles = { 1, 1, -2, -35 } }
  for id, h in pairs(at) do local s = K.spots[id] s.home = function(W, H) return floor(h[1] * (W - s.w) + h[3] + .5), floor(h[2] * (H - s.h) + h[4] + .5) end end end
local gone = {}
local function hide() for id, parts in pairs(OWN) do local off = K.spots[id].v.off if off or gone[id] then for _, p in ipairs(parts) do pcall(off and hud.hide or hud.show, p) end gone[id] = off end end end

-- ---- pages ----
local pages, list = {}, {}
events.on("tung:page", function(p) if type(p) ~= "table" or not p.id then return end pages[p.id] = p list = {} for _, q in pairs(pages) do if q.title then list[#list + 1] = q end end table.sort(list, function(a, b) return (a.order or 9) < (b.order or 9) end) look() end)
local function everyKey() local l = {} for _, p in ipairs(list) do local first = true for _, r in ipairs(p.rows) do if r.kind == "key" then if first then l[#l + 1] = { kind = "group", label = p.title == "Look" and "Menu" or p.title } first = false end l[#l + 1] = r end end end return l end
local function everySpot() local l = {} for _, p in ipairs(list) do for _, s in ipairs(p.spots) do l[#l + 1] = s end end return l end
local NICE = { ["left.shift"] = "L Shift", ["right.shift"] = "R Shift", ["left.control"] = "L Ctrl", ["right.control"] = "R Ctrl", ["left.alt"] = "L Alt", ["right.alt"] = "R Alt", space = "Space", tab = "Tab", enter = "Enter", ["page.up"] = "Page Up", ["page.down"] = "Page Down" }
local function keyName(k) if not k or k == "" or k == "none" then return "-" end return NICE[k] or #k == 1 and k:upper() or (k:gsub("%.", " "):gsub("^%l", string.upper)) end
local function twice(k) if not k or k == "" or k == "none" then return false end local n = 0 for _, r in ipairs(everyKey()) do if r.kind == "key" and r.get() == k then n = n + 1 end end return n > 1 end

-- ---- the menu ----
local tab, scroll, goal, wait, drag, hits, hover, slide = mod.id, 0, 0, nil, nil, {}, {}, {}
local shown, last, menu, editor, open = 0, 0, nil, nil, nil
local M = { k = 1, cx = 0, cy = 0, most = 0, W = 320, H = 240 } -- where the menu is, for clicks
local function edit(v) events.emit("tung:edit", v) end
local function arrange() ui.close(menu) ui.open(editor) edit(true) end
local function ease(t, id, to, dt) local v = t[id] or to v = settings.motion == false and to or v + (to - v) * min(1, dt * 14) if abs(v - to) < .004 then v = to end t[id] = v return v end
local function hit(x, y, w, h, press, hold) hits[#hits + 1] = { x, y, w, h, press, hold } end
local function inside(mx, my, x, y, w, h) return mx >= x and mx < x + w and my >= y and my < y + h end
local function right(ctx, s, x, y, c) ctx:text(s, x - ctx:textWidth(s), y, c, false) end
local DRAW = {}
function DRAW.toggle(ctx, r, x, y, w, dt) local on = ease(slide, r, r.get() and 1 or 0, dt) local a = x + w - 18
  ctx:fill(a, y + 5, a + 18, y + 13, 0x26FFFFFF) ctx:fill(a, y + 5, a + 18, y + 13, alpha(L.accent, on * .85)) local k = a + 1 + floor(on * 10 + .5) ctx:fill(k, y + 6, k + 6, y + 12, on > .5 and 0xFF17181A or 0xFF9A9CA0) end
function DRAW.slider(ctx, r, x, y, w, dt) local v = tonumber(r.get()) or r.default local t = ease(slide, r, (v - r.min) / (r.max - r.min), dt) local b = max(24, min(78, w - 46 - ctx:textWidth(r.label))) local a = x + w - 38 - b -- shorter when the window is narrow, clear of the words
  ctx:fill(a, y + 8, a + b, y + 10, 0x26FFFFFF) ctx:fill(a, y + 8, a + floor(b * t), y + 10, L.accent) local k = a + floor(b * t) ctx:fill(k - 1, y + 5, k + 2, y + 13, L.text) right(ctx, (v % 1 == 0 and floor(v) or ("%.1f"):format(v)) .. r.unit, x + w, y + 5, L.dim)
  return a, b end
local function nameOf(r) local v = r.get() for i, o in ipairs(r.options) do if o[1] == v then return o[2], i, o[3] end end return "-", 0 end
function DRAW.choice(ctx, r, x, y, w) local n, _, c = nameOf(r) right(ctx, n, x + w, y + 5, L.text) if c then local a = x + w - ctx:textWidth(n) - 13 ctx:fill(a, y + 5, a + 8, y + 13, c) end end
function DRAW.key(ctx, r, x, y, w) local on = wait == r local s = on and "..." or keyName(r.get()) local k = max(22, ctx:textWidth(s) + 10) local a = x + w - k
  ctx:fill(a, y + 2, a + k, y + 16, on and alpha(L.accent, .9) or 0x1CFFFFFF) ctx:text(s, a + (k - ctx:textWidth(s)) // 2, y + 5, on and 0xFF17181A or L.text, false) if not on and twice(r.get()) then ctx:fill(a - 6, y + 7, a - 3, y + 10, 0xFFC9A292) end end
local function say(r) return type(r.text) == "function" and r.text() or r.text or "" end
function DRAW.button(ctx, r, x, y, w, _, over) local s = say(r) local k = ctx:textWidth(s) + 14 local a = x + w - k ctx:fill(a, y + 2, a + k, y + 16, over and alpha(L.accent, .9) or 0x1CFFFFFF) ctx:text(s, a + 7, y + 5, over and 0xFF17181A or L.text, false) end
function DRAW.live(ctx, r, x, y, w) right(ctx, say(r), x + w, y + 5, L.dim) end
function DRAW.group() end

local function press(r, x, mx)
  if r.kind == "toggle" then r.set(not r.get())
  elseif r.kind == "choice" then local _, i = nameOf(r) r.set(r.options[i % #r.options + 1][1])
  elseif r.kind == "key" then wait = r elseif r.kind == "button" then r.press() end
  pcall(sound.play, "minecraft:ui.button.click", .18, 1.6)
end
local function back(r, o) if r.kind == "choice" then local _, i = nameOf(r) r.set(r.options[(i - 2) % #r.options + 1][1]) elseif r.kind == "key" then r.set("none") elseif r.default ~= nil and r.set then r.set(r.default) end end
local function rowsOf() if tab == "keys" then return everyKey() end for _, p in ipairs(list) do if p.id == tab then return p.rows end end return list[1] and list[1].rows or {} end
local function pick(t) if tab ~= t then tab, scroll, goal, wait = t, 0, 0, nil end end
local function unscale(x, y) local k = M.k or 1 return (x - M.cx) / k + M.cx, (y - M.cy) / k + M.cy end

menu = ui.screen({ title = "", pause = false, background = false, closeOnEsc = true,
  render = function(_, ctx, mx, my)
    local now = util.now() if now > 1e11 then now = now / 1000 end local dt = min(.1, max(0, now - last)) last = now hits = {}
    shown = settings.motion == false and 1 or min(1, shown + dt * 7) local open = 1 - (1 - shown) ^ 3
    local W, H = ctx.width, ctx.height if settings.dim ~= false then ctx:fill(0, 0, W, H, alpha(0x08090A, .45 * open)) end
    local k = (settings.size or 100) / 100 k = min(k, max(1, (W - 12) / 300)) local w, h = min(380, floor((W - 12) / k)), min(220, floor((H - 12) / k)) -- made narrower, never squeezed, so the letters stay sharp
    M.k, M.cx, M.cy = k, W / 2, H / 2 mx, my = unscale(mx, my)
    ctx:push() if k ~= 1 then ctx:translate(W / 2, H / 2) ctx:scale(k) ctx:translate(-W / 2, -H / 2) end ctx:translate(0, floor((1 - open) * 6))
    local x, y, nav = floor((W - w) / 2), floor((H - h) / 2), 96
    ctx:fill(x, y, x + w, y + h, alpha(L.panel, (L.panel >> 24) / 255 * open)) ctx:fill(x + nav, y + 12, x + nav + 1, y + h - 12, 0x14FFFFFF)
    -- the list on the left
    local at = y + 14
    local function entry(id, title, go) local over, on = inside(mx, my, x, at, nav, 17), tab == id local t = ease(hover, id, on and 1 or over and .45 or 0, dt)
      if on then ctx:fill(x + 8, at + 4, x + 10, at + 13, L.accent) end ctx:text(title, x + 14 + floor(t * 2), at + 5, on and L.text or over and L.text or L.dim, false) hit(x, at, nav, 17, go or function() pick(id) end) at = at + 17 end
    for i, p in ipairs(list) do entry(p.id, p.title) if i == 1 then entry("keys", "Keys") entry("layout", "Layout", arrange) at = at + 7 end end
    -- the rows on the right
    local rows, rx, rw, top, high = rowsOf(), x + nav + 14, w - nav - 28, y + 12, h - 24 local tall = 0 for _, r in ipairs(rows) do tall = tall + (r.kind == "group" and 20 or 18) end
    M.most = max(0, tall - high) goal = min(M.most, max(0, goal)) scroll = settings.motion == false and goal or mix(scroll, goal, min(1, dt * 16)) if abs(scroll - goal) < .3 then scroll = goal end
    ctx:pushClip(rx - 6, top, rx + rw + 6, top + high) local ry = top - floor(scroll + .5)
    for _, r in ipairs(rows) do local rh = r.kind == "group" and 20 or 18
      if ry + rh > top and ry < top + high then
        if r.kind == "group" then ctx:text(r.label, rx, ry + 8, alpha(L.accent, .8), false)
        else local over = my >= top and my < top + high and inside(mx, my, rx - 6, ry, rw + 12, rh) local t = ease(hover, r, over and 1 or 0, dt) if t > .02 then ctx:fill(rx - 6, ry, rx + rw + 6, ry + rh, alpha(0xFFFFFF, .045 * t)) end
          ctx:text(r.label, rx, ry + 5, L.text, false) local a, b = DRAW[r.kind](ctx, r, rx, ry, rw, dt, over)
          if r.kind ~= "live" then local y0, y1 = max(ry, top), min(ry + rh, top + high) hit(rx - 6, y0, rw + 12, y1 - y0, function(px, _, other) if other then back(r) elseif r.kind == "slider" then if px >= a - 6 then drag = { r = r, a = a, b = b } end else press(r) end end) end end end
      ry = ry + rh end
    ctx:popClip()
    if M.most > 0 then local bar = floor(high * high / tall) local by = top + floor((high - bar) * scroll / M.most) ctx:fill(x + w - 5, by, x + w - 3, by + bar, 0x2EFFFFFF) end
    if drag then do local r = drag.r local v = r.min + min(1, max(0, (mx - drag.a) / drag.b)) * (r.max - r.min) v = floor((v - r.min) / r.step + .5) * r.step + r.min if v ~= r.get() then r.set(v) end slide[r] = (v - r.min) / (r.max - r.min) end drag.up = mouse.isDown("left") and 0 or (drag.up or 0) + 1 if drag.up > 2 then drag = nil end end -- the last move counts too: on a slow computer a whole drag fits between two frames
    ctx:pop() end,
  onClick = function(_, x, y, b) x, y = unscale(x, y) local other = b == "right" or b == 1 if wait then wait = nil return true end for i = #hits, 1, -1 do local q = hits[i] if inside(x, y, q[1], q[2], q[3], q[4]) then q[5](x, y, other) return true end end return true end,
  onKey = function(_, key, code) key = tostring(key) if not wait then if key == settings.key_open then ui.close(menu) return true end return false end if key == "escape" or code == 256 then wait = nil return true end wait.set((key == "backspace" or key == "delete") and "none" or key) wait = nil return true end,
})

-- ---- moving things ----
local chosen, held, lines = nil, nil, {}
local function settle(s, x, y, W, H) -- holds on to the nearest side, so it stays there when the window changes
  local v = s.v local w, h = s.w * v.s, s.h * v.s x, y = min(W - w, max(0, x)), min(H - h, max(0, y)) local cx, cy = x + w / 2, y + h / 2
  v.ax = cx < W / 3 and 0 or cx > W * 2 / 3 and 1 or .5 v.ay = cy < H / 3 and 0 or cy > H * 2 / 3 and 1 or .5 v.dx, v.dy = x - v.ax * (W - w), y - v.ay * (H - h)
end
local function snap(s, x, y, W, H) lines = {} local w, h = s.w * s.v.s, s.h * s.v.s
  local function try(at, size, marks, up) local best, line, far = at, nil, 4 for _, m in ipairs(marks) do for _, e in ipairs({ 0, size / 2, size }) do local d = abs(at + e - m) if d < far then best, line, far = m - e, m, d end end end if line then lines[#lines + 1] = { up, line } end return best end
  local xs, ys = { 4, W / 2, W - 4 }, { 4, H / 2, H - 4 } for _, o in ipairs(everySpot()) do if o ~= s then local a, b = o.place(W, H) xs[#xs + 1] = a xs[#xs + 1] = a + o.w * o.v.s ys[#ys + 1] = b ys[#ys + 1] = b + o.h * o.v.s end end
  return try(x, w, xs, true), try(y, h, ys, false) end
local function resize(s, d, W, H) local x, y = s.place(W, H) local a, b = x + s.w * s.v.s / 2, y + s.h * s.v.s / 2 s.v.s = floor(min(3, max(.5, s.v.s + d)) * 20 + .5) / 20 settle(s, a - s.w * s.v.s / 2, b - s.h * s.v.s / 2, W, H) s.keep() end
editor = ui.screen({ title = "", pause = false, background = false, closeOnEsc = true,
  render = function(_, ctx, mx, my) hits = {} local W, H = ctx.width, ctx.height M.W, M.H = W, H ctx:fill(0, 0, W, H, 0x38000000)
    if held then if held.go or abs(mx - held.mx) + abs(my - held.my) > 1 then held.go = true local x, y = snap(held.s, mx - held.x, my - held.y, W, H) settle(held.s, x, y, W, H) end if mouse.isDown("left") then held.up = 0 else held.up = (held.up or 0) + 1 if held.up > 2 then if held.go then held.s.keep() end held, lines = nil, {} end end end -- the mouse's last place comes a picture later than the button
    for _, l in ipairs(lines) do local p = floor(l[2]) if l[1] then ctx:fill(p, 0, p + 1, H, alpha(L.accent, .6)) else ctx:fill(0, p, W, p + 1, alpha(L.accent, .6)) end end
    for _, s in ipairs(everySpot()) do local x, y, k = s.place(W, H) local w, h = floor(s.w * k), floor(s.h * k) local on, over = chosen == s, inside(mx, my, x, y, w, h)
      ctx:fill(x, y, x + w, y + h, s.v.off and 0x50000000 or over and 0x24FFFFFF or 0x12FFFFFF) local c = on and L.accent or s.v.off and 0x30FFFFFF or 0x66FFFFFF ctx:fill(x, y, x + w, y + 1, c) ctx:fill(x, y + h - 1, x + w, y + h, c) ctx:fill(x, y, x + 1, y + h, c) ctx:fill(x + w - 1, y, x + w, y + h, c)
      if on or over or s.v.off or h > 30 then ctx:text(s.label, min(W - ctx:textWidth(s.label) - 2, x + 3), h > 12 and y + 3 or y + h + 2, s.v.off and L.dim or L.text, true) end
      hit(x, y, w, h, function(px, py, other) chosen = s if other then s.v.off = not s.v.off s.keep() hide() else held = { s = s, x = px - x, y = py - y, mx = px, my = py } end end) end
    -- what you can do with the chosen one
    local b = chosen and { { "-", function() resize(chosen, -.1, W, H) end }, { floor(chosen.v.s * 100 + .5) .. "%" }, { "+", function() resize(chosen, .1, W, H) end }, { chosen.v.off and "Show" or "Hide", function() chosen.v.off = not chosen.v.off chosen.keep() hide() end }, { "Reset", function() chosen.reset() hide() end } } or {}
    b[#b + 1] = { "Reset all", function() for _, s in ipairs(everySpot()) do s.reset() end hide() end } b[#b + 1] = { "Done", function() edit(false) ui.close(editor) open() end }
    local wide = 0 for _, q in ipairs(b) do q.w = ctx:textWidth(q[1]) + 14 wide = wide + q.w end local x, y = floor((W - wide) / 2), floor(H / 2 - 9) ctx:fill(x, y, x + wide, y + 18, L.panel)
    for _, q in ipairs(b) do local over = q[2] and inside(mx, my, x, y, q.w, 18) if over then ctx:fill(x, y, x + q.w, y + 18, alpha(L.accent, .9)) end ctx:text(q[1], x + 7, y + 5, over and 0xFF17181A or q[2] and L.text or L.dim, false) if q[2] then hit(x, y, q.w, 18, q[2]) end x = x + q.w end end,
  onClick = function(_, x, y, b) local other = b == "right" or b == 1 for i = #hits, 1, -1 do local q = hits[i] if inside(x, y, q[1], q[2], q[3], q[4]) then q[5](x, y, other) return true end end chosen = nil return true end,
})
on("mouse_scroll", function(e) local v = e.dy or 0 if not game.screen() or v == 0 then return end if not K.editing then goal = goal - v * 24 elseif chosen then resize(chosen, v > 0 and .05 or -.05, M.W, M.H) end end)

-- ---- opening it ----
function open(t) if t then pick(t) end shown, wait, drag = 0, nil, nil events.emit("tung:ask") ui.open(menu) end
on("screen_open", function(e) if e.screen ~= "pause" then return end timer.after(.01, function() local s = screens.current() if not s or s.id ~= "pause" then return end -- under the last button of the pause menu
  screens.addButton(s, { text = "Mod settings", x = s.width // 2 - 102, y = min(s.height - 24, s.height // 4 + 110), width = 204, height = 20, onClick = function() screens.close() timer.after(.05, function() open() end) end }) end) end)
events.on("tung:open", function(t) if player.exists() and not game.screen() then open(t) end end)
K.group("Keys") K.key("open", "Open this menu", "m", function() open() end)
commands.register("tung", function() timer.after(.05, open) end, "Open the menu of all the mods")
on("tick", function() if K.editing and not game.screen() then edit(false) end if timer.ticks() % 20 == 0 then hide() end end)
on("world_join", function() events.emit("tung:ask") look() end)
K.ready() events.emit("tung:ask") look()
