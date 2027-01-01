-- Google and real videos. The mod cannot show web pages by itself, so it asks the page the game runs in
-- (index.html on your site) to lay one over the phone's screen. Without that page these apps say so.
local D, OS = require("lib.draw"), require("lib.os")
local WHITE, floor = 0xFFFFFFFF, math.floor
local N = { ok = nil, sent = "" }
local HOST = "https://blockphone.invalid/"
local function enc(s) return (s:gsub("[^%w%-_%.~]", function(c) return string.format("%%%02X", c:byte()) end)) end
local function ask(path, fn) if http then OS.try(http.get, HOST .. path, { timeout = 5 }, function(body) if fn then fn(body) end end) end end
function N.hello() if N.ok == nil then N.ok = false; ask("hello", function(b) N.ok = b == "phone" end) end end
local want
--- A web page is about to be on the screen, so the phone should face you.
function N.wants() return want ~= nil end
--- Call every frame while a web page should be on the screen.
local function show(kind, value, y1, y2) want = { kind, value, y1, y2 } end
--- Runs after the phone is drawn. Tells the page where the screen is, only when something changed.
function N.sync(front)
  N.web = want ~= nil
  local m = "hide"
  if want and front then
    local W, H = game.width(), game.height(); local x, y, w, h = (N.place or D.place)(0, want[3], 160, want[4] - want[3], W, H)
    m = string.format("show?kind=%s&value=%s&x=%.4f&y=%.4f&w=%.4f&h=%.4f", want[1], enc(want[2]), x / W, y / H, w / W, h / H)
  end
  want = nil; if m ~= N.sent then N.sent = m; ask(m) end
end
local function missing() D.center("No internet here", 80, 150, 9, OS.fg()); D.center("Open the game from your site", 80, 166, 7.5, OS.sub()) end

local Web = { id = "web", name = "Google", builtin = true, page = "" }
Web.input = OS.newField(120, function() Web.page = Web.input.s; OS.focus = nil end)
function Web:opened() self.page = ""; self.input.s = ""; N.hello() end
function Web:back() if self.page ~= "" then self.page = ""; self.input.s = "" return true end end
function Web:draw()
  OS.field(self.input, "Search Google", 8, 25, 122, 20); D.circle(143, 35, 9.5, OS.accent()); D.circle(141.8, 33.8, 4, WHITE); D.circle(141.8, 33.8, 2.5, OS.accent()); D.line(144.5, 36.5, 147.5, 39.5, 1.8, WHITE); OS.zone(131, 24, 26, 24, self.input.enter)
  if not N.ok then return missing() end
  show("google", self.page, 50, 320 - math.max(16, OS.kb()))
end
OS.add(Web)

local S = { id = "scroll", name = "Scroll", builtin = true, dark = true, n = 1 }
local LIST = require("lib.videos")
function S:opened() N.hello(); OS.data.liked = OS.data.liked or {}; self.n = self.n or math.random(#LIST); self.send = nil end
function S:back() if self.send then self.send = nil return true end end
function S:key(_, dy) if dy ~= 0 and not self.send then self.n = (self.n - 1 - dy) % #LIST + 1; OS.sound("tick", 1.4) end end
S.game, S.over = true, false -- swipes go to key(), like in a game
function S:draw(dt)
  D.rect(0, 0, 160, 320, 0xFF08090C); if not N.ok then D.center("No internet here", 80, 150, 9, WHITE); D.center("Open the game from your site", 80, 166, 7.5, 0xFF9298A6) return end
  local id = LIST[self.n]; local like = OS.data.liked[id]
  if self.send then
    D.text("Send to", 12, 30, 12, WHITE); local y = 52
    if #OS.data.pals == 0 then D.center("No friends yet", 80, 120, 8.5, WHITE) end
    for i, p in ipairs(OS.data.pals) do if i <= 6 then OS.avatar(p.id, 12, y, 24); D.text(p.name, 44, y + 8, 9, WHITE); OS.pill("Send", 110, y + 3, 40, 18, OS.accent(), WHITE, function() OS.sendVideo(p.id, id); self.send = nil; OS.notify("chat", p.name, "Video sent", function() OS.open("chat"); OS.apps.chat:show(p.id) end) end); y = y + 32 end end
    return
  end
  show("short", id, 22, 268)
  local function b(x, f, draw) D.push(); if OS.held(x - 18, 270, 36, 34) then D.scaleAt(.88, x, 287) end; D.circle(x, 287, 14, 0xFF23262F); draw(x, 287); D.pop(); OS.zone(x - 18, 270, 36, 36, f) end
  b(28, function() self:key(0, 1) end, function(x, y) D.line(x - 5, y + 2.5, x, y - 2.5, 2, WHITE); D.line(x, y - 2.5, x + 5, y + 2.5, 2, WHITE) end)
  b(63, function() OS.data.liked[id] = not like or nil; OS.save(); self.pop = 1 end, function(x, y) local k = 1 + (self.pop or 0) * .5; self.pop = math.max(0, (self.pop or 0) - dt * 4); local c = like and 0xFFFF3B5C or WHITE; D.scaleAt(k, x, y); D.circle(x - 3, y - 2, 3.6, c); D.circle(x + 3, y - 2, 3.6, c); for i = 0, 6 do D.rect(x - 6.3 + i * .9, y - 1 + i * 1.1, 12.6 - i * 1.8, 1.3, c) end end)
  b(98, function() self.send = true end, function(x, y) D.line(x - 6, y, x + 6, y - 5, 1.8, WHITE); D.line(x + 6, y - 5, x + 1, y + 6, 1.8, WHITE); D.line(x + 1, y + 6, x - 1, y + 1, 1.8, WHITE); D.line(x - 1, y + 1, x - 6, y, 1.8, WHITE) end)
  b(133, function() self:key(0, -1) end, function(x, y) D.line(x - 5, y - 2.5, x, y + 2.5, 2, WHITE); D.line(x, y + 2.5, x + 5, y - 2.5, 2, WHITE) end)
end
OS.add(S)
return N
