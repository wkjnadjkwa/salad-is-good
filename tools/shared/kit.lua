-- Goes into every mod (tools/pack-mods.js copies it): settings, keys you can change and parts of the screen you can move.
-- The menu in tools/menu shows them all in one place. Without that mod everything still works, with the game's own settings screen.
local K = { rows = {}, spots = {}, editing = false, look = { accent = 0xFFD9CFBB, text = 0xFFF1F0EC, dim = 0xFFA3A5A8, panel = 0xFF111214, back = 0x8C0E0F11, shadow = true } }
local floor, keyed, home = math.floor, {}, {}
local page = { id = mod.id, rows = K.rows, spots = K.spots }
local function row(t) K.rows[#K.rows + 1] = t return t end
local function saved(t, id) t.id = id t.get = function() return settings[id] end t.set = function(v) settings[id] = v if t.after then t.after(v) end end t.default = t.default return row(t) end

function K.page(title, order) page.title, page.order = title, order end
function K.group(label) row({ kind = "group", label = label }) end
function K.toggle(id, label, default, after) settings.toggle(id, { label = label, default = default }) saved({ kind = "toggle", label = label, default = default, after = after }, id) end
function K.slider(id, label, default, low, high, step, unit, after) settings.slider(id, { label = label, default = default, min = low, max = high, step = step }) saved({ kind = "slider", label = label, default = default, min = low, max = high, step = step, unit = unit or "", after = after }, id) end
--- Something the mod keeps itself. options: { { value, label }, ... }
function K.choice(label, options, default, get, set) row({ kind = "choice", label = label, options = options, default = default, get = get, set = set }) end
function K.switch(label, default, get, set) row({ kind = "toggle", label = label, default = default, get = get, set = set }) end
--- text: what the button says, or a function that returns it.
function K.button(label, text, press) row({ kind = "button", label = label, text = text, press = press }) end
function K.live(label, text) row({ kind = "live", label = label, text = text }) end
--- A key you can change. Without press it is one to hold: ask K.down(id).
function K.key(id, label, default, press) id = "key_" .. id -- a plain name could be one of the game's own, like settings.open
  settings.key(id, { label = label, default = default }) saved({ kind = "key", label = label, default = default, press = press }, id) keyed[#keyed + 1] = { id = id, press = press }
end
function K.down(id) local k = settings["key_" .. id] return k and k ~= "" and k ~= "none" and not game.screen() and keys.isDown(k) end
on("key", function(e)
  if e.action ~= "press" or not player.exists() or game.screen() then return end
  for _, k in ipairs(keyed) do if k.press and settings[k.id] == e.key then k.press() end end
end)

--- A part of the screen you can move. ax, ay: the side it holds on to (0, .5 or 1). dx, dy: how far from there.
function K.spot(id, label, w, h, ax, ay, dx, dy)
  home[id] = { ax = ax, ay = ay, dx = dx, dy = dy, s = 1, off = false }
  local s = { id = id, label = label, w = w, h = h } K.spots[#K.spots + 1] = s K.spots[id] = s
  local function load() local v, t = storage.spots and storage.spots[id], {} for k, d in pairs(home[id]) do t[k] = d if type(v) == "table" and v[k] ~= nil then t[k] = v[k] end end s.v = t end load()
  function s.keep() local all = {} for k, v in pairs(storage.spots or {}) do all[k] = v end all[id] = { ax = s.v.ax, ay = s.v.ay, dx = s.v.dx, dy = s.v.dy, s = s.v.s, off = s.v.off } storage.spots = all end
  function s.reset() for k, d in pairs(home[id]) do s.v[k] = d end s.keep() end
  function s.place(W, H) local v = s.v return floor(v.ax * (W - s.w * v.s) + v.dx + .5), floor(v.ay * (H - s.h * v.s) + v.dy + .5), v.s end
  return s
end
--- Draws one of them where the player put it, with 0, 0 as its corner.
function K.draw(ctx, id, w, h, f) local s = K.spots[id] s.w, s.h = w, h if s.v.off then return end local x, y, k = s.place(ctx.width, ctx.height) ctx:push() ctx:translate(x, y) if k ~= 1 then ctx:scale(k) end f(ctx, s.v) ctx:pop() end
function K.text(ctx, s, x, y, c) ctx:text(s, x, y, c or K.look.text, K.look.shadow) end

events.on("tung:look", function(t) for k, v in pairs(t) do K.look[k] = v end end)
events.on("tung:edit", function(v) K.editing = v == true end)
events.on("tung:ask", function() events.emit("tung:page", page) end)
--- Call this last, when everything is in.
function K.ready() events.emit("tung:page", page) end
return K
