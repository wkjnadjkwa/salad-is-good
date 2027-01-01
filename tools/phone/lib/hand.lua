-- The arm that holds the phone: one blocky arm, like every arm in this game, coming up from the corner and going behind the phone.
local D, OS = require("lib.draw"), require("lib.os")
local rad = math.rad
local H = { tap = 0 }
local function skin() local h = OS.data.hand; return h and h.skin or 0xFFC79A78, h and h.sleeve or 0xFF2F7F8F end
--- near is 0 when the phone is held low and 1 when it is right in front of you. see: the camera window is open, so the middle stays see-through.
function H.back(t, see, near)
  local s, c = skin(); local k = 330 + 20 * near - H.tap * 6
  D.begin3d(); local m = D.mul(D.identity(), rad(14), rad(-22), rad(24 + 17 * near))
  D.box(D.off(m, 0, -.50, 0), .252, .62, .252, c, .95) -- sleeve
  D.box(D.off(m, 0, -.02, 0), .25, .34, .25, s, 1)
  D.end3d(150 + 62 * near, 262 - 22 * near, k)
  if see then D.rect(167, 16, 5, 292, 0xFF33363F) else D.round(-4, -5, 176, 336, 30, 0xFF33363F) end -- the side of the phone
end
return H
