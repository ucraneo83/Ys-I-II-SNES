dofile((os.getenv("YSD") or ".") .. "/port/nofilm.lua")
dofile((os.getenv("YSD") or ".") .. "/port/start1.lua")
-- how long does each pass take (in lines of the screen, 262 = one frame)? He walks to and fro in YS_SCENES' first scene; passes in which he enters a new cell are listed apart
local out = os.getenv("YS_OUT"); local ram = emu.memType.snesWorkRam; local V = {}
for l in io.lines(os.getenv("YS_VARS")) do local k, v = l:match("(%S+) (%d+)"); V[k] = tonumber(v) end
local sc = tonumber((os.getenv("YS_SCENES") or "7"):match("%d+")); local rounds = tonumber(os.getenv("YS_ROUNDS") or "3")
local f, st, fend, round, press, dir = 0, 0, 0, 1, false, nil; local t0, last; local H = {[0] = {}, [1] = {}}
local function w(q) return emu.read(q, ram) | emu.read(q + 1, ram) << 8 end
local function now() local s = emu.getState(); return s["masterClock"] // 1364 end
local nmi, over, worst = 0, 0, 0
local S, P, seg, SUM = {}, {"Pass", "PassDone", "Place", "Camera", "Scroll", "WinShow", "Sprites", "Paint", "Values", "Status", "Light"}, {}, {}; local sf = io.open(os.getenv("YS_SYM") or "", "r"); if sf then for l in sf:lines() do local b, a, n = l:match("^(%x%x):(%x%x%x%x) (%S+)$"); if n then S[n] = (tonumber(b, 16) | (b < "80" and 0x80 or 0)) << 16 | tonumber(a, 16) end end; sf:close() end
if S.L80_4290 then local a = S.L80_4290; for _, b in ipairs({0xA1, 0xA2, 0xA3, 0xA6, 0xAE}) do emu.addMemoryCallback(function() if st > 0 then local t = emu.read(0x22, ram); local n = string.format("T%02X@%02X%02X", t, emu.read(0x26D6 + t - 1, ram), emu.read(0x26A6 + t, ram)); seg[#seg + 1] = {"T" .. t, now() - st} end end, emu.callbackType.exec, (b << 16) | (a & 0xFFFF), (b << 16) | (a & 0xFFFF), emu.cpuType.snes, emu.memType.snesMemory) end end; for t = 0, 48 do P[#P + 1] = "T" .. t end
for _, n in ipairs(P) do if S[n] then emu.addMemoryCallback(function() if st > 0 then seg[#seg + 1] = {n, now() - st} end end, emu.callbackType.exec, S[n], S[n], emu.cpuType.snes, emu.memType.snesMemory) end end
emu.addEventCallback(function() local t = {r = press, up = false, down = false, left = false, right = false}; if dir then t[dir] = true end; emu.setInput(t, 0) end, emu.eventType.inputPolled)
emu.addMemoryCallback(function(a, v) if v == 0 then st = now(); seg = {}; if t0 and f - t0 > 100 then local l = emu.getState()["ppu.scanline"]; nmi = nmi + 1; if l < 225 then over = over + 1; worst = math.max(worst, l) end end elseif v == 1 and st > 0 and t0 and f - t0 > 120 then
  local h = emu.read(0x2F78 + emu.read(0x76, ram), ram) >> 3; local k = (last and h ~= last) and 1 or 0; last = h; H[k][#H[k] + 1] = now() - st; local d = now() - st; local g = d > 320 and "long" or d < 250 and "short"; if g then SUM[g] = SUM[g] or {n = 0}; local G = SUM[g]; G.n = G.n + 1; for i, e in ipairs(seg) do local nx = seg[i + 1] and seg[i + 1][2] or d; G[e[1]] = (G[e[1]] or 0) + nx - e[2]; G["#" .. e[1]] = (G["#" .. e[1]] or 0) + 1 end end end end, emu.callbackType.write, V.ready, V.ready, emu.cpuType.snes, emu.memType.snesMemory)
emu.addEventCallback(function()
  f = f + 1; press = false; if f < 120 then return end
  if not t0 then emu.write(V.scene, (sc - 1) % 57, ram); emu.write(V.scene + 1, 0, ram); press = true; t0 = f; return end
  emu.write(0x2C43, 20, ram); emu.write(0x2C47, 255, ram); local n = f - t0
  if n == 60 then local s = round * 37 + 11; emu.write(0x2249, s & 255, ram); emu.write(0x224A, s * 7 & 255, ram); emu.write(0x224B, s * 13 & 255, ram) end
  dir = n > 120 and ({"right", "left"})[(n - 120) // 30 % 2 + 1] or nil
  if n == 720 then round = round + 1; t0 = nil; st = 0; last = nil; if round > rounds then
    local o = io.open(out .. "/passes.txt", "w"); for k = 0, 1 do table.sort(H[k]); local s, late = 0, 0; for _, x in ipairs(H[k]) do s = s + x; if x > 262 then late = late + 1 end end; local c = #H[k]
      local q = function(p) return H[k][math.max(1, math.floor(c * p))] or 0 end
      o:write(string.format("%s: %d passes, lines on average %.0f, half under %d, 90%% under %d, 98%% under %d; longer than a frame: %d\n", k == 1 and "new cell " or "in a cell", c, s / math.max(1, c), q(.5), q(.9), q(.98), late)) end; for g, G in pairs(SUM) do o:write(string.format("%s passes (%d), lines from here to the next mark:", g, G.n)); for _, n in ipairs(P) do if G[n] then o:write((G[n] / G.n > 1.5) and string.format(" %s %.0f (x%.1f)", n, G[n] / G.n, G["#" .. n] / G.n) or "") end end; o:write("\n") end; o:write(string.format("%d transfers, %d not done when the picture began%s\n", nmi, over, over > 0 and ", the last one in line " .. worst or "")); o:close(); emu.stop(0) end end
end, emu.eventType.endFrame)
