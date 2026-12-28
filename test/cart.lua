-- goes with play.lua, without MSU-1: the pieces the voice of the sound chip gets from the cartridge, and whether it is really heard -> cart.txt
local ram, spc, f, o = emu.memType.snesWorkRam, emu.memType.spcRam, 0, io.open(os.getenv("YS_OUT") .. "/cart.txt", "w"); local old, low, since, silent, dry, st0, asked = 0, 9999, 0, 0, 0, 0, false
local V = {}; for l in io.lines(os.getenv("YS_VARS")) do local k, v = l:match("(%S+) (%d+)"); V[k] = tonumber(v) end
local function b(a) return emu.read(a, ram) end; local function w(s) o:write(string.format("%d scene %d: %s\n", f, b(0x6D), s)); o:flush() end
emu.addEventCallback(function() f = f + 1; since = since + 1; local st, fl, act, t, new = emu.read(0xC4, spc), emu.read(0xC5, spc) | emu.read(0xC6, spc) << 8, b(0x1B5E), b(0x1B53), b(0x1B5A)
  if (t & 127) ~= (old & 127) or new ~= 0 and not asked then w("piece " .. (t & 127)); since = 0 elseif t ~= old then w(t > 127 and "stands still" or "goes on") end; old = t; asked = new ~= 0
  if st == 2 and since > 25 then low = math.min(low, fl) end
  if t > 0 and t < 128 and since > 40 and st ~= 2 and (act ~= 0 or new ~= 0) then silent = silent + 1; if silent % 60 == 1 then w("SILENT, " .. silent .. " pictures so far") end end      -- it should be heard and is not
  if since > 40 and st0 == 2 and st == 1 then if act == 0 then w("is over") else dry = dry + 1; w("DRY") end end; st0 = st
  if f % 600 == 0 then w(string.format("least store %d, sent again %d, found each other again %d, silent %d, volume %d, late %d", low, b(0x1B74), b(0x1B77), silent, emu.read(0xCC, spc), b(V.late) | b(V.late + 1) << 8)); low = 9999 end end, emu.eventType.endFrame)
