dofile((os.getenv("YSD") or ".") .. "/port/nofilm.lua")
dofile((os.getenv("YSD") or ".") .. "/port/start1.lua")
-- status area: put values into the logic's memory, hold them, photograph; the first round stays as it starts
local V = {}; for ln in io.lines(os.getenv("YS_VARS")) do local n, a = ln:match("(%S+) (%d+)"); V[n] = tonumber(a) end
local A = {lv = {0x2C45, 1}, hp = {0x2C43, 2}, hpmax = {0x2C48, 2}, expl = {0x2ABB, 2}, exph = {0x2ABD, 1}, nextl = {0x2C4A, 2}, nexth = {0x2C4C, 1}, gold = {0x2C41, 2}, strg = {0x2C46, 1}, defn = {0x2C47, 1},
           eqsw = {0x2C71, 1}, eqsh = {0x2C72, 1}, eqar = {0x2C73, 1}, eqri = {0x2C74, 1}, eqit = {0x2C75, 1}, ehp = {V.ehp, 2}, ehpmax = {V.ehpmax, 2}}
local ram, out, f, i, t0, rounds, hold, press = emu.memType.snesWorkRam, os.getenv("YS_OUT"), 0, 0, 0, {}, {}, 0
for ln in io.lines(out .. "/values.txt") do rounds[#rounds + 1] = ln end
local want, since, talk = nil, 0, false                      -- a jump that was refused (an event, a text) is tried again; button I closes texts
local past = {}; local function had() local t, r = {}, {}; for _, v in pairs(past) do if not t[v] then t[v] = true; r[#r + 1] = v end end; return table.concat(r, ",") end
local again, dead = 0, io.open(out .. "/dead.txt", "w")          -- he may die in a round (an enemy, one point of life): the area says so, and START goes on
emu.addEventCallback(function() emu.setInput({r = press > 0, a = talk, start = again > 0 and again % 20 > 14}, 0); if press > 0 then press = press - 1 end end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  f = f + 1; past[f % 12] = emu.read(0x2C43, ram) | emu.read(0x2C44, ram) << 8          -- what the game itself had in the last 12 pictures: an enemy hits him, one picture later the line below fills him up again, and the area may show either
  for n, v in pairs(hold) do local a = A[n]; for k = 0, a[2] - 1 do emu.write(a[1] + k, v >> k * 8 & 255, ram) end end
  if again > 0 then again = again - 1; emu.write(0x2C43, 99, ram); emu.write(0x2C48, 99, ram); if emu.read(0x25, ram) & 1 == 0 and again < 200 then again = 0 end; if again > 0 then return end; t0 = f - 60 end
  if want then since = since + 1; talk = since % 24 > 14 and since % 24 < 18
    if emu.read(V.loadn, ram) ~= loads then want = nil; talk = false; t0 = f elseif since < 600 then if since % 24 == 0 then emu.write(V.scene, (want - 1) % 57, ram); press = 4 end; return else want = nil; talk = false; t0 = f end end
  if f < 130 or (i > 0 and f - t0 < 150) then return end
  if i > 0 and i % 1 == 0 then local p = io.open(string.format("%s/p%d.png", out, i), "wb"); p:write(emu.takeScreenshot()); p:close(); local d = emu.read(0x25, ram) & 1; dead:write(string.format("%d scene %d 6D %d 25 %02X 3E %d loadn %d house %d hp %d had %s\n", d, emu.read(V.scene, ram), emu.read(0x6D, ram), emu.read(0x25, ram), emu.read(0x3E, ram), emu.read(V.loadn, ram), emu.read(V.house, ram), emu.read(V.hp, ram), had())); dead:flush(); if d == 1 then hold = {}; again = 260; i = i + 0.5; return end end
  i = math.floor(i) + 1; t0 = f
  if not rounds[i] then emu.stop(0) return end
  for n, v in rounds[i]:gmatch("(%w+)=(%d+)") do v = tonumber(v)
    if n == "scene" then if v ~= emu.read(V.scene, ram) then emu.write(V.scene, (v - 1) % 57, ram); press = 4; want = v; since = 0; loads = emu.read(V.loadn, ram) end else hold[n] = v end end
end, emu.eventType.endFrame)
