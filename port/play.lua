dofile((os.getenv("YSD") or ".") .. "/port/nofilm.lua")
-- plays Ys I with nothing but the buttons, along a route (YS_ROUTE): one step per line
--   go X Y          walk to this cell                      exit SCENE [ENTRY]   leave through the exit that leads there
--   stairs X Y DIR  a staircase inside the scene
--   chest X Y       open the chest (or door, or speak to whoever is) at this cell, from below
--   touch X Y       walk against whatever stands there     talk X Y             the same, and press I
--   press KEYS      e.g. "press down a a": one after another      wait N       N frames
--   door X Y        into the house there               leave                read on until he is outside again
--   pick N          read on until he is asked something, then take line N (0 = the first); pick back = button II
--   hand PLACE ID   INVENTORY: the thing at this place ($2C76, hex) into the hand; then $2C75 has to be ID
--   boss ADDR+BITS X0 Y0 X1 Y1 [fire]    (fire: with the wand in his hand, from below) fight in this room until the flag is set (there his life is kept full; the log says so)
--   read N          press on for N frames
--   run DIR N       that way for N frames, over anything
--   count ADDR MASK N    so many of these flags are set (books still in the bag)
--   burn DIR N ADDR+BITS   walk that way and shoot in turns until the flag is set, N frames at most (the frozen bridge of Ys II)
--   open SCENE      the exits to this scene do nothing any more (a boss is beaten): he may walk over them
--   use             the thing in hand (button II)          expect ADDR+BITS     a story flag, a thing (ADDR=VV); else the run stops and says so
--   level N X Y     fight around this cell until this level;  gold N X Y, strength N X Y the same            save NAME            picture and a note
-- texts are read on by themselves. YS_LIFE=n: the aid also sets his full life to n (the last fight: eight hits in one picture are more than he has). YS_AID=1: his life is kept full (says so in the log); nothing of the story is ever set from outside.
local out = os.getenv("YS_OUT"); local ram = emu.memType.snesWorkRam; local rom = emu.memType.snesMemory; local V = {}
for l in io.lines(os.getenv("YS_VARS")) do local k, v = l:match("(%S+) (%d+)"); V[k] = tonumber(v) end
local function b(a) return emu.read(a, ram) end
local function w(a) return b(a) | b(a + 1) << 8 end
local log = io.open(out .. "/play.txt", "w"); 
-- a trap counts when its code has run: the cutscenes use the memory of its mark for themselves
if os.getenv("YS_SYM") then for l in io.lines(os.getenv("YS_SYM")) do local k, a = l:match("^(%x%x):(%x%x%x%x) Trap$"); if k then trapat = tonumber(k .. a, 16); emu.addMemoryCallback(function() trapped = true end, emu.callbackType.exec, trapat, trapat, emu.cpuType.snes, emu.memType.snesMemory) end end end
local f, step, since, S, want, hold = 0, 1, 0, {}, {}, 0
HOUSES = os.getenv("YS_BOOK") == "2" and 48 or 64          -- the first scene that is a house
cont = os.getenv("YS_CONT")      -- go on from the battery memory
calm = tonumber(os.getenv("YS_CALM") or "90")      -- frames after a scene has changed without pressing anything
trace = os.getenv("YS_TRACE")
every = os.getenv("YS_EVERY"); if every then local t = {}; for a, z, n in every:gmatch("(%d+)-(%d+)/(%d+)") do t[#t + 1] = {tonumber(a), tonumber(z), tonumber(n)} end; every = t end      -- pictures of the frames FROM-TO/STEP,...
pics = tonumber(os.getenv("YS_PICS") or "")
local aid, last = os.getenv("YS_AID") == "1", tonumber(os.getenv("YS_LAST") or "20000")
local function say(t) log:write(string.format("%d: scene %d cell %d,%d hp %d lv %d gold %d | %s\n", f, w(V.scene), w(V.acx), w(V.acy), w(V.hp), w(V.lv), w(V.gold), t)); log:flush() end
local function shot(n) local p = io.open(string.format("%s/%06d_%s.png", out, f, n), "wb"); p:write(emu.takeScreenshot()); p:close() end
local function stop(t) local m = b(0x17C90) | b(0x17C91) << 8; if m > 0 and m < 0xFFFF then t = t .. string.format(" | %d times a figure found no colour set", m) end; say(t); shot("end"); log:close(); emu.stop(0) end
for l in io.lines(os.getenv("YS_ROUTE")) do l = l:gsub("#.*", ""); local t = {}; for x in l:gmatch("%S+") do t[#t + 1] = x end; if t[1] then t.text = table.concat(t, " "); S[#S + 1] = t end end
local E = {}; for l in io.lines(os.getenv("YS_EXITS")) do local t = {}; for x in l:gmatch("%S+") do t[#t + 1] = tonumber(x) or x end; E[#E + 1] = t end
-- the map as he meets it: two cells wide, two layers (the original's rule, $80:525B)
local cache, cs = {}, -1; local tiles = {}
local function flag(x, y)
  if w(V.ring) ~= 0 then x = x & 255 end      -- the galleries go around the tower
  if x < 0 or y < 0 or x >= w(V.mapw) or y >= w(V.maph) then return 0xC0 end
  local k = y * 256 + x; if cache[k] then return cache[k] end
  local p = w(0xB00 + y * 2) | b(0xD00 + y * 2) << 16; local t = (p >> 16) >= 0x7E and (p >> 16) <= 0x7F and emu.read((p & 0x1FFFF) + x, ram) or emu.read(p + x, rom); local v = b(0x1200 + t); cache[k] = v; tiles[k] = t; return v
end
local D = {{0, 1, "down"}, {0, -1, "up"}, {1, 0, "right"}, {-1, 0, "left"}}
inner = {}                                      -- staircases inside the scene: cell and direction -> cell
opened = {}; local block, blockat = {}, 0; avoid = {}      -- avoid: exits he does not want to take
-- the ice: a slope (tiles 8D, 9D) cannot be climbed without the shoes (25) in his hand
local function slope(x, y) flag(x, y); local t = tiles[y * 256 + x]; return t == 0x8D or t == 0x9D end
local function moved(x, y, ly, d)
  if HOUSES == 48 and w(V.scene) >= 27 and w(V.scene) <= 29 and b(0x2AD0) & 4 == 0 then for k = 0, 1 do if flag(x + D[d][1] + k, y + D[d][2]) & 0x3F == 0x30 then return nil end end end      -- the canal is full of water
  if d == 2 and (w(V.scene) == 11 or w(V.scene) == 12) and HOUSES == 48 and b(0x2C75) ~= 0x25 and (slope(x, y) or slope(x, y - 1)) then return nil end
  local c = flag(d == 3 and x + 1 or x, y); local m
  if c & 0x20 ~= 0 then m = 0xC0 else c = c & 0xC0; if c == 0 then m = ly ~= 0 and ly or 0xC0 elseif c == 0xC0 then m = 0xC0 else m = c ~ 0xC0 end end
  local nx, ny = x + D[d][1], y + D[d][2]; if w(V.ring) ~= 0 then nx = nx & 255 end; local a, e = flag(nx, ny), flag(nx + 1, ny)
  if a & m == m or e & m == m or block[ny * 256 + nx] or avoid[ny * 256 + nx] then return nil end
  local g = (d == 3 and e or a) & 0xC0; return nx, ny, g ~= 0 and g ~ 0xC0 or ly
end
-- breadth first; goal(x, y) -> true. Returns the way as a table: cell and layer -> direction; nil = there is none
local function path(goal)
  local t0 = os.clock()
  local x0, y0, l0 = w(V.acx), w(V.acy), b(0x2856 + b(0x75)) & 0xC0; local s0 = (y0 * 256 + x0) * 4 + (l0 >> 6); local from, q, i = {[s0] = 0}, {s0}, 1; local depth, edge = 0, 1
  while q[i] do local s = q[i]; local x, y, l = s >> 2 & 255, s >> 10, (s & 3) << 6
    if goal(x, y) then local r = {n = 0, goal = goal}; while s ~= s0 do local p = from[s]; r[p >> 3 >> 2] = (p & 7); s = p >> 3; r.n = r.n + 1 end; return r end
    for o = 1, 4 do local d = (o + 1) % 4 + 1; local nx, ny, nl; local j = inner[(y * 256 + x) * 4 + d]; if j then nx, ny, nl = j[1], j[2], l else nx, ny, nl = moved(x, y, l, d) end; if nx then local k = (ny * 256 + nx) * 4 + (nl >> 6); if not from[k] then from[k] = s << 3 | d; q[#q + 1] = k end end end
    if i % 20000 == 0 then say(string.format("PATH SEARCH: %d cells, %.1f s, at %d,%d layer %02X", i, os.clock() - t0, x, y, l)); if i > 90000 then return nil end end
    if i == edge then depth = depth + 1; edge = #q; if far and depth > far then return nil end end; i = i + 1
  end
end
local function near(x, y) return function(a, c) return a == x and c == y end end
local keys = {"up", "down", "left", "right", "a", "b", "x", "y", "l", "r", "start", "select"}
emu.addEventCallback(function() local t = {}; for _, k in ipairs(keys) do t[k] = want[k] or false end; local s = S[step]; if s and s.no and f - s.no[2] < 3 then t[D[s.no[1]][3]] = false end; emu.setInput(t, 0) end, emu.eventType.inputPolled)
-- the game's loop for every choice (81:6750) runs: he is asked something
asked = -99
for l in io.lines(os.getenv("YS_SYM")) do local k, a, n = l:match("^(%x%x):(%x%x%x%x) (%S+)$"); if n == "L81_6750" then local q = tonumber(k .. a, 16); emu.addMemoryCallback(function() asked = f end, emu.callbackType.exec, q, q, emu.cpuType.snes, rom) end end
local function done(t) say("done: " .. S[step].text .. (t and " - " .. t or "")); step = step + 1; since = 0; hold = 0; block = {}; cache = {}; pi = nil end
local lx, ly, still = -1, -1, 0
local way, wkey, wat = nil, nil, 0              -- the way he is on: planned again for a new goal (key), when he has left it or somebody stands in it
local function walk(goal, key)                  -- one frame on the way there; true = he is there; nil, "none" = there is no way
  local x, y = w(V.acx), w(V.acy); if x == lx and y == ly then still = still + 1 else still = 0; lx = x; ly = y end
  if goal(x, y) then way = nil; return true end
  if far == nil and not (S[step] and (S[step][1] == "level" or S[step][1] == "gold" or S[step][1] == "strength")) then                            -- always around the same place? He fights what stands there; for too long: stop with a picture
    if not ax or math.abs(x - ax) + math.abs(y - ay) > 10 or astep ~= step then ax, ay, af, astep = x, y, f, step end
    if f - af > (tonumber(os.getenv("YS_STUCK") or "") or 2400) then local t = {}; for k = 0, 0x2F do local q = b(0x2736 + k); if b(0x28E6 + k) > 0 and q < 64 then t[#t + 1] = string.format("%d,%d life %d", ((b(0x2F78 + q) | b(0x2FB8 + q) << 8) >> 3) + w(0x63) & 255, ((b(0x2FF8 + q) | b(0x3038 + q) << 8) >> 3) + w(0x65) & 255, b(0x28E6 + k)) end end; cache = {}; for q = y - 4, y + 3 do local r = {}; for p = x - 5, x + 6 do r[#r + 1] = string.format("%02X", flag(p, q)) end; log:write(string.format("   row %d from column %d: %s\n", q, x - 5, table.concat(r, " "))) end
      local p = 0x40; for _ = 1, 60 do p = b(0x2E74 + p); if p >= 0x40 then break end; local X, Y = ((b(0x2F78 + p) | b(0x2FB8 + p) << 8) >> 3) + w(0x63) & 255, ((b(0x2FF8 + p) | b(0x3038 + p) << 8) >> 3) + w(0x65) & 255; if math.abs(X - x) < 9 and math.abs(Y - y) < 9 then log:write(string.format("   figure %02X at %d,%d class and marks %02X picture %02X\n", p, X, Y, b(0x2F38 + p), b(0x2EF8 + p))) end end
      return stop("no way on: " .. S[step].text .. "; alive: " .. table.concat(t, " | ")) end
    if f - af > 120 and (f - af) % 240 < 40 then want[D[(f // 240) % 4 + 1][3]] = true; return end end      -- a run-up from another side
  if next(block) and f - blockat > 600 then block = {}; way = nil end
  if (not way or key ~= wkey or not way[y * 256 + x]) and (f - wat > 15 or key ~= wkey) then if key == nokey then return nil, "none" end; way = path(goal); wkey = key; if not way and not next(block) and not far then nokey = key end; wat = f; plans = (plans or 0) + 1; if not way then if next(block) then block = {}; return end; return nil, "none" end end
  local d = way and way[y * 256 + x]; if not d then return end
  if still > 40 then blockat = f; block[(y + D[d][2]) * 256 + x + D[d][1]] = true; still = 0; way = nil end      -- around him
  want[D[d][3]] = true
end
emu.addEventCallback(function()
  f = f + 1; want = {}; since = since + 1
  do local x, y = w(V.acx), w(V.acy); if not mx or math.abs(x - mx) + math.abs(y - my) > 10 or resting or b(0x6D) >= HOUSES or b(0x25) & 0x18 ~= 0 or b(0x3E) ~= 0 or w(V.expl) ~= mexp or S[step] and S[step][1] == "boss" then mx, my, mf, mexp = x, y, f, w(V.expl) elseif f - mf > (S[step] and (S[step][1] == "level" or S[step][1] == "gold" or S[step][1] == "strength") and 9000 or 3000) then return stop("no progress for a long time, step " .. (S[step] and S[step].text or "-")) end end
  if trace and f % 10 == 0 then local x, y = w(V.acx), w(V.acy); if x ~= tx0 or y ~= ty0 then tx0 = x; ty0 = y; local k = {}; for n in pairs(want) do k[#k + 1] = n end; log:write(string.format("  %d: %d,%d entry %d busy %02X window %d\n", f, x, y, b(0x6E), b(0x25), b(0x3E))) end end
  if os.getenv("YS_STEPS") and f % tonumber(os.getenv("YS_STEPS")) == 0 then say("at, way of " .. (way and way.n or -1)) end
  if f % 3000 == 0 then say("... " .. (S[step] and S[step].text or "") .. string.format(" (%d ways planned)", plans or 0)) end
  if b(0x5F6) ~= 0 and (trapped or not trapat) then return stop(string.format("TRAP at %02X:%04X in step %s; file %02X, read last %02X, $10 %04X, $1E %04X, stack %s", b(0x5FA), w(0x5F8), S[step] and S[step].text or "-", b(0x2E49), b(0x520), w(0x10), w(0x1E), (function() local t = {}; for k = 0, 23 do t[#t + 1] = string.format("%02X", b(0x1E8 + k)) end; return table.concat(t, " ") end)())) end
  if f >= last then return stop("out of time in step " .. (S[step] and S[step].text or "-")) end
  if f < 100 or cont and f < 260 then if cont and f >= 80 and f < 85 then want.start = true end; since = 0; return end
  local sc = b(0x6D); if sc ~= cs then cs = sc; came = f; cache = {}; block = {}; say("scene " .. sc) end
  if avoidfor ~= step * 256 + sc then avoidfor = step * 256 + sc; avoid = {}; local s = S[step]
    inner = {}; for _, t in ipairs(E) do if t[1] == sc and t[10] then for x = t[3], t[3] + t[5] - 1 do for y = t[4], t[4] + t[6] - 1 do inner[(y * 256 + x) * 4 + ({D = 1, U = 2, R = 3, L = 4})[t[7]]] = {t[10], t[11]} end end end end
    for _, t in ipairs(E) do if t[1] == sc and not t[10] and not opened[t[8]] and not (s and s[1] == "stairs" and tonumber(s[2]) >= t[3] and tonumber(s[2]) < t[3] + t[5] and tonumber(s[3]) == t[4]) and not (s and s[1] == "exit" and t[8] == tonumber(s[2]) and (not s[3] or t[9] == tonumber(s[3]))) then for x = t[3], t[3] + t[5] - 1 do for y = t[4], t[4] + t[6] - 1 do avoid[y * 256 + x] = true end end end end
    local q = w(V.acy) * 256 + w(V.acx); under = avoid[q] and q; avoid[q] = nil end          -- he stands on one: it counts again as soon as he has left it
  if under and w(V.acy) * 256 + w(V.acx) ~= under then avoid[under] = true; under = nil end
  if f % 64 == 0 then cache = {} end            -- (doors)
  local near0 = tonumber(os.getenv("YS_FIGHT") or ""); if near0 and f >= near0 and f < near0 + 200 and f % 4 == 0 then local t = {}      -- YS_FIGHT=frame: who stands how near, in dots
    local h = b(0x76); local X, Y = b(0x2F78 + h) | b(0x2FB8 + h) << 8, b(0x2FF8 + h) | b(0x3038 + h) << 8
    for k = 0, 0x2F do local q = b(0x2736 + k); if b(0x28E6 + k) > 0 and q < 64 then local dx, dy = (b(0x2F78 + q) | b(0x2FB8 + q) << 8) - X, (b(0x2FF8 + q) | b(0x3038 + q) << 8) - Y; if math.abs(dx) < 40 and math.abs(dy) < 40 then t[#t + 1] = string.format("task %02X %d,%d life %d state %02X looks %02X wait %02X", k, dx, dy, b(0x28E6 + k), b(0x2826 + k), b(0x2886 + k), b(0x2766 + k)) end end end
    local ks = {}; for k in pairs(want) do ks[#ks + 1] = k end
    log:write(string.format("  %d: at %d,%d life %d looks %02X state %02X | %s\n", f, X, Y, b(0x2C43), b(0x2886 + b(0x75)), b(0x2826 + b(0x75)), table.concat(t, " | "))) end
  if aid and w(V.hp) > 0 then if os.getenv("YS_LIFE") then emu.write(0x2C48, tonumber(os.getenv("YS_LIFE")), ram) end; local h = w(V.hpmax); if h > 0 and h < 256 then emu.write(0x2C43, h, ram); if not aidsaid then aidsaid = true; say("AID: his life is kept full in this run") end end end
  if b(0x25) & 1 == 1 then return stop("he died in step " .. (S[step] and S[step].text or "-")) end
  local s = S[step]; if not s then return stop("the route is done") end
  for _, e in ipairs(every or {}) do if f >= e[1] and f <= e[2] and (f - e[1]) % e[3] == 0 then shot("every") end end
  if s[1] == "chest" and b(0x3E) ~= 0 and math.abs(w(V.acx) - tonumber(s[2])) + math.abs(w(V.acy) - tonumber(s[3])) <= 3 then s.got = true end          -- (only when he stands before it: a door on the way has a text, too)
  if pics and (sc >= HOUSES and pics < 1000 and f % 40 == 0 or b(0x3E) ~= 0 and f % pics == 0 and f > (tonumber(os.getenv("YS_PICS_FROM") or "2800"))) then shot("text") end
  if s[1] == "door" and s.from and sc ~= s.from then return done() end
  if s[1] == "leave" then if sc < HOUSES and b(0x25) & 0x18 == 0 then return done() end end
  local busy = b(0x25) & 0x18 ~= 0 or b(0x3E) ~= 0
  if s[1] ~= "press" and s[1] ~= "wait" and s[1] ~= "run" and s[1] ~= "read" and s[1] ~= "pick" and s[1] ~= "hand" and not (s[1] == "boss" and b(0x3E) == 0) and s[1] ~= "save" and s[1] ~= "expect" and s[1] ~= "peek" and s[1] ~= "hold" and (busy or sc >= HOUSES) then if f % 16 < 3 and f - came > calm then want.a = true end; busyfor = f - (busyat or 0) < 90 and busyfor or f; busyat = f; if f - busyfor > 9000 then stop("stuck in a text or an event, step " .. s.text) end; return end
  if s[1] == "go" then local ok, e = walk(near(tonumber(s[2]), tonumber(s[3])), step); if ok then done() elseif e then stop("no way: " .. s.text) end
  elseif s[1] == "exit" then
    if through == tonumber(s[2]) and sc == through then through = nil; return done("he is there already") end
    if not s.e then for _, t in ipairs(E) do if t[1] == sc and t[8] == tonumber(s[2]) and (not s[3] or t[9] == tonumber(s[3])) then s.e = t; s.from = sc; break end end end
    if s.e and sc ~= s.from then return done() end
    if s.e and s.e[8] == s.from then local x, y = w(V.acx), w(V.acy); if s.x and math.abs(x - s.x) + math.abs(y - s.y) > 8 then return done("inside the scene") end; s.x = x; s.y = y end
    if not s.e then return stop("this scene has no exit to " .. s[2]) end
    local t = s.e
    if s.out == nil then local x, y = w(V.acx), w(V.acy); s.out = x >= t[3] - 1 and x <= t[3] + t[5] and y >= t[4] - 3 and y <= t[4] + t[6] end      -- he stands in it already (after CONTINUE): it only counts when he steps in
    if s.out then local k = {D = {0, -3}, U = {0, 3}, R = {-3, 0}, L = {3, 0}}; k = k[t[7]]; local a, e = walk(function(x, y) return (k[1] == 0 or (x - t[3]) * k[1] >= 9) and (k[2] == 0 or (y - t[4]) * k[2] >= 9) end, "out" .. step); if a or e then s.out = false end; return end
    local ok, e = walk(function(x, y) return x >= t[3] and x < t[3] + t[5] and y >= t[4] and y < t[4] + t[6] end, step)
    if ok then want[({D = "down", U = "up", R = "right", L = "left"})[t[7]]] = true elseif e then return stop("no way to the exit: " .. s.text) end
  elseif s[1] == "chest" then                    -- from below, until its text has come (somebody may push him away)
    s.sc = s.sc or sc; if sc ~= s.sc and sc < HOUSES then through = sc; return done("a door: he went through, to scene " .. sc) end          -- (he pushes up, so he may be through before its text has been seen)
    if s.got then return done("opened") end; s.up = s.up or 0; if s.up > 160 then return done("NOTHING came out of it") end
    local ok, e = walk(near(tonumber(s[2]), tonumber(s[3]) + 1), step); if ok then s.up = s.up + 1; if f % 40 < 20 then want.up = true end elseif e then return stop("no way: " .. s.text) end
  elseif s[1] == "stairs" then                   -- inside the scene: to this cell, then on until he is somewhere else
    local x, y = w(V.acx), w(V.acy); if s.x and math.abs(x - s.x) + math.abs(y - s.y) > 4 then return done("now at " .. x .. "," .. y) end; s.x = x; s.y = y
    local ok, e = walk(near(tonumber(s[2]), tonumber(s[3])), step); if ok then want[s[4] or "up"] = true elseif e then return stop("no way: " .. s.text) end
  elseif s[1] == "door" then                     -- a house: to its door and up
    if not s.from then s.from = sc end; if sc ~= s.from then return done() end
    local ok, e = walk(near(tonumber(s[2]), tonumber(s[3])), step); if ok then want.up = true elseif e then return stop("no way: " .. s.text) end
  elseif s[1] == "touch" or s[1] == "talk" then
    local X, Y = tonumber(s[2]), tonumber(s[3]); local ok, e = walk(function(x, y) return (x == X and math.abs(y - Y) <= 2) or (y == Y and math.abs(x - X) <= 2) end, step)
    if ok then hold = hold + 1; local dx, dy = X - w(V.acx), Y - w(V.acy); want[math.abs(dx) > math.abs(dy) and (dx > 0 and "right" or "left") or (dy > 0 and "down" or "up")] = true; if s[1] == "talk" and f % 20 < 3 then want = {a = true} end
      if hold > 90 then done() end elseif e then stop("no way: " .. s.text) end
  elseif s[1] == "press" then pi = pi or 0; local k = s[2 + since // 24]; if not k then return done() end; if since % 24 < 4 then want[k] = true end
  elseif s[1] == "pick" then
    local on = f - asked < 5; if on then s.on = (s.on or 0) + 1 elseif s.taken then return done() else s.on = 0 end
    if since > 9000 then return stop("he is never asked: " .. s.text) end
    if not on then if f % 24 < 1 and f - came > calm then want.a = true end
    elseif s.on > 20 and f % 14 < 3 then local n, c = tonumber(s[2]), b(0x77); local o = b(0x78)
      if s[2] == "back" then want.b = true; s.taken = true elseif n == c then want.a = true; s.taken = true
      else local dx, dy = b(0x35E5 + o + n) - b(0x35E5 + o + c), b(0x3605 + o + n) - b(0x3605 + o + c); want[dy ~= 0 and (dy > 0 and "down" or "up") or (dx > 0 and "right" or "left")] = true end end
  elseif s[1] == "hand" then
    s.k = s.k or 0; local t = since % 24
    if s.k < 6 then local k = ({"select", false, "down", false, "a", false})[s.k + 1]; if k and t < 4 then want[k] = true end; if t == 23 then s.k = s.k + 1 end
    elseif s.k == 6 then if b(0x2C76) == tonumber(s[2], 16) then if t == 0 then s.k = 7 end elseif t < 4 then want[(b(0x2C76) < tonumber(s[2], 16) or b(0x2C76) == 0xFF) and "right" or "left"] = true elseif t == 20 then s.seen = (s.seen or "") .. string.format(" %02X", b(0x2C76)) end; if since > 800 then return stop("not in the bag: " .. s.text .. ", seen " .. (s.seen or "")) end
    elseif s.k == 7 then if t < 4 then want.a = true end; if t == 23 then s.k = 8; since = 0 end
    elseif b(0x3E) ~= 0 then if t < 4 then want.b = true end
    elseif since > 40 then if b(0x2C75) == tonumber(s[3], 16) then done() else stop(string.format("in his hand is %02X: %s", b(0x2C75), s.text)) end end
  elseif s[1] == "boss" then
    for _, t in ipairs(E) do if t[1] == sc and t[10] and math.abs(w(V.acx) - t[3]) <= 1 and w(V.acy) > t[4] and w(V.acy) <= t[4] + 4 then s.no = {2, f} end end      -- not out through a mirror
    local a, v = s[2]:match("(%x+)%+(%x+)"); if b(tonumber(a, 16)) & tonumber(v, 16) ~= 0 then return done("beaten; AID: his life was kept full") end
    if b(0x2C43) > 0 then emu.write(0x2C43, w(V.hpmax) & 255, ram) end
    local x0, y0, x1, y1 = tonumber(s[3]), tonumber(s[4]), tonumber(s[5]), tonumber(s[6]); local hx, hy = w(V.acx), w(V.acy); local best, X, Y
    local p = 0x40; for _ = 1, 60 do p = b(0x2E74 + p); if p >= 0x40 then break end      -- the figures on the screen: classes 5 and 6 belong to a boss
      if b(0x2F38 + p) & 7 >= 5 and b(0x2F38 + p) & 8 == 0 then local ex, ey = (((b(0x2F78 + p) | b(0x2FB8 + p) << 8) >> 3) + w(0x63)) & 255, (((b(0x2FF8 + p) | b(0x3038 + p) << 8) >> 3) + w(0x65)) & 255; local d = math.abs(ex - hx) + math.abs(ey - hy); if ex >= x0 - 2 and ex <= x1 + 2 and ey >= y0 - 4 and ey <= y1 + 4 and (not best or d < best) then best, X, Y = d, ex, ey end end end
    if hx < x0 then want.right = true elseif hx > x1 then want.left = true elseif hy < y0 then want.down = true elseif hy > y1 then want.up = true
    elseif best and s[7] == "fire" then local dx = X - hx      -- a boss that only fire hurts (the wand in his hand): below him, look up, shoot
      if math.abs(dx) > 1 and since % 90 < 50 then want[dx < 0 and "left" or "right"] = true elseif hy <= y0 + 2 and since % 90 < 60 then want.down = true elseif since % 30 < 3 then want.up = true elseif since % 10 < 4 then want[s[8] or "a"] = true end
    elseif best then local dx, dy = X - hx, Y - hy; if (math.abs(dx) > math.abs(dy)) == (f % 72 >= 24) then want[dx < 0 and "left" or "right"] = true else want[dy < 0 and "up" or "down"] = true end
    else want[D[f // 40 % 4 + 1][3]] = true end
    if since % 1000 == 0 then say(string.format("boss life %d, nearest %s", w(V.ehp), best and (X .. "," .. Y .. " at " .. best) or "none")) end
    if since > 15000 then stop("not beaten: " .. s.text) end
  elseif s[1] == "use" then if s[2] and since < 12 then want[s[2]] = true elseif since > 20 and since < 29 then want.b = true elseif since > 90 then done() end      -- use up: turns that way first. The game wants the button for three of its steps: eight pictures are enough when it is slow
  elseif s[1] == "read" then if since > tonumber(s[2]) then done() elseif f % (tonumber(s[4]) or 30) < (tonumber(s[3]) or 3) then want.a = true end      -- read N [HELD EVERY]: a button for 3 pictures, twice a second
  elseif s[1] == "run" then if since > tonumber(s[3]) then done() else want[s[2]] = true end
  elseif s[1] == "wait" then if since > tonumber(s[2]) then done() end
  elseif s[1] == "count" then local v, n = b(tonumber(s[2], 16)) & tonumber(s[3], 16), 0; while v > 0 do n = n + (v & 1); v = v >> 1 end; if n == tonumber(s[4]) then done(string.format("%d left, %02X", n, b(tonumber(s[2], 16)))) else stop(string.format("COUNT %s: %d, not %s", s[2], n, s[4])) end
  elseif s[1] == "burn" then local v, o = s[4]:match("(%x+)%+(%x+)"); if b(tonumber(v, 16)) & tonumber(o, 16) ~= 0 then return done("melted after " .. since) end; if since > tonumber(s[3]) then return stop("NOT melted: " .. s.text) end; if since % 40 < 30 then want[s[2]] = true elseif since % 40 >= 33 and since % 40 < 37 then want.a = true end
  elseif s[1] == "open" then opened[tonumber(s[2])] = true; done()
  elseif s[1] == "save" then shot(s[2]); done()
  elseif s[1] == "hold" then if since > tonumber(s[3]) then done() else want[s[2]] = true end          -- hold KEY N: this button for N pictures
  elseif s[1] == "peek" then done(string.format("%s = %02X", s[2], b(tonumber(s[2], 16))))          -- peek ADDRESS: what is there, into the log
  elseif s[1] == "expect" then local a, o, v = s[2]:match("(%x+)([+=])(%x+)"); a = tonumber(a, 16); if a >= 0x2000 and a < 0x2100 then a = a - 0x2000 end; local x = b(a); v = tonumber(v, 16)
    if o == "+" and x & v == v or o == "=" and x == v then done("yes") else stop(string.format("EXPECTED %s, but it is %02X", s[2], x)) end
  elseif s[1] == "level" or s[1] == "gold" or s[1] == "strength" then
    if w(s[1] == "level" and V.lv or s[1] == "gold" and V.gold or V.strg) >= tonumber(s[2]) then return done() end
    s.home = s.home or sc; if sc ~= s.home then return stop("he has left the place: " .. s.text) end
    for d = 1, 4 do for k = 1, 3 do if avoid[(w(V.acy) + D[d][2] * k) * 256 + w(V.acx) + D[d][1] * k] then s.no = {d, f} end end end      -- an exit close by: not that way
    if since % 3000 == 1 then say(string.format("experience %d, strength %d", w(V.expl), w(V.strg))) end
    local X0, Y0 = tonumber(s[3]), tonumber(s[4]); local hm = w(V.hpmax)
    if w(V.hp) * 3 < hm then resting = true elseif w(V.hp) >= hm - 1 then resting = false end      -- wounded: he stands still until he is well again, as every player of Ys does
    if resting and sc ~= 0 then return end
    local hx, hy = w(V.acx), w(V.acy); local best, X, Y
    if hx ~= s.sx or hy ~= s.sy or w(V.expl) ~= s.sexp then s.sx, s.sy, s.sexp, s.sf = hx, hy, w(V.expl), f elseif f - s.sf > 100 then s.away = f + 400; s.sf = f end      -- a wall between them: off, somewhere else
    for t = 0, 0x2F do local a = b(0x2736 + t); if b(0x28E6 + t) > 0 and b(0x2916 + t) > 0 and a < 64 and b(0x2826 + t) < 2 then local ex, ey = ((b(0x2F78 + a) | b(0x2FB8 + a) << 8) >> 3) + w(0x63), ((b(0x2FF8 + a) | b(0x3038 + a) << 8) >> 3) + w(0x65); local d = math.abs(ex - hx) + math.abs(ey - hy); if ex < 256 and ey < 256 and d > 0 and (not best or d < best) and math.abs(ex - X0) + math.abs(ey - Y0) < 60 then best, X, Y = d, ex, ey end end end
    if best and best < 40 and (s.away or 0) < f then local dx, dy = X - hx, Y - hy                  -- close by: straight at him, half a body beside his middle; else on a way planned twice a second
      if best <= 5 then if math.abs(dx) > math.abs(dy) then want[(dy ~= 0 and f % 24 < 8) and (dy > 0 and "down" or "up") or (dx > 0 and "right" or "left")] = true else want[(dx ~= 0 and f % 24 < 8) and (dx > 0 and "right" or "left") or (dy > 0 and "down" or "up")] = true end
      else local k = "foe" .. f // 30; if k ~= foe then foe = k; tx, ty = X, Y end; far = 30; walk(near(tx, ty), foe); far = nil end
      if not next(want) then want[D[f // 40 % 4 + 1][3]] = true end else local gx, gy = X0 + (f // 400 % 3 - 1) * 4, Y0 + (f // 1200 % 3 - 1) * 4; walk(function(x, y) return math.abs(x - gx) + math.abs(y - gy) < 4 end, "home" .. f // 400); if not next(want) then want[D[f // 90 % 4 + 1][3]] = true end end
  else stop("unknown step " .. s.text) end
end, emu.eventType.endFrame)
if os.getenv("YS_HPLOG") then emu.addMemoryCallback(function(a, v) if v < b(0x2C43) then local s = emu.getState(); log:write(string.format("  %d: life %d -> %d by %02X:%04X, stack %s\n", f, b(0x2C43), v, s["cpu.k"], s["cpu.pc"], (function() local t = {}; for k = 1, 12 do t[k] = string.format("%02X", b(s["cpu.sp"] + k)) end; return table.concat(t, " ") end)())) end end, emu.callbackType.write, 0x7E2C43, 0x7E2C43, emu.cpuType.snes, rom) end      -- every blow
if os.getenv("YS_SOUNDS") then local n0 = 0; emu.addEventCallback(function() local n = b(0x5FB); while n0 ~= n do n0 = (n0 + 1) & 7; log:write(string.format("  %d: sound %02X in scene %d\n", f, b(0x5E0 + n0), b(0x6D))) end; if b(0x5FC) ~= sg then sg = b(0x5FC); log:write(string.format("  %d: track %02X of the disc\n", f, sg)) end end, emu.eventType.endFrame) end      -- what is asked of the sound chip
if os.getenv("YS_MSU") then dofile(os.getenv("YS_MSU")) end      -- test/msu.lua: commands to the MSU-1
