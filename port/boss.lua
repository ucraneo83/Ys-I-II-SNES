dofile((os.getenv("YSD") or ".") .. "/port/nofilm.lua")
dofile((os.getenv("YSD") or ".") .. "/port/start1.lua")
-- beat a boss: YS_SCENE, YS_ENTRY, YS_WALK="130-172 up" (into the room), then he stays in YS_ROOM="x0 y0 x1 y1" (cells) and runs at whatever is there. Nothing can hurt him.
-- YS_LAST frames, a picture every YS_EVERY and, from the first step of the dissolving on, every 6 frames
local out = os.getenv("YS_OUT"); local ram = emu.memType.snesWorkRam; local V = {}
for l in io.lines(os.getenv("YS_VARS")) do local k, v = l:match("(%S+) (%d+)"); V[k] = tonumber(v) end
local function b(a) return emu.read(a, ram) end
local function w(a) return b(a) | b(a + 1) << 8 end
local R = {}; for n in os.getenv("YS_ROOM"):gmatch("%d+") do R[#R + 1] = tonumber(n) end
local keys = {}; for x, y, k in (os.getenv("YS_WALK") or ""):gmatch("(%d+)%-(%d+) (%w+)") do keys[#keys + 1] = {tonumber(x), tonumber(y), k} end
local last, every, f, dis, log, free = tonumber(os.getenv("YS_LAST") or "1500"), tonumber(os.getenv("YS_EVERY") or "150"), 0, nil, io.open(out .. "/boss.txt", "w"), tonumber(os.getenv("YS_FREE") or "200")
local only = tonumber(os.getenv("YS_AIM") or "", 16)      -- only at this figure (a boss throws things)
local hold = {}; local want, turn = nil, 0
local function px(i) return (b(0x2F78 + i) | b(0x2FB8 + i) << 8) + w(0x63) * 8 end      -- (they count from the camera on)
local function py(i) return (b(0x2FF8 + i) | b(0x3038 + i) << 8) + w(0x65) * 8 end
local function choose()
  local h = b(0x76); local hx, hy = px(h) // 8 % 256, py(h) // 8 % 256; local best, bx, by = 1e9, nil, nil; local x = 0x40
  for _ = 1, 40 do x = b(0x2E74 + x); if x >= 0x40 then break end
    local c = b(0x2F38 + x) & 7; if x ~= h and c >= 2 and (not only or x == only) then local ex, ey = px(x) // 8 % 256, py(x) // 8 % 256; if ex >= R[1] and ex <= R[3] and ey >= R[2] and ey <= R[4] then local d = math.abs(ex - hx) + math.abs(ey - hy); if d < best then best, bx, by = d, ex, ey end end end end
  if hx < R[1] then return "right" elseif hx > R[3] then return "left" elseif hy < R[2] then return "down" elseif hy > R[4] then return "up" end
  if not bx then return ({"left", "up", "right", "down"})[f // 40 % 4 + 1] end
  local dx, dy = bx - hx, by - hy; if (math.abs(dx) > math.abs(dy)) == (f // 24 % 3 ~= 0) then return dx < 0 and "left" or "right" else return dy < 0 and "up" or "down" end
end
emu.addEventCallback(function()
  local t = {}; for _, k in ipairs({"up", "down", "left", "right", "a", "b", "x", "y", "l", "r", "start", "select"}) do t[k] = false end
  if f < free then for _, k in ipairs(keys) do if f >= k[1] and f <= k[2] then t[k[3]] = true end end elseif not dis then t[want or "up"] = true end
  emu.setInput(t, 0)
end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  f = f + 1; if f >= free and f % 6 == 0 then want = choose() end
  if f >= 120 then for a, v in (os.getenv("YS_HOLD") or "2C43=C8 2C45=FF 2C46=FF 2C47=C8"):gmatch("(%x+)=(%x+)") do emu.write(tonumber(a, 16), tonumber(v, 16), ram) end end
  local on = w(0x56E) ~= 0; if on and not dis then dis = f; log:write(string.format("frame %d: he dissolves\n", f)); last = math.min(last, f + tonumber(os.getenv("YS_AFTER") or "240")) end
  if f % every == 0 or (dis and (f - dis) % 6 == 3 and f - dis < 60) then
    local p = io.open(string.format("%s/%05d.png", out, f), "wb"); p:write(emu.takeScreenshot()); p:close()
    log:write(string.format("frame %d scene %d adol %d,%d late %d sprites %d enemy hp %d exp %d view %d,%d ours %d,%d dissolving %d step %d mask %02X trap %d at %02X:%04X classes %s\n", f, w(V.scene), w(V.acx), w(V.acy), w(V.late), w(V.oamn) // 4, w(V.ehp or V.hp), w(V.expl), w(0x63), w(0x65), w(V.camx) // 8, w(V.camy) // 8, w(0x56E), w(0x576), w(0x574), b(0x5F6), b(0x5FA), w(0x5F8), (function() local s, x = "", 0x40; for _ = 1, 12 do x = b(0x2E74 + x); if x >= 0x40 then break end; s = s .. string.format("%02X:%d@%d,%d ", x, b(0x2F38 + x) & 7, px(x) // 8 % 256, py(x) // 8 % 256) end; return s end)()))
  end
  if b(0x5F6) ~= 0 and not trapped then trapped = true; log:write(string.format("TRAP in frame %d at %02X:%04X\n", f, b(0x5FA), w(0x5F8))) end
  if f >= last then log:close(); emu.stop(0) end
end, emu.eventType.endFrame)
