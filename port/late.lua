dofile((os.getenv("YSD") or ".") .. "/port/start1.lua")
-- frames that found no new picture, scene by scene, while somebody walks about: YS_SCENES="6 7 8"
local out = os.getenv("YS_OUT"); local ram = emu.memType.snesWorkRam; local V = {}
for l in io.lines(os.getenv("YS_VARS")) do local k, v = l:match("(%S+) (%d+)"); V[k] = tonumber(v) end
sn, cur, c, fr, tab, near = 0, {}, {}, 0, {}, 0
local L = {}; for s in (os.getenv("YS_SCENES") or "6 7 8 1 0"):gmatch("%d+") do L[#L + 1] = tonumber(s) end
local f, i, t0, late0, press, dir = 0, 1, nil, 0, false, nil; local log = io.open(out .. "/late.txt", "w")
local function w(q) return emu.read(q, ram) | emu.read(q + 1, ram) << 8 end
emu.addEventCallback(function() local t = {r = press, a = talk or false, up = false, down = false, left = false, right = false}; if dir then t[dir] = true end; emu.setInput(t, 0) end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  f = f + 1; press = false; if f < 120 then return end
  if not t0 then emu.write(V.scene, (L[i] - 1) % 57, ram); emu.write(V.scene + 1, 0, ram); press = true; t0 = f; loads = w(V.loadn); return end
  emu.write(0x2C43, 20, ram); emu.write(0x2C47, 255, ram)       -- nothing can hurt him
  if loads then                                 -- refused (an event, a text)? again
    if w(V.loadn) ~= loads then loads = nil; t0 = f elseif f - t0 < 900 then press = (f - t0) % 72 < 4; talk = (f - t0) % 24 > 14 and (f - t0) % 24 < 18; if (f - t0) % 72 == 0 then emu.write(V.scene, (L[i] - 1) % 57, ram) end; return end end
  talk = false
  local n = f - t0; 
  if os.getenv("YS_PROF") then
    if n == 120 then emu.addMemoryCallback(function(ad) sn = sn + 1; if sn % 7 == 0 then cur[ad] = (cur[ad] or 0) + 1 end end, emu.callbackType.exec, 0x800000, 0xAFFFFF, emu.cpuType.snes, emu.memType.snesMemory); before = nil; l0 = w(V.late); x0 = w(0x59C); y0 = w(0x59E) end
    if n > 120 and n <= 720 then local l = w(V.late); local k = l ~= l0; local cx = emu.read(0x2F78 + emu.read(0x76, ram), ram) >> 3; if os.getenv("YS_PROF") == "2" then k2 = cx ~= cx0 else k2 = k end; cx0 = cx; if k2 and before then fr = fr + 1; for a, v in pairs(before) do c[a] = (c[a] or 0) + v end; for a, v in pairs(cur) do c[a] = (c[a] or 0) + v end end      -- the frame that was not done in time and the one behind it
      local x, y = w(0x59C), w(0x59E); local mv = (x ~= x0 or y ~= y0) and 1 or 0; tab[mv * 2 + (k and 1 or 0)] = (tab[mv * 2 + (k and 1 or 0)] or 0) + 1; if mv == 1 then lastmv = n end; if k and n - (lastmv or 0) < 3 then near = near + 1 end
      before = cur; cur = {}; l0 = l; x0 = x; y0 = y end
    if n == 720 then local q = io.open(out .. "/hot.txt", "w"); for a, v in pairs(c) do q:write(string.format("%06X %d\n", a, v)) end; q:close(); q = io.open(out .. "/frames.txt", "w"); q:write(fr .. "\n"); q:close(); log:write(string.format("  light still: %d frames in time, %d late; light moved: %d in time, %d late; late within 2 frames of a move: %d\n", tab[0] or 0, tab[1] or 0, tab[2] or 0, tab[3] or 0, near)) end
  end
  if n == 60 then seed = i * 37 + 11; emu.write(0x2249, seed & 255, ram); emu.write(0x224A, seed * 7 & 255, ram); emu.write(0x224B, seed * 13 & 255, ram) end      -- the same dice for every ROM
  if n == 120 then late0 = w(V.late) end
  dir = n > 120 and ({"right", "left"})[(n - 120) // 30 % 2 + 1] or nil      -- (up or down might lead through a door)
  if n == 720 then log:write(string.format("scene %d: %d of 600 frames late%s\n", L[i], w(V.late) - late0, w(V.scene) == L[i] and "" or " (he left it)")); if w(0x598) > 0 then darks = (darks or 0) + 1 end; i = i + 1; t0 = nil; if not L[i] then log:close(); emu.stop(0) end end
end, emu.eventType.endFrame)
