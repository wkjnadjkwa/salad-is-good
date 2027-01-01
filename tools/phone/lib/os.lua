-- The phone: lock screen, home screen, app windows, keyboard, banners, calls and villagers.
local D, Lines, Real = require("lib.draw"), require("lib.lines"), require("lib.real")
local OS = { apps = {}, order = {}, downloads = {}, unread = {}, known = {}, t = 0, past = {} }
local max, min, abs, floor, sin, cos = math.max, math.min, math.abs, math.floor, math.sin, math.cos
local ACC = { 0xFF2F7BF6, 0xFF14A38B, 0xFFE5484D, 0xFF8E5BE8, 0xFFE8872B }
OS.ACC = ACC
OS.CASE = { 0x202127, 0xB3131B, 0x35C9C4, 0x6B3FA0, 0x2456C8, 0xE88BB4, 0xD9A32B, 0xE9EBEF }
local WHITE = 0xFFFFFFFF

-- ---- talking to the game, never trusting that a function exists ----
function OS.try(f, ...)
  if not f then return nil end
  local r = table.pack(pcall(f, ...)); if r[1] then return table.unpack(r, 2, r.n) end
end
local try = OS.try
local SND = { tap = { "block.note_block.hat", .2 }, tick = { "block.note_block.hat", .5 }, message = { "block.note_block.bell", .6 }, sent = { "entity.item.pickup", .4 }, done = { "entity.experience_orb.pickup", .6 }, lose = { "block.note_block.bass", .6 }, ring = { "block.note_block.chime", 1 }, dial = { "block.note_block.flute", .5 }, hangup = { "block.note_block.bass", .5 }, unlock = { "block.note_block.hat", .4 }, shutter = { "ui.button.click", .7 }, hrmm = { "entity.villager.ambient", .8 }, step = { "block.wood.step", .5 }, knock = { "entity.zombie.attack_wooden_door", 1 }, roar = { "entity.ravager.roar", .8 }, crack = { "block.bone_block.break", 1 }, scream = { "entity.ghast.scream", 1 } }
function OS.sound(n, pitch) if n == "tap" and not OS.data.sounds then return end; local s = SND[n]; if s and sound then try(sound.play, "minecraft:" .. s[1], s[2], pitch or 1) end end
function OS.pos() if player then local x, y, z = try(player.pos); if x then return floor(x), floor(y), floor(z) end end return 0, 0, 0 end
function OS.dimension() local d = player and try(player.dimension) or ""; d = tostring(d):gsub("minecraft:", ""):gsub("the_", ""); return d == "" and "Nowhere" or d:sub(1, 1):upper() .. d:sub(2) end
function OS.biome() local x, y, z = OS.pos(); local b = world and try(world.biome, x, y, z); if not b then return "" end; b = tostring(b):gsub("^[%w_]+:", ""):gsub("_", " "); return b:sub(1, 1):upper() .. b:sub(2) end
function OS.clock() local t = ((world and try(world.timeOfDay) or 0) + 6000) % 24000; return string.format("%d:%02d", t // 1000, floor(t % 1000 * 60 / 1000)) end
function OS.day() return floor(world and try(world.day) or 0) + 1 end
function OS.save() if mod and mod.save then try(mod.save) end end

-- ---- look ----
local data
local mineAt, mineTex, mineSlim, mineRaw
function OS.accent() return ACC[data.accent] end
function OS.bg() return data.dark and 0xFF101217 or 0xFFF2F3F7 end
function OS.card() return data.dark and 0xFF1E2129 or WHITE end
function OS.fg() return data.dark and 0xFFF4F5F8 or 0xFF15171C end
function OS.sub() return data.dark and 0xFF9298A6 or 0xFF6A7080 end
function OS.hair() return data.dark and 0xFF2C303A or 0xFFE3E5EB end
function OS.ease(t) t = max(0, min(1, t)); return 1 - (1 - t) ^ 3 end
local ease = OS.ease
local function step(v, to, a) if v < to then return min(to, v + a) end return max(to, v - a) end

function OS.init()
  storage.phone = storage.phone or {}
  data = storage.phone; OS.data = data
  data.accent = ACC[data.accent or 1] and data.accent or 1; data.wall = data.wall or 0
  if data.sounds == nil then data.sounds = true end
  for _, k in ipairs({ "extra", "best", "notes", "pals", "chats", "photos", "got" }) do data[k] = data[k] or {} end
  OS.locked, OS.unlockT, OS.openT, OS.kbT, OS.shadeT, OS.flash = true, 0, 0, 0, 0, 0
  OS.from = { 80, 160, 26 }
  for _, p in ipairs(data.pals) do local n = tostring(p.name):lower(); if not p.job and OS.JOBS[n] then p.job = n end end -- added before jobs were kept
  OS.skin()
end
function OS.add(a) OS.apps[a.id] = a; OS.order[#OS.order + 1] = a.id; a.scroll, a.to, a.content = 0, 0, 0 end
function OS.has(id) if OS.apps[id].builtin then return true end for _, v in ipairs(data.extra) do if v == id then return true end end return false end
--- Your own skin once you pick it, otherwise one of ours.
function OS.skin()
  if data.skin and textures and textures.fromData then local t = try(textures.fromData, (data.skin:gsub("%x%x", function(h) return string.char(tonumber(h, 16)) end))); if t then D.slim = false; D.setTex("me", t); return end end
  D.slim = false; D.setTex("me", D.tex("skin" .. (data.look or 3)))
  OS.mine()
end
local mug, mugOf
--- Your face, ready to send. Made again when you change your skin.
function OS.mug()
  local want = data.skin and "file" .. #data.skin .. data.skin:sub(-40) or data.look and "look" .. data.look or mineRaw or "game"
  if want ~= mugOf then mugOf = want; local file = data.skin or data.look and mod and mod.read and try(mod.read, "assets/skin" .. data.look .. ".png"); if file and not data.skin then file = file:gsub(".", function(c) return string.format("%02x", c:byte()) end) end; Real.mug(file, function(s) if mugOf == want then mug = s end end) end
  return mug
end
--- Your skin from the game's profile screen. Asked again when you open the phone, because you can change it there.
--- The skin your friends should see: "slim" or "wide" and the picture, or the number of one of ours.
function OS.look() if data.skin then return "wide " .. data.skin elseif data.look then return tostring(data.look) elseif mineRaw then return mineRaw elseif mineAt and OS.t - mineAt > 5 then return "3" end end
function OS.mine()
  if data.skin or data.look then return end; if mineTex then D.setTex("me", mineTex); D.slim = mineSlim end
  if mineAt and OS.t - mineAt < 60 and OS.t >= mineAt and mineTex then return end; mineAt = OS.t
  Real.me(function(t, slim, raw) if data.skin or data.look then return end; if mineTex then try(textures.release, mineTex) end; mineTex, mineSlim, mineRaw = t, slim, raw; D.setTex("me", t); D.slim = slim end)
end

-- ---- touch ----
local zones, nxt, zt, zb = {}, {}, 0, 320
local mx, my, px, py, down, drag, swiped, pressAt = 0, 0, 0, 0, false, false, false, 0
function OS.zone(x, y, w, h, f) local a, b = max(y, zt), min(y + h, zb); if b > a then nxt[#nxt + 1] = { x, a, w, b - a, f } end end
function OS.held(x, y, w, h) return down and not drag and mx >= x and mx < x + w and my >= y and my < y + h end
function OS.mouse() return mx, my, down end
local function live() return OS.cur and OS.openT >= 1 and not OS.closing and not OS.locked end
local function full() return OS.call and not OS.call.mini end
function OS.move(x, y)
  if down then
    if abs(x - px) + abs(y - py) > 5 then drag = true end
    local dx, dy = x - px, y - py
    if live() and OS.cur.game and not OS.cur.over and not OS.shade and py > 26 and py < 302 and not swiped and max(abs(dx), abs(dy)) > 9 then
      swiped = true; if OS.cur.key then if abs(dx) > abs(dy) then OS.cur:key(dx > 0 and 1 or -1, 0) else OS.cur:key(0, dy > 0 and 1 or -1) end end
    end
    if drag and live() and not OS.shade and not OS.cur.game and py < 302 then OS.cur.to = OS.cur.to - (y - my); OS.cur.scroll = OS.cur.to end
  end
  mx, my = x, y
end
function OS.press(x, y) OS.touch = { x = x, y = y, at = OS.t }; mx, my, px, py, down, drag, swiped, pressAt = x, y, x, y, true, false, false, OS.t end
local function tap(x, y)
  for i = #zones, 1, -1 do local z = zones[i]; if x >= z[1] and x < z[1] + z[3] and y >= z[2] and y < z[2] + z[4] then OS.sound("tap", 1.6); z[5](); return end end
  OS.focus = nil; if not OS.cur then OS.jiggle = false end
end
function OS.release(x, y)
  if not down then return end
  OS.move(x, y); down = false
  local dx, dy = x - px, y - py
  if OS.locked then if dy < -35 or not drag then OS.unlock() end return end
  if not drag then return tap(x, y) end
  if OS.shade then if dy < -25 then OS.shade = false end return end
  if py < 26 and dy > 30 then OS.shade = true; OS.focus = nil return end
  if swiped then return end
  if py > 296 and dy < -20 then OS.home() elseif OS.cur and px < 14 and dx > 35 then OS.back() end
end
function OS.wheel(d) if live() and not OS.cur.game then OS.cur.to = OS.cur.to - d * 22 end end
function OS.type(ch) local f = OS.focus; if f and ch and not ch:find("%c") and utf8.len(f.s) and utf8.len(f.s) < f.max then f.s = f.s .. ch end end
function OS.backspace() local f = OS.focus; if f and #f.s > 0 then f.s = f.s:sub(1, (utf8.offset(f.s, -1) or 1) - 1) end end
function OS.enter() local f = OS.focus; if f and f.enter then f.enter() elseif live() and OS.cur.game then if OS.cur.over then OS.cur:begin() elseif OS.cur.key then OS.cur:key(0, -1) end end end
function OS.arrow(dx, dy) if not OS.focus and live() and OS.cur.key then OS.cur:key(dx, dy) end end

-- ---- getting around ----
function OS.unlock() if OS.locked then OS.locked = false; OS.unlockT = 0; OS.sound("unlock", 1.4) end end
function OS.wake() if not OS.call then OS.locked = true; OS.unlockT = 0 end; down = false end
function OS.home() OS.focus = nil; if OS.cur then OS.closing = true end end
function OS.back() OS.focus = nil; if OS.cur and not (OS.cur.back and OS.cur:back()) then OS.home() end end
function OS.open(id)
  local a = OS.apps[id]; if not a or not OS.has(id) then return end
  if OS.cur and OS.cur.closed then OS.cur:closed() end
  OS.cur, OS.openT, OS.closing, OS.focus, OS.jiggle, OS.locked = a, 0, false, nil, false, false
  OS.unlockT = 1; a.scroll, a.to = 0, 0; OS.autoCam = id == "camera"; OS.slideT, OS.depth = 1, 0; if a.opened then a:opened() end
end
function OS.download(id) if not OS.has(id) and not OS.downloads[id] then OS.downloads[id] = OS.t end end
function OS.progress(id) local at = OS.downloads[id]; return at and min(1, (OS.t - at) / (.9 + OS.apps[id].size * .045)) or 0 end
function OS.remove(id) for i, v in ipairs(data.extra) do if v == id then table.remove(data.extra, i) end end; OS.save() end
function OS.notify(app, title, text, f) OS.banner = { app = app, title = title, text = text, at = OS.t, f = f or function() end }; table.insert(OS.past, 1, OS.banner); OS.past[13] = nil end

-- ---- people ----
local last = ""
local function pick(l) local s; for _ = 1, 9 do s = l[math.random(#l)]; if s ~= last then break end end; last = s; return s end
OS.pick = pick
function OS.pal(id) for _, p in ipairs(data.pals) do if p.id == id then return p end end end
local online, askedAt = {}, -99
--- Everyone on the server, however far away: the game itself only knows who is near.
local function roll() if chat and (OS.t - askedAt > 20 or OS.t < askedAt) then askedAt = OS.t; try(chat.command, "list") end end
function OS.people()
  roll(); local l, seen = {}, { [player and try(player.name) or ""] = true }
  for _, p in ipairs(world and try(world.players) or {}) do local n = p.name; if n and not seen[n] then seen[n] = true; l[#l + 1] = { id = "p:" .. n, name = n } end end
  for _, n in ipairs(online) do if not seen[n] then seen[n] = true; l[#l + 1] = { id = "p:" .. n, name = n } end end
  for n in pairs(OS.known) do if not seen[n] then seen[n] = true; l[#l + 1] = { id = "p:" .. n, name = n } end end
  for _, p in ipairs(data.pals) do l[#l + 1] = p end
  return l
end
function OS.name(id) local p = OS.pal(id); return p and p.name or id:sub(3) end
function OS.avatar(id, x, y, z)
  local p = OS.pal(id)
  if p then D.round(x, y, z, z, z * .16, 0xFFC49074); D.img("vface", x + z * .1, y, z * .8, z); return end
  local own = OS.F and OS.F.skin(id); if type(own) == "string" then own = D.tex(own) end; if own then return D.face(own, x, y, z) end
  own = OS.F and OS.F.mug(id); if own then return D.img(own, x, y, z, z) end
  -- never met: their letter, like any phone does, and not somebody else's face
  local h = 0; for i = 1, #id do h = (h * 31 + id:byte(i)) % #ACC end; D.rect(x, y, z, z, ACC[h + 1]); D.center(id:sub(3, 3):upper(), x + z / 2, y + z * .2, z * .6, WHITE)
end
--- The same round one everywhere: a face in a circle.
function OS.badge(id, x, y, r, back) OS.avatar(id, x - r, y - r, r * 2); D.corners(x - r, y - r, r * 2, r * 2, r, back) end
--- Villagers standing near you that are not in your phone yet.
function OS.near()
  local l = {}
  for _, e in ipairs(world and try(world.entities, 12) or {}) do if tostring(e.type):find("villager") and not OS.pal("v:" .. tostring(e.uuid or e.id)) and #l < 6 then l[#l + 1] = e end end
  return l
end
local due, sentAt = {}, -9
local function later(id, text, sec) due[#due + 1] = { id = id, text = text, at = OS.t + sec } end
local JOBS = {}; OS.JOBS = JOBS; for w in ("armorer butcher cartographer cleric farmer fisherman fletcher leatherworker librarian mason nitwit shepherd toolsmith weaponsmith"):gmatch("%a+") do JOBS[w] = true end
function OS.befriend(e)
  local id = "v:" .. tostring(e.uuid or e.id); local old = OS.pal(id); if old then return old.name, false end
  local n = tostring(e.name or ""); local job = JOBS[n:lower()] and n:lower(); if job then n = "" end; if n == "" or n:lower():find("villager") or n:find("^entity") or #n > 20 then
    local used = {}; for _, p in ipairs(data.pals) do used[p.name] = true end
    for _ = 1, 40 do n = Lines.NAMES[math.random(#Lines.NAMES)]; if not used[n] then break end end
  end
  if #data.pals >= 60 then table.remove(data.pals, 1) end
  data.pals[#data.pals + 1] = { id = id, name = n, robe = math.random(0, 5), job = job or nil }; OS.save()
  later(id, "you have my number now. hrmm!", 2.5); return n, true
end
local function has(t, words, whole)
  for w in words:gmatch("[^|]+") do local a = 1
    while true do local i, j = t:find(w, a, true); if not i then break end
      if not t:sub(i - 1, i - 1):find("%a") and (not whole or not t:sub(j + 1, j + 1):find("%a")) then return true end; a = i + 1 end
  end
end
function OS.answer(text, kind)
  if kind then return pick(Lines.SAY[kind]) end
  local t = text:lower()
  if has(t, Lines.HELP) then return Lines.CARE end
  for _, k in ipairs(Lines.KEYS) do if has(t, k[2], true) then return pick(Lines.SAY[k[1]]) end end
  if t:find("%?%s*$") then return pick(Lines.SAY.ask) end
  return pick(Lines.SAY.any)
end
function OS.chat(id) data.chats[id] = data.chats[id] or {}; return data.chats[id] end
local function log(id, m) local l = OS.chat(id); m.at = OS.clock(); l[#l + 1] = m; if #l > 60 then table.remove(l, 1) end end
function OS.send(id, text, photo)
  local pic = photo and not OS.pal(id) and OS.photoById(photo)
  text = (text or ""):match("^%s*(.-)%s*$"):gsub("[\r\n]", " "); if text == "" and not photo then return end
  log(id, { me = true, text = photo and "Photo" or text, photo = photo }); OS.sound("sent", 1.5)
  if OS.pal(id) then
    for i = #due, 1, -1 do if due[i].id == id then table.remove(due, i) end end
    local a, s = OS.answer(text, photo and "photo" or nil), 1.8 + math.random() * 2.6; later(id, a, s); if math.random(4) == 1 and a ~= Lines.CARE then local m = OS.chat(id); m = m[#m]; OS.hearts = OS.hearts or {}; OS.hearts[#OS.hearts + 1] = { m = m, at = OS.t + 1.4 } end
    if a ~= Lines.CARE and math.random(4) == 1 then later(id, pick(Lines.SAY.any), s + 2.2) end
  elseif pic then local l = OS.chat(id); OS.F.photo(id, l[#l], pic.d) elseif not photo and chat then sentAt = OS.t; try(chat.command, "msg " .. id:sub(3) .. " " .. text) end
  OS.save()
end
--- Villagers watch what you send them and always have something to say.
function OS.sendVideo(id, video) log(id, { me = true, text = "Video", video = video }); OS.sound("sent", 1.5); later(id, pick(Lines.SAY.video), 4 + math.random() * 3); OS.save() end
function OS.typing(id) for _, d in ipairs(due) do if d.id == id and d.at - OS.t < 2.6 then return true end end end
--- A picture from a friend. The last eight stay.
function OS.gotPhoto(id, d)
  OS.known[id:sub(3)] = true; data.gotN = (data.gotN or 0) + 1; table.insert(data.got, 1, { id = "g" .. data.gotN, d = d, at = OS.name(id) .. ", " .. OS.clock() }); while #data.got > 8 do data.got[#data.got] = nil end
  OS.receive(id, "Photo", "g" .. data.gotN)
end
function OS.receive(id, text, photo)
  log(id, { text = text, photo = photo }); OS.save()
  if OS.cur == OS.apps.chat and OS.cur.with == id and not OS.locked then return end
  OS.unread[id] = (OS.unread[id] or 0) + 1; OS.sound("message", 1)
  OS.notify("chat", OS.name(id), text, function() OS.open("chat"); OS.apps.chat:show(id) end)
end
--- A private message from a real player, picked out of the game's chat.
function OS.whisper(msg)
  local all = OS.t - askedAt < 5 and msg:match("^There are %d+ of a max of %d+ players online:(.*)$"); if all then online = {}; for s in all:gmatch("[^,]+") do local n = s:match("([%w_]+)%s*$"); if n and #n <= 16 then online[#online + 1] = n end end return true end
  local n, t = msg:match("^([%w_]+) whispers to you: (.+)$"); if not n then n, t = msg:match("^%[([%w_]+) %-> me%] (.+)$") end; if not n then n, t = msg:match("^From ([%w_]+): (.+)$") end
  if not n and (msg:find("^You whisper to [%w_]+: %[FaceCall%] ") or msg:find("^%[me %-> [%w_]+%] %[FaceCall%] ") or msg:find("^To [%w_]+: %[FaceCall%] ")) then return true end
  if n and #n <= 16 and t:sub(1, #OS.SIGN) == OS.SIGN then OS.signal("p:" .. n, t:sub(#OS.SIGN + 1)) return true end
  if n and #n <= 16 then OS.known[n] = true; OS.receive("p:" .. n, t:sub(1, 240)) return OS.owned end -- it is on your phone, so not in the game's chat too
  if OS.t - sentAt < 4 and (msg:find("^You whisper to ") or msg:find("^%[me %-> ") or msg:find("^To [%w_]+: ") or msg:find("^No player was found")) then return true end
end

-- ---- FaceCall ----
-- Calls to real players go through private messages, so the other person needs this phone too, and has to pick up.
OS.SIGN = "[FaceCall] "
local function real(id) return id:sub(1, 2) == "p:" end
local function signal(id, what) if chat then sentAt = OS.t; try(chat.command, "msg " .. id:sub(3) .. " " .. OS.SIGN .. what) end end
OS.tell = signal
local function greet(id) local m = OS.mug(); if m then signal(id, "face " .. m) end end
--- Everyone else on the call who is really there, and everyone still being rung.
local function others(c) local l = {}; for _, m in ipairs(c.more or {}) do if m.on then l[#l + 1] = m end end return l end
local function member(c, id) for i, m in ipairs(c and c.more or {}) do if m.id == id then return m, i end end end
local function start(id, state, voice) OS.call = { id = id, state = state, at = OS.t, ring = -9, inT = 0, line = "", more = {}, touch = OS.t, voice = voice } end
local function over(c, why) c.state, c.at, c.mini, c.why, c.adding = "end", OS.t, false, why, nil; OS.F.voice(false); OS.sound("hangup", .7) end
--- Someone left. The call goes on while anybody else is still there.
local function left(c, id, why)
  local m, i = member(c, id); if m then table.remove(c.more, i); if not m.on then OS.notify("call", OS.name(id), why or "No answer") end return end
  if c.id ~= id then return end
  local o = c.state == "on" and others(c)[1]; if not o then return over(c, why) end
  local _, k = member(c, o.id); table.remove(c.more, k); c.id, c.line = o.id, ""
end
function OS.signal(id, what)
  local kind, s = what:match("^link (%a) (%S+)$"); if kind then return OS.F.signal(id, kind, s) end; s = what:match("^face ([%w_-]+)$"); if s then return OS.F.gotMug(id, s) end
  local c = OS.call; OS.known[id:sub(3)] = true; local m = member(c, id); local live = c and c.state ~= "end"
  if what == "is calling you" then if c or not OS.owned then return signal(id, "is busy") end; start(id, "ring")
  elseif what:find("^is with [%w_]+$") and live and (c.id == id or m and m.on) then
    local n = "p:" .. what:sub(9); if n ~= "p:" .. tostring(try(player.name)) and n ~= c.id and not member(c, n) and #c.more < 2 then c.more[#c.more + 1] = { id = n, on = true, at = OS.t } end
  elseif live and what == "picked up" then
    if c.id == id and c.state == "dial" then c.state, c.at, c.nextLine = "on", OS.t, 1e9; OS.sound("unlock", 1.6)
    elseif m and not m.on then m.on, m.at = true, OS.t; OS.sound("unlock", 1.6)
      for _, o in ipairs({ c, table.unpack(others(c)) }) do if o.id ~= id and real(o.id) then signal(o.id, "is with " .. id:sub(3)); signal(id, "is with " .. o.id:sub(3)) end end end
  elseif live and (what == "hung up" or what == "is busy") then left(c, id, what == "is busy" and "Busy" or nil) end
end
function OS.dial(id, voice) if OS.call then return end; OS.focus = nil; start(id, "dial", voice); if real(id) then OS.F.voice(true); greet(id); signal(id, "is calling you") end end
--- Rings one more person into the call.
function OS.add2(id) local c = OS.call; if not c or c.state ~= "on" or #c.more > 1 or member(c, id) or c.id == id then return end; c.more[#c.more + 1] = { id = id, at = OS.t }; c.adding = nil; c.touch = OS.t; if real(id) then greet(id); signal(id, "is calling you") end end
function OS.hang() local c = OS.call; if c and c.state ~= "end" then if real(c.id) then signal(c.id, "hung up") end; for _, m in ipairs(c.more) do if real(m.id) then signal(m.id, "hung up") end end; over(c, c.why) end end
function OS.answerCall() local c = OS.call; if c and c.state == "ring" then OS.locked = false; OS.unlockT = 1; c.state, c.at, c.nextLine, c.touch = "on", OS.t, OS.t + 1, OS.t; if real(c.id) then c.nextLine = 1e9; OS.F.voice(true); greet(c.id); signal(c.id, "picked up") end; OS.sound("unlock", 1.6) end end
--- Where the other person is right now: x, y, z. Nothing when they are too far away for the game to know.
local function whereIs(id)
  local list = real(id) and try(world.players) or try(world.entities, 64); if type(list) ~= "table" then return end
  for _, e in ipairs(list) do if real(id) and e.name == id:sub(3) or not real(id) and "v:" .. tostring(e.uuid or e.id) == id then return e.x, e.y, e.z end end
end
local function whereAmI() local x, y, z = try(player.pos); if x then return x, y, z, camera and try(camera.yaw) or 0 end end
local Spot = require("lib.spot")
local METAL = { leather = "leather", golden = "gold", chainmail = "chainmail", iron = "iron", diamond = "diamond", netherite = "netherite", copper = "copper", turtle = "turtle_scute" }
local worn, wornAt = nil, -9
--- The armour you have on, so you look like yourself on a call.
local function wearing()
  if OS.t - wornAt > 1 or OS.t < wornAt then wornAt, worn = OS.t, nil
    for _, i in ipairs(player.inventory and try(player.inventory) or {}) do local m, p = tostring(i.id):match("^minecraft:(%a+)_(%a+)$"); if (i.slot or 0) > 36 and METAL[m] and (p == "helmet" or p == "chestplate" or p == "leggings" or p == "boots") then worn = worn or {}; worn[p] = METAL[m] end end end
  return worn
end
OS.wearing, OS.light = wearing, Spot.light
function OS.place() return Spot.file("me") end
-- How someone holds the phone that films them: one arm out to you, the rest of them moving along.
local lag = {}
local function selfie(key, p, loud)
  local l = lag[key] or { yaw = p.yaw, turn = 0, ph = 0, walk = 0, hp = 0, at = OS.t }; lag[key] = l; local dt = max(0, min(.1, OS.t - l.at)); l.at = OS.t
  local d = (p.yaw - l.yaw + 180) % 360 - 180; l.yaw = (l.yaw + d * min(1, dt * 5)) % 360; l.turn = max(-30, min(30, d * .6))
  l.walk = l.walk + (p.walk - l.walk) * min(1, dt * 6); l.ph = l.ph + dt * 9.5 * l.walk; l.hp = l.hp + ((p.hp or 0) * .18 - l.hp) * min(1, dt * 6); local t, w = OS.t, l.walk
  return { near = 1.15, rise = 9 + sin(t * .8) * 1.2, sx = sin(t * 1.3) * .006 + sin(t * 2.1) * .003 + l.turn * .0016 + sin(l.ph) * .014 * w, sy = sin(t * 1.7) * .005 + abs(cos(l.ph)) * .014 * w, hold = 74 + sin(t * 1.1) * 1.5 + sin(l.ph * 2) * 2 * w, yaw = -6 + sin(t / 2.3) * 3 + l.turn * .5, hy = sin(t / 1.7) * 5 + l.turn, hp = l.hp + sin(t / 1.2) * 2 + loud * sin(t * 14) * 7, tilt = sin(t / 2.9) * 1.2 + sin(l.ph) * 1.6 * w, phase = l.ph, amp = .7 * w, wear = p.wear }, abs(sin(l.ph)) * .03 * w + (p.low and -.05 or 0)
end
local function callTick()
  local c = OS.call; if not c then return end
  local t = OS.t - c.at
  if (c.state == "dial" or c.state == "ring") and OS.t - c.ring > 1.8 then c.ring = OS.t; OS.sound(c.state == "ring" and "ring" or "dial") end
  if c.state == "dial" and real(c.id) then if t > 30 then c.why = "No answer"; OS.hang(); return end elseif c.state == "dial" and t > 2.6 then c.state, c.at, c.nextLine = "on", OS.t, OS.t + 1; OS.sound("unlock", 1.6) end
  if c.state == "ring" and t > 25 then local id = c.id; OS.call = nil; OS.notify("call", OS.name(id), "Missed call", function() OS.open("call") end) end
  if c.state == "on" and OS.t > c.nextLine then c.by = c.id; for _, m in ipairs(others(c)) do if not real(m.id) and (real(c.id) or math.random(2) == 1) then c.by = m.id end end; c.line, c.said, c.nextLine = pick(Lines.SAY[math.random(2) == 1 and "any" or "first"]), OS.t, OS.t + 3.6 + math.random() * 2.6; if not c.mute then OS.sound("hrmm", .9 + math.random() * .3); if c.loud then OS.sound("hrmm", 1) end end end
  for i = #c.more, 1, -1 do local m = c.more[i]; local w = OS.t - m.at; if not m.on then
    if OS.t - (m.ring or -9) > 1.8 then m.ring = OS.t; OS.sound("dial") end
    if not real(m.id) and w > 2.6 then m.on, m.at = true, OS.t; OS.sound("unlock", 1.6) elseif w > 30 then signal(m.id, "hung up"); left(c, m.id) end end end
  if c.state == "end" and t > 1.3 then OS.call = nil; Spot.clear() end
end
local hello
--- Runs twenty times a second, even with the phone away.
function OS.tick(dt)
  OS.t = OS.t + dt
  for id in pairs(OS.downloads) do if OS.progress(id) >= 1 then
    OS.downloads[id] = nil; data.extra[#data.extra + 1] = id; OS.save(); OS.sound("done", 1.2); OS.notify("store", OS.apps[id].name, "Ready to open", function() OS.open(id) end); break
  end end
  callTick(); if OS.F then OS.F.tick() end; if not OS.owned then return end
  for i, d in ipairs(due) do if d.at <= OS.t then table.remove(due, i); if OS.pal(d.id) then OS.receive(d.id, d.text) end break end end
  local h = OS.hearts and OS.hearts[1]; if h and h.at <= OS.t then table.remove(OS.hearts, 1); h.m.love = true; OS.sound("tick", 1.7) end
  hello = hello or OS.t + 240 + math.random(240)
  if OS.t > hello and #data.pals > 0 then
    hello = OS.t + 360 + math.random(600); local p = data.pals[math.random(#data.pals)]
    if math.random(3) == 1 and not OS.call then start(p.id, "ring") else later(p.id, pick(Lines.SAY.first), 0) end
  end
end

-- ---- pieces apps share ----
function OS.pill(s, x, y, w, h, c, tc, f) D.push(); if OS.held(x, y, w, h) then D.scaleAt(.95, x + w / 2, y + h / 2) end; D.round(x, y, w, h, h / 2, c); D.center(s, x + w / 2, y + h / 2 - 4, 8, tc); D.pop(); OS.zone(x, y, w, h, f) end
function OS.title(s) D.text(s, 12, 27, 15, OS.fg()) end
function OS.nav(s, back) D.rect(0, 0, 160, 50, OS.bg()); D.line(15, 36, 11, 40, 1.5, OS.accent()); D.line(11, 40, 15, 44, 1.5, OS.accent()); D.center(D.fit(s, 9, 100), 80, 35.5, 9, OS.fg()); D.rect(0, 49.5, 160, .6, OS.hair()); OS.zone(0, 24, 40, 26, back or OS.back) end
function OS.beginScroll(a, y1, y2, dt) a.y1, a.y2 = y1, y2; local m = max(0, a.content - (y2 - y1)); a.to = max(0, min(a.to, m)); a.scroll = a.scroll + (a.to - a.scroll) * min(1, dt * 18); D.clip(0, y1, 160, y2 - y1); zt, zb = y1, y2; return y1 - a.scroll end
function OS.endScroll(a, y) a.content = y + a.scroll - a.y1; D.unclip(); zt, zb = 0, 320
  local v = a.y2 - a.y1; if a.content > v + 2 then local h = max(14, v * v / a.content); D.round(156.5, a.y1 + (v - h) * a.scroll / max(1, a.content - v), 2, h, 1, 0x50808080) end end
function OS.newField(n, f) return { s = "", max = n, enter = f } end
function OS.field(f, hint, x, y, w, h)
  D.round(x, y, w, h, h / 2, data.dark and 0xFF2A2E38 or 0xFFE6E8EE)
  local t = f.s; while #t > 1 and D.width(t, 8) > w - 18 do t = t:sub(utf8.offset(t, 2)) end
  if t == "" and OS.focus ~= f then D.text(hint, x + 8, y + h / 2 - 4, 8, OS.sub()) else D.text(t, x + 8, y + h / 2 - 4, 8, OS.fg()) end
  if OS.focus == f and OS.t % 1 < .5 then D.rect(x + 9 + (t == "" and 0 or D.width(t, 8)), y + 3.5, 1, h - 7, OS.accent()) end
  OS.zone(x, y, w, h, function() OS.focus = f end)
end
function OS.kb() return 98 * ease(OS.kbT) end
local caps, sym
local function key(s, x, y, w, hot, f)
  local h = OS.held(x, y, w, 17.5)
  D.round(x, y + 1, w, 17.5, 4, 0x33000000); D.round(x, y, w, 17.5, 4, hot and OS.accent() or h and OS.sub() or data.dark and 0xFF454A57 or WHITE)
  D.center(s, x + w / 2, y + 4.6, #s > 1 and 7.5 or 9, hot and WHITE or OS.fg()); OS.zone(x, y, w, 19, f)
end
local LETTERS, SYMS = { "qwertyuiop", "asdfghjkl", "zxcvbnm" }, { "1234567890", "-/:;()&@\"", ".,?!'+=#" }
local function keyboard(dt)
  OS.kbT = step(OS.kbT, OS.focus and not full() and 1 or 0, dt * 5); if OS.kbT <= 0 then return end
  local y = 320 - OS.kb(); D.rect(0, y, 160, 98, data.dark and 0xFF23262F or 0xFFD3D6DE); OS.zone(0, y, 160, 98, function() end)
  for r, s in ipairs(sym and SYMS or LETTERS) do local x = 80.5 - #s * 7.7
    for i = 1, #s do local ch = s:sub(i, i); if caps and not sym then ch = ch:upper() end; key(ch, x + (i - 1) * 15.4, y + 6 + (r - 1) * 20.5, 14.4, false, function() OS.type(ch); caps = false end) end end
  if not sym then key("^", 3, y + 47, 19, caps, function() caps = not caps end) end
  key("<", 138, y + 47, 19, false, OS.backspace); key(sym and "abc" or "123", 3, y + 67.5, 28, false, function() sym = not sym end)
  key("space", 34, y + 67.5, 84, false, function() OS.type(" ") end); key("enter", 121, y + 67.5, 36, true, OS.enter)
end
local function banner(b, y)
  D.round(7, y + 1.5, 146, 32, 11, 0x33000000); D.round(8, y, 144, 32, 11, OS.card()); D.img("icon_" .. b.app, 13, y + 5, 22, 22)
  D.text(D.fit(b.title, 8, 106), 41, y + 6, 8, OS.fg()); D.text(D.fit(b.text, 7.5, 106), 41, y + 17, 7.5, OS.sub())
end
local function button(x, y, g, c, label, f)
  D.push(); if OS.held(x - 16, y - 16, 32, 32) then D.scaleAt(.9, x, y) end; D.circle(x, y, 16, c); D.img("glyph_" .. g, x - 8.5, y - 8.5, 17, 17); D.pop()
  D.center(label, x, y + 18, 7.5, 0xE6FFFFFF); OS.zone(x - 18, y - 18, 36, 40, f)
end
--- The place behind someone, filling the box, cut to its shape. Every picture is twice as tall as it is wide.
local function back(t, x, y, w, h, mir) local want = w / h * 2; local a, b, c, d = 0, .42 - .42 / want, 1, .42 + .58 / want; if want < 1 then a, b, c, d = .5 - want / 2, 0, .5 + want / 2, 1 end; if mir then a, c = c, a end; D.part(t, x, y, w, h, a, b, c, d) end
-- A phone's front camera is a 23 mm lens: about 76 degrees from top to bottom when you hold it up. At arm's length that is a face and a chest, never legs.
-- So one block of a person is .68 of the picture high, and the eyes sit at .43.
local BLOCK, EYES = .68, .43
--- The same place again, a little bigger than the window, so it moves when the hand that holds the phone does.
local function behind(t, L, x, y, w, h, mir) local sx = (L.sx or 0) * (mir and -1 or 1); back(t, x + (sx - .04) * w, y + ((L.sy or 0) - .04) * h, w * 1.08, h * 1.08, mir) end
local function person(skin, L, bob, x, y, w, h, light) local k = h * BLOCK; D.person(skin, x + w / 2 - (L.sx or 0) * w * .6 * (L.mirror and -1 or 1), y + h * EYES - bob * k - (L.sy or 0) * h * .5, k, L, light) end
--- Someone else on the call, where they are right now.
local function them(c, id, x, y, w, h)
  local loud = real(id) and min(1, (OS.F.level[id] or 0) * 5) or 0
  local pose = real(id) and OS.F.pose(id); if pose and pose.off then D.gradient(x, y, w, h, 0xFF2A3A4A, 0xFF0D1218); local z = min(48, w * .4); OS.avatar(id, x + w / 2 - z / 2, y + h / 2 - z / 2, z) return end
  local t = real(id) and OS.F.place(id) or Spot.view("them:" .. id, 80, 160, function() return whereIs(id) end, OS.t); local p = OS.pal(id); local L, bob = selfie(id, pose or { yaw = 0, walk = 0 }, loud)
  D.clip(x, y, w, h); if t then behind(t, L, x, y, w, h) else D.gradient(x, y, w, h, 0xFF4E7F9C, 0xFF1A2C38) end
  if p then local talk = c.by == id and c.said and OS.t - c.said < 1.1 and abs(sin(OS.t * 11)) or 0; local k = h * .43; D.villager(p, x + w / 2, y + h * .37 + k * 1.09, k, sin(OS.t / 1.9 + #id) * 22 + sin(OS.t / .7) * 6, sin(OS.t / 1.3) * 8, talk)
  else local skin, slim = OS.F.skin(id)
    if skin then L.slim = slim; person(skin, L, bob, x, y, w, h, pose and pose.light) else local z = min(48, w * .4); OS.avatar(id, x + w / 2 - z / 2, y + h / 2 - z / 2, z) end end
  D.unclip()
end
--- You: your player with the skin and armour you have on, or your own camera.
local function you(c, x, y, w, h)
  D.clip(x, y, w, h)
  if c.off then D.gradient(x, y, w, h, 0xFF2A3A4A, 0xFF0D1218); local z = min(48, w * .5); D.face(D.tex("me"), x + w / 2 - z / 2, y + h / 2 - z / 2, z)
  else
    do
      local t = Spot.view("me", 80, 160, whereAmI, OS.t)
      local X, Y, Z, yaw = whereAmI(); local d = lag.me and X and lag.x and min(1, math.sqrt((X - lag.x) ^ 2 + (Z - lag.z) ^ 2) / max(.01, OS.t - lag.t) / 4) or 0; if OS.t > (lag.t or -1) then lag.x, lag.z, lag.t = X, Z, OS.t; lag.v = (lag.v or 0) * .8 + d * .2 end
      local L, bob = selfie("me", { yaw = yaw or 0, walk = lag.v or 0, hp = camera and try(camera.pitch), low = try(player.isSneaking), wear = wearing() }, 0); L.mirror = true -- you see yourself the way a mirror shows you
      if t then behind(t, L, x, y, w, h, true) else D.gradient(x, y, w, h, 0xFF7FA9C4, 0xFF3A5568) end; person("me", L, bob, x, y, w, h, X and Spot.light(X, Y, Z)) end
  end
  D.unclip()
end
local function mid(s, x, y, z, c) D.center(s, x + .6, y + .6, z, 0x80000000); D.center(s, x, y, z, c) end
local function small(i, n, g, label, on, f)
  local x = 80 + (i - (n + 1) / 2) * 25.5; D.push(); if OS.held(x - 12.5, 210, 25, 34) then D.scaleAt(.9, x, 224) end
  D.circle(x, 224, 10.5, on and WHITE or 0x66FFFFFF); D.img("glyph_" .. g, x - 6, 218, 12, 12, on and 0xFF15171C or nil); D.pop(); D.center(label, x, 237, 6, 0xE6FFFFFF); OS.zone(x - 12.7, 208, 25.4, 38, f)
end
local function controls(c)
  small(1, 6, c.mute and "mute" or "mic", "mute", c.mute, function() c.mute = not c.mute; OS.F.mute(c.mute) end)
  small(2, 6, "speaker", "sound", c.loud, function() c.loud = not c.loud; OS.F.loud(c.loud) end)
  -- your player, or only your face
  small(3, 6, "photo", "cam", c.off, function() if c.voice then c.voice, c.off = false, false else c.off = not c.off end end)
  small(4, 6, "flip", "flip", c.flip, function() c.flip = not c.flip end)
  small(5, 6, "message", "text", false, function() c.mini = true; OS.open("chat"); OS.apps.chat:show(c.id) end)
  small(6, 6, "add", "add", false, function() if #c.more < 2 then c.adding = true; c.at2 = OS.t end end)
  button(80, 274, "hang", 0xFFE5383B, "end", OS.hang)
end
--- Pick who to ring into the call.
local function adding(c)
  D.gradient(0, 0, 160, 320, 0xF2161A22, 0xF20B0D12); OS.zone(0, 0, 160, 320, function() end)
  D.center("Add to call", 80, 30, 11, WHITE); OS.pill("Back", 8, 28, 32, 16, 0x40FFFFFF, WHITE, function() c.adding = nil end)
  local y, n = 54, 0
  for _, p in ipairs(OS.people()) do if p.id ~= c.id and not member(c, p.id) and n < 6 then n = n + 1
    D.round(8, y, 144, 36, 10, 0x26FFFFFF); OS.avatar(p.id, 15, y + 7, 22); D.text(D.fit(p.name, 9, 64), 44, y + 14, 9, WHITE); OS.pill("Add", 110, y + 9, 36, 18, 0xFF25B561, WHITE, function() OS.add2(p.id) end); y = y + 41 end end
  if n == 0 then D.center("No one else yet", 80, 150, 9, 0xB3FFFFFF) end
end
--- Three or four people at once: a tile for each, like a real group call.
local function group(c, dt)
  D.rect(0, 0, 160, 320, 0xFF000000)
  local l = { { id = c.id, on = true }, table.unpack(c.more) }; local n = #l
  for i, m in ipairs(l) do
    local x, y, w, h = 3, 24, 154, 136
    if n == 2 then y, h = 22 + (i - 1) * 145, 142 elseif i == 1 then h = 154 else x, y, w, h = 3 + (i - 2) * 78.5, 181, 75.5, 128 end
    if n == 3 and i == 1 then y = 24 end
    if m.on then them(c, m.id, x, y, w, h) else D.rect(x, y, w, h, 0xFF1C2027); local q = (OS.t / 1.6) % 1; D.circle(x + w / 2, y + h / 2 - 4, 18 + q * 16, floor(80 * (1 - q)) << 24 | 0xFFFFFF); OS.avatar(m.id, x + w / 2 - 14, y + h / 2 - 18, 28); D.center("Calling", x + w / 2, y + h / 2 + 22, 7.5, 0xCCFFFFFF) end
    D.gradient(x, y + h - 22, w, 22, 0, 0x99000000); D.text(D.fit(OS.name(m.id), 7.5, w - (i == n and 46 or 10)), x + 6, y + h - 12, 7.5, WHITE); D.corners(x, y, w, h, 9, 0xFF000000)
    if c.by == m.id and c.line ~= "" and c.said and OS.t - c.said < 3.2 then local s = D.wrap(c.line, 7.5, w - 20); local q = #s * 10 + 7; D.round(x + 5, y + 6, w - 10, q, 7, 0x99000000); for k, v in ipairs(s) do D.center(v, x + w / 2, y + k * 10 - .5, 7.5, WHITE) end end
  end
  local w, h = 38, 62; D.round(160 - w - 8, 309 - h - 5, w + 2, h + 2, 2, 0xB3FFFFFF); you(c, 160 - w - 7, 309 - h - 4, w, h)
  local a = ease(min(1, max(0, 4 - (OS.t - c.touch)) * 3))
  if a > 0 and OS.touching then D.push(); D.fade(a); D.gradient(0, 176, 160, 144, 0, 0xE6000000); controls(c); D.pop() else OS.zone(0, 20, 160, 290, function() c.touch = OS.t end) end
end
local function drawCall(dt)
  local c = OS.call; c.inT = min(1, c.inT + dt * 3); local k, t = ease(c.inT), OS.t - c.at
  if down then c.touch = OS.t end
  OS.zone(0, 0, 160, 320, function() end); D.push()
  if c.state ~= "end" then Spot.work(4, OS.t) end -- the pictures are already on their way while it rings
  if c.state == "ring" then
    D.img("wall" .. data.wall, 0, 0, 160, 320); D.fade(k); D.center(OS.clock(), 80, 48, 34, 0x66FFFFFF); D.rect(0, 0, 160, 320, 0xDB18202B)
    D.center(D.fit(OS.name(c.id), 13, 140), 80, 42, 13, WHITE); D.center("incoming call", 80, 58, 7.5, 0xCCFFFFFF); OS.avatar(c.id, 56, 82, 48)
    button(38, 250, "hang", 0xFFE5383B, "Decline", OS.hang); button(122 + sin(OS.t * 22) * (OS.t % 1.4 < .5 and 1.4 or 0), 250, "call", 0xFF34C759, "Accept", OS.answerCall)
    return D.pop()
  end
  if c.state == "on" and #c.more > 0 then c.grow = 1; group(c, dt); D.pop(); if c.adding then adding(c) end return end
  if c.state == "end" or c.voice then
    D.gradient(0, 0, 160, 320, 0xFF2A3A4A, 0xFF0D1218)
    if c.state == "dial" then local q = (OS.t / 1.6) % 1; D.circle(80, 130, 30 + q * 30, floor(70 * (1 - q)) << 24 | 0xFFFFFF) end; OS.avatar(c.id, 56, 106, 48)
  else
    -- while it rings you see yourself. Once they pick up, you shrink into the corner.
    c.grow = c.state == "on" and min(1, (c.grow or 0) + dt * 2.4) or 0; local g = ease(c.grow); local a = not c.flip
    if c.grow > 0 then if a then them(c, c.id, 0, 0, 160, 320) else you(c, 0, 0, 160, 320) end end
    local x, y, w, h = 113 * g, 24 * g, 160 - 120 * g, 320 - 254 * g
    local function window() if a or c.grow == 0 then you(c, x, y, w, h) else them(c, c.id, x, y, w, h) end end
    if g < 1 then window() end
    D.gradient(0, 0, 160, 66, 0x80000000, 0); D.gradient(0, 200, 160, 120, 0, 0xB3000000)
    if g >= 1 then D.round(x - 1, y - 1, w + 2, h + 2, 3, 0xB3FFFFFF); window() end
  end
  if c.state == "on" and c.line ~= "" and OS.t - (c.said or 0) < 3.4 then local l = D.wrap(c.line, 8, 122); local h = #l * 11 + 9; D.round(12, 204 - h, 136, h, 9, 0x99000000); for i, s in ipairs(l) do D.center(s, 80, 198.5 - h + i * 11, 8, WHITE) end end
  if c.state == "on" and real(c.id) then local m = OS.F.mic; local s = m == "wait" and "Allow the microphone" or not OS.F.on[c.id] and (t > 20 and "No connection" or "Connecting") or nil
    if m == "no" or m == "blocked" then D.push(); if OS.held(22, 104, 116, 20) then D.scaleAt(.95, 80, 114) end; D.round(22, 104, 116, 20, 10, 0xFFE5383B); D.center(m == "no" and "No microphone. Try again" or "Turn on the microphone", 80, 110.5, 7.5, WHITE); D.pop(); OS.zone(22, 104, 116, 20, OS.F.fixMic) end
    if s then D.round(30, 84, 100, 17, 8.5, 0xB3000000); D.center(s, 80, 89, 7.5, WHITE) elseif (OS.F.level[c.id] or 0) > .02 then for i = -2, 2 do local k = 1.2 + min(1, OS.F.level[c.id] * 6) * (2.2 + 1.8 * sin(OS.t * 17 + i * 1.9)); D.round(88 + i * 4, 53 - k, 2, k * 2, 1, 0xFF34C759) end end end
  local nx = c.state == "on" and not c.voice and 62 or 80
  mid(D.fit(OS.name(c.id), 13, c.state == "on" and 92 or 140), nx, 29, 13, WHITE)
  mid(c.state == "on" and string.format("%02d:%02d", t // 60, floor(t % 60)) or c.state == "dial" and "FaceCall..." or c.why or "Call ended", nx, 45, 7.5, 0xE6FFFFFF)
  if c.state == "on" and not OS.touching then if c.mute then D.circle(80, 292, 12, 0xB3000000); D.img("glyph_mute", 73, 285, 14, 14) end elseif c.state == "on" then controls(c) elseif c.state == "dial" then button(80, 274, "hang", 0xFFE5383B, "end", OS.hang) end
  D.pop(); if c.adding then adding(c) end
end
local function icon(id, x, y, k, on, label)
  local a = OS.apps[id]; D.push()
  if on and OS.held(x, y, 26, 26) then D.scaleAt(.9, x + 13, y + 13); if label and OS.t - pressAt > .55 and not OS.jiggle then OS.jiggle = true; down = false; OS.sound("tap", .8) end end
  if OS.jiggle and label then D.move(sin(OS.t * 18 + x) * .7, cos(OS.t * 17 + y) * .6) end
  D.scaleAt(.5 + .5 * k, x + 13, y + 13); D.fade(k); D.img("icon_" .. id, x, y, 26, 26)
  if label then D.center(D.fit(a.name, 6.5, 35), x + 13, y + 28, 6.5, WHITE) end
  local n = 0; if id == "chat" then for _, v in pairs(OS.unread) do n = n + v end end
  if n > 0 then D.circle(x + 24, y + 2, 5.2, 0xFFE5383B); D.center(tostring(min(n, 9)), x + 24, y - 1.8, 7.5, WHITE) end
  if OS.jiggle and not a.builtin then D.circle(x + 1, y + 1, 5, 0xFFE8E9EE); D.rect(x - 1.5, y + .4, 5, 1.3, 0xFF15171C) end
  D.pop(); if not on then return end
  if OS.jiggle then if not a.builtin then OS.zone(x - 5, y - 5, 20, 20, function() OS.remove(id) end) end else OS.zone(x, y, 26, 34, function() OS.from = { x, y, 26 }; OS.open(id) end) end
end
local DOCK = { "call", "chat", "camera", "store" }
local function home(ot)
  D.push(); D.scaleAt(1 + ot * .12, 80, 160); D.fade(1 - ot * .9); local k = OS.locked and 0 or ease(OS.unlockT)
  D.push(); D.move(0, (1 - k) * 26); D.fade(k); D.round(12, 26, 136, 44, 13, 0x59000000); D.text(OS.clock(), 21, 33, 19, WHITE); D.text("Day " .. OS.day(), 21, 56, 7.5, 0xCCFFFFFF)
  local b = D.wrap(OS.biome(), 7.5, 62); for i = 1, min(2, #b) do D.right(b[i], 139, 26 + i * 11, 7.5, 0xE6FFFFFF) end; D.pop()
  local on, i = not OS.cur and not OS.locked, 0
  for _, id in ipairs(OS.order) do local dock; for _, d in ipairs(DOCK) do dock = dock or d == id end
    if not dock and OS.has(id) then icon(id, 14 + i % 4 * 35.3, 81 + i // 4 * 41, ease(OS.unlockT * 2 - i * .07), on, true); i = i + 1 end end
  D.round(8, 265, 144, 41, 15, 0x4DFFFFFF); for d = 1, 4 do icon(DOCK[d], 14 + (d - 1) * 35.3, 272.5, k, on, false) end
  if OS.jiggle then D.round(110, 244, 40, 15, 7.5, 0xE6FFFFFF); D.center("Done", 130, 247.5, 8, 0xFF15171C); if on then OS.zone(110, 244, 40, 15, function() OS.jiggle = false end) end end
  D.pop()
end
local function lock()
  local out = OS.locked and (down and min(1, max(0, py - my) / 220) or 0) or ease(OS.unlockT)
  D.push(); D.move(0, -out * 192); D.fade(1 - out); D.center(OS.clock(), 80, 48, 34, WHITE); D.center("Day " .. OS.day(), 80, 88, 9, 0xE6FFFFFF)
  local n = 0; for _, v in pairs(OS.unread) do n = n + v end
  if n > 0 then D.round(10, 196, 140, 30, 9, 0xD9FFFFFF); D.img("icon_chat", 15, 201, 20, 20); D.text("Chat", 41, 200, 8, 0xFF15171C); D.text(n .. " new", 41, 212, 7.5, 0xFF3A3F4B) end
  local b = sin(OS.t * 2.6) * 2; D.line(75, 296 + b, 80, 292 + b, 1.6, 0xE6FFFFFF); D.line(80, 292 + b, 85, 296 + b, 1.6, 0xE6FFFFFF); D.pop()
end

--- Is the camera window open? Then the game shows through it.
function OS.window() return OS.cur == OS.apps.camera and OS.openT >= 1 and not OS.closing and not full() and not OS.locked and not OS.shade end
function OS.draw(ctx, x, y, s, gs, dt, tilt)
  nxt, zt, zb = {}, 0, 320; D.start(ctx, x, y, s, gs, tilt)
  if not OS.locked then OS.unlockT = step(OS.unlockT, 1, dt * 3.2) end
  if OS.cur then OS.openT = step(OS.openT, OS.closing and 0 or 1, dt * 3.6); if OS.closing and OS.openT <= 0 then if OS.cur.closed then OS.cur:closed() end; OS.cur, OS.closing = nil, false end end
  local fc, see, ot = full(), OS.window(), ease(OS.openT)
  if not see then D.img("wall" .. data.wall, 0, 0, 160, 320) end
  if not OS.locked then
    if not OS.cur then ot = 0 end
    if ot < 1 and not fc then home(ot) end
    if OS.cur and OS.openT < 1 then
      local f = OS.from; local k = f[3] / 160 + (1 - f[3] / 160) * ot; local keep = #nxt
      D.push(); D.move(f[1] * (1 - ot), f[2] * (1 - ot)); D.scaleAt(k, 0, 0); D.fade(OS.openT * 3)
      D.round(0, 0, 160, 320, 26 * (1 - ot), OS.cur.dark and 0xFF08090C or OS.bg()); if OS.openT > .25 and not OS.cur.dark then OS.cur:draw(0) end; D.pop()
      for i = #nxt, keep + 1, -1 do nxt[i] = nil end
    elseif OS.cur and not fc then if not see then D.rect(0, 0, 160, 320, OS.bg()) end
      local dp = OS.cur.depth and OS.cur:depth() or 0; if dp ~= (OS.depth or 0) then OS.slideD, OS.slideT, OS.depth = dp > (OS.depth or 0) and 1 or -1, 0, dp end
      OS.slideT = min(1, (OS.slideT or 1) + dt * 4.2); if OS.slideT < 1 then D.push(); D.move(OS.slideD * (1 - ease(OS.slideT)) * 160, 0); D.fade(.3 + .7 * OS.slideT); OS.cur:draw(dt); D.pop() else OS.cur:draw(dt) end end
    keyboard(dt); if fc then drawCall(dt) end
  elseif fc and OS.call.state == "ring" then drawCall(dt) end
  if OS.locked and not fc or not OS.locked and OS.unlockT < 1 then lock() end
  OS.shadeT = step(OS.shadeT, OS.shade and not OS.locked and 1 or 0, dt * 5)
  if OS.shadeT > 0 then
    OS.zone(0, 0, 160, 320, function() OS.shade = false end); D.push(); D.move(0, -(1 - ease(OS.shadeT)) * 320); D.rect(0, 0, 160, 320, 0xE6101217); D.text("Notifications", 12, 28, 12, WHITE)
    if #OS.past == 0 then D.center("All caught up", 80, 130, 9, 0xB3FFFFFF) else OS.pill("Clear", 114, 28, 36, 15, 0x40FFFFFF, WHITE, function() OS.past = {} end) end
    for i = 1, min(6, #OS.past) do local b = OS.past[i]; banner(b, 13 + i * 37); OS.zone(8, 13 + i * 37, 144, 32, function() table.remove(OS.past, i); OS.shade = false; b.f() end) end; D.pop()
  end
  -- status bar
  local lt = OS.locked or fc or not OS.cur or OS.openT < .6 or OS.cur.dark or OS.shadeT > .5; local c = (lt or data.dark) and WHITE or 0xFF15171C
  if not OS.locked then D.text(OS.clock(), 14, 8, 8, c) end
  for i = 0, 3 do D.rect(114 + i * 3.2, 12 - i * 1.5, 2.3, 2 + i * 1.5, c) end; D.img("glyph_wifi", 127, 6, 10, 10, c); D.round(139, 7.5, 13, 7, 2.2, c & 0xFFFFFF | 0x66000000); D.round(139.8, 8.3, 10.6, 5.4, 1.6, c)
  if OS.call and OS.call.mini then D.round(8, 4, 40, 14, 7, 0xFF25B561); D.center("Call", 28, 7, 7.5, WHITE); OS.zone(4, 0, 50, 22, function() OS.call.mini = false end) end
  local b = OS.banner
  local busy = OS.cur and OS.cur.game and not OS.cur.over and not OS.locked
  if b and not busy then local a = OS.t - b.at; if a > 4 then OS.banner = nil else local yy = -40 + 60 * ease(min(a * 3.5, (4 - a) * 3.5)); banner(b, yy); if not OS.locked and not fc then OS.zone(8, yy, 144, 32, function() OS.banner = nil; b.f() end) end end end
  if not OS.locked then D.round(55, 313, 50, 3, 1.5, (lt or data.dark) and 0xE0FFFFFF or 0xC0101217); if OS.cur and not fc then OS.zone(45, 306, 70, 14, OS.home) end end
  if OS.flash > 0 then D.rect(0, 0, 160, 320, floor(OS.flash * 255) << 24 | 0xFFFFFF); OS.flash = max(0, OS.flash - dt * 4) end
  local q = OS.touch; if q and OS.t >= q.at and OS.t - q.at < .3 and not (OS.cur and OS.cur.game) then local k = (OS.t - q.at) / .3; D.circle(q.x, q.y, 5 + 12 * k, floor(70 * (1 - k)) << 24 | (OS.data.dark and 0xFFFFFF or 0x808080)) end
  if (OS.sleep or 0) > 0 then D.rect(0, 0, 160, 320, floor(min(1, OS.sleep) * 255) << 24 | 0x050507) end
  zones = nxt; D.finish(); D.shell()
end
--- At the top of the game while the phone is away: who is calling, or the last message.
function OS.hud(ctx, w, s, gs)
  local c = OS.call
  if c and c.state == "ring" then
    s = s * 1.35; D.around(ctx, w / 2 - 92 * s, 5, s, gs, 0, function()
      local y = -44 + 44 * ease(min(1, (OS.t - c.at) * 3)); D.round(0, y + 1.5, 184, 36, 18, 0x33000000); D.round(0, y, 184, 36, 18, 0xF7FFFFFF); OS.avatar(c.id, 12, y + 7, 22)
      D.text(D.fit(OS.name(c.id), 10, 78), 42, y + 7, 10, 0xFF15171C); D.text("Press G", 42, y + 21, 7.5, 0xFF6A7080)
      D.circle(137, y + 18, 12, 0xFFE5383B); D.img("glyph_hang", 130, y + 11, 14, 14); D.circle(165 + sin(OS.t * 22) * (OS.t % 1.4 < .5 and 1 or 0), y + 18, 12, 0xFF34C759); D.img("glyph_call", 158, y + 11, 14, 14)
    end) return
  end
  if c and c.state == "on" then local t = floor(OS.t - c.at); D.around(ctx, w / 2 - 50 * s, 4, s, gs, 0, function() D.round(0, 0, 100, 17, 8.5, 0xE625B561); D.img("glyph_call", 6, 3.5, 10, 10); D.text(D.fit(OS.name(c.id), 7.5, 48), 20, 5, 7.5, WHITE); D.right(string.format("%d:%02d", t // 60, t % 60), 93, 5, 7.5, WHITE) end) end
  local b = OS.banner; if not b or OS.t - b.at > 4 then return end
  local a = OS.t - b.at; D.start(ctx, w - 160 * s, 0, s, gs); banner(b, -40 + 44 * ease(min(a * 3.5, (4 - a) * 3.5))); D.finish()
end
return OS
