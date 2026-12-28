-- what follows the last cutscene (YS_FILM = its number, asked for as the game does): START ends it (in Ys II "The End" waits), then the title has to come -> YS_OUT: a line, a picture
local ram, f, n, seen, start = emu.memType.snesWorkRam, 0, tonumber(os.getenv("YS_FILM")), 0, 0; local function b(a) return emu.read(a, ram) end
emu.addEventCallback(function() f = f + 1; if f < 30 then emu.write(0x1FFF0, 0x59, ram); emu.write(0x1FFF1, 0x53, ram); emu.write(0x1FFF2, n, ram) end; local on, k = b(0x1B7D), b(0x1BA8)
  if on == 1 and k == n then seen = seen + 1 end; if seen > 200 and on == 1 and k > n then start = start + 1 end
  if start == 700 or f == 5000 then local p = io.open(os.getenv("YS_OUT") .. ".png", "wb"); p:write(emu.takeScreenshot()); p:close(); local o = io.open(os.getenv("YS_OUT"), "w"); o:write(string.format("film %d was on for %d pictures; then number %d: %s\n", n, seen, k, start == 700 and "the title, right" or "WRONG")); o:close(); emu.stop(0) end end, emu.eventType.endFrame)
emu.addEventCallback(function() emu.setInput({start = seen > 200 and f % 40 < 5 and start == 0}, 0) end, emu.eventType.inputPolled)
