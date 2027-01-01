-- The everyday apps.
local D, OS = require("lib.draw"), require("lib.os")
local max, min, abs, floor, sin, cos = math.max, math.min, math.abs, math.floor, math.sin, math.cos
local WHITE, try, ease = 0xFFFFFFFF, OS.try, OS.ease
local function empty(i, a, b) D.push(); D.fade(.6); D.img("icon_" .. i, 60, 108, 40, 40); D.pop(); D.center(a, 80, 160, 9, OS.fg()); for k, s in ipairs(D.wrap(b or "", 7.5, 130)) do D.center(s, 80, 164 + k * 11, 7.5, OS.sub()) end end
local function X(x, y, c) D.line(x - 3, y - 3, x + 3, y + 3, 1.3, c); D.line(x + 3, y - 3, x - 3, y + 3, 1.3, c) end

-- FaceCall
OS.add({ id = "call", name = "FaceCall", builtin = true, draw = function(self, dt)
  OS.title("FaceCall"); local near = OS.near(); local pals = OS.data.pals
  local players = {}; for _, p in ipairs(OS.people()) do if p.id:sub(1, 2) == "p:" then players[#players + 1] = p end end
  if #near + #pals + #players == 0 then return empty("call", "No one yet", "Friends online show up here") end
  local y = OS.beginScroll(self, 50, 308, dt) + 2
  for i = 1, #players + #pals do local p = players[i] or pals[i - #players]
    D.round(8, y, 144, 36, 10, OS.card()); OS.avatar(p.id, 15, y + 7, 22); D.text(D.fit(p.name, 9, 64), 44, y + 9, 9, OS.fg()); D.text(players[i] and "Player" or "Villager", 44, y + 20, 7.5, OS.sub())
    OS.pill("Call", 110, y + 9, 36, 18, 0xFF25B561, WHITE, function() OS.dial(p.id) end); y = y + 41
  end
  if #near > 0 then D.text("Nearby", 12, y + 4, 9, OS.sub()); y = y + 18 end
  for _, e in ipairs(near) do
    D.round(8, y, 144, 36, 10, OS.card()); D.round(15, y + 7, 22, 22, 4, 0xFFC49074); D.img("vface", 17, y + 7, 18, 22); D.text("Villager", 44, y + 9, 9, OS.fg()); D.text(floor(e.distance or 0) .. " blocks", 44, y + 20, 7.5, OS.sub())
    OS.pill("Add", 110, y + 9, 36, 18, OS.accent(), WHITE, function() local n = OS.befriend(e); OS.notify("call", n, "Added to your phone", function() OS.open("chat"); OS.apps.chat:show("v:" .. tostring(e.uuid or e.id)) end) end); y = y + 41
  end
  OS.endScroll(self, y)
end })

-- Chat
local TOP = 59
local Chat = { id = "chat", name = "Chat", builtin = true }
Chat.input = OS.newField(140, function() if Chat.with then OS.send(Chat.with, Chat.input.s); Chat.input.s = "" end end)
function Chat:show(id) OS.F.welcome(id); self.view = nil; self.with = id; self.input.s = ""; OS.unread[id] = nil; self.seen = #OS.chat(id); self.to, self.scroll = 1e6, 1e6; self.pop = 1; self.choose = false end
function Chat:opened() self.with = nil end
function Chat:depth() return not self.with and 0 or (self.choose or self.view) and 2 or 1 end
function Chat:back() if self.view then self.view = nil return true end; if self.choose then self.choose = false return true end; if not self.with then return false end; self.with = nil; self.to, self.scroll = 0, 0; return true end
function Chat:draw(dt)
  if not self.with then
    OS.title("Chat"); local l = OS.people(); if #l == 0 then return empty("chat", "No one yet", "Players and villagers near you show up here") end
    local y = OS.beginScroll(self, 50, 308, dt)
    for _, p in ipairs(l) do
      local m = OS.chat(p.id); local e = m[#m]; if OS.held(0, max(y, 50), 160, 38) then D.rect(0, y, 160, 38, OS.hair()) end
      OS.avatar(p.id, 12, y + 7, 24); D.text(D.fit(p.name, 9, 76), 44, y + 8, 9, OS.fg()); D.text(e and D.fit(e.text, 7.5, 96) or "Say hi", 44, y + 20, 7.5, OS.sub()); if e then D.right(e.at, 150, y + 8.5, 7, OS.sub()) end
      if OS.unread[p.id] then D.circle(147, y + 25, 3, OS.accent()) end; D.rect(44, y + 38, 108, .6, OS.hair()); OS.zone(0, y, 160, 38, function() self:show(p.id) end); y = y + 39
    end
    return OS.endScroll(self, y)
  end
  local id, m = self.with, OS.chat(self.with); local pal = OS.pal(id)
  if self.choose then
    OS.nav("Send a photo"); local ph = OS.data.photos; if #ph == 0 then return empty("photos", "No photos yet", "") end
    local y = OS.beginScroll(self, 52, 308, dt); for i, p in ipairs(ph) do local x, yy = ((i - 1) % 3) * 53.6, y + (i - 1) // 3 * 72; D.img(OS.photo(p), x, yy, 52.6, 70); OS.zone(x, yy, 52, 70, function() self.choose = false; OS.send(id, "", p.id); self.to = 1e6 end) end
    return OS.endScroll(self, y + ((#ph + 2) // 3) * 72)
  end
  local big = self.view and OS.photoById(self.view)
  if big then D.rect(0, 0, 160, 320, 0xFF08090C); D.img(OS.photo(big), 0, 52, 160, 213); D.line(15, 36, 11, 40, 1.5, WHITE); D.line(11, 40, 15, 44, 1.5, WHITE); OS.zone(0, 24, 40, 26, OS.back); D.center(D.fit(big.at, 8, 100), 80, 35.5, 8, WHITE)
    if big.id:sub(1, 1) == "g" then OS.pill("Save", 50, 276, 60, 20, 0xFF2A2D36, WHITE, function() OS.data.shot = (OS.data.shot or 0) + 1; table.insert(OS.data.photos, 1, { id = "s" .. OS.data.shot, d = big.d, at = big.at }); while #OS.data.photos > 12 do OS.data.photos[#OS.data.photos] = nil end; OS.save(); OS.sound("done", 1.4); self.view = nil end) end return end
  if #m ~= self.seen then self.seen = #m; self.pop = 0; self.to = 1e6 end
  self.pop = min(1, (self.pop or 1) + dt * 5); if OS.kbT > 0 and OS.kbT < 1 then self.to = 1e6 end
  local bottom = 296 - max(9, OS.kb()); local y = OS.beginScroll(self, TOP, bottom - 6, dt) + 6; local mineC, theirC = 0xFF0B84FE, OS.data.dark and 0xFF2B2D34 or 0xFFE6E6EA
  local lastMine; for i, g in ipairs(m) do if g.me then lastMine = i end end
  if m[1] then D.center("Today " .. m[1].at, 80, y, 6.5, OS.sub()); y = y + 13 end
  for i, g in ipairs(m) do
    local k = i == #m and .6 + .4 * ease(self.pop) or 1; local nxt = m[i + 1]; local tail = not nxt or (nxt.me or false) ~= (g.me or false)
    local ph, w, h = g.photo and OS.photoById(g.photo), 0, 0; local x
    if ph then w, h = 84, 112 elseif g.video then w, h = 60, 44 end
    local l; if w == 0 then l = D.wrap(g.text, 8, 98); for _, s in ipairs(l) do w = max(w, D.width(s, 8)) end; w, h = w + 17, #l * 10.5 + 8 end
    x = g.me and 151 - w or 9
    if y + h > TOP - 10 and y < bottom + 10 then -- only what you can see
      D.push(); D.scaleAt(k, g.me and 152 or 8, y + h)
      if ph then D.img(OS.photo(ph), x, y, w, h); D.corners(x, y, w, h, 9, OS.bg())
      elseif g.video then D.round(x, y, w, h, 9, 0xFF16181F); D.img("icon_scroll", x + 18, y + 10, 24, 24)
      else
        local c = g.me and mineC or theirC
        if tail then if g.me then D.round(x + w - 9, y + h - 9, 13, 9, 4, c); D.circle(x + w + 4.4, y + h - 6.5, 4.6, OS.bg()) else D.round(x - 4, y + h - 9, 13, 9, 4, c); D.circle(x - 4.4, y + h - 6.5, 4.6, OS.bg()) end end
        D.round(x, y, w, h, 9, c); for n, s in ipairs(l) do D.text(s, x + 8.5, y - 5.5 + n * 10.5, 8, g.me and WHITE or OS.fg()) end
      end
      if g.love then local hx = g.me and x or x + w; D.circle(hx, y, 8, OS.bg()); D.circle(hx, y, 7, g.me and theirC or mineC); D.img("glyph_heart", hx - 4, y - 4, 8, 8, 0xFFFF4D74) end
      D.pop()
      if ph then OS.zone(x, y, w, h, function() OS.focus = nil; self.view = g.photo end) elseif not g.me then OS.zone(x, y, w, h, function() g.love = not g.love or nil; OS.sound("tick", 1.6); OS.save() end) end
    end
    y = y + h + (tail and 6 or 2)
    if i == lastMine then local read = pal and (i < #m or OS.typing(id)); D.right(g.st == "wait" and "Sending" or g.st == "fail" and "Not sent" or (read and "Read " or "Delivered ") .. g.at, 150, y - 4, 6, g.st == "fail" and 0xFFE5484D or OS.sub()); y = y + 7 end
  end
  if OS.typing(id) then D.round(9, y, 34, 18, 9, theirC); for i = 0, 2 do D.circle(18 + i * 8, y + 9 - max(0, sin(OS.t * 7 - i)) * 3, 2, OS.sub()) end; y = y + 23 end
  OS.endScroll(self, y); D.rect(0, bottom - 6, 160, 120, OS.bg())
  -- who it is, in the middle, and two ways to call
  D.rect(0, 0, 160, TOP, OS.data.dark and 0xFF17191F or 0xFFF6F6F9); D.rect(0, TOP - .6, 160, .6, OS.hair()); local bar = OS.data.dark and 0xFF17191F or 0xFFF6F6F9
  D.line(15, 35, 11, 39, 1.5, mineC); D.line(11, 39, 15, 43, 1.5, mineC); OS.zone(0, 24, 40, 34, OS.back)
  OS.badge(id, 80, 34, 11, bar); local here = pal ~= nil; if not here then for _, p in ipairs(world and try(world.players) or {}) do here = here or p.name == id:sub(3) end end
  if here then D.circle(89, 42, 4, bar); D.circle(89, 42, 3, 0xFF34C759) end; D.center(D.fit(OS.name(id), 7, 76), 80, 48, 7, OS.fg())
  D.img("glyph_cam", 117, 31, 15, 15, mineC); D.img("glyph_call", 138, 31.5, 14, 14, mineC); OS.zone(113, 24, 22, 32, function() OS.dial(id) end); OS.zone(135, 24, 25, 32, function() OS.dial(id, true) end)
  local x = 8; do D.img("icon_photos", 8, bottom - 4, 19, 19); OS.zone(4, bottom - 6, 26, 24, function() OS.focus = nil; self.choose = true; self.to, self.scroll = 0, 0 end); x = 31 end
  OS.field(self.input, "Message", x, bottom - 4, 128 - x, 19); D.circle(141, bottom + 5.5, 9.5, mineC); D.line(141, bottom + 10, 141, bottom + 1, 1.6, WHITE); D.line(137.5, bottom + 4.5, 141, bottom + 1, 1.6, WHITE); D.line(141, bottom + 1, 144.5, bottom + 4.5, 1.6, WHITE); OS.zone(130, bottom - 6, 30, 24, self.input.enter)
end
OS.add(Chat)

-- Camera and Photos. The middle of the phone is a hole: what you see in it is the game itself.
local PW, PH, B64 = 120, 160, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local cache = {}
local png = require("lib.png").make -- this version of the game only takes pictures as PNG files
function OS.photoById(id) for _, p in ipairs(OS.data.photos) do if p.id == id then return p end end; for _, p in ipairs(OS.data.got) do if p.id == id then return p end end end
function OS.photo(p)
  if cache[p.id] == nil then
    local back = {}; for i = 1, 64 do back[B64:sub(i, i)] = string.char((i - 1) * 255 // 63) end
    local rows, w = {}, PW * 3; for y = 0, PH - 1 do rows[y + 1] = "\0" .. p.d:sub(y * w + 1, y * w + w):gsub(".", back) end
    cache[p.id] = try(textures.fromData, png(PW, PH, table.concat(rows))) or false
  end
  return cache[p.id] or D.tex("icon_photos")
end
--- Called with the finished picture on screen. Copies the pixels inside the window.
function OS.capture(view)
  if not OS.shoot then return end
  OS.shoot = nil
  local ok, err = pcall(function()
    local gx, gy, gw, gh = D.place(0, 27, 160, 213); local q = view.width / (view.guiWidth or game.width())
    local x, y = max(0, floor(gx * q)), max(0, floor(gy * q)); local w, h = min(view.width - x, math.ceil(gw * q)), min(view.height - y, math.ceil(gh * q))
    local px = gl.readPixels(x, view.height - y - h, w, h, gl.RGBA, gl.UNSIGNED_BYTE)
    local base = pcall(px.get, px, 0) and px:get(0) ~= nil and 0 or 1; local out, sum = {}, 0
    for j = 0, PH - 1 do       for i = 0, PW - 1 do local sx, sy = D.at((i + .5) / PW * 160, 27 + (j + .5) / PH * 213); sx, sy = max(0, min(w - 1, floor(sx * q) - x)), max(0, min(h - 1, floor(sy * q) - y)); local o = ((h - 1 - sy) * w + sx) * 4; local a, b, c = px:get(o + base) & 255, px:get(o + 1 + base) & 255, px:get(o + 2 + base) & 255
        sum = sum + a + b + c; a, b, c = floor(a) // 4 + 1, floor(b) // 4 + 1, floor(c) // 4 + 1; out[#out + 1] = B64:sub(a, a) .. B64:sub(b, b) .. B64:sub(c, c) end end
    if sum == 0 then error("nothing came back") end
    local ph = OS.data.photos; OS.data.shot = (OS.data.shot or 0) + 1; table.insert(ph, 1, { id = "s" .. OS.data.shot, d = table.concat(out), at = "Day " .. OS.day() .. ", " .. OS.clock() }); while #ph > 12 do ph[#ph] = nil end
  end)
  OS.flash, OS.fly = .8, ok and 0 or nil; OS.sound("shutter", 1.4)
  if ok then OS.save() else if mod and mod.warn then try(mod.warn, "photo: " .. tostring(err)) end; OS.notify("camera", "Camera", "Photo did not save") end
end
OS.add({ id = "camera", name = "Camera", builtin = true, dark = true, draw = function()
  D.rect(0, 0, 160, 27, 0xFF08090C); D.rect(0, 240, 160, 80, 0xFF08090C)
  local function snap() if gl then if not OS.fly then OS.shoot = true end else OS.notify("camera", "Camera", "Photos need the browser version") end end
  OS.snap = snap; local k = OS.held(60, 252, 40, 40) and 15 or 17
  D.circle(80, 272, 21, WHITE); D.circle(80, 272, 19, 0xFF08090C); D.circle(80, 272, k, WHITE); OS.zone(56, 248, 48, 48, snap)
  local p = OS.data.photos[1]; D.round(14, 257, 28, 30, 6, 0xFF2A2D36); if p then D.img(OS.photo(p), 15.5, 258.5, 25, 27) end; OS.zone(10, 252, 36, 40, function() OS.from = { 14, 257, 28 }; OS.open("photos") end)
  if p and OS.fly then OS.fly = OS.fly + .055; local e = ease(OS.fly); D.img(OS.photo(p), 15.5 * e, 27 + 231.5 * e, 160 - 135 * e, 213 - 186 * e); if OS.fly >= 1 then OS.fly = nil end end -- the picture drops into the corner
  OS.zone(0, 27, 160, 213, OS.holdPhone)
end })
local Photos = { id = "photos", name = "Photos", builtin = true }
function Photos:depth() return self.view and 1 or 0 end
function Photos:opened() self.view = nil end
function Photos:back() if self.view then self.view = nil return true end end
function Photos:draw(dt)
  local ph = OS.data.photos
  if self.view and OS.photoById(self.view) then local p = OS.photoById(self.view); D.rect(0, 0, 160, 320, 0xFF08090C); D.img(OS.photo(p), 0, 52, 160, 213); D.line(15, 36, 11, 40, 1.5, WHITE); D.line(11, 40, 15, 44, 1.5, WHITE); OS.zone(0, 24, 40, 26, OS.back); D.center(p.at, 80, 35.5, 8, WHITE)
    OS.pill("Delete", 50, 276, 60, 20, 0xFF3A2226, 0xFFFF8A8A, function() for i, q in ipairs(ph) do if q == p then table.remove(ph, i) end end; self.view = nil; OS.save() end) return end
  OS.title("Photos"); if #ph == 0 then return empty("photos", "No photos yet", "") end
  local y = OS.beginScroll(self, 50, 308, dt); for i, p in ipairs(ph) do local x, yy = ((i - 1) % 3) * 53.6, y + (i - 1) // 3 * 72; D.img(OS.photo(p), x, yy, 52.6, 70); OS.zone(x, yy, 52, 70, function() self.view = p.id end) end; OS.endScroll(self, y + ((#ph + 2) // 3) * 72)
end
OS.add(Photos)

-- Store
local Store = { id = "store", name = "Store", builtin = true }
local function get(id, x, y)
  if OS.has(id) then OS.pill("Open", x, y, 40, 17, OS.hair(), OS.accent(), function() OS.from = { x, y, 26 }; OS.open(id) end)
  elseif OS.downloads[id] then local p = OS.progress(id); for i = 0, 23 do local a = i / 24 * 6.283; D.circle(x + 20 + sin(a) * 8, y + 8.5 - cos(a) * 8, 1.3, i / 24 < p and OS.accent() or OS.hair()) end; D.round(x + 17.5, y + 6, 5, 5, 1, OS.accent())
  else OS.pill("Get", x, y, 40, 17, OS.accent(), WHITE, function() OS.download(id) end) end
end
function Store:draw(dt)
  OS.title("Store"); local y = OS.beginScroll(self, 50, 308, dt)
  D.round(8, y, 144, 76, 13, 0xFF1C1014); D.part("hall0", 84, y + 4, 64, 68, .1, .1, .9, .9); D.person("skin7", 116, y + 66, 27, { phase = OS.t * 9, amp = 1, hy = sin(OS.t) * 20 }); D.text("Deep Lift", 17, y + 14, 11, WHITE); D.text("Horror", 17, y + 29, 8, 0xB3FFFFFF); get("lift", 17, y + 48); y = y + 84
  for _, id in ipairs(OS.order) do local a = OS.apps[id]; if not a.builtin and id ~= "lift" then D.img("icon_" .. id, 10, y + 5, 26, 26); D.text(D.fit(a.name, 9, 64), 43, y + 8, 9, OS.fg()); D.text(D.fit(a.about, 7.5, 64), 43, y + 19, 7.5, OS.sub()); get(id, 110, y + 10); D.rect(43, y + 36, 109, .6, OS.hair()); y = y + 37 end end
  OS.endScroll(self, y)
end
OS.add(Store)

-- Clock
OS.add({ id = "clock", name = "Clock", builtin = true, draw = function()
  OS.title("Clock"); local t = ((world and try(world.timeOfDay) or 0) + 6000) % 24000; D.circle(80, 128, 62, OS.card())
  for i = 0, 11 do local a = i / 12 * 6.283; D.line(80 + sin(a) * 50, 128 - cos(a) * 50, 80 + sin(a) * 56, 128 - cos(a) * 56, i % 3 == 0 and 2.4 or 1.2, OS.fg()) end
  local h, m = t / 12000 * 6.283, t % 1000 / 1000 * 6.283; D.line(80, 128, 80 + sin(h) * 28, 128 - cos(h) * 28, 4, OS.fg()); D.line(80, 128, 80 + sin(m) * 42, 128 - cos(m) * 42, 2.6, OS.accent()); D.circle(80, 128, 4, OS.accent())
  D.center(OS.clock(), 80, 204, 22, OS.fg()); D.center("Day " .. OS.day(), 80, 228, 9, OS.sub())
  local left = t >= 18500 and 29500 - t or t < 5500 and 5500 - t or 18500 - t; local night = t >= 18500 or t < 5500; D.round(8, 250, 144, 36, 12, OS.card()); D.text(night and "Sunrise in" or "Night in", 18, 264, 8.5, OS.sub()); D.right(string.format("%d:%02d", left // 1200, left % 1200 // 20), 142, 262, 11, OS.fg())
end })

-- Settings
OS.add({ id = "settings", name = "Settings", builtin = true, draw = function(self, dt)
  local d = OS.data; OS.title("Settings"); local y = OS.beginScroll(self, 50, 308, dt)
  local function row(s, k) D.round(8, y, 144, 28, 10, OS.card()); D.text(s, 18, y + 10, 9, OS.fg()); D.round(116, y + 6, 28, 16, 8, d[k] and 0xFF25B561 or OS.hair()); D.circle(d[k] and 136 or 124, y + 14, 6.4, WHITE); OS.zone(8, y, 144, 28, function() d[k] = not d[k]; OS.save() end); y = y + 33 end
  D.round(8, y, 144, 96, 12, OS.card()); D.text("Your skin", 18, y + 10, 9, OS.fg()); D.person("me", 118, y + 86, 38, { yaw = OS.t * 50 % 360, phase = OS.t * 5, amp = .5 })
  OS.pill("Choose file", 16, y + 28, 72, 18, OS.accent(), WHITE, function()
    if not files then return OS.notify("settings", "Settings", "Not on this version") end
    try(files.open, { accept = "image/png" }, function(l) local f = l and l[1]; if not f then return end
      local t = try(textures.fromData, f.data); if not t or t.width ~= 64 or t.height ~= 64 then return OS.notify("settings", "Skin", "Needs a 64x64 skin") end
      d.skin = f.data:gsub(".", function(c) return string.format("%02x", c:byte()) end); D.slim = false; D.setTex("me", t); OS.save() end)
  end)
  OS.pill("Next", 16, y + 50, 72, 18, OS.hair(), OS.fg(), function() d.skin = nil; d.look = ((d.look or 3) + 1) % 24; OS.skin(); OS.save() end); OS.pill("My game skin", 16, y + 72, 72, 18, not d.skin and not d.look and OS.accent() or OS.hair(), not d.skin and not d.look and WHITE or OS.fg(), function() d.skin, d.look = nil, nil; OS.skin(); OS.save() end); y = y + 101
  row("Dark mode", "dark"); row("Tap sounds", "sounds")
  D.round(8, y, 144, 42, 10, OS.card()); D.text("Color", 18, y + 7, 9, OS.fg()); for i, c in ipairs(OS.ACC) do if d.accent == i then D.circle(6 + i * 25, y + 28, 9.5, OS.fg()); D.circle(6 + i * 25, y + 28, 8.2, OS.card()) end; D.circle(6 + i * 25, y + 28, 7, c); OS.zone(-6 + i * 25, y + 17, 24, 24, function() d.accent = i; OS.save() end) end; y = y + 47
  D.round(8, y, 144, 58, 10, OS.card()); D.text("Case", 18, y + 7, 9, OS.fg())
  for i, c in ipairs(OS.CASE) do local x, yy = 30 + (i - 1) % 4 * 33, y + 25 + (i - 1) // 4 * 19; if (d.case or 1) == i then D.round(x - 12, yy - 7.5, 24, 15, 5, OS.accent()) end; D.round(x - 10.5, yy - 6, 21, 12, 4, 0xFF000000 | c); OS.zone(x - 15, yy - 9, 30, 18, function() d.case = i; OS.save() end) end; y = y + 63
  for i = 0, 3 do local x = 8 + i * 37; if d.wall == i then D.round(x - 1.5, y - 1.5, 36, 69, 5, OS.accent()) end; D.img("wall" .. i, x, y, 33, 66); OS.zone(x, y, 33, 66, function() d.wall = i; OS.save() end) end; OS.endScroll(self, y + 72)
end })

-- From the Store
local Calc = { id = "calc", name = "Calculator", about = "Math, stacks", size = 12, cur = "0", fresh = true }
local function fmt(v) if v ~= v or abs(v) == math.huge then return "Error" end; if v == floor(v) and abs(v) < 1e12 then return string.format("%d", floor(v)) end return string.format("%.6g", v) end
function Calc:hit(k)
  local v = tonumber(self.cur) or 0
  if k == "STK" then self.cur = floor(v) // 64 .. " st + " .. floor(v) % 64; self.fresh, self.op = true, nil
  elseif k:find("[%d.]") then if self.fresh then self.cur = k == "." and "0." or k; self.fresh = false elseif #self.cur < 11 and not (k == "." and self.cur:find(".", 1, true)) then self.cur = self.cur == "0" and k ~= "." and k or self.cur .. k end
  elseif k == "C" then self.cur, self.acc, self.op, self.fresh = "0", 0, nil, true
  elseif k == "<" then if not self.fresh then self.cur = #self.cur > 1 and self.cur:sub(1, -2) or "0" end
  else
    if self.op and not self.fresh then local a = self.acc; a = self.op == "+" and a + v or self.op == "-" and a - v or self.op == "x" and a * v or a / v; self.acc = a; self.cur = fmt(a) else self.acc = v end
    self.op = k ~= "=" and k or nil; self.fresh = true
  end
end
function Calc:draw()
  local z = 28; while z > 9 and D.width(self.cur, z) > 138 do z = z - 2 end; D.right(self.cur, 149, 92 - z, z, OS.fg()); if self.op then D.right(self.op, 149, 40, 11, OS.accent()) end
  for i, s in ipairs({ "C", "<", "STK", "/", "7", "8", "9", "x", "4", "5", "6", "-", "1", "2", "3", "+", "0", ".", "=" }) do
    local x, y, w = 8 + (i - 1) % 4 * 37, 112 + (i - 1) // 4 * 37, s == "=" and 70 or 33; local o = ("/x-+="):find(s, 1, true)
    D.push(); if OS.held(x, y, w, 33) then D.scaleAt(.93, x + w / 2, y + 16) end; D.round(x, y, w, 33, 16.5, o and OS.accent() or i < 4 and OS.hair() or OS.card()); D.center(s, x + w / 2, y + (#s > 1 and 12 or 10), #s > 1 and 9 or 13, o and WHITE or OS.fg()); D.pop(); OS.zone(x, y, w + 3, 35, function() self:hit(s) end)
  end
end
OS.add(Calc)

local Notes = { id = "notes", name = "Notes", about = "Lists, coords", size = 8 }
function Notes.put(s) s = s:match("^%s*(.-)%s*$"); local n = OS.data.notes; if s ~= "" and #n < 100 then table.insert(n, 1, s); OS.save() end end
Notes.input = OS.newField(90, function() Notes.put(Notes.input.s); Notes.input.s = "" end)
function Notes:draw(dt)
  OS.title("Notes"); OS.pill("+ Spot", 108, 27, 44, 17, OS.accent(), WHITE, function() local x, y, z = OS.pos(); Notes.put(OS.dimension() .. ": " .. x .. " " .. y .. " " .. z) end)
  local bottom, n = 298 - max(9, OS.kb()), OS.data.notes; local y = OS.beginScroll(self, 52, bottom - 8, dt) + 2
  for i, s in ipairs(n) do local l = D.wrap(s, 8, 106); local h = #l * 11 + 12; D.round(8, y, 144, h, 9, OS.card()); for k, v in ipairs(l) do D.text(v, 16, y - 4.5 + k * 11, 8, OS.fg()) end; X(141, y + h / 2, OS.sub()); OS.zone(128, y, 26, h, function() table.remove(n, i); OS.save() end); y = y + h + 5 end
  OS.endScroll(self, y); D.rect(0, bottom - 6, 160, 90, OS.bg()); OS.field(self.input, "New note", 8, bottom - 4, 144, 19)
end
OS.add(Notes)

OS.add({ id = "compass", name = "Compass", about = "Where am I", size = 9, draw = function()
  OS.title("Compass"); local yaw = camera and try(camera.yaw) or 0; D.circle(80, 120, 60, OS.card())
  for i = 0, 35 do local r = math.rad(i * 10 - yaw); local x, y = sin(r), -cos(r); D.line(80 + x * 51, 120 + y * 51, 80 + x * 56, 120 + y * 56, i % 9 == 0 and 2 or 1, i % 9 == 0 and OS.fg() or OS.sub()); if i % 9 == 0 then D.center(({ "S", "W", "N", "E" })[i // 9 + 1], 80 + x * 40, 114 + y * 40, 12, i == 18 and 0xFFE5484D or OS.fg()) end end
  D.line(80, 120, 80, 92, 3, OS.accent()); D.circle(80, 120, 5, OS.accent()); local x, y, z = OS.pos(); local d = OS.dimension(); D.round(8, 194, 144, 80, 13, OS.card()); D.center(x .. "  " .. y .. "  " .. z, 80, 205, 12, OS.fg())
  D.center(d == "Nether" and "Overworld " .. x * 8 .. ", " .. z * 8 or d == "Overworld" and "Nether " .. x // 8 .. ", " .. z // 8 or d, 80, 228, 8.5, OS.fg()); D.center(D.fit(OS.biome(), 8, 130), 80, 250, 8, OS.sub())
end })

local T = { "cat", "blocks", "chirp", "far", "mall", "mellohi", "stal", "strad", "ward", "wait", "pigstep", "otherside" }
local C = { 0xFF4CAF50, 0xFFE8672B, 0xFFC93A3A, 0xFF9CCB3B, 0xFF7F6BD8, 0xFFB65BC9, 0xFF3C3F47, 0xFFBFC4CE, 0xFF2E8B63, 0xFF4F8FD6, 0xFFD9A32B, 0xFF33A6A0 }
local Music = { id = "music", name = "Music", about = "Your discs", size = 27, spin = 0 }
function Music:play(i) if self.h then try(function() self.h:stop() end) end; self.h, self.on = nil, i; if i and sound then self.h = try(sound.play, "minecraft:music_disc." .. T[i], 1, 1) end end
local function disc(x, y, r, i, a) D.circle(x, y, r, 0xFF1B1C22); D.circle(x, y, r * .45, C[i]); D.circle(x, y, r * .1, 0xFF1B1C22); D.line(x + sin(a) * r * .58, y + cos(a) * r * .58, x + sin(a) * r * .88, y + cos(a) * r * .88, 1, 0x80FFFFFF) end
function Music:draw(dt)
  OS.title("Music"); local y = OS.beginScroll(self, 50, self.on and 254 or 308, dt); self.spin = self.spin + dt * 2
  for i, s in ipairs(T) do disc(25, y + 14, 11, i, 0); D.text(s:sub(1, 1):upper() .. s:sub(2), 44, y + 10, 9, i == self.on and OS.accent() or OS.fg()); D.rect(44, y + 28, 108, .6, OS.hair()); OS.zone(0, y, 160, 28, function() self:play(i) end); y = y + 29 end
  OS.endScroll(self, y); if self.on then local s = T[self.on]; D.round(8, 258, 144, 42, 13, OS.card()); disc(30, 279, 15, self.on, self.spin); D.text(s:sub(1, 1):upper() .. s:sub(2), 52, 274, 10, OS.fg()); OS.pill("Stop", 108, 269, 38, 20, OS.hair(), OS.fg(), function() self:play(nil) end) end
end
OS.add(Music)
