dofile((os.getenv("YSD") or ".") .. "/port/nofilm.lua")
dofile((os.getenv("YSD") or ".") .. "/port/start1.lua")
-- the translated logic against the original's memory, pass by pass (lock_prep.py, run_lock.sh)
local dir = os.getenv("YS_OUT"); local ram = emu.memType.snesWorkRam
local I = {}; for l in io.lines(dir .. "/info.txt") do local k, v = l:match("(%S+) (%d+)"); I[k] = tonumber(v) end
local V = {}; for l in io.lines(os.getenv("YS_VARS")) do local k, v = l:match("(%S+) (%d+)"); V[k] = tonumber(v) end
local function file(n) local f = assert(io.open(dir .. "/" .. n, "rb")); local s = f:read("a"); f:close(); return s end
local start, exp = file("start.bin"), file("exp.bin")
local skip = {}                                 -- what interrupts, drawing or our own way of doing things change
local function no(a, b) for k = a, b or a do skip[k & 0x1FFF] = true end end
for l in io.lines(os.getenv("YS_SKIP")) do local a, b = l:match("^(%x+)%-?(%x*)"); if a then no(tonumber(a, 16), b ~= "" and tonumber(b, 16) or nil) end end
local force = {0x2228, 0x2229, 0x222A, 0x222B, 0x222C, 0x222D, 0x222E, 0x222F, 0x2241, 0x2249, 0x224A, 0x224B, 0x2C3D}
local function place(o) return o < 0x200 and o or o + 0x2000 end    -- offset in the original's RAM -> offset in bank $7E
local pass, n, seen, order, total = -1, I.passes, {}, {}, 0
local out = io.open(dir .. "/result.txt", "w"); local dl = io.open(dir .. "/diffs.txt", "w")
local function finish(why) if os.getenv("YS_DUMP") then for _, t in ipairs({{"cgram", emu.memType.snesCgRam, 511}, {"vram", emu.memType.snesVideoRam, 65535}, {"wram", emu.memType.snesWorkRam, 131071}}) do local q = io.open(dir .. "/" .. t[1] .. ".bin", "wb"); local z = {}; for o = 0, t[3] do z[#z + 1] = string.char(emu.read(o, t[2])) end; q:write(table.concat(z)); q:close() end end;      -- YS_DUMP=1: the memories at the end
 
  if why:match("TRAP") or why:match("too long") then local st = emu.getState(); out:write(string.format("at %02X:%04X\n", st["cpu.k"], st["cpu.pc"])); local sp = emu.getState()["cpu.sp"]; local s = {}; for k = sp + 1, 0x1FF do s[#s + 1] = string.format("%02X", emu.read(k, ram)) end
    local q = io.open(dir .. "/stack.txt", "w"); q:write(table.concat(s, " ") .. "\n"); q:close()
    out:write(string.format("frame %d: packed %02X%02X set %02X%02X file %02X words %02X%02X loadn %d\n", emu.getState()["ppu.frameCount"] or -1, emu.read(0x11, ram), emu.read(0x10, ram), emu.read(0x1F, ram), emu.read(0x1E, ram), emu.read(0x520, ram), emu.read(1, ram), emu.read(0, ram), emu.read(V.loadn, ram))) end
  out:write(string.format("%s after pass %d of %d; %d differences at %d addresses\n", why, pass, n - 1, total, #order))
  if lights then local t = {}; for k = 0, 4 do t[#t + 1] = string.format("shape %d: %d passes, %d pictures", k, lights[k] or 0, (lightp or {})[k] or 0) end; dl:write(""); local q = io.open(dir .. "/lights.txt", "w"); q:write(table.concat(t, "; ") .. "\n"); q:close() end
  for k, o in ipairs(order) do local s = seen[o]; out:write(string.format("%04X first at pass %d: want %02X got %02X; %d times\n", o + 0x2000, s[1], s[2], s[3], s[4])) end
  out:close(); dl:close(); emu.stop(0)
end
local next_, moved, f
local begun, on, draw, shots, shown = false, false, os.getenv("YS_DRAW"), {}, nil           -- draw: the whole program runs, with pictures of some passes
if draw then for n in io.lines(dir .. "/shots.txt") do shots[tonumber(n)] = true; lastshot = tonumber(n) end end
emu.addMemoryCallback(function()                -- before a pass
  if not on then return end
  if not begun then
    for o = 0, 0xFF do emu.write(o, start:byte(o + 1), ram) end
    for o = 0x500, 0x50F do emu.write(o, start:byte(o + 1), ram) end
    for o = 0x2200, 0xFFFF do emu.write(o, start:byte(o + 1), ram) end
    for l in io.lines(dir .. "/blocks.txt") do local h, a, k = l:match("(%d+) (%d+) (%d+)"); h, a, k = tonumber(h), tonumber(a), tonumber(k); local q = 0x1A000 + h * 4; emu.write(q, a & 255, ram); emu.write(q + 1, a >> 8, ram); emu.write(q + 2, k, ram) end
    for o = 0x300, 0x3FF do emu.write(o, 255, ram) end; for o = 0x400, 0x4FF do emu.write(o, 0, ram) end      -- no pictures in the video memory yet
    for o = 0x860, 0x877 do emu.write(o, 255, ram) end; for o = 0x900, 0xAFF do emu.write(o, 255, ram) end; emu.write(0x221F, 2, ram)
    local sf = io.open(dir .. "/sram.bin", "rb"); if sf then local s = sf:read("a"); sf:close(); for o = 0, #s - 1 do emu.write(o, s:byte(o + 1), emu.memType.snesSaveRam) end end
    emu.write(V.nofit, 1, ram); begun, pass = true, 0; if draw then emu.write(V.redraw, 1, ram) end
  end
  if emu.read(0x5F6, ram) ~= 0 then finish(string.format("TRAP at %02X:%04X", emu.read(0x5FA, ram), emu.read(0x5F8, ram) | emu.read(0x5F9, ram) << 8)) return end
  if draw and pass == 2 and os.getenv("YS_BOOK") ~= "2" and I.scene >= 6 and I.scene <= 9 and start:byte(0x4F) & 1 == 1 then                -- the stretch begins in the dark: the light is there already
    local function w16(a, v) emu.write(a, v & 255, ram); emu.write(a + 1, v >> 8 & 255, ram) end; local function r16(a) return emu.read(a, ram) | emu.read(a + 1, ram) << 8 end
    w16(0x598, 1); w16(0x59A, emu.read(0xF102 + I.scene - 6, ram)); w16(0x59C, r16(0x71) - 5); w16(0x59E, r16(0x73) - 6); w16(0x5A0, 4)
    for k = 0, 16 do emu.write(0x530 + k, 0, ram); emu.write(0x544 + k, 40, ram) end; emu.write(0x558, 1, ram); emu.write(0x221F, 2, ram)
  end
  for _, a in ipairs(force) do emu.write(a, exp:byte(pass * 8192 + (a & 0x1FFF) + 1), ram) end
end, emu.callbackType.exec, I.RunLogic, I.RunLogic, emu.cpuType.snes, emu.memType.snesMemory)
local function after()                          -- after it
  if not begun then return end
  pass = pass + 1; local b = pass * 8192
  if emu.read(0x598, ram) == 1 then local k = emu.read(0x5A0, ram); lights = lights or {}; lights[k] = (lights[k] or 0) + 1; if shots[pass] then lightp = lightp or {}; lightp[k] = (lightp[k] or 0) + 1 end end
  moved = f
  local sp = emu.getState()["cpu.sp"]; if sp ~= (sp0 or sp) then out:write(string.format("STACK %04X instead of %04X after pass %d\n", sp, sp0, pass)) end; sp0 = sp
  if pass >= n then pass = pass - 1; finish("done") return end
  for o = 0, 8188, 4 do
    local x, y, z, w = exp:byte(b + o + 1, b + o + 4); local p = place(o)
    if o >= 0x200 or o < 0x100 then
      local v = emu.read32(p, ram)
      if v ~= (x | y << 8 | z << 16 | w << 24) then
        for k, want in ipairs({x, y, z, w}) do
          local q = o + k - 1
          if not skip[q] then
            local got = emu.read(place(q), ram)
            if got ~= want then
              total = total + 1
              if not seen[q] then seen[q] = {pass, want, got, 0}; order[#order + 1] = q end
              seen[q][4] = seen[q][4] + 1; dl:write(string.format("%d %04X %02X %02X\n", pass, q + 0x2000, want, got)); emu.write(place(q), want, ram)
            end
          end
        end
      end
    end
  end
end
local at = draw and I.PassDone or I.LockDone
emu.addMemoryCallback(after, emu.callbackType.exec, at, at, emu.cpuType.snes, emu.memType.snesMemory)
if draw then emu.addEventCallback(function()
  if begun and emu.read(V.ready, ram) == 1 then local function w(a) return emu.read(a, ram) | emu.read(a + 1, ram) << 8 end; next_ = {p = pass, x = w(V.camx), y = w(V.camy), h = w(V.house)} else next_ = shown end
end, emu.eventType.nmi) end
for _, a in ipairs({0x008001, 0x808001}) do emu.addMemoryCallback(function()       -- the program starts again: why?
  if not begun then return end
  local s = emu.getState(); local t = {}; for k = s["cpu.sp"] + 1, 0x1FF do t[#t + 1] = string.format("%02X", emu.read(k, ram)) end
  local q = io.open(dir .. "/stack.txt", "w"); q:write(table.concat(t, " ") .. "\n"); q:close()
  out:write(string.format("RESET in pass %d, task %02X, sp %04X, zero page 20: %02X%02X\n", pass, emu.read(0x22, ram), s["cpu.sp"], emu.read(0x21, ram), emu.read(0x20, ram))); finish("reset")
end, emu.callbackType.exec, a, a, emu.cpuType.snes, emu.memType.snesMemory) end
if os.getenv("YS_TRACE") then dofile(os.getenv("YS_TRACE"))(I, function() return begun end, out, finish) end
f = 0; local press
emu.addEventCallback(function() if press and f < press + 5 then emu.setInput({r = true}, 0) end end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  f = f + 1
  if os.getenv("YS_DBG") and f <= 200 and f % 10 == 0 then local s = emu.getState(); out:write(string.format("f %d pc %02X:%04X sp %04X loadn %d scene %d frames %d lock %d on %s trap %d\n", f, s["cpu.k"], s["cpu.pc"], s["cpu.sp"], emu.read(V.loadn, ram), emu.read(V.scene, ram), emu.read(V.frames, ram), emu.read(V.lock, ram), tostring(on), emu.read(0x5F6, ram))); out:flush() end
  if draw then                                  -- the picture shows what was ready at the last vertical blank
    if shown and shots[shown.p] then local p = io.open(string.format("%s/p%05d.png", dir, shown.p), "wb"); p:write(emu.takeScreenshot()); p:close()
      cams = cams or io.open(dir .. "/cams.txt", "w"); cams:write(string.format("%d %d %d %d\n", shown.p, shown.x, shown.y, shown.h)); cams:flush() end
    if lastshot and pass > lastshot + 2 then finish("pictures done") end
    shown, next_ = next_, nil                   -- (the interrupt of this frame prepared the next picture)
  end
  if not on and f >= 130 and f % 60 == 10 and emu.read(V.scene, ram) ~= I.scene then emu.write(V.scene, (I.scene - 1) % (os.getenv("YS_BOOK") == "2" and 48 or 57), ram); press = f end      -- the test button R: to the next scene (again until it is taken: with the drums the game waits for the first song's set)
  if not on and (not press or f > press + 150) and f > 140 and emu.read(V.loadn, ram) > 0 and emu.read(V.scene, ram) == I.scene then on = true; if not draw then emu.write(V.lock, 1, ram) end end      -- the scene is there (a new game starts in it)
  if emu.read(0x5F6, ram) ~= 0 then finish(string.format("TRAP at %02X:%04X", emu.read(0x5FA, ram), emu.read(0x5F8, ram) | emu.read(0x5F9, ram) << 8)) end
  if f > 6000 or draw and begun and f > (moved or f) + 90 then finish("too long") end
end, emu.eventType.endFrame)
-- YS_RNG="4 13": every draw of a random number in these passes: who asks (task, return address), the state before -> rng.txt
if os.getenv("YS_RNG") then
  local P = {}; for w in os.getenv("YS_RNG"):gmatch("%d+") do P[tonumber(w)] = true end; local a, q
  for l in io.lines((os.getenv("YS_BUILD") or "") .. "/prog.sym") do local b, o = l:match("^(%x+):(%x+) Rnd$"); if b then a = tonumber(b, 16) << 16 | tonumber(o, 16) end end
  q = io.open(dir .. "/rng.txt", "w")
  emu.addMemoryCallback(function() if begun and P[pass + 1] then local s = emu.getState()["cpu.sp"]; local st = {}; for k = 1, 9 do st[k] = string.format("%02X", emu.read(s + k, ram)) end
    q:write(string.format("%d task %02X state %02X%02X%02X stack %s\n", pass + 1, emu.read(0x22, ram), emu.read(0x2249, ram), emu.read(0x224A, ram), emu.read(0x224B, ram), table.concat(st, " "))); q:flush() end end, emu.callbackType.exec, a, a, emu.cpuType.snes, emu.memType.snesMemory)
end
-- YS_WALK="4 13": every walking test of an enemy in these passes: task, cell in the map, blocked or not, dark or not -> walk.txt
if os.getenv("YS_WALK") then
  local P, A = {}, {}; for w in os.getenv("YS_WALK"):gmatch("%d+") do P[tonumber(w)] = true end
  for l in io.lines(os.getenv("YS_BUILD") .. "/prog.sym") do local b, o, n = l:match("^(%x+):(%x+) (L80_52%x%x)$"); if b then A[n] = tonumber(b, 16) << 16 | tonumber(o, 16) end end
  local q = io.open(dir .. "/walk.txt", "w"); local function r16(a) return emu.read(a, ram) | emu.read(a + 1, ram) << 8 end; local function s8(v) return v >= 128 and v - 256 or v end
  for n, w in pairs({L80_5275 = "from", L80_52EF = "free", L80_52F1 = "blocked"}) do if A[n] then emu.addMemoryCallback(function() if begun and P[pass + 1] then
    local x, y = (r16(0x63) + s8(emu.read(0x3A, ram))) & 0xFFFF, (r16(0x65) + s8(emu.read(0x3B, ram))) & 0xFFFF; local k = (y & 31) * 64 + (x & 63); local v = emu.read(0x14D2C + (k >> 3), ram) >> (k & 7) & 1
    q:write(string.format("%d %02X %s dir %d cell %d,%d (%d,%d) flags %02X %02X need %02X %s\n", pass + 1, emu.read(0x22, ram), w, emu.read(0x35, ram), x, y, s8(emu.read(0x3A, ram)), s8(emu.read(0x3B, ram)), emu.read(0x0E, ram), emu.read(0x0F, ram), emu.read(0x3C, ram), emu.read(0x200, ram) == 0 and "-" or v == 1 and "seen" or "DARK")); q:flush() end end, emu.callbackType.exec, A[n], A[n], emu.cpuType.snes, emu.memType.snesMemory) end end
end
