-- both games: at every wait of the original for the next picture (82:61A8, when the equipment closes) the two counters are made equal, which happens by chance once in 256 times. Before 2026-12-29 the games stood still then. Does the count go on? (YS_MSU=, test/run_wait.sh)
local ram, f, n, last = emu.memType.snesWorkRam, 0, 0, -1; local at; for l in io.lines(os.getenv("YS_SYM")) do local b, a, k = l:match("^(%x+):(%x+) (%S+)$"); if k == "L82_61A8" then at = tonumber(b .. a, 16) end end
local o = io.open(os.getenv("YS_OUT") .. "/wait.txt", "w"); o:write(string.format("wait at %06X\n", at or 0))
local function seen() n = n + 1; emu.write(0x4B12, emu.read(0x2241, ram), ram); if f ~= last then last = f; o:write(string.format("picture %d: waits, counters made equal\n", f)); o:flush() end end
for _, a in ipairs({at, at ~ 0x800000}) do emu.addMemoryCallback(seen, emu.callbackType.exec, a, a, emu.cpuType.snes, emu.memType.snesMemory) end
emu.addEventCallback(function() f = f + 1; if f % 600 == 0 then o:write(string.format("picture %d: count %02X, %d waits\n", f, emu.read(0x2241, ram), n)); o:flush() end end, emu.eventType.endFrame)
