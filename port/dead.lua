-- GAME OVER as a player sees it: his life is set to nothing while an enemy or the program looks (YS_SCENE); pictures around it
dofile((os.getenv("YSD") or ".") .. "/port/nofilm.lua"); dofile((os.getenv("YSD") or ".") .. "/port/start1.lua")
local ram, f = emu.memType.snesWorkRam, 0; local out = os.getenv("YS_OUT")
emu.addEventCallback(function() f = f + 1; if f == 420 then emu.write(0x2C43, 0, ram); emu.write(0x2C44, 0, ram); emu.write(0x25, emu.read(0x25, ram) | 1, ram) end
  if f > 420 and f % 60 == 0 then local p = io.open(string.format("%s/d%04d.png", out, f), "wb"); p:write(emu.takeScreenshot()); p:close() end; if f == 1080 then emu.stop(0) end end, emu.eventType.endFrame)
