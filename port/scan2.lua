-- every scene of Ys II once: the TEST jump of the L/R buttons goes to the next scene; a trap or a standstill is written down with the scene, a small picture of each
dofile((os.getenv("YSD") or ".") .. "/port/nofilm.lua")
local ram, f, out = emu.memType.snesWorkRam, 0, os.getenv("YS_OUT"); local o = io.open(out .. "/scan.txt", "w"); local first = tonumber(os.getenv("YS_FROM") or "0"); local to = tonumber(os.getenv("YS_TO") or "47")
local V = {}; for l in io.lines(os.getenv("YS_VARS")) do local k, v = l:match("(%S+) (%d+)"); V[k] = tonumber(v) end
local I = {}; for l in io.lines(os.getenv("YS_SYM")) do local b, a, k = l:match("^(%x+):(%x+) (%S+)$"); if k then I[k] = tonumber(b .. a, 16) end end
local since, sc, press, late, dead = 0, -1, 0, 0, false
emu.addMemoryCallback(function() if dead then return end; dead = true; local s = emu.getState(); local sp = s["cpu.sp"]; local t = {}; for k = 1, 16 do t[k] = string.format("%02X", emu.read((sp + k) & 0xFFFF, ram)) end
  o:write(string.format("%d TRAP scene %d, file %02X area %02X $10 %02X%02X $1E %02X%02X task %02X stack %s\n", f, emu.read(0x6D, ram), emu.read(0x520, ram), emu.read(0x2E49, ram), emu.read(0x11, ram), emu.read(0x10, ram), emu.read(0x1F, ram), emu.read(0x1E, ram), emu.read(0x22, ram), table.concat(t, " "))); o:close(); emu.stop(0) end, emu.callbackType.exec, I.Trap, I.Trap, emu.cpuType.snes, emu.memType.snesMemory)
emu.addEventCallback(function() if dead then return end; f = f + 1; if f < 40 and first > 0 then emu.write(V.start, first + 1, ram) end
  if f > 60 then emu.write(0x2C43, 200, ram); emu.write(0x2C48, 200, ram) end          -- alive
  local s = emu.read(0x6D, ram); if s ~= sc then since = 0; sc = s end; since = since + 1
  if f > 100 and since == (tonumber(os.getenv("YS_WAITS") or "150")) then local p = io.open(string.format("%s/s%02d.png", out, s), "wb"); p:write(emu.takeScreenshot()); p:close(); o:write(string.format("%d scene %d entry %d area %02X life %d bright %d\n", f, s, emu.read(0x6E, ram), emu.read(0x2E49, ram), emu.read(0x2C43, ram), emu.read(0x8B, ram))); o:flush(); if s >= to then o:write("done\n"); o:close(); emu.stop(0) end; press = 6 end
  if since > 900 then o:write(string.format("%d scene %d stands still\n", f, s)); o:close(); emu.stop(0) end end, emu.eventType.endFrame)
emu.addEventCallback(function() emu.setInput({r = press > 0}, 0); if press > 0 then press = press - 1 end end, emu.eventType.inputPolled)
