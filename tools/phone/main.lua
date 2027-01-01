-- Tung Tung Ring Ring, a phone for Eaglercraft 26.2. You spawn with it and keep it when you die. It is only there while it is in your hand.
-- Right-click touches the screen. G takes it out and puts it away, H just holds it, V is its button.
local D, OS = require("lib.draw"), require("lib.os")
local F = require("lib.friends")
require("lib.apps"); require("lib.games"); require("lib.lift"); local Net = require("lib.net")
OS.init()
local try, floor, min, max, sin, cos, abs = OS.try, math.floor, math.min, math.max, math.sin, math.cos, math.abs
local H, Solid, Real = require("lib.hand"), require("lib.solid"), require("lib.real")
local screen, isOpen, last, wrong = nil, false, nil, 0
local item, raise, zoom, swayX, swayY, stride, lastYaw, lastPitch, lx, lz = false, 0, 0, 0, 0, 0, nil, nil, nil, nil
local lastUse = 0

local function scale() return max(1, try(game.scale) or 3) end
local function delta() local n = timer and try(timer.time) or os.clock(); local d = last and n - last or .016; last = n; return max(0, min(.1, d)) end
--- In first person the camera sits at your eyes.
local function first()
  if not (camera and camera.pos and player.eyePos) then return true end
  local x, y, z = try(camera.pos); local a, b, c = try(player.eyePos); return not x or not a or (x - a) ^ 2 + (y - b) ^ 2 + (z - c) ^ 2 < .36
end
-- Inside, the phone is one of the game's own items with a name and a look on it. A new kind of item would throw out every friend who joins without mods.
-- With the mods you see the phone (tools/wildlands/build.js adds its look), without them a small dark screen.
local BASE, TAG = "minecraft:nautilus_shell", '[custom_data~{tung:"phone"}]'
local PHONE, GIVE = BASE .. TAG, BASE .. '[custom_data={tung:"phone"},item_name="Phone",item_model="minecraft:black_stained_glass_pane",custom_model_data={strings:["phone"]},max_stack_size=1]'
local function isPhone(i) return type(i) == "table" and i.id == BASE and i.name == "Phone" end
local function holding() local h = player and player.heldItem and try(player.heldItem); return isPhone(h), h end
--- Which slot your phone is in, or nil when you have none.
local function slot() local best; for _, i in ipairs(player and player.inventory and try(player.inventory) or {}) do if isPhone(i) then local n = i.slot or 99; if not best or n < best then best = n end end end; return best end
--- On a call, or looking through the camera: then it stays up while you walk.
local function call() local c = OS.call; return c and not c.mini and c.state ~= "ring" and c or nil end
local function busy() return call() ~= nil or OS.window() end

-- ---- where the phone is. It moves like something with weight: a spring pulls it to each place. ----
local X, Y, S, R = 0, 0, 1, 0
local solid, face, rising = false, 0, 0
local PLACE = {
  away = { x = 1.0, y = -2.1, d = 1.2, yaw = -38, pitch = -24, roll = -34, near = 0, bob = 0 },
  low = { x = .92, y = -.44, d = 1.34, yaw = -27, pitch = -7, roll = -5, near = 0, bob = 1 },
  front = { x = .5, y = .04, d = .85, yaw = -14, pitch = -7, roll = -2, near = 1, bob = .08 },
  cam = { x = 0, y = .05, d = .86, yaw = 0, pitch = -2, roll = 0, near = 1, bob = .2 },
  call = { x = .9, y = -.02, d = 1.0, yaw = -25, pitch = -5, roll = -3, near = .5, bob = .5 },
  ear = { x = 1.5, y = .0, d = .7, yaw = -76, pitch = 4, roll = 9, near = .4, bob = .35 },
}
local KEYS = { "x", "y", "d", "yaw", "pitch", "roll", "near", "bob" }
local P, V, out = {}, {}, {}
for _, k in ipairs(KEYS) do P[k], V[k] = PLACE.away[k], 0 end
local function place()
  if not (isOpen or item) then return "away" end
  if isOpen then return OS.window() and "cam" or "front" end
  if OS.window() then return "cam" end; local c = call(); return c and (c.voice and "ear" or "call") or "low"
end
local function pose(w, h, dt)
  local name = place(); local to = PLACE[name]
  raise = max(0, min(1, raise + (name ~= "away" and dt or -dt) * 3)); zoom = max(0, min(1, zoom + ((isOpen or name == "cam") and dt or -dt) * 4))
  if raise <= 0 then for _, k in ipairs(KEYS) do P[k], V[k] = PLACE.away[k], 0 end end
  local n = math.ceil(dt / .012); local s = n > 0 and dt / n or 0; local K, C = name == "away" and 90 or 150, name == "away" and 17 or 19
  for _ = 1, n do for _, k in ipairs(KEYS) do V[k] = V[k] + ((to[k] - P[k]) * K - V[k] * C) * s; P[k] = P[k] + V[k] * s end end
  -- it lags behind when you look around, and swings with your steps
  local yaw, pitch = camera and try(camera.yaw) or 0, camera and try(camera.pitch) or 0; local x, _, z = try(player.pos)
  if lastYaw and dt > 0 then local d = (yaw - lastYaw + 180) % 360 - 180; swayX = swayX + (max(-14, min(14, -d * 1.3)) - swayX) * min(1, dt * 9); swayY = swayY + (max(-10, min(10, -(pitch - lastPitch) * 1.1)) - swayY) * min(1, dt * 9) end
  local walk = 0; if lx and x then walk = min(1.2, math.sqrt((x - lx) ^ 2 + (z - lz) ^ 2)); if walk < 1 then stride = stride + walk * 2.6 end end
  H.step = (H.step or 0) + ((walk > .004 and 1 or 0) - (H.step or 0)) * min(1, dt * 7); lastYaw, lastPitch, lx, lz = yaw, pitch, x, z
  local b = H.step * P.bob; local still = name == "cam" and .25 or 1; local push = sin(min(1, H.tap) * math.pi)
  for _, k in ipairs(KEYS) do out[k] = P[k] end
  out.x = P.x + sin(stride) * .03 * b + swayX * .0022 * still
  out.y = P.y - abs(cos(stride)) * .035 * b + sin(OS.t * 1.6) * .005 * still - swayY * .0022 * still
  out.d = P.d + push * .014; out.yaw = P.yaw + swayX * .6 * still + (H.tx and (H.tx - 80) * .02 * push or 0); out.pitch = P.pitch + swayY * .6 * still - push * 1.1; out.roll = P.roll + sin(stride) * 1.6 * b + sin(OS.t * .9) * .5 * still
  local c = OS.call; if c and c.state == "ring" and OS.t % 1.4 < .5 then out.roll = out.roll + sin(OS.t * 60) * 1.6 end -- it buzzes
  solid = Solid.ok and first(); face = max(0, min(1, face + (isOpen and Net.web and dt or -dt) * 4)); Net.place = solid and Solid.place or nil
  if solid then Solid.pose(out, OS.ease(face), P.near); X, Y, S = Solid.flat(w, h); R = 0
  else -- from outside, or on a computer that cannot draw it in 3D
    local e, f = OS.ease(raise), OS.ease(zoom); local s0, s1 = (h - 8) / 336 * .74, min(1.6, (h - 8) / 336); S = s0 + (s1 - s0) * f
    local ax, ay = w - 196 * s0 + swayX + sin(stride) * 4 * b, h - 318 * s0 + swayY + abs(cos(stride)) * 5 * b
    X, Y, R = ax + ((w - 160 * S) / 2 - ax) * f, ay + ((h - 320 * S) / 2 - ay) * f + (1 - e) * h * .95, (5 + (1 - e) * 24) * (1 - f); if f == 1 then X, Y = floor(X), floor(Y) end
  end
  -- the screen goes dark when you only carry it
  if isOpen or busy() or OS.call or OS.banner and OS.t - OS.banner.at < 4 or OS.t < lastUse then lastUse = OS.t end
  local dark = OS.t - lastUse > 9; OS.sleep = max(0, min(1, (OS.sleep or 0) + (dark and dt or -dt * 3) * 2)); OS.touching = isOpen
end
--- Draws the phone. One bad app must not take the whole mod down, so it goes back to the home screen instead.
local function paint(ctx, dt, hand)
  local g = scale()
  local ok, err = pcall(function()
    D.bare = solid; if solid then Solid.show(X, Y, S, P.near > .7 and abs(P.x) < .2 and 2 or 1, H.tap, H.tx, H.ty, OS.window() and 9 or swayX * .05 + P.x * .6) end
    if hand and not solid then D.around(ctx, X, Y, S, g, R, function() H.back(OS.t, OS.window(), OS.ease(zoom)) end) end
    OS.draw(ctx, X, Y, S, g, dt, R)
  end)
  H.tap = max(0, H.tap - dt * 5)
  Net.sync(isOpen and zoom >= 1 and (not solid or face >= 1 or not Net.wants()) and not OS.locked and OS.openT >= 1 and not OS.closing and not OS.shade and not (OS.call and not OS.call.mini) and not (OS.banner and OS.t - OS.banner.at < 4 and not (OS.cur and OS.cur.game)))
  if not ok then pcall(D.finish); wrong = wrong + 1; if wrong < 4 then try(mod.warn, tostring(err)) end; OS.cur, OS.closing, OS.focus = nil, false, nil end
end
local function at(x, y) if solid then return Solid.at(x, y, game.width(), game.height()) end return (x - X) / S, (y - Y) / S end

-- ---- touching the screen ----
local sawDown, pressed, lastA, lastB, keep, before
local slow, best, tired, sharp = 0, .7, 0, nil
local function sharpen() local v = (isOpen or item and busy()) and best or 0; if v ~= sharp then sharp = v; Real.sharp(v) end end
--- Back to what you were holding.
local function giveBack() if before then local b = before; before = nil; if holding() then try(player.selectSlot, b) end end end
screen = ui.screen({
  title = "", pause = false, background = false, closeOnEsc = true,
  render = function(s, ctx, x, y)
    local dt = delta(); pose(ctx.width, ctx.height, dt); local a, b = at(x, y); OS.move(a, b)
    local _, _, down = OS.mouse()
    if down then local d = mouse and try(mouse.isDown, "left"); sawDown = sawDown or d; if a ~= lastA or b ~= lastB then pressed = OS.t; lastA, lastB = a, b end
      if sawDown and not d or not sawDown and OS.t - pressed > 2.5 then OS.release(a, b) end -- the last one is only for when the game never says the button came up
    end
    paint(ctx, dt, true)
  end,
  onClick = function(s, x, y, button) if button == nil or button == "left" or button == 0 then sawDown, pressed = false, OS.t; local a, b = at(x, y); H.tap, H.tx, H.ty = 1, max(0, min(160, a)), max(0, min(320, b)); OS.press(a, b) end return true end,
  onKey = function(s, key, code)
    key = tostring(key)
    if key == "escape" or code == 256 then return false end
    if key == "backspace" or code == 259 then OS.backspace() elseif key == "enter" or key == "keypad.enter" or code == 257 then OS.enter()
    elseif key == "up" or key == "down" or key == "left" or key == "right" then OS.arrow(key == "right" and 1 or key == "left" and -1 or 0, key == "down" and 1 or key == "up" and -1 or 0)
    elseif not OS.focus then
      if key == "w" or key == "space" then OS.arrow(0, -1) elseif key == "s" then OS.arrow(0, 1) elseif key == "a" then OS.arrow(-1, 0) elseif key == "d" then OS.arrow(1, 0) elseif key == "g" then ui.close(s) end
    end
    return true
  end,
  onClose = function() isOpen = false; OS.focus = nil; lastUse = OS.t; OS.save(); if not keep and not busy() then giveBack() end; keep = false end,
})
local function open()
  if isOpen or not holding() then return end
  isOpen = true; slow = 0; OS.mine(); OS.mug(); if raise <= 0 then OS.wake() end
  if OS.call then OS.locked = false; OS.unlockT = 1 else timer.after(.5, function() if isOpen then OS.unlock() end end) end
  OS.sound("unlock", 1); ui.open(screen)
  -- point the phone at a villager and it is your friend
  local e = player and try(player.lookingAt)
  if e and e.type == "entity" and tostring(e.entity):find("villager") then local n, new = OS.befriend({ uuid = e.uuid, name = e.name, id = e.id }); if new then OS.notify("call", n, "Added to your phone", function() OS.open("call") end) end end
end
--- Takes the phone out of your hotbar. stay: it stays in your hand until you choose something else.
local function take(stay)
  if holding() then return true end
  local n = slot(); if not n or n > 9 then OS.notify("store", n and "Your phone" or "No phone", n and "Put it in your hotbar" or "Craft a new one"); OS.sound("lose", 1.2) return false end
  before = not stay and try(player.selectedSlot) or nil; try(player.selectSlot, n); return true
end
--- Keep the phone up, but let go of the mouse, so you can walk and look around.
function OS.holdPhone() if isOpen then keep = true; ui.close(screen) end end
-- A real thing you craft. The game draws it when others look at you.
on("item_use", function() if not isOpen and holding() then timer.after(.05, open) end end)
on("mouse_click", function(e)
  if isOpen then if e.action == "release" then local _, _, d = OS.mouse(); if d then OS.release(at(e.x or 0, e.y or 0)) end end return end
  if e.screen or not item or e.button ~= "left" or e.action ~= "press" then return end
  if OS.window() and raise > .9 then H.tap, H.tx, H.ty = 1, 80, 272; if OS.snap then OS.snap(); try(player.swing) end; e:cancel() elseif busy() then e:cancel() end
end)
on("mouse_scroll", function(e) if isOpen then OS.wheel(e.dy or 0) end end)
on("char", function(e) if isOpen then OS.type(e.char) end end)

-- ---- keys ----
local function free() return not isOpen and not (game.screen and try(game.screen)) end
local K = require("kit") K.page("Phone", 2)
K.key("open", "Take or put away", "g", function()
  if not free() then return end
  if holding() and busy() and before and OS.window() then OS.home(); return giveBack() end -- out of the camera and away
  if take() then timer.after(.06, open) end
end)
K.key("hold", "Hold it and walk", "h", function()
  if not free() then return end
  if holding() then if before then giveBack() else local s = try(player.selectedSlot) or 1; try(player.selectSlot, s > 1 and s - 1 or 2) end else take(true) end
end)
K.key("button", "Camera, answer and mute", "v", function()
  if not item or not free() then return end
  H.tap, H.tx, H.ty = 1, 80, 272; local c = OS.call; lastUse = OS.t
  if c and c.state == "ring" then OS.answerCall() elseif c and c.state == "on" and not c.mini then c.mute = not c.mute; F.mute(c.mute); OS.sound("tick", c.mute and .8 or 1.4) elseif OS.window() then OS.snap() else OS.unlock(); OS.open("camera") end
end)
-- the parts of the screen that are in use, from all the mods
local parts = {}; events.on("tung:page", function(p) if type(p) == "table" and p.id and p.spots then parts[p.id] = p.spots end end)
local OFTEN = { map = 1, info = 1, hotbar = 1, target = 1, fps = 1 }
function Solid.taken(w, h)
  local l = { { w / 2 - 9, h / 2 - 9, 18, 18, 1 } }
  for _, spots in pairs(parts) do for _, s in ipairs(spots) do if not s.v.off then local x, y, k = s.place(w, h); l[#l + 1] = { x, y, s.w * k, s.h * k, OFTEN[s.id] or .02 } end end end
  return l
end
events.emit("tung:ask")
K.ready()
--- /phone opens it. /phone music opens an app, and /phone google cats searches.
commands.register("phone", function(args, raw)
  local line = type(raw) == "string" and raw or type(args) == "table" and table.concat(args, " ") or tostring(args or ""); line = line:gsub("^/?phone%s*", "")
  local what, rest = line:match("^(%S*)%s*(.-)%s*$")
  timer.after(.05, function()
    if not take() then return end
    timer.after(.06, function() open(); if what == "" then return end
      for id, a in pairs(OS.apps) do if id == what:lower() or a.name:lower():gsub(" ", "") == what:lower() then OS.locked = false; OS.unlockT = 1; OS.open(id); if id == "web" and rest ~= "" then a.input.s = rest; a.page = rest end end end end)
  end)
end, "Open your phone")

-- ---- while you walk around ----
local HUD, hidden = { "crosshair", "hotbar", "player_health", "experience_bar", "selected_item_name" }, false
--- Nothing but the world in the picture while you look through the camera.
local function clear(v) if v ~= hidden and hud.hide and hud.show then hidden = v; for _, n in ipairs(HUD) do try(v and hud.hide or hud.show, n) end end end
hud.add("phone", function(ctx)
  if isOpen or player and not try(player.exists) then return end
  local dt = delta(); local now = holding()
  if now and not item then OS.wake(); OS.unlock(); lastUse = OS.t elseif item and not now then before = nil; if OS.cur == OS.apps.camera then OS.cur, OS.closing = nil, false end end
  item = now; pose(ctx.width, ctx.height, dt)
  if solid and game.screen and try(game.screen) then return Net.sync(false) end -- another menu is open, so stay out of its way
  if zoom < 1 then Net.sync(false) end
  if raise > 0 then local eyes = first(); if eyes or OS.window() then paint(ctx, dt, eyes) end end
  if raise <= 0 or OS.call and OS.call.mini then OS.hud(ctx, ctx.width, min(1.2, ctx.height / 336) * .72, scale()) end
end)
-- Without your real skin, the hand copies the colours of your arm, read off the screen once while your hand is empty and still.
local still, sx, sz, got = 0, nil, nil, false
local dim, last3d, skinFor = 1, 0, nil
--- Your skin on your arms: the one picked in the phone, or the one from the game.
local function dress()
  local d = OS.data; local want = d.skin and "file" .. #d.skin .. d.skin:sub(-40) or d.look and "look" .. d.look or "game"; if want == skinFor then return end
  skinFor = want; local h = d.hand; Solid.skin(nil, false, h and h.skin or 0xC79A78, h and h.sleeve or 0x2F7F8F)
  local file = d.skin and d.skin:gsub("%x%x", function(c) return string.char(tonumber(c, 16)) end) or d.look and mod.read and try(mod.read, "assets/skin" .. d.look .. ".png") or nil
  Real.arms(file, function(slim, px) if skinFor == want then Solid.skin(px, slim) end end)
end
on("render_world", function(v) if not Solid.ok then return end; local ok, e = pcall(Solid.world, v.width, v.height); if not ok then Solid.ok = false; try(mod.warn, "3D phone: " .. tostring(e)) end end)
on("render_overlay", function(view)
  if OS.shoot and raise > .9 and OS.window() then OS.capture(view) end
  if Solid.ok then
    if OS.t - last3d > .5 or OS.t < last3d then last3d = OS.t; local x, y, z = try(player.eyePos); local l = x and try(world.light, floor(x), floor(y), floor(z)) or 15; local t = (try(world.timeOfDay) or 6000) % 24000
      dim = max(.4, (l / 15) ^ 1.2 * (t > 13000 and t < 23000 and .45 or 1)); if raise > 0 then dress() end end
    local ok, e = pcall(Solid.overlay, view, dim, OS.CASE[OS.data.case or 1]); if not ok then Solid.ok = false; try(mod.warn, "3D phone: " .. tostring(e)) end
  end
  if got or still < 50 or isOpen or raise > 0 or not gl or game.screen and try(game.screen) or not first() then return end
  got = true
  try(function()
    local function read(dx, dy)
      local r, g, b = 0, 0, 0; local px = gl.readPixels(floor(view.width / 2 + dx * view.height), floor(view.height / 2 - dy * view.height), 6, 6, gl.RGBA, gl.UNSIGNED_BYTE)
      for i = 0, 35 do r, g, b = r + (px:get(i * 4) & 255), g + (px:get(i * 4 + 1) & 255), b + (px:get(i * 4 + 2) & 255) end
      return 0xFF000000 | r // 36 << 16 | g // 36 << 8 | b // 36, (r + g + b) // 108
    end
    local a, l = read(.44, .28); local b, n = read(.50, .41)
    if l > 45 and n > 12 then OS.data.hand = { skin = a, sleeve = b } else got = false; still = -600 end
  end)
end)
local ticks, free0 = 0, 0
-- Everybody in your world spawns with a phone, and gets it back after dying. Whoever runs the world hands them out.
local ready = false
local function run(c) return (pcall(commands.run, c)) end
local LACKS = "unless items entity @s container.* " .. PHONE .. " unless items entity @s weapon.offhand " .. PHONE
local NEW = "@a unless score @s tung_has matches 1"
local function handOut()
  if not (commands and commands.run and game.isSingleplayer and try(game.isSingleplayer)) then return end
  if not ready then ready = true; run("scoreboard objectives add tung_died deathCount"); run("scoreboard objectives add tung_has dummy"); run("scoreboard players reset * tung_has") end -- looks again every time the world opens
  -- the one that fell on the ground goes, so there are never two
  run("execute if entity @a[scores={tung_died=1..}] as @e[type=item] if items entity @s contents " .. PHONE .. " unless data entity @s Thrower run kill @s")
  for _, who in ipairs({ NEW, "@e[type=player,scores={tung_died=1..}]" }) do
    run("execute as " .. who .. " " .. LACKS .. " unless items entity @s hotbar.8 * run item replace entity @s hotbar.8 with " .. GIVE)
    run("execute as " .. who .. " " .. LACKS .. " run give @s " .. GIVE)
  end
  run("execute as " .. NEW .. " run scoreboard players set @s tung_has 1"); run("scoreboard players reset @e[type=player,scores={tung_died=1..}] tung_died")
end
on("world_join", function() ready = false end)
on("tick", function()
  local x, _, z = try(player.pos); local has, what = holding(); ticks = ticks + 1
  if x and x == sx and z == sz and not what then still = still + 1 else still = min(still, 0) end; sx, sz = x, z
  if ticks % 10 == 5 and try(player.exists) then handOut() end
  if ticks % 10 == 1 then OS.owned = has or slot() ~= nil end
  clear(item and OS.window() or false); sharpen()
  -- the camera and calls let go of the mouse by themselves, so you can look and walk
  local c = call()
  if isOpen and OS.window() and OS.autoCam then OS.autoCam = false; OS.holdPhone()
  elseif isOpen and c and c.state == "on" and not c.carried and OS.t - c.at > .9 and not OS.focus and F.mic ~= "wait" then c.carried = true; OS.holdPhone() end
  if before and has and not isOpen and not busy() and not OS.call then free0 = free0 + 1; if free0 > 24 then free0 = 0; giveBack() end else free0 = 0 end
  -- Too slow with the phone open? Then a little less sharp, and it stays that way.
  if isOpen then slow = slow + 1; if slow >= 50 and slow % 20 == 0 then local f = try(game.fps) or 60; tired = f > 0 and f < 22 and tired + 1 or 0; if tired >= 2 and best > .5 then best, tired, slow = best - .1, 0, 0 end end end
  local ok, err = pcall(OS.tick, .05); if not ok and wrong < 4 then wrong = wrong + 1; try(mod.warn, tostring(err)) end
end)
on("chat_receive", function(e) if e.message and OS.whisper(e.message) == true then e:cancel() end end)
on("unload", function() clear(false); F.voice(false); Real.sharp(0); OS.save() end)
