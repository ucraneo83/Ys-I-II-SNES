-- where does the time really go? every instruction from picture YS_PROF on, for 100 pictures: how often each address was run -> prof.txt (tools: port/prof.py). Beside the scripted player (YS_MSU=)
dofile((os.getenv("YSD") or ".") .. "/port/exp.lua")
local f, H, id = 0, {}, nil; local FR = tonumber(os.getenv("YS_PROF") or "5000")
local function hit(a) H[a] = (H[a] or 0) + 1 end          -- (instructions, not cycles: to ask for the clock at every one took seconds a picture)
emu.addEventCallback(function() f = f + 1
  if f == FR then id = emu.addMemoryCallback(hit, emu.callbackType.exec, 0, 0xFFFFFF, emu.cpuType.snes, emu.memType.snesMemory) end
  if f == FR + 100 then emu.removeMemoryCallback(id, emu.callbackType.exec, 0, 0xFFFFFF, emu.cpuType.snes, emu.memType.snesMemory); local o = io.open(os.getenv("YS_OUT") .. "/prof.txt", "w"); for a, c in pairs(H) do o:write(string.format("%06X %d\n", a, c)) end; o:close(); print("prof written") end end, emu.eventType.endFrame)
