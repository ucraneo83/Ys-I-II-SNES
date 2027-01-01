-- beside the scripted player: the belfry (Ys II, scene 30) with one of its three skies, whatever the story says: YS_SKY = 0, 1, 2. A picture every YS_FS from YS_FA to YS_FZ
do
dofile((os.getenv("YSD") or ".") .. "/port/exp.lua")
local f = 0; local k, A, Z, S = tonumber(os.getenv("YS_SKY")), tonumber(os.getenv("YS_FA")), tonumber(os.getenv("YS_FZ")), tonumber(os.getenv("YS_FS")); local r = emu.memType.snesWorkRam
local function bit(a, m, on) local v = emu.read(a, r); emu.write(a, on and (v | m) or (v & ~m), r) end
emu.addEventCallback(function() f = f + 1; if f > 100 then bit(0x2AD2, 0x10, k == 2); bit(0x2ACD, 0x01, k == 1) end
  if f >= A and f <= Z and f % S == 0 then local o = io.open(string.format("%s/f%05d.png", os.getenv("YS_OUT"), f), "wb"); o:write(emu.takeScreenshot()); o:close() end end, emu.eventType.endFrame)
end
