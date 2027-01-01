-- The real thing: the skin you picked for the game, the game's own armour and villagers, and your own camera.
-- All of it comes from the page the game runs in. Without that page everything here stays nil and the phone uses its own pictures.
local R = { slim = false }
local HOST = "https://blockphone.invalid/"
local got, asking, down = {}, {}, 0
local picture
local function unhex(s) return (s:gsub("%x%x", function(h) return string.char(tonumber(h, 16)) end)) end
local function ask(path, fn)
  if not http then return false end
  return (pcall(http.get, HOST .. path, { timeout = 12 }, function(body) pcall(fn, body) end))
end
function R.picture(s) return picture(s) end
function picture(s) if not s or #s < 60 or s:find("[^%x]") then return end local ok, t = pcall(textures.fromData, unhex(s)); return ok and t or nil end
--- One of the game's own pictures, or nil while it is not here.
function R.art(name)
  if got[name] == nil and not asking[name] and down < 3 then
    asking[name] = true
    if not ask("art?n=" .. name, function(b) if b == nil then down = down + 1; asking[name] = nil return end; got[name] = picture(b) or false end) then down = 9 end
  end
  return got[name] or nil
end
--- fn(texture, slim) with the skin from the game's own profile screen.
function R.me(fn) ask("me", function(b) local kind, s = tostring(b or ""):match("^(%a+) (%x+)$"); local t = picture(s); if t then fn(t, kind == "slim", kind .. " " .. s) end end) end

--- fn(slim, pixels) with the colours of your arms. skin: a skin file instead of the one picked in the game.
function R.arms(skin, fn) if not http then return end; pcall(http.post, HOST .. "arms", skin and skin:gsub(".", function(c) return string.format("%02x", c:byte()) end) or "", { timeout = 12 }, function(b) local kind, s = tostring(b or ""):match("^(%a+) (%x+)$"); if s then fn(kind == "slim", s) end end) end

--- fn(text) with your face, small enough for a message. skin: the same as for the arms.
function R.mug(skin, fn) if http then pcall(http.post, HOST .. "mug", skin or "", { timeout = 12 }, function(b) b = tostring(b or ""); if #b == 86 then fn(b) end end) end end

-- ---- sharpness: the speed mod may be drawing with very few pixels, and then nobody can read a phone ----
function R.sharp(v) if R.sharpness ~= v then R.sharpness = v; ask("sharp?v=" .. v, function() end) end end

return R
