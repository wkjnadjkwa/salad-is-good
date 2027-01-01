-- Goes in instead of Tung Tung Wildlife Sahur while the mods are off. It adds nothing: it only turns the wildlife of a saved world back into normal animals.
local function run(c) pcall(commands.run, c) end
local ticks = 0
on("tick", function()
  if not player.exists() or not game.isSingleplayer() or game.isPaused() then return end
  ticks = ticks + 1 if ticks % 40 ~= 10 then return end
  local all = "@e[type=#tungwild:base,tag=tw.on]"
  run("execute as " .. all .. " on passengers if entity @s[tag=tw.p] run kill @s") run("kill @e[type=minecraft:item_display,tag=tw.p,predicate=!tungwild:riding]")
  run("effect clear " .. all .. " minecraft:invisibility") run("execute as " .. all .. " run data remove entity @s CustomName")
  for _, a in ipairs({ "scale", "step_height", "max_health" }) do run("execute as " .. all .. " run attribute @s minecraft:" .. a .. " base reset") end
  for _, t in ipairs({ "baby", "near", "w", "i", "on" }) do run("tag " .. all .. " remove tw." .. t) end
end)
