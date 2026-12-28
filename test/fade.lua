dofile((os.getenv("YSD") or ".") .. "/port/nofilm.lua")
dofile((os.getenv("YSD") or ".") .. "/port/start1.lua")
-- every frame of two scene changes (52 to 53, 53 to 54)
local V = {}; for ln in io.lines(os.getenv("YS_VARS")) do local n, a = ln:match("(%S+) (%d+)"); V[n] = tonumber(a) end
local out, f, press = os.getenv("YS_OUT"), 0, 0
emu.addEventCallback(function() emu.setInput({r = press > 0}, 0); if press > 0 then press = press - 1 end end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  f = f + 1; if f == 130 then emu.write(V.scene, 51, emu.memType.snesWorkRam); press = 4 end; if f == 300 or f == 400 then press = 4 end
  if f >= 299 then local p = io.open(string.format("%s/%05d.png", out, f), "wb"); p:write(emu.takeScreenshot()); p:close() end
  if f >= 500 then emu.stop(0) end
end, emu.eventType.endFrame)
