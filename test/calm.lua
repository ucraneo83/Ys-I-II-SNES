dofile((os.getenv("YSD") or ".") .. "/port/nofilm.lua")
-- the option for calmer steps. YS_MODE 0 / 1: Minea (YS_SCENE) with the option off / on -> ram_M.bin (the logic's memory, every picture), steps_M.txt (figure, picture wanted, picture shown); YS_MODE menu: the title menu -> menu.txt, menu_N.png
local mode, out, ram, f = os.getenv("YS_MODE"), os.getenv("YS_OUT"), emu.memType.snesWorkRam, 0; local V = {}; for l in io.lines(os.getenv("YS_VARS")) do local k, v = l:match("(%S+) (%d+)"); V[k] = tonumber(v) end
local I = {}; for l in io.lines(os.getenv("YS_SYM")) do local b, a, k = l:match("^(%x+):(%x+) (%S+)$"); if k then I[k] = tonumber(b .. a, 16) end end
local function b(a) return emu.read(a, ram) end; local function shot(n) local p = io.open(out .. "/" .. n .. ".png", "wb"); p:write(emu.takeScreenshot()); p:close() end
if mode == "menu" then
  local o = io.open(out .. "/menu.txt", "a"); local keys = {}; local function press(k, at) keys[#keys + 1] = {k, at} end
  local first = os.getenv("YS_FIRST") == "1"; if first then press("down", 260); press("down", 290); press("a", 330) end
  emu.addEventCallback(function() local i = {}; for _, k in ipairs(keys) do if f >= k[2] and f < k[2] + 6 then i[k[1]] = true end end; emu.setInput(i, 0) end, emu.eventType.inputPolled)
  local function opts() local q = {}; for k = 0, 2 do q[#q + 1] = string.format("%02X", emu.read(0x1FF0 + k, emu.memType.snesSaveRam)) end; return table.concat(q, " ") end
  emu.addEventCallback(function() f = f + 1; if f == 240 or f == 320 or f == 370 then o:write(string.format("%s %d: line %d, calm %d, battery %s\n", first and "first" or "second", f, b(0x1B7A), b(0x1B79), opts())); shot("menu_" .. (first and 1 or 2) .. "_" .. f) end; if f == 380 then o:close(); emu.stop(0) end end, emu.eventType.endFrame)
else
  dofile((os.getenv("YSD") or ".") .. "/port/start1.lua"); local s, press, N = tonumber(os.getenv("YS_SCENE") or "0"), 0, 600; local r, o, want = io.open(out .. "/ram_" .. mode .. ".bin", "wb"), io.open(out .. "/steps_" .. mode .. ".txt", "w"), {}
  emu.addEventCallback(function() emu.setInput({r = press > 0}, 0); if press > 0 then press = press - 1 end end, emu.eventType.inputPolled)
  local function at(n) return I[n] | 0x800000 end
  emu.addMemoryCallback(function() local c = emu.getState(); want = {c["cpu.x"], c["cpu.a"] & 255} end, emu.callbackType.exec, at("Calm"), at("Calm"), emu.cpuType.snes, emu.memType.snesMemory)
  emu.addMemoryCallback(function() if f >= 500 then local c = emu.getState(); o:write(string.format("%d %d %d %d %d\n", f - 500, want[1], want[2], b(V.tmp), b(V.aflag) & 7)) end end, emu.callbackType.exec, at("Calm@same"), at("Calm@same"), emu.cpuType.snes, emu.memType.snesMemory)
  emu.addEventCallback(function() f = f + 1; emu.write(0x1B79, f >= 490 and tonumber(mode) or 0, ram); if f >= 200 and f < 380 and f % 60 == 20 and emu.read(V.scene, ram) ~= s then emu.write(V.scene, (s - 1) % 57, ram); press = 4 end; if f < 500 then return end
    if f >= 500 + N then r:close(); o:close(); emu.stop(0); return end
    local q = {}; for a = 0x2200, 0x3FFC, 4 do q[#q + 1] = string.pack("<I4", emu.read32(a, ram) & 0xFFFFFFFF) end; r:write(table.concat(q)) end, emu.eventType.endFrame)
end
