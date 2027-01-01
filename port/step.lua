-- every single step of the game from picture YS_PROF on, for 300 pictures: how many lines each part took -> step.txt. Beside the scripted player (YS_MSU=); which steps miss their picture, and why?
dofile((os.getenv("YSD") or ".") .. "/port/exp.lua")
local f, FR = 0, tonumber(os.getenv("YS_PROF") or "5000"); local P = {"Main", "Pass", "SkyRow", "PassDone", "Place", "Camera", "Scroll", "WinShow", "Sprites", "Paint", "Values", "Status", "Nmi", "SoundMore", "MaskRow"}; local W = {}; for _, p in ipairs(P) do W[p] = true end
local on, cur, t0, T, o, n = false, nil, 0, {}, io.open(os.getenv("YS_OUT") .. "/step.txt", "w"), 0
local function now() return emu.getState()["masterClock"] // 1364 end
local function at(nm) return function() if not on then return end; local t = now(); if cur then T[cur] = (T[cur] or 0) + t - t0 end; t0 = t
  if nm == "Pass" then local s = {}; local sum = 0; for _, p in ipairs(P) do if T[p] then s[#s + 1] = p .. " " .. T[p]; if p ~= "Main" and p ~= "SoundMore" then sum = sum + T[p] end end end; o:write(string.format("%d %d  %s\n", f, sum, table.concat(s, ", "))); T = {}; n = n + 1 end; cur = nm end end
for l in io.lines(os.getenv("YS_SYM")) do local k, a, nm = l:match("^(%x%x):(%x%x%x%x) (%S+)$"); if W[nm] then local q0 = tonumber(k .. a, 16); for _, q in ipairs(q0 < 0x400000 and {q0, q0 + 0x800000} or {q0}) do emu.addMemoryCallback(at(nm), emu.callbackType.exec, q, q, emu.cpuType.snes, emu.memType.snesMemory) end end end
emu.addEventCallback(function() f = f + 1; on = f >= FR and f < FR + 300; if f == FR + 300 then o:close() end end, emu.eventType.endFrame)
