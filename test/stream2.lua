dofile((os.getenv("YSD") or ".") .. "/port/nofilm.lua")
-- the CD's music from the cartridge, special cases at the title menu -> cases.txt (stream2_check.py): loop, end, pause, fades, many effects
local ram, dsp, spc, f = emu.memType.snesWorkRam, emu.memType.spcDspRegisters, emu.memType.spcRam, 0; local out = os.getenv("YS_OUT"); local o = io.open(out .. "/cases.txt", "w")
local function b(a) return emu.read(a, ram) end; local function s(a) return emu.read(a, spc) end; local function p(a, v) emu.write(a, v, ram) end; local function p2(a, v) p(a, v & 255); p(a + 1, v >> 8) end
local T = {}; for l in io.lines(os.getenv("HOME") .. "/ys/stream/stream.txt") do local n, a, lo, c, d = l:match("(%d+) (%d+) (%-?%d+) (%d+) (%d+)"); T[tonumber(n)] = {tonumber(a), tonumber(lo), tonumber(c)} end
local function begin(n, ctl) p(0x1B53, n); p(0x1B5B, ctl); p(0x1B5C, 0); p(0x1B5A, 1) end
local function near(n, left) local c = T[n][1] + T[n][3] - left; p2(0x1B62, c // 214); p2(0x1B60, 0x8000 + c % 214 * 153); p2(0x1B64, left) end      -- as if it had played until shortly before its end
local function cmd(c, v) p(0x1B5D, v or 0); p(0x1B5C, c) end
local function effect(n) local q = (b(0x5FB) + 1) & 7; p(0x5E0 + q, n); p(0x5FB, q) end
local E = {0x12, 0x14, 0x1C, 0x20, 0x21, 0x24, 0x29, 0x2E, 0x37, 0x3A, 0x3C}; local ne = 0
local C = {        -- name, pictures, what happens at which picture
  {"loop", 420, {[0] = function() begin(4, 3) end, [30] = function() near(4, 60) end}},
  {"end", 420, {[0] = function() begin(29, 1) end, [30] = function() near(29, 60) end}},
  {"pause", 420, {[0] = function() begin(30, 1) end, [150] = function() cmd(0x94) end, [250] = function() cmd(0x95) end}},
  {"fade", 560, {[0] = function() begin(7, 3) end, [60] = function() cmd(0x92, 212) end, [300] = function() cmd(0x93) end, [320] = function() cmd(0x92, 88) end}},
  {"effects", 600, {[0] = function() begin(5, 3) end}, function(t) if t > 60 and t % (t < 330 and 7 or 4) == 0 then ne = ne % #E + 1; effect(E[ne]) end end},
  {"change", 300, {[0] = function() begin(3, 3) end, [40] = function() begin(17, 3) end, [44] = function() begin(18, 3) end, [120] = function() begin(6, 3) end}}}
local only = os.getenv("YS_CASES"); local L = {}; for _, c in ipairs(C) do if not only or (" " .. only .. " "):find(" " .. c[1] .. " ") then L[#L + 1] = c end end
local i, t = 1, 0
emu.addEventCallback(function() f = f + 1; if f < 220 then return end
  local c = L[i]; if t == 0 then o:write("case " .. c[1] .. "\n") end
  o:write(string.format("%d son %d fill %d swb %d sok %d cnt %d lost %d vol %d env %02X out %02X pitch %02X%02X piece %d act %d\n", t, s(0xC4), s(0xC5) | s(0xC6) << 8, s(0xC9), s(0xCA), b(0x1B64) | b(0x1B65) << 8, b(0x1B74), emu.read(0x60, dsp), emu.read(0x68, dsp), emu.read(0x69, dsp), emu.read(0x63, dsp), emu.read(0x62, dsp), b(0x1B53), b(0x1B5E)))
  if c[3][t] then c[3][t]() end; if c[4] then c[4](t) end
  if t % 100 == 99 then local d = io.open(string.format("%s/store_%s_%d.bin", out, c[1], t), "wb"); local q = {}; for a = 0xC000, 0xC000 + 59 * 270 - 1 do q[#q + 1] = string.char(s(a)) end; d:write(table.concat(q)); d:close() end
  t = t + 1; if t >= c[2] then i, t = i + 1, 0; if not L[i] then o:close(); emu.stop(0) end end
end, emu.eventType.endFrame)
