-- every film as it runs, with its sound (test/run_films.sh): a line every 10 pictures of it: piece, state of the sound chip's stream, chunks left, level, and the drums' counters; a picture every YS_EVERY pictures.
-- YS_STAGE = number of the film (0 = the opening). WILD = the program runs in work memory where no program is
local ram, spc, dsp, f, t = emu.memType.snesWorkRam, emu.memType.spcRam, emu.memType.spcDspRegisters, 0, -1; local out = os.getenv("YS_OUT"); local E, B = tonumber(os.getenv("YS_EVERY") or "240"), tonumber(os.getenv("YS_B") or "12000"); local o = io.open(out .. "/films.txt", "w")
local stage = tonumber(os.getenv("YS_STAGE") or "0"); if stage > 0 then emu.addEventCallback(function() if f < 30 then emu.write(0x1FFF0, 0x59, ram); emu.write(0x1FFF1, 0x53, ram); emu.write(0x1FFF2, stage, ram) end end, emu.eventType.endFrame) end
local loud, wild = 0, false; local function b(a) return emu.read(a, ram) end
emu.addMemoryCallback(function(a) if not wild and f > 60 then wild = true; o:write(string.format("WILD %d at %04X\n", t, a)); o:flush() end end, emu.callbackType.exec, 0x000100, 0x0001FF, emu.cpuType.snes, emu.memType.snesMemory)
emu.addEventCallback(function() f = f + 1; if b(0x1B7D) ~= 0 then t = t + 1 elseif t >= 0 then o:write(string.format("over %d\n", t)); o:close(); emu.stop(0); return end; if t < 0 then return end
  for v = 0, 7 do local e = emu.read(v * 16 + 9, dsp); if e > 127 then e = 256 - e end; if e > loud then loud = e end end
  if t % 10 == 0 then o:write(string.format("%d piece %d state %d left %d level %d request %d count %d\n", t, b(0x1B53), emu.read(0xC4, spc), b(0x1B64) | b(0x1B65) << 8, loud, b(0x21E), b(0x1F03))); loud = 0; if t % 300 == 0 then o:flush() end end
  if t % E == 0 then local p = io.open(string.format("%s/f%05d.png", out, t), "wb"); p:write(emu.takeScreenshot()); p:close() end
  if t >= B or wild then o:write(string.format("stopped %d\n", t)); o:close(); emu.stop(0) end end, emu.eventType.endFrame)
