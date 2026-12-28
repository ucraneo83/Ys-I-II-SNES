dofile((os.getenv("YSD") or ".") .. "/port/nofilm.lua")
if os.getenv("YS_SCENE") then dofile((os.getenv("YSD") or ".") .. "/port/start1.lua") end        -- else: a new game as the player sees it
-- play with a list of buttons and take pictures: YS_KEYS="100-140 right, 150-152 r" YS_SHOTS="60 120" (frames)
local out = os.getenv("YS_OUT"); local ram = emu.memType.snesWorkRam; local V = {}
for l in io.lines(os.getenv("YS_VARS")) do local k, v = l:match("(%S+) (%d+)"); V[k] = tonumber(v) end
local keys, shots, last, f = {}, {}, 0, 0
for a, b, k in (os.getenv("YS_KEYS") or ""):gmatch("(%d+)%-(%d+) (%w+)") do keys[#keys + 1] = {tonumber(a), tonumber(b), k} end
for n in os.getenv("YS_SHOTS"):gmatch("%d+") do shots[tonumber(n)] = true; if tonumber(n) > last then last = tonumber(n) end end
local log = io.open(out .. "/look.txt", "w")
local function w(a) return emu.read(a, ram) | emu.read(a + 1, ram) << 8 end
emu.addEventCallback(function()
  local t = {}
  for _, k in ipairs({"up", "down", "left", "right", "a", "b", "x", "y", "l", "r", "start", "select"}) do t[k] = false end
  for _, k in ipairs(keys) do if f >= k[1] and f <= k[2] then t[k[3]] = true end end
  emu.setInput(t, 0)
end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  f = f + 1
  if f == tonumber(os.getenv("YS_RESET") or "-1") then emu.reset() end
  if f == 120 then for a, b, v in (os.getenv("YS_POKE") or ""):gmatch("(%x+)%-?(%x*)=(%x+)") do for q = tonumber(a, 16), tonumber(b ~= "" and b or a, 16) do emu.write(q, tonumber(v, 16), ram) end end end      -- YS_POKE="2ABF-2AC2=FF"
  if f >= 120 then for a, v in (os.getenv("YS_HOLD") or ""):gmatch("(%x+)=(%x+)") do emu.write(tonumber(a, 16), tonumber(v, 16), ram) end end      -- YS_HOLD="2C43=C8": in every frame
  if shots[f] then
    local p = io.open(string.format("%s/%05d.png", out, f), "wb"); p:write(emu.takeScreenshot()); p:close()
    log:write(string.format("frame %d scene %d entry %d adol %d,%d cam %d,%d hp %d exp %d gold %d late %d frames %d sprites %d new %d trap %d at %02X:%04X area event %04X\n", f, w(V.scene), emu.read(0x6E, ram), w(V.acx), w(V.acy), w(V.camx), w(V.camy),
      w(V.hp), w(V.expl), w(V.gold), w(V.late), w(V.frames), w(V.oamn) // 4, w(V.upn), emu.read(0x5F6, ram), emu.read(0x5FA, ram), w(0x5F8), w(0x44)))
  end
  if shots[f] and os.getenv("YS_WATCH") then local t = {}; for a in os.getenv("YS_WATCH"):gmatch("%x+") do t[#t + 1] = a .. "=" .. string.format("%02X", emu.read(tonumber(a, 16), ram)) end; log:write("   " .. table.concat(t, " ") .. "\n") end
  if shots[f] and os.getenv("YS_MORE") then       -- the actors in the list, and the sprites made of them
    local s, x = {}, 0x40; for _ = 1, 40 do x = emu.read(0x2E74 + x, ram); if x >= 0x40 then break end
      s[#s + 1] = string.format("%02X:fl%02X pic%02X x%d y%d", x, emu.read(0x2F38 + x, ram), emu.read(0x2EF8 + x, ram), emu.read(0x2F78 + x, ram) | emu.read(0x2FB8 + x, ram) << 8, emu.read(0x2FF8 + x, ram) | emu.read(0x3038 + x, ram) << 8) end
    s[#s + 1] = "| oam"; for k = 0, 7 do s[#s + 1] = string.format("%02X,%02X:%04X", emu.read(0x600 + k * 4, ram), emu.read(0x601 + k * 4, ram), w(0x602 + k * 4)) end
    s[#s + 1] = "| classes"; for k = 0, 7 do s[#s + 1] = string.format("%04X/%04X/%02X", emu.read(0x2E4C + k, ram) | emu.read(0x2E54 + k, ram) << 8, emu.read(0x2E5C + k, ram) | emu.read(0x2E64 + k, ram) << 8, emu.read(0x2E6C + k, ram)) end
    s[#s + 1] = string.format("| wants task %02X%02X", emu.read(0x21, ram), emu.read(0x20, ram))
    log:write("   " .. table.concat(s, " ") .. "\n")
  end
  if emu.read(0x5F6, ram) ~= 0 and not trapped then
    trapped = true; local sp = emu.getState()["cpu.sp"]; local s = {}; for k = sp + 1, 0x1FF do s[#s + 1] = string.format("%02X", emu.read(k, ram)) end
    log:write(string.format("trap in frame %d, task %02X actor %02X, stack %s\n", f, emu.read(0x22, ram), emu.read(0x26, ram), table.concat(s, " ")))
  end
  if f >= last then log:close(); emu.stop(0) end
end, emu.eventType.endFrame)
