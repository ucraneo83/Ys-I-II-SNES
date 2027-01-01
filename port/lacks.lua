-- beside the scripted player: pieces of figures that did not come into a picture (LACKS, src/ys.asm) -> lacks.txt: picture, scene, in how many of the last 60 pictures that was so. A few when somebody new appears are normal;
-- second after second means that the places run out: figures flicker, and everything is slow (Ys II, the ghost in the belfry: 72 places needed, 64 there)
do
local f, n, hit = 0, 0, false; local ram = emu.memType.snesWorkRam; local o = io.open(os.getenv("YS_OUT") .. "/lacks.txt", "w")
emu.addMemoryCallback(function(a, v) if v ~= 0 then hit = true end end, emu.callbackType.write, 0x1B4E, 0x1B4E, emu.cpuType.snes, ram)
emu.addEventCallback(function() f = f + 1; if hit then n = n + 1; hit = false end; if f % 60 == 0 then if n > 0 then o:write(string.format("%d scene %d: %d\n", f, emu.read(0x6D, ram), n)); o:flush() end; n = 0 end end, emu.eventType.endFrame)
end
