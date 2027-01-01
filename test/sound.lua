dofile((os.getenv("YSD") or ".") .. "/port/nofilm.lua")
-- every sound at the title menu (the game itself is quiet there): number, then the voices' registers of the sound chip in every picture
local V = {}; for l in io.lines(os.getenv("YS_VARS")) do local k, v = l:match("(%S+) (%d+)"); V[k] = tonumber(v) end
local ram, dsp, out = emu.memType.snesWorkRam, emu.memType.spcDspRegisters, io.open(os.getenv("YS_OUT") .. "/regs.txt", "w"); local list, f, i, t = {}, 0, 0, 0
for n, len in os.getenv("YS_LIST"):gmatch("(%x+):(%d+)") do list[#list + 1] = {tonumber(n, 16), tonumber(len)} end
set = tonumber(os.getenv("YS_SET") or "")
local function send(n) local q = (emu.read(0x5FB, ram) + 1) & 7; emu.write(0x5E0 + q, n, ram); emu.write(0x5FB, q, ram) end
emu.addEventCallback(function()
  f = f + 1; if not loaded and f < 100 and emu.read(0x1B48, ram) | emu.read(0x1B49, ram) << 8 == 0 then return end; if emu.read(0x1B48, ram) | emu.read(0x1B49, ram) << 8 ~= 0 then loaded = f; if f > 600 then out:write("not loaded after 600 pictures\n"); out:close(); emu.stop(0) end; return end
  if not told then told = true; out:write("loaded after picture " .. (loaded or 0) .. "\n") end
  if f < loaded + 20 or set and not asked and f < (tonumber(os.getenv("YS_ASK")) or 0) then return end          -- (YS_ASK: the title loads its own area's sounds first; asked for earlier, another set would be overwritten)
  if set and not asked then asked = f; emu.write(0x21E, set + 1, ram); emu.write(0x21F, set, ram); return end          -- Ys II: the set of another area, as SoundArea asks for it
  if set and not there then local left = emu.read(0x1B48, ram) | emu.read(0x1B49, ram) << 8; if loaded > asked then there = f; out:write(string.format("set %d came in %d pictures\n", set, loaded - asked)) elseif f > asked + 200 then out:write("the set did not come\n"); out:close(); emu.stop(0) end; return end
  if i == 0 or t > list[i][2] + 6 then i = i + 1; t = -6; if not list[i] then out:close(); emu.stop(0); return end; send(0x80); out:write(string.format("sound %02X\n", list[i][1])) end
  t = t + 1; if t == 0 then send(list[i][1]) end
  if t >= 0 then local r = {}; for v = 0, 5 do local q = {}; for k = 0, 9 do if k < 5 or k >= 7 then q[#q + 1] = string.format("%02X", emu.read(v * 16 + k, dsp)) end end; r[#r + 1] = table.concat(q) end; out:write(string.format("%d %s %02X %02X\n", t, table.concat(r, " "), emu.read(0x3D, dsp), emu.read(0x6C, dsp))) end
end, emu.eventType.endFrame)
