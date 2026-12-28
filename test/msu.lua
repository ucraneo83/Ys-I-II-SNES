-- goes with play.lua or scenes.lua: every command to the MSU-1, with the picture and the scene -> YS_OUT/msu.txt
local ram, o, f, vol = emu.memType.snesWorkRam, io.open(os.getenv("YS_OUT") .. "/msu.txt", "w"), 0, -1
local function w(s) o:write(string.format("%d scene %d: %s\n", f, emu.read(0x6D, ram), s)); o:flush() end
local tr = 0
for _, bank in ipairs({0x000000, 0x800000}) do
  emu.addMemoryCallback(function(a, v)
    a = a & 0xFFFF
    if a == 0x2004 then tr = v elseif a == 0x2005 then w("track " .. tr + v * 256)
    elseif a == 0x2007 then w("control " .. v .. " at volume " .. vol)
    elseif v ~= vol then if v == 0 or v == 224 or vol < 0 then w("volume " .. v) end; vol = v end
  end, emu.callbackType.write, bank + 0x2004, bank + 0x2007)
end
emu.addEventCallback(function() f = f + 1; local b = emu.read(0x1B55, ram); if b ~= 0 and b ~= bad then bad = b; w("NO FILE for track " .. b) end end, emu.eventType.endFrame)
