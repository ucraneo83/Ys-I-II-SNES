dofile((os.getenv("YSD") or ".") .. "/port/nofilm.lua")
dofile((os.getenv("YSD") or ".") .. "/port/start1.lua")
-- visit scenes FROM..TO with the test button: does each open, run and show a picture?
local out = os.getenv("YS_OUT"); local ram = emu.memType.snesWorkRam; local V = {}
for l in io.lines(os.getenv("YS_VARS")) do local k, v = l:match("(%S+) (%d+)"); V[k] = tonumber(v) end
local a, z = tonumber(os.getenv("YS_FROM")), tonumber(os.getenv("YS_TO")); local f, s, t0, loads, late0 = 0, a, nil, 0, 0
local log = io.open(out .. "/scenes.txt", "w")
local function w(q) return emu.read(q, ram) | emu.read(q + 1, ram) << 8 end
local press, dir, cam, tries, talk = false, nil, nil, nil, false; local cams = io.open(out .. "/cams.txt", "a")
emu.addEventCallback(function() local t = {r = press, a = talk, up = false, down = false, left = false, right = false}; if dir then t[dir] = true end; emu.setInput(t, 0) end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  f = f + 1; press = false
  if f < 120 then return end
  if not t0 and emu.read(0x25, ram) & 8 ~= 0 then return end       -- he has just walked through a door: let it finish
  if not t0 then emu.write(V.scene, (s - 1) % 57, ram); emu.write(V.scene + 1, 0, ram); press = true; t0 = f; loads = w(V.loadn); late0 = w(V.late); tries = 0; return end
  if tries then                                 -- the button is refused while an event or a text runs: close the text, try again
    emu.write(0x2C43, 20, ram); emu.write(0x2C47, 255, ram); tries = tries + 1; dir = nil; talk = tries % 24 > 14 and tries % 24 < 18
    if w(V.loadn) ~= loads or tries > 900 then tries = nil; talk = false; t0 = f - 20 else press = tries % 24 < 4; if tries % 24 == 0 then emu.write(V.scene, (s - 1) % 57, ram) end; return end end
  local n = f - t0
  emu.write(0x2C43, 20, ram); emu.write(0x2C44, 0, ram); emu.write(0x2C47, 255, ram)          -- nothing can hurt him: he does not die here
  dir = n > 110 and ({"down", "left", "up", "right"})[(n - 110) // 20 % 4 + 1] or nil
  if n == 107 then cam = {w(V.camx), w(V.camy)} end                -- he has not moved yet: a picture for scenes_check.py
  if n == 108 then local p = io.open(string.format("%s/m%02d.png", out, s), "wb"); p:write(emu.takeScreenshot()); p:close(); cams:write(string.format("%d %d %d\n", w(V.scene), cam[1], cam[2])); cams:flush() end
  local trap = emu.read(0x5F6, ram) ~= 0
  if n == 210 or trap or n > 400 then
    local p = io.open(string.format("%s/s%02d.png", out, s), "wb"); p:write(emu.takeScreenshot()); p:close()
    local people = 0; for x = 0, 0x2F do if emu.read(0x2736 + x, ram) < 64 and emu.read(0x2676 + x, ram) ~= 0 then people = people + 1 end end
    log:write(string.format("scene %d is %d loaded %d adol %d,%d people %d sprites %d late %d trap %s %02X:%04X event %04X song %02X\n", s, w(V.scene), w(V.loadn) - loads, w(V.acx), w(V.acy), people, w(V.oamn) // 4, w(V.late) - late0, tostring(trap), emu.read(0x5FA, ram), w(0x5F8), w(0x44), emu.read(0x319A, ram)))
    if os.getenv("YS_TASKS") then local x, l = 0, {}; while x ~= 0xFF and #l < 40 do local q = (x % 2 == 0 and 0x26A6 or 0x26D5) + x; l[#l + 1] = string.format("%02X:%02X:%04X:w%02X", x, emu.read(0x2706 + x, ram), w(q), emu.read(0x2766 + x, ram)); x = emu.read(0x2616 + x, ram) end
      log:write(string.format("   fades %d flags 24 %02X 25 %02X 81 %02X 82 %02X tasks %s\n", emu.read(0x31BE, ram), emu.read(0x24, ram), emu.read(0x25, ram), emu.read(0x81, ram), emu.read(0x82, ram), table.concat(l, " "))) end
    log:flush(); s = s + 1; t0 = nil
    if trap or s > z then log:close(); emu.stop(0) end
  end
end, emu.eventType.endFrame)
