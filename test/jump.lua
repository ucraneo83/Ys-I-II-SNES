dofile((os.getenv("YSD") or ".") .. "/port/nofilm.lua")
dofile((os.getenv("YSD") or ".") .. "/port/start1.lua")
-- L and R: from scene 1 to 2, 3, back to 2, 1, 0, 56. They only work when he could walk through a door: a text is closed with button I, then tried again
local V = {}; for ln in io.lines(os.getenv("YS_VARS")) do local n, a = ln:match("(%S+) (%d+)"); V[n] = tonumber(a) end
local ram, keys, i, f, t, seen, loads = emu.memType.snesWorkRam, {"r", "r", "l", "l", "l", "l"}, 1, 0, 0, {}, nil
emu.addEventCallback(function() local k = {l = false, r = false, a = false}; if t > 0 and keys[i] then if t % 24 < 5 then k[keys[i]] = true elseif t % 24 > 14 and t % 24 < 18 then k.a = true end end; emu.setInput(k, 0) end, emu.eventType.inputPolled)
emu.addEventCallback(function() f = f + 1; if f < 160 then return end
  if f == 160 then seen[1] = emu.read(V.scene, ram); loads = emu.read(V.loadn, ram); t = 1; return end
  t = t + 1; if t > 0 and emu.read(V.loadn, ram) ~= loads then loads = emu.read(V.loadn, ram); i = i + 1; t = -40 elseif t == -1 then seen[#seen + 1] = emu.read(V.scene, ram) end      -- (a moment for the scene to open)
  if #seen == 7 or f > 3000 then local o = io.open(os.getenv("YS_OUT"), "w"); o:write(table.concat(seen, " ") .. "\n"); o:close(); emu.stop(0) end end, emu.eventType.endFrame)
