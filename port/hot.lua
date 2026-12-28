dofile((os.getenv("YSD") or ".") .. "/port/nofilm.lua")
dofile((os.getenv("YSD") or ".") .. "/port/start1.lua")
-- where does the time go? samples the program counter: YS_FROM, YS_TO frames
local out = os.getenv("YS_OUT"); local a, b, f, n, c = tonumber(os.getenv("YS_FROM")), tonumber(os.getenv("YS_TO")), 0, 0, {}
local keys = {}
for x, y, k in (os.getenv("YS_KEYS") or ""):gmatch("(%d+)%-(%d+) (%w+)") do keys[#keys + 1] = {tonumber(x), tonumber(y), k} end
emu.addEventCallback(function() local t = {}; for _, k in ipairs({"up", "down", "left", "right", "a", "b", "x", "y", "l", "r", "start", "select"}) do t[k] = false end
  for _, k in ipairs(keys) do if f >= k[1] and f <= k[2] then t[k[3]] = true end end; emu.setInput(t, 0) end, emu.eventType.inputPolled)
local id, cur, frames, late0 = nil, {}, 0, 0; local only = os.getenv("YS_LATE"); local V = {}; for l in io.lines(os.getenv("YS_VARS")) do local k, v = l:match("(%S+) (%d+)"); V[k] = tonumber(v) end
emu.addEventCallback(function()
  f = f + 1
  if f == a then id = emu.addMemoryCallback(function(ad) n = n + 1; if n % 7 == 0 then cur[ad] = (cur[ad] or 0) + 1 end end, emu.callbackType.exec, 0x800000, 0xAFFFFF, emu.cpuType.snes, emu.memType.snesMemory) end
  if f > a then      -- only frames that came late, if asked
    local l = emu.read(V.late, emu.memType.snesWorkRam) | emu.read(V.late + 1, emu.memType.snesWorkRam) << 8
    local use = only and before or cur      -- the frame before a late one is the one that took too long
    if use and (not only or l ~= late0) then frames = frames + 1; for k, v in pairs(use) do c[k] = (c[k] or 0) + v end end
    before = cur; cur = {}; late0 = l
  end
  if f == b then local q = io.open(out .. "/frames.txt", "w"); q:write(frames .. "\n"); q:close(); local o = io.open(out .. "/hot.txt", "w"); for k, v in pairs(c) do o:write(string.format("%06X %d\n", k, v)) end; o:close(); emu.stop(0) end
end, emu.eventType.endFrame)
