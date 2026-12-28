dofile((os.getenv("YSD") or ".") .. "/port/nofilm.lua")
dofile((os.getenv("YSD") or ".") .. "/port/start1.lua")
-- a simple player who runs into the nearest enemy: YS_SHOTS = pictures at frames, YS_LAST = last frame
local out = os.getenv("YS_OUT"); local ram = emu.memType.snesWorkRam; local V = {}
for l in io.lines(os.getenv("YS_VARS")) do local k, v = l:match("(%S+) (%d+)"); V[k] = tonumber(v) end
local wasdead, deadat = 0, nil
local f, last, want, shots, log, prev, dirs = 0, tonumber(os.getenv("YS_LAST")), nil, 0, io.open(out .. "/look.txt", "w"), "", {}
local function b(a) return emu.read(a, ram) end
local function w(a) return b(a) | b(a + 1) << 8 end
local function s(lo, hi) local v = lo | hi << 8; return v > 32767 and v - 65536 or v end
local function at(a) return s(b(0x2F78 + a), b(0x2FB8 + a)), s(b(0x2FF8 + a), b(0x3038 + a)) end
emu.addEventCallback(function()
  local t = {}; for _, k in ipairs({"up", "down", "left", "right", "a", "b", "x", "y", "l", "r", "start", "select"}) do t[k] = false end
  if want then t[want] = true end; if b(0x25) & 1 == 1 and f % 60 < 5 and f % 420 > 300 then t["start"] = true end; emu.setInput(t, 0)
end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  f = f + 1
  local h = b(0x76)
  if f > 110 and h < 64 then
    local x, y = at(h); local best, bx, by, bt
    for t = 0, 0x2F do local a = b(0x2736 + t)
      if b(0x28E6 + t) > 0 and a < 64 and b(0x2826 + t) < 2 then local ex, ey = at(a); local d = math.abs(ex - x) + math.abs(ey - y); if not best or d < best then best, bx, by, bt = d, ex, ey, t end end end
    if best and best < 260 then local dx, dy = bx - x, by - y        -- meet him half a body beside his middle
      if math.abs(dx) > math.abs(dy) then if math.abs(dy - 6) > 8 and f % 24 < 10 then want = dy > 6 and "down" or "up" else want = dx > 0 and "right" or "left" end
      else if math.abs(dx - 6) > 8 and f % 24 < 10 then want = dx > 6 and "right" or "left" else want = dy > 0 and "down" or "up" end end
    else want = ({"up", "up", "right", "up", "left"})[f // 50 % 5 + 1] end
    local now = string.format("hp %d/%d enemy %d/%d exp %d next %d gold %d lv %d str %d def %d state %d", w(V.hp), w(V.hpmax), w(V.ehp), w(V.ehpmax), w(V.expl), w(V.nextl), w(V.gold), w(V.lv), w(V.strg), w(V.defn), b(0x2826 + b(0x75)))
    local dead = b(0x25) & 1; if dead ~= wasdead then log:write(string.format("frame %d dead %d\n", f, dead)); if dead == 1 then deadat = f end; wasdead = dead end
    if deadat and (f == deadat + 250 or f == deadat + 700) then local p = io.open(string.format("%s/%05d.png", out, f), "wb"); p:write(emu.takeScreenshot()); p:close() end
    if now ~= prev then log:write(string.format("frame %d scene %d adol %d,%d %s\n", f, w(V.scene), w(V.acx), w(V.acy), now))
      if shots < 12 and w(V.ehpmax) > 0 and f % 3 == 0 then shots = shots + 1; local p = io.open(string.format("%s/%05d.png", out, f), "wb"); p:write(emu.takeScreenshot()); p:close() end end
    prev = now
  end
  if b(0x5F6) ~= 0 or f >= last then log:write(string.format("end frame %d late %d shown %d trap %d at %02X:%04X event %04X\n", f, w(V.late), w(V.frames), b(0x5F6), b(0x5FA), w(0x5F8), w(0x44))); log:close(); emu.stop(0) end
end, emu.eventType.endFrame)
