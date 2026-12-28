dofile((os.getenv("YSD") or ".") .. "/port/nofilm.lua")
-- the CD's music on the sound chip: pieces YS_LIST one after the other at the title menu, YS_N pictures each; what the voice plays is followed block by block in stream_check.py
local ram, dsp, spc, f = emu.memType.snesWorkRam, emu.memType.spcDspRegisters, emu.memType.spcRam, 0; local o = io.open(os.getenv("YS_OUT") .. "/stream_log.txt", "w"); local L, i, t, N = {}, 0, 0, tonumber(os.getenv("YS_N") or "600")
for n in os.getenv("YS_LIST"):gmatch("%d+") do L[#L + 1] = tonumber(n) end
local function b(a) return emu.read(a, ram) end; local function s(a) return emu.read(a, spc) end
-- the sound chip's reads of its store: every block's header, in the order the voice comes to it
local last, seq = nil, {}
emu.addEventCallback(function() f = f + 1; if f < 220 then return end
  if t % N == 0 then i = i + 1; if not L[i] then o:close(); emu.stop(0); return end; emu.write(0x1B53, L[i], ram); emu.write(0x1B5B, 3, ram); emu.write(0x1B5C, 0, ram); emu.write(0x1B5A, 1, ram); o:write("piece " .. L[i] .. "\n") end
  t = t + 1
  o:write(string.format("%d son %d fill %d swb %d sok %d cnt %d lost %d env %02X out %02X pitch %02X%02X late %d\n", (t - 1) % N, s(0xC4), s(0xC5) | s(0xC6) << 8, s(0xC9), s(0xCA), b(0x1B64) | b(0x1B65) << 8, b(0x1B74), emu.read(0x68, dsp), emu.read(0x69, dsp), emu.read(0x63, dsp), emu.read(0x62, dsp), 0))
  if t % 100 == 50 then local d = io.open(string.format("%s/ring_%d_%d.bin", os.getenv("YS_OUT"), L[i], (t - 1) % N), "wb"); local q = {}; for a = 0xC000, 0xC000 + 59 * 270 - 1 do q[#q + 1] = string.char(s(a)) end; d:write(table.concat(q)); d:close() end
end, emu.eventType.endFrame)
