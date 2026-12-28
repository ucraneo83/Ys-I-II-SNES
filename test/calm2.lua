-- the harbour at the beginning (or YS_SCENE), CALM on, button I pressed now and then: per picture and figure what the logic wants and what Calm shows -> YS_OUT/calm2.txt: picture, figure, class, wanted, shown, x, y; pictures of the screen every YS_SHOT
dofile((os.getenv("YSD") or ".") .. "/port/nofilm.lua"); dofile((os.getenv("YSD") or ".") .. "/port/start1.lua")
local ram, out, f = emu.memType.snesWorkRam, os.getenv("YS_OUT"), 0; local V = {}; for l in io.lines(os.getenv("YS_VARS")) do local k, v = l:match("(%S+) (%d+)"); V[k] = tonumber(v) end
local I = {}; for l in io.lines(os.getenv("YS_SYM")) do local b, a, k = l:match("^(%x+):(%x+) (%S+)$"); if k then I[k] = tonumber(b .. a, 16) end end
local function b(a) return emu.read(a, ram) end; local o, want, N, S = io.open(out .. "/calm2.txt", "w"), nil, tonumber(os.getenv("YS_LONG") or "3000"), tonumber(os.getenv("YS_SHOT") or "120")
local c0, c1 = I["Calm"] | 0x800000, I["Calm@same"] | 0x800000
emu.addMemoryCallback(function() local c = emu.getState(); want = {c["cpu.x"], c["cpu.a"] & 255} end, emu.callbackType.exec, c0, c0, emu.cpuType.snes, emu.memType.snesMemory)
emu.addMemoryCallback(function() if f > 200 and want then local x = want[1]; o:write(string.format("%d %d %d %02X %02X %d %d\n", f, x, b(V.aflag) & 7, want[2], b(V.tmp), b(0x2F78 + x) | b(0x2FB8 + x) << 8, b(0x2FF8 + x) | b(0x3038 + x) << 8)) end end, emu.callbackType.exec, c1, c1, emu.cpuType.snes, emu.memType.snesMemory)
emu.addEventCallback(function() emu.setInput({a = f > 300 and f % 40 < 4}, 0) end, emu.eventType.inputPolled)
emu.addEventCallback(function() f = f + 1; if f > 100 then emu.write(0x1B79, tonumber(os.getenv("YS_CALM") or "1"), ram) end
  if f > 200 and f % S == 0 then local p = io.open(string.format("%s/s%05d.png", out, f), "wb"); p:write(emu.takeScreenshot()); p:close() end; if f == N then o:close(); emu.stop(0) end end, emu.eventType.endFrame)
