dofile((os.getenv("YSD") or ".") .. "/port/nofilm.lua")
dofile((os.getenv("YSD") or ".") .. "/port/start1.lua")
-- the rooms that change with the story: YS_LIST="scene:addr+bit,... ..." ; before each is loaded (R button from the scene before) these flags are set, all others of the list cleared;
-- then the whole map as the game reads it (rows' addresses, tiles) goes to a file
local out, ram, rom = os.getenv("YS_OUT"), emu.memType.snesWorkRam, emu.memType.snesMemory; local V, L, all = {}, {}, {}
for l in io.lines(os.getenv("YS_VARS")) do local k, v = l:match("(%S+) (%d+)"); V[k] = tonumber(v) end
for s, f in os.getenv("YS_LIST"):gmatch("(%d+):(%S*)") do local t = {s = tonumber(s)}; for a, b in f:gmatch("(%x+)%+(%x+)") do t[#t + 1] = {tonumber(a, 16), tonumber(b, 16)}; all[#all + 1] = t[#t] end; L[#L + 1] = t end
local function b(a) return emu.read(a, ram) end
local function w(a) return b(a) | b(a + 1) << 8 end
local f, i, t0, press, n0 = 0, tonumber(os.getenv("YS_FIRST") or "1"), nil, false, 0; wait = false      -- wait: a text refuses the jump: read it away
emu.addEventCallback(function() emu.setInput({r = press, a = wait and f % 16 < 3, b = false, up = false, down = false, left = false, right = false, l = false, start = false, select = false, x = false, y = false}, 0) end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  f = f + 1; press = false; if f < 130 then return end; local t = L[i]; if not t or i > tonumber(os.getenv("YS_LASTONE") or "99") then emu.stop(0); return end
  if not t0 then for _, q in ipairs(all) do emu.write(q[1], b(q[1]) & ~q[2] & 255, ram) end; for _, q in ipairs(t) do emu.write(q[1], b(q[1]) | q[2], ram) end
    emu.write(V.scene, (t.s - 1) % 57, ram); emu.write(V.scene + 1, 0, ram); press = true; t0 = f; n0 = w(V.loadn); return end
  if w(V.loadn) == n0 then wait = f - t0 > 10 and f - t0 < 50; if f - t0 > 60 then t0 = nil end; return end; wait = false
  if f - t0 == 70 then local q = io.open(string.format("%s/map%02d.bin", out, i), "wb"); q:write(string.char(b(0x6D), w(V.mapw) & 255, w(V.maph) & 255))
    for y = 0, w(V.maph) - 1 do local p = w(0xB00 + y * 2) | b(0xD00 + y * 2) << 16; local r = {}; for x = 0, w(V.mapw) - 1 do r[#r + 1] = string.char(emu.read(p + x, rom)) end; q:write(table.concat(r)) end; q:close(); i = i + 1; t0 = nil end
end, emu.eventType.endFrame)
