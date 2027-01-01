-- Real friends: their voice, their pictures and how they look, straight from their game to yours.
-- The page the game runs in makes the connection (boost.js). Private messages carry the few words both sides need to find each other.
local OS, Real = require("lib.os"), require("lib.real")
local F = { mic = "off", on = {}, level = {}, cam = {} }
local HOST = "https://blockphone.invalid/link/"
local try, floor, max, min = OS.try, math.floor, math.max, math.min
local offers, asked, used, waiting = {}, {}, {}, {}
local function enc(s) return (tostring(s):gsub("[^%w%-_%.~]", function(c) return string.format("%%%02X", c:byte()) end)) end
local function ask(path, fn, body)
  if not http then return end
  local function back(b) if fn then try(fn, b or "no") end end
  if body then try(http.post, HOST .. path, body, { timeout = 15 }, back) else try(http.get, HOST .. path, { timeout = 15 }, back) end
end
local function real(id) return id and id:sub(1, 2) == "p:" end
local function me() return tostring(player and try(player.name) or "") end
--- On the call with you right now?
local function calling(id)
  local c = OS.call; if not c or c.state ~= "on" then return false end
  if c.id == id then return true end; for _, m in ipairs(c.more or {}) do if m.on and m.id == id then return true end end; return false
end
--- Connecting tells the other side your internet address, so that only happens with people you called or wrote to yourself.
local function trusted(id) if calling(id) then return true end; for _, m in ipairs(OS.data.chats[id] or {}) do if m.me then return true end end; return false end
local function accept(id) local o = offers[id]; offers[id] = nil; if not o or OS.t - o.at > 35 then return end; used[id] = OS.t; ask("answer?id=" .. enc(id:sub(3)) .. "&s=" .. enc(o.s), function(s) if s ~= "no" then OS.tell(id, "link a " .. s) end end) end
--- Connects to a friend, unless that is already done or on its way.
function F.reach(id)
  used[id] = OS.t; if F.on[id] or asked[id] and OS.t - asked[id] < 14 then return end
  if offers[id] then return accept(id) end
  asked[id] = OS.t; ask("offer?id=" .. enc(id:sub(3)), function(s) if s ~= "no" then OS.tell(id, "link o " .. s) end end)
end
function F.signal(id, kind, s)
  if kind == "a" then return ask("done?id=" .. enc(id:sub(3)) .. "&s=" .. enc(s)) end
  if kind ~= "o" or asked[id] and OS.t - asked[id] < 8 and me() < id:sub(3) then return end -- both asked at once: the first name in the alphabet wins
  offers[id] = { s = s, at = OS.t }
  if trusted(id) then accept(id) else OS.notify("chat", OS.name(id), "Wants to send a picture", function() OS.open("chat"); OS.apps.chat:show(id) end) end
end
--- You opened the chat with someone who wants to send you something.
function F.welcome(id) if offers[id] then accept(id) end end
--- Sends a picture. m is its line in the chat, which shows how that goes.
function F.photo(id, m, d) m.st = "wait"; waiting[#waiting + 1] = { id = id, m = m, d = d, at = OS.t }; F.reach(id) end
function F.voice(on) if on and F.mic ~= "on" then F.mic = "wait" elseif not on then F.mic = "off" end; ask("mic?on=" .. (on and 1 or 0), function(b) if on then F.mic = b end end) end
--- The button on the call when there is no microphone.
function F.fixMic() F.mic = "wait"; ask("micfix", function(b) F.mic = b end) end
function F.mute(v) ask("mute?v=" .. (v and 1 or 0)) end
function F.loud(v) ask("loud?v=" .. (v and 1 or 0)) end
-- ---- them, as they really are: skin, armour, how they move and where they stand ----
local looks, poses, there, told = {}, {}, {}, {}
local function wearLook(id, s)
  local l = looks[id] or {}; looks[id] = l; local kind, h = s:match("^(%a+) (%x+)$")
  if kind then local t = Real.picture(h); if t then if l.own then try(textures.release, l.own) end; l.tex, l.own, l.slim = t, t, kind == "slim" end
  else local n = tonumber(s); if n and n >= 0 and n < 24 then l.tex, l.slim = "skin" .. floor(n), false end end
end
--- Their skin and whether the arms are thin. Nothing until their phone told yours once. The last twelve are kept.
function F.skin(id)
  if not looks[id] then looks[id] = {}; for _, v in ipairs(OS.data.faces or {}) do if v.id == id then wearLook(id, v.s) end end end
  return looks[id].tex, looks[id].slim
end
local function keep(id, s) local l = OS.data.faces or {}; OS.data.faces = l; for i = #l, 1, -1 do if l[i].id == id then table.remove(l, i) end end; if #s < 24000 then table.insert(l, 1, { id = id, s = s }) end; while #l > 12 do table.remove(l) end; OS.save() end
-- Their face alone comes with the first ring, before the two phones are connected.
local mugs, CODE = {}, {}; do local s = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"; for i = 1, 64 do CODE[s:byte(i)] = i - 1 end end
function F.mug(id)
  if mugs[id] == nil then mugs[id] = false; local s = (OS.data.mugs or {})[id]
    if s and #s == 86 then local b, n, bits = {}, 0, 0; for i = 1, 86 do n = (n << 6 | (CODE[s:byte(i)] or 0)) & 0xFFFFF; bits = bits + 6; if bits >= 8 then bits = bits - 8; b[#b + 1] = n >> bits & 255 end end
      local rows = {}; for y = 0, 7 do local r = { "\0" }; for x = 0, 7 do local v = b[33 + y * 4 + x // 2]; v = x % 2 == 0 and v >> 4 or v & 15; local c = b[v * 2 + 1] << 8 | b[v * 2 + 2]; r[#r + 1] = string.char((c >> 11) * 255 // 31, (c >> 5 & 63) * 255 // 63, (c & 31) * 255 // 31) end; rows[#rows + 1] = table.concat(r) end
      mugs[id] = try(textures.fromData, require("lib.png").make(8, 8, table.concat(rows))) or false end end
  return mugs[id] or nil
end
function F.gotMug(id, s)
  if #s ~= 86 then return end; local all = OS.data.mugs or {}; OS.data.mugs = all; if all[id] == s then return end
  local n = 0; for _ in pairs(all) do n = n + 1 end; if n >= 40 then all[next(all)] = nil end; all[id] = s; if mugs[id] then try(textures.release, mugs[id]) end; mugs[id] = nil; OS.save()
end
--- { off, hp, yaw, walk, low, light, wear } or nil
function F.pose(id) return F.on[id] and poses[id] end
--- The place they are in, as their own phone sees it.
function F.place(id) return there[id] and there[id].tex end
local PIECES = { "helmet", "chestplate", "leggings", "boots" }
local function stands(id, s)
  local f = {}; for v in (s .. ","):gmatch("([^,]*),") do f[#f + 1] = v end
  if f[1] ~= "1" then poses[id] = f[1] == "0" and { off = true } or nil return end
  local p = { hp = max(-90, min(90, tonumber(f[2]) or 0)), yaw = tonumber(f[3]) or 0, walk = max(0, min(1, tonumber(f[4]) or 0)), low = f[5] == "1", light = max(.4, min(1, tonumber(f[6]) or 1)) }
  for i, k in ipairs(PIECES) do local m = f[6 + i]; if m and m ~= "" then p.wear = p.wear or {}; p.wear[k] = m end end
  poses[id] = p
end
local function gather(id, places, seen, pose)
  if pose ~= "" then stands(id, pose) end
  local l = looks[id] or {}; if seen > 0 and l.n ~= seen and not l.busy then F.skin(id); l = looks[id]; l.busy = true; ask("look?id=" .. enc(id:sub(3)), function(b) l.busy, l.n = false, seen; if b ~= "no" then wearLook(id, b); keep(id, b) end end) end
  local p = there[id] or {}; there[id] = p; if places > 0 and p.n ~= places and not p.busy then p.busy = true; ask("there?id=" .. enc(id:sub(3)), function(b) p.busy, p.n = false, places; local t = Real.picture(b); if t then if p.tex then try(textures.release, p.tex) end; p.tex = t end end) end
end
local HEX = {}; for i = 0, 255 do HEX[string.char(i)] = string.format("%02x", i) end
local shown, shownAt, posed, wasX, wasZ, speed = nil, -9, -9, nil, nil, 0
--- Tells everyone on the call how you look right now.
local function tellThem(c, l)
  local x, y, z = try(player.pos); if not x then return end
  if wasX then speed = speed * .7 + .3 * min(1, math.sqrt((x - wasX) ^ 2 + (z - wasZ) ^ 2) / .2) end; wasX, wasZ = x, z
  local on = {}; for _, m in ipairs(l) do if F.on[m.id] then on[#on + 1] = m.id else told[m.id] = nil end end; if #on == 0 then return end
  local look = OS.look(); if look then for _, id in ipairs(on) do if told[id] ~= look then told[id] = look; ask("send?id=" .. enc(id:sub(3)), function(b) if b ~= "ok" then told[id] = nil end end, "look " .. look) end end end
  local hide = c.off or c.voice
  if OS.t - posed > .2 or OS.t < posed then posed = OS.t
    local s = "pose 0"; if not hide then local w = OS.wearing() or {}
      s = string.format("pose 1,%d,%d,%.1f,%d,%.2f,%s,%s,%s,%s", floor(camera and try(camera.pitch) or try(player.pitch) or 0), floor((camera and try(camera.yaw) or try(player.yaw) or 0) % 360), speed, try(player.isSneaking) and 1 or 0, OS.light(x, y, z), w.helmet or "", w.chestplate or "", w.leggings or "", w.boots or "") end
    for _, id in ipairs(on) do ask("send?id=" .. enc(id:sub(3)), nil, s) end end
  if not hide and not c.cam and (OS.t - shownAt > 1.2 or OS.t < shownAt) then local f = OS.place(); local key = #on .. on[1]
    if f and (f ~= shown or key ~= F.to) then shown, shownAt, F.to = f, OS.t, key; local n = {}; for _, id in ipairs(on) do n[#n + 1] = id:sub(3) end; ask("place?ids=" .. enc(table.concat(n, ",")), nil, (f:gsub(".", HEX))) end end
end
local SIZE = 120 * 160 * 3
local function came(line)
  local n, kind, d = line:match("^([%w_]+) (%a+) (.*)$"); if not n then return end
  if kind == "photo" and #d == SIZE and not d:find("[^%w+/]") then OS.gotPhoto("p:" .. n, d) end
end
local function news(s)
  busy = false; local list, mic, rest = s:match("^([^\n]*)\n([^\n]*)\n(.*)$"); if not list then return end
  F.on, F.cam = {}, {}
  for n, st, lv, cam, places, seen, pose in list:gmatch("([%w_]+)=(%a+)=([%d.]+)=(%d)=(%d+)=(%d+)=([%w.,_-]*)") do local id = "p:" .. n; if st == "on" then F.on[id] = true; asked[id] = nil elseif st == "off" then ask("end?id=" .. enc(n)); asked[id] = nil end; F.level[id] = (F.level[id] or 0) * .5 + (tonumber(lv) or 0) * .5; F.cam[id] = cam == "1" or nil; if st == "on" then gather(id, tonumber(places), tonumber(seen), pose) end end
  if F.mic ~= "off" then F.mic = mic end
  if rest ~= "" then came(rest) end
end
local last = -9
--- Twenty times a second.
function F.tick()
  local c = OS.call
  if c and c.state == "on" then
    local l = { c }; for _, m in ipairs(c.more or {}) do if m.on then l[#l + 1] = m end end
    for _, m in ipairs(l) do if real(m.id) then used[m.id] = OS.t; if not F.on[m.id] and me() < m.id:sub(3) then F.reach(m.id) end end end
    tellThem(c, l)
  else shown, F.to, wasX = nil, nil, nil; for id, p in pairs(there) do if not p.busy then if p.tex then try(textures.release, p.tex) end; there[id], poses[id] = nil, nil end end end
  for i = #waiting, 1, -1 do local w = waiting[i]
    if F.on[w.id] then table.remove(waiting, i); ask("send?id=" .. enc(w.id:sub(3)), function(b) w.m.st = b ~= "ok" and "fail" or nil; OS.save() end, "photo " .. w.d)
    elseif OS.t - w.at > 40 then table.remove(waiting, i); w.m.st = "fail"; OS.save() end
  end
  if not next(used) then return end
  if not busy and OS.t - last > (c and .1 or .2) or OS.t - last > 16 or OS.t < last then busy, last = true, OS.t; ask("news", news) end
  for id, at in pairs(used) do if OS.t - at > 70 then used[id], asked[id], F.on[id], F.cam[id] = nil, nil, nil, nil; ask("end?id=" .. enc(id:sub(3))) end end
end
OS.F = F
return F
