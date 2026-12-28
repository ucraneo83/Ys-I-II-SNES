-- every figure whose picture changes: its class, its record (speed 28B6, life 28E6, routine), the pictures, wanted by the logic. YS_SCENE, YS_OUT
dofile((os.getenv("YSD") or ".") .. "/port/nofilm.lua"); dofile((os.getenv("YSD") or ".") .. "/port/start1.lua")
local ram, f, last, chg, at, rec, back = emu.memType.snesWorkRam, 0, {}, {}, {}, {}, {}; local function b(a) return emu.read(a, ram) end
emu.addEventCallback(function() f = f + 1
  if f > 260 then
    for t = 0, 47 do local y = b(0x2736 + t); if y < 64 and b(0x2676 + t) ~= 0 then rec[y] = string.format("speed %02X life %02X flags %02X first %02X", b(0x28B6 + t), b(0x28E6 + t), b(0x2856 + t), b(0x2886 + t) & 0xFC) end end
    for x = 0, 63 do local p = b(0x2EF8 + x); local o = last[x]; if o and p ~= o then chg[x] = (chg[x] or 0) + 1; at[x] = at[x] or {}; at[x][p] = true; if p & 0xFC == o & 0xFC and p & 3 ~= (o + 1) & 3 then back[x] = (back[x] or 0) + 1 end end; last[x] = p end end
  if f == 620 then local o = io.open(os.getenv("YS_OUT"), "a")
    for x = 0, 63 do if (chg[x] or 0) > 5 then local q = {}; for p in pairs(at[x]) do q[#q + 1] = p end; table.sort(q); for i, p in ipairs(q) do q[i] = string.format("%02X", p) end
      o:write(string.format("scene %d figure %d class %d %s: %.1f a second, %d not the next one, pictures %s\n", b(0x6D), x, b(0x2F38 + x) & 7, rec[x] or "no task", chg[x] / 6, back[x] or 0, table.concat(q, " "))) end end
    o:close(); emu.stop(0) end end, emu.eventType.endFrame)
