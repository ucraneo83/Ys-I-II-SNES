-- the tests start in the first field: a switch that the program reads while it starts (scene + 1)
local V = {}; for l in io.lines(os.getenv("YS_VARS")) do local k, v = l:match("(%S+) (%d+)"); V[k] = tonumber(v) end
local f = 0; emu.addEventCallback(function() f = f + 1; if f < 40 then emu.write(V.start, tonumber(os.getenv("YS_SCENE") or "1") + 1, emu.memType.snesWorkRam); emu.write(V.start + 1, tonumber(os.getenv("YS_ENTRY") or "0"), emu.memType.snesWorkRam) end end, emu.eventType.endFrame)
