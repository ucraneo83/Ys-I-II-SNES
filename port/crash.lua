dofile((os.getenv("YSD") or ".") .. "/port/nofilm.lua")
-- the way into a crash: goes to scene YS_SCENE and keeps the last 400 addresses; dumps them when the program runs in RAM or starts again
dofile(os.getenv("YS_BASE") or ((os.getenv("YSD") or ".") .. "/port/start1.lua"))
local ram = emu.memType.snesWorkRam; local V = {}; for l in io.lines(os.getenv("YS_VARS")) do local k, v = l:match("(%S+) (%d+)"); V[k] = tonumber(v) end
local out = io.open(os.getenv("YS_OUT") .. "/crash.txt", "w"); local f, ring, n, on, done = 0, {}, 0, false, false; local life = tonumber(os.getenv("YS_LIFE") or "0")
local from, to = tonumber(os.getenv("YS_ARM") or "60"), tonumber(os.getenv("YS_END") or "1500")
local function dump(why)
  if done then return end; done = true; local s = emu.getState(); out:write(string.format("%s in frame %d, sp %04X, task %02X\n", why, f, s["cpu.sp"], emu.read(0x22, ram)))
  for k = math.max(1, n - 399), n do out:write(ring[k % 400 + 1], " ") end; local t = {}; for k = math.max(0, s["cpu.sp"] - 12), 0x1FF do t[#t + 1] = string.format("%02X", emu.read(k, ram)) end; local q = {}; for x = 0, 0x2F do if emu.read(0x2676 + x, ram) ~= 0 then local at = (x % 2 == 0 and 0x26A6 or 0x26D5) + x; q[#q + 1] = string.format("%02X:%02X%02X/%02X", x, emu.read(at + 1, ram), emu.read(at, ram), emu.read(0x2706 + x, ram)) end end
  out:write(string.format("\ntasks %s | area file %02X bank %02X scene %d %02X", table.concat(q, " "), emu.read(0x2E49, ram), emu.read(0x518, ram), emu.read(V.scene, ram), emu.read(0x6D, ram)))
  out:write("\nstack from sp-12: " .. table.concat(t, " ") .. "\n"); out:close(); emu.stop(0)
end
local prev = 0
local function step(a) if a < prev or a > prev + 4 then n = n + 1; ring[n % 400 + 1] = string.format("%06X", prev); n = n + 1; ring[n % 400 + 1] = string.format("%06X", a) end; prev = a end      -- jumps only: from, to
emu.addEventCallback(function() f = f + 1; if life > 0 then emu.write(0x2C43, life, ram); emu.write(0x2C44, 0, ram) end
  if f == from then for _, b in ipairs({0xA1, 0xA2, 0xA3, 0xA5, 0xA6, 0xAE, 0x80}) do emu.addMemoryCallback(step, emu.callbackType.exec, b << 16 | 0x8000, b << 16 | 0xFFFF, emu.cpuType.snes, emu.memType.snesMemory) end
    emu.addMemoryCallback(function() ring[(n + 1) % 400 + 1] = string.format("%06X", prev); n = n + 1; dump("in RAM") end, emu.callbackType.exec, 0, 0x7FFF, emu.cpuType.snes, emu.memType.snesMemory) end
  if f >= to then dump("no crash") end
end, emu.eventType.endFrame)
