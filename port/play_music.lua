-- port/exp.lua, and the music written down picture by picture (YS_OUT/music.txt, for test/music_check.py)
dofile((os.getenv("YSD") or ".") .. "/port/exp.lua")
local f = 0; local o = io.open(os.getenv("YS_OUT") .. "/music.txt", "w"); local ram, dsp, spc = emu.memType.snesWorkRam, emu.memType.spcDspRegisters, emu.memType.spcRam
local function b(a) return emu.read(a, ram) end; local function act() local n = 0; for i = 0x34, 0x39 do if emu.read(i, spc) ~= 0 then n = n + 1 end end; return n end
emu.addEventCallback(function() f = f + 1; o:write(string.format("%d %d %d %d %d %d %d %d %d %d %d %d\n", f, b(0x2E49), b(0x319B), b(0x1B53), b(0x1B64) | b(0x1B65) << 8, b(0x1B60) | b(0x1B61) << 8, b(0x1B62), emu.read(0xC4, spc), emu.read(0x69, dsp), b(0x319A), act(), b(0x6D))); if f % 200 == 0 then o:flush() end end, emu.eventType.endFrame)
